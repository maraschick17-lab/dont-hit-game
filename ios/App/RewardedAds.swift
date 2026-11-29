import UIKit
import OSLog
import GoogleMobileAds
import UserMessagingPlatform

// Isolated provider QA branch. No production ad requests, on simulator or device.
// Physical QA requires an explicit compile flag and verified demo-only bundle metadata.
// Never merge this branch into the public release.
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
    private static let demoUnit = "ca-app-pub-3940256099942544/1712485313"
    private let qaLog = Logger(subsystem: "com.maraschick.rushtoorbit.qa", category: "rewarded-demo")
    private var pending: ((Bool) -> Void)?
    private var ad: RewardedAd?
    private var earned = false
    private var privacyBusy = false
    private var started = false
    private var consentRefreshed = false

    private func consent(from controller: UIViewController) async -> Bool {
        if !consentRefreshed {
            do {
                let params = RequestParameters()
                try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                    ConsentInformation.shared.requestConsentInfoUpdate(with: params) { error in
                        if let error = error { continuation.resume(throwing: error) }
                        else { continuation.resume() }
                    }
                }
                try await ConsentForm.loadAndPresentIfRequired(from: controller)
                consentRefreshed = true
            } catch { return false }
        }
        qaLog.notice("Demo UMP consent checked; canRequestAds=\(ConsentInformation.shared.canRequestAds, privacy: .public)")
        return ConsentInformation.shared.canRequestAds
    }

    func privacy(from controller: UIViewController, completion: @escaping (Bool) -> Void) {
        guard Self.testEnabled, pending == nil, !privacyBusy else { completion(false); return }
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
                completion(true)
            } catch { completion(false) }
        }
    }

    func show(from controller: UIViewController, completion: @escaping (Bool) -> Void) {
        guard Self.testEnabled, pending == nil, !privacyBusy,
              controller.viewIfLoaded?.window != nil, controller.presentedViewController == nil else {
            completion(false); return
        }
        pending = completion
        earned = false
        Task { @MainActor in
            guard await self.consent(from: controller) else { self.finish(false); return }
            guard self.pending != nil else { return }
            if !self.started {
                // Test requests only, use restrictive content and no personalization.
                let config = MobileAds.shared.requestConfiguration
                config.maxAdContentRating = GADMaxAdContentRating.general
                config.publisherPrivacyPersonalizationState = .disabled
                _ = await MobileAds.shared.start()
                self.started = true
            }
            do {
                let ad = try await RewardedAd.load(with: Self.demoUnit, request: Request())
                guard self.pending != nil, controller.viewIfLoaded?.window != nil,
                      controller.presentedViewController == nil else { self.finish(false); return }
                self.qaLog.notice("Google demo rewarded ad loaded")
                self.ad = ad
                ad.fullScreenContentDelegate = self
                ad.present(from: controller) { [weak self] in
                    // The real SDK's earned-reward callback is the only grant path.
                    self?.earned = true
                    self?.qaLog.notice("Google demo SDK earned-reward callback")
                }
            } catch { self.qaLog.notice("Google demo ad load failed"); self.finish(false) }
        }
    }

    func adWillPresentFullScreenContent(_ ad: FullScreenPresentingAd) { qaLog.notice("Google demo ad will present") }
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        qaLog.notice("Google demo ad dismissed; earned=\(self.earned, privacy: .public)")
        finish(earned)
    }
    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) { finish(false) }
    private func finish(_ success: Bool) {
        let callback = pending
        pending = nil
        ad = nil
        earned = false
        callback?(success)
    }
}
