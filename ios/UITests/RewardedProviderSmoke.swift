import XCTest

// Actual Google demo unit, not a mocked response. Only the simulator Debug
// asset supplies a near-empty tank fixture. It never supplies a reward.
final class RewardedProviderSmoke: XCTestCase {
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
        let deadline = Date().addingTimeInterval(25)
        var retried = false
        var enteredOrbit = false
        while Date() < deadline && !offer.exists {
            if hud.exists { enteredOrbit = true }
            if !retried && retry.exists && retry.isEnabled && retry.isHittable {
                retried = true
                retry.tap()
            }
            Thread.sleep(forTimeInterval: 0.25)
        }
        if !offer.exists {
            capture("QA fuel offer missing")
            print("Actual native orbit entry observed: \\(enteredOrbit); UI: \\(app.debugDescription)")
        }
        XCTAssertTrue(offer.exists, "Real orbit depletion must expose optional demo offer")
        let replay = app.buttons["FLY AGAIN ∞"]
        XCTAssertTrue(replay.exists && replay.isEnabled, "Free replay remains available before opt-in")
        let record = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "Personal best:")).firstMatch
        XCTAssertTrue(record.waitForExistence(timeout: 5))
        let unassistedRecord = record.label
        if !offer.isHittable { app.swipeUp() }
        XCTAssertTrue(offer.isHittable)
        capture("QA optional Google demo fuel offer")
        func completeDemo() throws {
        offer.tap()

        let resume = app.buttons["RESUME ASSISTED FLIGHT"]
        let noReward = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "No reward earned.")).firstMatch
        let loading = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Loading optional ad")).firstMatch
        // Google's demo video may take 30 seconds; never click a creative,
        // advertiser CTA, or a Skip button. Only close an explicitly labeled
        // full-screen ad control after allowing the creative to complete.
        let close = app.buttons.matching(NSPredicate(format: "label MATCHES[c] %@", "^(close|close ad|close advertisement|dismiss ad|dismiss advertisement|close video ad)$")).firstMatch
        let start = Date()
        let deadline = start.addingTimeInterval(150)
        var captured = false
        var closeAttempts = 0
        var lastClose = Date.distantPast
        var preferenceAttempts = 0
        var lastPreferenceAttempt = Date.distantPast
        let preferences = app.staticTexts["My data preferences"]
        // The provider's accessibility tree exposes the radio's selected state
        // on its Other container, not on the nested static text.
        let optOutRows = app.otherElements.matching(NSPredicate(format: "label BEGINSWITH %@", "Don't sell or share my data"))
        let savePreferences = app.buttons["Save and close"]
        while Date() < deadline && !resume.exists && !noReward.exists {
            if !captured && (!loading.exists || close.exists) {
                capture("QA Google demo presentation")
                captured = true
            }
            // The SDK may open its own data-preferences dialog during dismissal.
            // Explicitly choose the privacy-preserving option on this QA device.
            // Do not dismiss blindly, grant consent, or tap advertiser links.
            if preferences.exists && preferences.isHittable {
                if preferenceAttempts < 4 && Date().timeIntervalSince(lastPreferenceAttempt) >= 5,
                   let row = optOutRows.allElementsBoundByIndex.first(where: {
                       $0.exists && $0.isHittable && ["0", "1"].contains(String(describing: $0.value ?? ""))
                   }), savePreferences.exists && savePreferences.isHittable {
                    preferenceAttempts += 1
                    lastPreferenceAttempt = Date()
                    // The last Intel run exposed the correct radio row but
                    // four leading-coordinate taps left it at value 0. Use
                    // the provider's exact nested option label instead.
                    // Never tap through the dialog to an ad or advertiser.
                    let optionLabel = row.staticTexts["Don't sell or share my data"]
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
                let controls = app.buttons.matching(NSPredicate(format: "label MATCHES[c] %@", "^(close|close ad|close advertisement|dismiss ad|dismiss advertisement|close video ad)$"))
                if let available = controls.allElementsBoundByIndex.first(where: { $0.exists && $0.isEnabled && $0.isHittable }) {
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
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Fuel earned.")).firstMatch.exists)
        capture("QA actual SDK reward received")
        if !resume.isHittable { app.swipeUp() }
        XCTAssertTrue(resume.isHittable)
        resume.tap()
        let hud = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "ORBIT ·")).firstMatch
        XCTAssertTrue(hud.waitForExistence(timeout: 8), "Assisted flight resumes through real connectivity gate")
        XCTAssertTrue(replay.waitForExistence(timeout: 15), "Next depletion must return to free replay")
        XCTAssertTrue(offer.exists && offer.isEnabled, "A distinct depletion may offer another optional reward")
        XCTAssertTrue(record.waitForExistence(timeout: 5))
        XCTAssertEqual(record.label, unassistedRecord, "Assisted travel must not alter personal records")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Assisted flight")).firstMatch.exists)
        capture("QA later depletion, assisted result excluded")
        }
        try completeDemo()
        XCTAssertTrue(replay.isEnabled)
        if !offer.isHittable { app.swipeUp() }
        XCTAssertTrue(offer.isHittable)
        try completeDemo()
        XCTAssertTrue(replay.isEnabled, "Free restart remains available after multiple completed ads")
    }
}
