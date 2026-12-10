import UIKit
import OSLog
import GoogleMobileAds
import UserMessagingPlatform
import StoreKit

// Do not follow even same-origin redirects for the activation marker.
private final class AdActivationRedirectGuard: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

// Production is fail-closed: owner-reviewed binary flag, verified production
// AppTransaction, and an exact first-party HTTPS activation marker are all
// required. Simulator QA uses Google's demo unit and cannot enter this path.
@MainActor
final class RewardedAds: NSObject, FullScreenContentDelegate {
    static var physicalQA: Bool {
        #if RTO_PHYSICAL_AD_QA && !targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }
    static var testEnabled: Bool {
        if physicalQA {
            let info = Bundle.main.infoDictionary ?? [:]
            return info["GADApplicationIdentifier"] as? String == "ca-app-pub-3940256099942544~1458002511"
                && info["RTOProductionRewardedEnabled"] as? Bool == false
                && info["RTOProductionInterstitialUnitVerified"] as? Bool == false
                && info["RTOProductionCrashFormatsVerified"] as? Bool == false
                && info["RTOProductionRewardedUnit"] as? String == Self.demoUnit
                && info["RTOProductionCrashUnit"] as? String == Self.demoCrashUnit
        }
        #if DEBUG && targetEnvironment(simulator)
        let args = ProcessInfo.processInfo.arguments
        return args.contains("-rewarded-ad-qa") && args.contains("-retention-qa")
            && !args.contains("-isolated-scores") && !args.contains("-production-score-read-only")
        #else
        return false
        #endif
    }
    static var productionBuildConfigured: Bool {
        if physicalQA { return false }
        #if !DEBUG && !targetEnvironment(simulator)
        let info = Bundle.main.infoDictionary ?? [:]
        // Both exact format-specific units and the owner-protected distribution
        // configuration must be verified before either production format can serve.
        guard info["RTOProductionCrashFormatsVerified"] as? Bool == true,
              info["RTOProductionInterstitialUnitVerified"] as? Bool == true else { return false }
        return ProductionAdPolicy.permitsBuild(
            enabled: info["RTOProductionRewardedEnabled"] as? Bool == true,
            physicalRelease: true,
            application: info["GADApplicationIdentifier"] as? String,
            unit: info["RTOProductionRewardedUnit"] as? String,
            crashUnit: info["RTOProductionCrashUnit"] as? String)
        #else
        return false
        #endif
    }
    private(set) var productionActive = false
    private var launchAttempted = false
    private var consentInfoRefreshed = false

    private func productionAuthorized() async -> Bool {
        guard Self.productionBuildConfigured else { return false }
        do {
            let result = try await AppTransaction.shared
            guard case .verified(let transaction) = result,
                  ProductionAdPolicy.permitsIdentity(verified: true,
                    production: transaction.environment == .production,
                    bundle: transaction.bundleID, appID: transaction.appID) else { return false }
            let config = URLSessionConfiguration.ephemeral
            config.timeoutIntervalForRequest = 4
            config.timeoutIntervalForResource = 5
            config.urlCache = nil
            config.httpShouldSetCookies = false
            let session = URLSession(configuration: config, delegate: AdActivationRedirectGuard(), delegateQueue: nil)
            defer { session.finishTasksAndInvalidate() }
            let url = ProductionAdPolicy.activationURL
            var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 4)
            request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
            let (data, response) = try await session.data(for: request)
            guard let response = response as? HTTPURLResponse else { return false }
            return ProductionAdPolicy.permitsMarker(status: response.statusCode,
                                                    exactURL: response.url == url, data: data)
        } catch { return false }
    }

    // Called at the bundled home entry on each process launch. Refresh consent
    // before exposing the ad bridge. Required forms are presented only at the
    // player's explicit ad/privacy action, never during an active flight.
    func prepareProduction() async -> Bool {
        guard !launchAttempted else { return productionActive }
        launchAttempted = true
        guard await productionAuthorized() else { return false }
        productionActive = true
        _ = await refreshConsentInfo()
        warmCrash()
        return true
    }

    private static let demoUnit = "ca-app-pub-3940256099942544/1712485313"
    private static let demoCrashUnit = "ca-app-pub-3940256099942544/4411468910"
    private let qaLog = Logger(subsystem: "com.maraschick.rushtoorbit.qa", category: "rewarded-demo")
    private var pending: ((Bool) -> Void)?
    private var ad: RewardedAd?
    private var crashAd: InterstitialAd?
    private var earned = false
    private var privacyBusy = false
    private var started = false
    private var consentRefreshed = false
    private var cachedCrash: InterstitialAd?
    private var cachedAt: TimeInterval = 0
    private var warmingCrash = false
    private var privacyEpoch = 0
    private var sdkStarting = false
    private var lastFullScreen: TimeInterval = -.infinity
    private var crashRequest: UUID?
    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    private func startSDK() async -> Bool {
        if started { return true }
        guard !sdkStarting else { return false }
        sdkStarting = true
        defer { sdkStarting = false }
        let config = MobileAds.shared.requestConfiguration
        config.maxAdContentRating = GADMaxAdContentRating.general
        config.publisherPrivacyPersonalizationState = .disabled
        if !Self.testEnabled {
            config.ageRestrictedTreatment = .child
            config.coarseLocationCollectionEnabled = false
            config.setPublisherFirstPartyIDEnabled(false)
        }
        _ = await MobileAds.shared.start()
        started = true
        return true
    }

    private func warmCrash() {
        guard !Self.testEnabled, productionActive, !warmingCrash, !privacyBusy,
              pending == nil, ConsentInformation.shared.canRequestAds,
              cachedCrash == nil || now - cachedAt > 3000 else { return }
        warmingCrash = true
        let epoch = privacyEpoch
        cachedCrash = nil
        Task { @MainActor in
            defer { self.warmingCrash = false }
            guard await self.productionAuthorized(), await self.startSDK(),
                  await self.productionAuthorized(), ConsentInformation.shared.canRequestAds,
                  !self.privacyBusy, self.privacyEpoch == epoch else { return }
            do {
                let candidate = try await InterstitialAd.load(with: ProductionAdPolicy.productionCrashUnit, request: Request())
                guard await self.productionAuthorized(), ConsentInformation.shared.canRequestAds,
                      !self.privacyBusy, self.privacyEpoch == epoch else { return }
                self.cachedCrash = candidate
                self.cachedAt = self.now
            } catch { }
        }
    }

    private func refreshConsentInfo() async -> Bool {
        if consentInfoRefreshed { return true }
        do {
            let params = RequestParameters()
            // Proposed conservative policy for all production ad requests:
            // treat unknown ages with child protections, not an age assertion
            // stored by the game. Dot must approve this before activation.
            if productionActive { params.isTaggedForUnderAgeOfConsent = true }
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                ConsentInformation.shared.requestConsentInfoUpdate(with: params) { error in
                    if let error = error { continuation.resume(throwing: error) }
                    else { continuation.resume() }
                }
            }
            consentInfoRefreshed = true
            return true
        } catch { return false }
    }

    private func consent(from controller: UIViewController) async -> Bool {
        if !consentRefreshed {
            guard await refreshConsentInfo() else { return false }
            do {
                try await ConsentForm.loadAndPresentIfRequired(from: controller)
                consentRefreshed = true
            } catch { return false }
        }
        if Self.testEnabled {
            qaLog.notice("Demo UMP consent checked; canRequestAds=\(ConsentInformation.shared.canRequestAds, privacy: .public)")
        }
        return ConsentInformation.shared.canRequestAds
    }

    var privacyOptionsRequired: Bool {
        (Self.testEnabled || productionActive) &&
        ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    func privacy(from controller: UIViewController, completion: @escaping (Bool) -> Void) {
        guard Self.testEnabled || productionActive, pending == nil, !privacyBusy else { completion(false); return }
        privacyBusy = true
        privacyEpoch += 1
        cachedCrash = nil
        Task { @MainActor in
            defer { self.privacyBusy = false; self.warmCrash() }
            _ = await self.consent(from: controller)
            guard ConsentInformation.shared.privacyOptionsRequirementStatus == .required else {
                completion(false); return
            }
            do {
                try await ConsentForm.presentPrivacyOptionsForm(from: controller)
                self.consentRefreshed = false
                self.consentInfoRefreshed = false
                self.cachedCrash = nil
                completion(true)
            } catch { completion(false) }
        }
    }

    func show(from controller: UIViewController, regularCrash: Bool = false, actions: Int = 0, completion: @escaping (Bool) -> Void) {
        guard Self.testEnabled || productionActive, pending == nil, !privacyBusy,
              controller.viewIfLoaded?.window != nil, controller.presentedViewController == nil else {
            completion(false); return
        }
        if regularCrash && !Self.testEnabled {
            guard ProductionAdPolicy.permitsRegularCrash(actions: actions, secondsSinceFullScreen: now - lastFullScreen),
                  ConsentInformation.shared.canRequestAds, let cached = cachedCrash, now - cachedAt < 3000 else {
                completion(false); warmCrash(); return
            }
            cachedCrash = nil
            let deadline = now + 1.5
            let request = UUID()
            crashRequest = request
            pending = completion
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                guard self.crashRequest == request, self.crashAd == nil else { return }
                self.finish(false)
            }
            Task { @MainActor in
                let authorized = await self.productionAuthorized()
                guard self.crashRequest == request else { return }
                guard authorized, self.now <= deadline,
                      ConsentInformation.shared.canRequestAds, self.pending != nil,
                      controller.viewIfLoaded?.window != nil, controller.presentedViewController == nil,
                      UIApplication.shared.applicationState == .active else { self.finish(false); return }
                self.crashAd = cached
                cached.fullScreenContentDelegate = self
                cached.present(from: controller)
            }
            return
        }
        pending = completion
        earned = false
        Task { @MainActor in
            if !Self.testEnabled {
                guard await self.productionAuthorized() else { self.finish(false); return }
            }
            guard await self.consent(from: controller) else { self.finish(false); return }
            guard self.pending != nil else { return }
            // Consent forms may remain open for minutes; authorization from
            // before a form must never authorize a subsequent SDK request.
            if !Self.testEnabled {
                guard await self.productionAuthorized(), ConsentInformation.shared.canRequestAds else {
                    self.finish(false); return
                }
            }
            guard await self.startSDK() else { self.finish(false); return }
            if !Self.testEnabled {
                guard await self.productionAuthorized() else { self.finish(false); return }
            }
            guard self.pending != nil, ConsentInformation.shared.canRequestAds else {
                self.finish(false); return
            }
            do {
                if regularCrash {
                    let ad = try await InterstitialAd.load(with: Self.demoCrashUnit, request: Request())
                    guard self.pending != nil, controller.viewIfLoaded?.window != nil,
                          controller.presentedViewController == nil else { self.finish(false); return }
                    self.crashAd = ad
                    ad.fullScreenContentDelegate = self
                    self.qaLog.notice("Google demo regular crash ad loaded")
                    ad.present(from: controller)
                } else {
                    let unit = Self.testEnabled ? Self.demoUnit : ProductionAdPolicy.productionUnit
                    let ad = try await RewardedAd.load(with: unit, request: Request())
                    if !Self.testEnabled {
                        guard await self.productionAuthorized(), ConsentInformation.shared.canRequestAds else { self.finish(false); return }
                    }
                    guard self.pending != nil, controller.viewIfLoaded?.window != nil,
                          controller.presentedViewController == nil else { self.finish(false); return }
                    self.ad = ad
                    ad.fullScreenContentDelegate = self
                    if Self.testEnabled { self.qaLog.notice("Google demo optional rewarded ad loaded") }
                    ad.present(from: controller) { [weak self] in
                        guard let self, self.ad === ad, self.pending != nil else { return }
                        self.earned = true
                        if Self.testEnabled { self.qaLog.notice("Google demo SDK earned-reward callback") }
                    }
                }
            } catch { if Self.testEnabled { self.qaLog.notice("Google demo ad load failed") }; self.finish(false) }
        }
    }

    func adWillPresentFullScreenContent(_ ad: FullScreenPresentingAd) { lastFullScreen = now; if Self.testEnabled { qaLog.notice("Google demo ad will present") } }
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        if let current = crashAd, current === (ad as AnyObject), pending != nil { lastFullScreen = now; finish(true); return }
        guard let current = self.ad, current === (ad as AnyObject), pending != nil else { return }
        if Self.testEnabled { qaLog.notice("Google demo ad dismissed; earned=\(self.earned, privacy: .public)") }
        lastFullScreen = now
        finish(earned)
    }
    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        if let current = crashAd, current === (ad as AnyObject), pending != nil { finish(false); return }
        guard let current = self.ad, current === (ad as AnyObject), pending != nil else { return }
        finish(false)
    }
    private func finish(_ success: Bool) {
        let callback = pending
        pending = nil
        crashRequest = nil
        ad = nil
        crashAd = nil
        earned = false
        callback?(success)
        warmCrash()
    }
}
