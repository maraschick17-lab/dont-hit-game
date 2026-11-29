import XCTest

// Actual Google demo unit, not a mocked response. Only the simulator Debug
// asset supplies a near-empty tank fixture. It never supplies a reward.
final class RewardedProviderSmoke: XCTestCase {
    func testGoogleDemoCompletionAndSingleAssistedResume() throws {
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
        XCTAssertTrue(entry.isHittable)
        entry.tap()
        let offer = app.buttons["WATCH AD · 40% FUEL"]
        XCTAssertTrue(offer.waitForExistence(timeout: 25), "Real orbit depletion must expose optional demo offer")
        let replay = app.buttons["FLY AGAIN ∞"]
        XCTAssertTrue(replay.exists && replay.isEnabled, "Free replay remains available before opt-in")
        let record = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "Personal best:")).firstMatch
        XCTAssertTrue(record.waitForExistence(timeout: 5))
        let unassistedRecord = record.label
        if !offer.isHittable { app.swipeUp() }
        XCTAssertTrue(offer.isHittable)
        capture("QA optional Google demo fuel offer")
        offer.tap()

        let resume = app.buttons["RESUME ASSISTED FLIGHT"]
        let noReward = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "No reward earned.")).firstMatch
        let loading = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Loading optional ad")).firstMatch
        // Google's demo video may take 30 seconds; never click a creative,
        // advertiser CTA, or a Skip button. Only close an explicitly labeled
        // full-screen ad control after allowing the creative to complete.
        let close = app.buttons.matching(NSPredicate(format: "label MATCHES[c] %@", "^(close|close ad|close advertisement|dismiss ad|dismiss advertisement|close video ad)$")).firstMatch
        let start = Date()
        let deadline = start.addingTimeInterval(100)
        var captured = false
        var closed = false
        while Date() < deadline && !resume.exists && !noReward.exists {
            if !captured && (!loading.exists || close.exists) {
                capture("QA Google demo presentation")
                captured = true
            }
            if !closed && Date().timeIntervalSince(start) >= 45 && close.exists && close.isHittable {
                capture("QA demo creative before dismissal")
                close.tap()
                closed = true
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
        XCTAssertTrue(replay.waitForExistence(timeout: 15), "Second depletion must return to free replay")
        XCTAssertFalse(offer.exists, "One reward only per run")
        XCTAssertTrue(record.waitForExistence(timeout: 5))
        XCTAssertEqual(record.label, unassistedRecord, "Assisted travel must not alter personal records")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Assisted flight")).firstMatch.exists)
        capture("QA second depletion, assisted result excluded")
    }
}
