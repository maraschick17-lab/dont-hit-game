import XCTest

// Actual Google demo unit, not a mocked response. Only the simulator Debug
// asset supplies a near-empty tank fixture. It never supplies a reward.
final class RewardedProviderSmoke: XCTestCase {
    private let closePredicate = NSPredicate(format: "label MATCHES[c] %@", "^(close|close ad|close advertisement|dismiss ad|dismiss advertisement|close video ad)$")

    private func availableClose(in surface: XCUIElement) -> XCUIElement? {
        // The recorded native/remote AX query contained a disabled native
        // "Close Advertisement" followed by the visible WebView "Close".
        // Resolving index 1 remotely dropped the native element, leaving a
        // one-element list and no match. Resolve each exact label independently
        // instead of indexing across native and WebKit accessibility processes.
        for label in ["Close", "Close Ad", "Close Advertisement", "Dismiss Ad", "Dismiss Advertisement", "Close Video Ad"] {
            let control = surface.buttons.matching(NSPredicate(format: "label ==[c] %@", label)).firstMatch
            if control.exists && control.isEnabled && control.isHittable { return control }
        }
        return nil
    }

    private func providerSurface(in app: XCUIApplication) -> XCUIElement? {
        var candidates: [XCUIElement] = []
        for window in app.windows.allElementsBoundByIndex {
            let bounds = window.frame
            guard bounds.width > 0, bounds.height > 0 else { continue }
            for surface in window.children(matching: .other).allElementsBoundByIndex {
                // The recorded failure exposed UMP's preloaded form inside a
                // {-1,-1,1,1} direct window child while the real ad was visible.
                // Descendant exists/isHittable alone did not detect that. Require
                // a displayed provider container before querying its controls.
                let visible = surface.frame.intersection(bounds)
                guard !visible.isNull, visible.width >= bounds.width * 0.5,
                      visible.height >= bounds.height * 0.5 else { continue }
                if surface.staticTexts["My data preferences"].exists ||
                    surface.buttons.matching(closePredicate).firstMatch.exists {
                    candidates.append(surface)
                }
            }
        }
        // AX enumeration is not a z-order guarantee. An unfamiliar/ambiguous
        // hierarchy must retain diagnostics and fail, never tap through a form.
        return candidates.count == 1 ? candidates[0] : nil
    }

    func testGoogleDemoCompletionAndRepeatAssistedResume() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-retention-qa", "-seed-retention-unlock", "-rewarded-ad-qa"]
        app.launch()
        defer { app.terminate() }
        func capture(_ name: String) {
            let image = XCTAttachment(screenshot: app.screenshot())
            image.name = name
            image.lifetime = .keepAlways
            add(image)
        }
        let entry = app.buttons["ENDLESS ORBIT ∞"]
        XCTAssertTrue(entry.waitForExistence(timeout: 25))
        XCTAssertTrue(app.buttons["PRIVACY"].waitForExistence(timeout: 25), "Bundled page must finish initializing")
        if !entry.isHittable { app.swipeUp() }
        XCTAssertTrue(entry.isHittable)
        entry.tap()
        let offer = app.buttons["WATCH AD · 40% FUEL"]
        let retry = app.buttons["RETRY CONNECTION"]
        let hud = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "ORBIT ·")).firstMatch
        // Do not query a transient RETRY CONNECTION element repeatedly while
        // WebKit is completing its initial HTTPS probe. XCTest's exists and
        // isEnabled use separate snapshots and the element can vanish between
        // them. Wait for the actual offer first; only retry a persistent gate.
        var offerReady = offer.waitForExistence(timeout: 25)
        if !offerReady && retry.waitForExistence(timeout: 5) && retry.isEnabled && retry.isHittable {
            retry.tap()
            offerReady = offer.waitForExistence(timeout: 25)
        }
        if !offerReady {
            capture("QA fuel offer missing")
            print("Actual native orbit HUD present: \(hud.exists); UI: \(app.debugDescription)")
        }
        XCTAssertTrue(offerReady, "Real orbit depletion must expose the crash ad intro")
        let replay = app.buttons["FLY AGAIN ∞"]
        let record = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "Personal best:")).firstMatch
        var unassistedRecord: String?
        func dismissRegularCrashAd() throws {
            let deadline = Date().addingTimeInterval(120)
            var sawProvider = false
            var closeAttempts = 0
            while Date() < deadline {
                if let surface = providerSurface(in: app) {
                    sawProvider = true
                    let preferences = surface.staticTexts["My data preferences"]
                    if preferences.exists && preferences.isHittable {
                        let rows = surface.otherElements.matching(NSPredicate(format: "label BEGINSWITH %@", "Don't sell or share my data"))
                        let label = surface.staticTexts["Don't sell or share my data"]
                        let save = surface.buttons["Save and close"]
                        if let row = rows.allElementsBoundByIndex.first(where: { $0.exists && $0.isHittable && ["0","1"].contains(String(describing: $0.value ?? "")) }), label.isHittable, save.isHittable {
                            if String(describing: row.value ?? "") != "1" { label.tap() }
                            if row.exists && String(describing: row.value ?? "") == "1" { save.tap() }
                        }
                    } else if closeAttempts < 4, let close = availableClose(in: surface) {
                        capture("QA automatic regular crash ad")
                        close.tap()
                        closeAttempts += 1
                    }
                } else if sawProvider && closeAttempts > 0 && offer.exists && offer.isEnabled && offer.isHittable {
                    XCTAssertFalse(app.buttons["RESUME ASSISTED FLIGHT"].exists, "Regular advertisement must never grant a recovery")
                    XCTAssertFalse(app.buttons["SKIP AD · FREE RESTART AVAILABLE"].exists)
                    return
                }
                Thread.sleep(forTimeInterval: 1)
            }
            capture("QA automatic regular crash ad not dismissed")
            XCTFail("A real ordinary Google demo ad must present and dismiss before optional recovery")
        }
        func completeDemo() throws {
        try dismissRegularCrashAd()
        XCTAssertTrue(offer.isEnabled && offer.isHittable)
        offer.tap()
        // The optional rewarded ad is requested only by the explicit recovery button.
        let resume = app.buttons["RESUME ASSISTED FLIGHT"]
        let noReward = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "No recovery earned.")).firstMatch
        let loading = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Loading ad")).firstMatch
        // Google's demo video may take 30 seconds; never click a creative,
        // advertiser CTA, or a Skip button. Only close an explicitly labeled
        // full-screen ad control after allowing the creative to complete.
        let start = Date()
        let deadline = start.addingTimeInterval(150)
        var captured = false
        var closeAttempts = 0
        var lastClose = Date.distantPast
        var preferenceAttempts = 0
        var lastPreferenceAttempt = Date.distantPast
        while Date() < deadline && !resume.exists && !noReward.exists {
            if !captured && !loading.exists {
                capture("QA Google demo presentation")
                captured = true
            }
            guard let surface = providerSurface(in: app) else {
                Thread.sleep(forTimeInterval: 1)
                continue
            }
            let dialog = surface.otherElements["My data preferences, web dialog"]
            let privacyScope = dialog.exists ? dialog : surface
            let preferences = privacyScope.staticTexts["My data preferences"]
            // A genuinely displayed privacy form takes precedence over closing
            // the ad. Hidden UMP preloads must not starve the visible Close button.
            if preferences.exists {
                let optOutRows = privacyScope.otherElements.matching(NSPredicate(format: "label BEGINSWITH %@", "Don't sell or share my data"))
                let savePreferences = privacyScope.buttons["Save and close"]
                if preferences.isHittable && preferenceAttempts < 4 && Date().timeIntervalSince(lastPreferenceAttempt) >= 5,
                   let row = optOutRows.allElementsBoundByIndex.first(where: {
                       $0.exists && $0.isHittable && ["0", "1"].contains(String(describing: $0.value ?? ""))
                   }), savePreferences.exists && savePreferences.isHittable {
                    preferenceAttempts += 1
                    lastPreferenceAttempt = Date()
                    // The captured AX tree places the value-bearing radio and
                    // its label in sibling containers. Scope the label to the
                    // displayed dialog, then independently verify radio value.
                    let optionLabel = privacyScope.staticTexts["Don't sell or share my data"]
                    if String(describing: row.value ?? "") != "1" {
                        guard optionLabel.exists && optionLabel.isHittable else {
                            print("QA opt-out label not hittable; no tap attempted")
                            continue
                        }
                        optionLabel.tap()
                        let selectionDeadline = Date().addingTimeInterval(4)
                        while Date() < selectionDeadline && row.exists &&
                            String(describing: row.value ?? "") != "1" {
                            Thread.sleep(forTimeInterval: 0.25)
                        }
                    }
                    // A tap is not proof of consent choice. Require the
                    // provider's selected state before saving.
                    let selected = row.exists && String(describing: row.value ?? "") == "1"
                    print("QA provider opt-out selected: \(selected)")
                    if selected && savePreferences.exists && savePreferences.isHittable {
                        capture("QA Google data preferences selected opt-out")
                        savePreferences.tap()
                    }
                    // If the dialog remains open, re-check its live state on
                    // the next bounded attempt instead of permanently latching.
                }
            } else if Date().timeIntervalSince(start) >= 45
                && Date().timeIntervalSince(lastClose) >= 5 && closeAttempts < 3 {
                // Multiple end-card close controls can appear in sequence.
                // Select only an enabled, hittable explicitly named close button.
                if let available = availableClose(in: surface) {
                    capture("QA demo creative before dismissal")
                    available.tap()
                    closeAttempts += 1
                    lastClose = Date()
                }
            }
            Thread.sleep(forTimeInterval: 1)
        }
        if !resume.exists {
            capture("QA provider failure or unsupported dismissal")
            print("Demo reward not returned. UI: \(app.debugDescription)")
        }
        XCTAssertTrue(resume.exists, "Real Google SDK reward plus dismissal must grant fuel; no-fill/consent/creative failures are not passes")
        XCTAssertFalse(noReward.exists)
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Recovery earned.")).firstMatch.exists)
        capture("QA actual SDK reward received")
        XCTAssertTrue(record.waitForExistence(timeout: 8))
        if let old = unassistedRecord { XCTAssertEqual(record.label, old, "Assisted travel must not alter personal records") }
        else { unassistedRecord = record.label }
        XCTAssertTrue(replay.exists && replay.isEnabled, "Free replay remains available after ad dismissal")
        if !resume.isHittable { app.swipeUp() }
        XCTAssertTrue(resume.isHittable)
        resume.tap()
        let hud = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "ORBIT ·")).firstMatch
        XCTAssertTrue(hud.waitForExistence(timeout: 8), "Assisted flight resumes through real connectivity gate")
        XCTAssertTrue(offer.waitForExistence(timeout: 20), "Next depletion must start another distinct regular ad opportunity")
        }
        try completeDemo()
        try completeDemo()
        // The third regular ad can be dismissed and the sole ordinary replay
        // must remain available without watching another rewarded ad.
        try dismissRegularCrashAd()
        XCTAssertTrue(replay.exists && replay.isEnabled, "Ordinary replay remains available after dismissal")
        XCTAssertFalse(app.buttons["SKIP AD · FREE RESTART AVAILABLE"].exists)
        capture("QA one free replay choice without optional reward")
    }
}
