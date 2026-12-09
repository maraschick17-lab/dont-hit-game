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
                && info["RTOProductionRewardedUnit"] as? String == Self.demoUnit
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
        // The reviewed production rewarded unit cannot serve rewarded interstitials.
        // Keep this candidate demo-only until a dedicated production unit is provisioned
        // and the exact owner-protected distribution configuration is reviewed.
        guard info["RTOProductionInterstitialUnitVerified"] as? Bool == true else { return false }
        return ProductionAdPolicy.permitsBuild(
            enabled: info["RTOProductionRewardedEnabled"] as? Bool == true,
            physicalRelease: true,
            application: info["GADApplicationIdentifier"] as? String,
            unit: info["RTOProductionRewardedUnit"] as? String)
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
        return true
    }

    private static let demoUnit = "ca-app-pub-3940256099942544/6978759866"
    private let qaLog = Logger(subsystem: "com.maraschick.rushtoorbit.qa", category: "rewarded-demo")
    private var pending: ((Bool) -> Void)?
    private var ad: RewardedInterstitialAd?
    private var earned = false
    private var privacyBusy = false
    private var started = false
    private var consentRefreshed = false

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
        Task { @MainActor in
            defer { self.privacyBusy = false }
            _ = await self.consent(from: controller)
            guard ConsentInformation.shared.privacyOptionsRequirementStatus == .required else {
                completion(false); return
            }
            do {
                try await ConsentForm.presentPrivacyOptionsForm(from: controller)
                self.consentRefreshed = false
                self.consentInfoRefreshed = false
                completion(true)
            } catch { completion(false) }
        }
    }

    func show(from controller: UIViewController, completion: @escaping (Bool) -> Void) {
        guard Self.testEnabled || productionActive, pending == nil, !privacyBusy,
              controller.viewIfLoaded?.window != nil, controller.presentedViewController == nil else {
            completion(false); return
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
            if !self.started {
                // General-rated, non-personalized ads. Production also applies
                // explicit child-protective treatment before SDK initialization.
                let config = MobileAds.shared.requestConfiguration
                config.maxAdContentRating = GADMaxAdContentRating.general
                config.publisherPrivacyPersonalizationState = .disabled
                if !Self.testEnabled {
                    config.ageRestrictedTreatment = .child
                    config.coarseLocationCollectionEnabled = false
                    config.setPublisherFirstPartyIDEnabled(false)
                }
                _ = await MobileAds.shared.start()
                self.started = true
                // SDK initialization can suspend; refresh the gate before loading.
                if !Self.testEnabled {
                    guard await self.productionAuthorized() else { self.finish(false); return }
                }
            }
            guard self.pending != nil, ConsentInformation.shared.canRequestAds else {
                self.finish(false); return
            }
            do {
                let unit = Self.testEnabled ? Self.demoUnit : ProductionAdPolicy.productionUnit
                let ad = try await RewardedInterstitialAd.load(with: unit, request: Request())
                if !Self.testEnabled {
                    guard await self.productionAuthorized(), ConsentInformation.shared.canRequestAds else {
                        self.finish(false); return
                    }
                }
                guard self.pending != nil, controller.viewIfLoaded?.window != nil,
                      controller.presentedViewController == nil else { self.finish(false); return }
                if Self.testEnabled { self.qaLog.notice("Google demo rewarded interstitial loaded") }
                self.ad = ad
                ad.fullScreenContentDelegate = self
                ad.present(from: controller) { [weak self] in
                    // The real SDK's earned-reward callback is the only grant path.
                    guard let self, self.ad === ad, self.pending != nil else { return }
                    self.earned = true
                    if Self.testEnabled { self.qaLog.notice("Google demo SDK earned-reward callback") }
                }
            } catch { if Self.testEnabled { self.qaLog.notice("Google demo ad load failed") }; self.finish(false) }
        }
    }

    func adWillPresentFullScreenContent(_ ad: FullScreenPresentingAd) { if Self.testEnabled { qaLog.notice("Google demo ad will present") } }
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        guard let current = self.ad, current === (ad as AnyObject), pending != nil else { return }
        if Self.testEnabled { qaLog.notice("Google demo ad dismissed; earned=\(self.earned, privacy: .public)") }
        finish(earned)
    }
    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        guard let current = self.ad, current === (ad as AnyObject), pending != nil else { return }
        finish(false)
    }
    private func finish(_ success: Bool) {
        let callback = pending
        pending = nil
        ad = nil
        earned = false
        callback?(success)
    }
}
