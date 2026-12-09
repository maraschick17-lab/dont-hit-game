import XCTest

// Verify real touch opened the modal before diagnosing network failures.
private func openScoreboard(_ app: XCUIApplication, timeout: TimeInterval = 25) {
    let button = app.buttons["GLOBAL LEADERBOARD"]
    XCTAssertTrue(button.waitForExistence(timeout: timeout), "Leaderboard menu missing")
    let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: button)
    XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed, "Leaderboard button not hittable")
    button.tap()
    let opened = app.buttons["BACK"].waitForExistence(timeout: 8)
    if !opened { print("Leaderboard modal failed to open after real touch: \(app.debugDescription)") }
    XCTAssertTrue(opened, "Leaderboard modal did not open after real touch")
}

final class OfflineSmoke: XCTestCase {
    func testBundledGameAndOfflineScoreboard() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let play = app.buttons["LET'S GO"]
        XCTAssertTrue(play.waitForExistence(timeout: 25), "Bundled game did not launch")
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "Native launch (QA)"
        capture.lifetime = .keepAlways
        add(capture)

        XCTAssertTrue(app.buttons["PRIVACY"].waitForExistence(timeout: 25), "Bundled UI must initialize")
        XCTAssertFalse(app.buttons["GLOBAL LEADERBOARD"].exists, "Unsupported offline board must be hidden, not broken")
        XCTAssertTrue(app.buttons["GARAGE"].exists, "Local gameplay and records remain available")
        // The separate isolated HTTP and production read-only tests retain
        // real modal, keyboard, retry and transport assertions.
        XCTAssertTrue(play.waitForExistence(timeout: 10))
        play.tap()
        let hud = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "ROAD")).firstMatch
        let retry = app.buttons["RETRY CONNECTION"]
        XCTAssertTrue(retry.waitForExistence(timeout: 10), "Offline gameplay must be blocked")
        XCTAssertFalse(hud.exists, "Offline start must not enter highway")
        retry.tap()
        XCTAssertTrue(retry.waitForExistence(timeout: 10))
        XCTAssertFalse(hud.exists)
        app.buttons["BACK TO MENU"].tap()
        XCTAssertTrue(play.waitForExistence(timeout: 5))
        let gameplay = XCTAttachment(screenshot: app.screenshot())
        gameplay.name = "Native offline interlock (QA)"
        gameplay.lifetime = .keepAlways
        add(gameplay)
    }
}

final class IsolatedScoreSmoke: XCTestCase {
    func testRealHTTPRetryAndValidationWithoutProduction() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        func openBoard(_ seed: String? = nil) {
            app.launchArguments = ["-isolated-scores"] + (seed.map { [$0] } ?? [])
            app.launch()
            openScoreboard(app)
        }
        func status(_ message: String, timeout: TimeInterval = 15) -> XCUIElement {
            let value = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", message)).firstMatch
            let found = value.waitForExistence(timeout: timeout)
            if !found { print("Score status missing; UI tree: \(app.debugDescription)") }
            XCTAssertTrue(found, "Missing status: " + message)
            return value
        }
        func post() {
            let button = app.buttons["POST MY FINISH"]
            XCTAssertTrue(button.waitForExistence(timeout: 10))
            button.tap()
        }

        openBoard("-seed-isolated-valid")
        _ = status("First place is open.")
        // Exercise the keyboard fix independently of campaign-driver success.
        // The valid fixture is an unposted finish: initials must be editable.
        // A previously attempted finish is read-only by design.
        let initials = app.textFields["Racer initials"]
        let back = app.buttons["BACK"]
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(initials.waitForExistence(timeout: 5))
        XCTAssertFalse(keyboard.exists, "Opening the board must not raise the initials keyboard")
        XCTAssertTrue(initials.isHittable, "Unposted initials must be reachable")
        initials.tap()
        let keyboardOpened = keyboard.waitForExistence(timeout: 8)
        if !keyboardOpened { print("Editable initials did not open keyboard: \(app.debugDescription)") }
        XCTAssertTrue(keyboardOpened, "Unposted initials must raise the software keyboard")
        initials.typeText("QA")
        XCTAssertEqual(initials.value as? String, "QA", "Actual keyboard input must reach the editable field")
        XCTAssertTrue(back.isHittable)
        XCTAssertLessThan(back.frame.midY, keyboard.frame.minY)
        back.tap()
        let dismissed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: back)
        XCTAssertEqual(XCTWaiter.wait(for: [dismissed], timeout: 10), .completed)
        openScoreboard(app)
        XCTAssertTrue(app.buttons["POST MY FINISH"].exists, "Closing the board must preserve the pending finish")
        _ = status("First place is open.")
        XCTAssertEqual(app.textFields["Racer initials"].value as? String, "QA", "Closing the modal must preserve the unposted initials")
        post()
        _ = status("Your run is saved for another try.")
        app.terminate()
        // No fixture seed on relaunch: the original pending payload must survive.
        openBoard()
        _ = status("Top campaign finishes")
        let savedInitials = app.textFields["Racer initials"]
        XCTAssertEqual(savedInitials.value as? String, "QA", "Retry must retain original initials")
        savedInitials.tap()
        XCTAssertFalse(keyboard.exists, "Attempted finish must not open an editable keyboard")
        post()
        _ = status("Your global rank: #1")
        XCTAssertFalse(app.buttons["POST MY FINISH"].exists)
        app.terminate()

        openBoard("-seed-isolated-invalid")
        _ = status("Top campaign finishes")
        post()
        _ = status("This finish was rejected.")
        let discard = app.buttons["DISCARD SAVED FINISH"]
        XCTAssertTrue(discard.waitForExistence(timeout: 10))
        if !discard.isHittable { app.swipeUp() }
        XCTAssertTrue(discard.isHittable)
        discard.tap()
        XCTAssertTrue(app.buttons["KEEP SAVED FINISH"].waitForExistence(timeout: 5))
        app.buttons["KEEP SAVED FINISH"].tap()
        XCTAssertTrue(app.buttons["POST MY FINISH"].exists, "Cancel must preserve the pending finish")
        discard.tap()
        app.buttons["CONFIRM DISCARD SAVED FINISH"].tap()
        _ = status("Saved retry discarded on this device.")
        XCTAssertFalse(app.buttons["POST MY FINISH"].exists)
        Thread.sleep(forTimeInterval: 1)
        app.terminate()
        openBoard()
        _ = status("Top campaign finishes")
        XCTAssertFalse(app.buttons["POST MY FINISH"].exists, "Native discard must persist after relaunch")
        app.terminate()
    }
}

final class ProductionScoreReadOnlySmoke: XCTestCase {
    func testActualNativeHTTPSLeaderboardReadWithoutPosting() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-production-score-read-only"]
        app.launch()
        openScoreboard(app)
        let available = app.staticTexts.containing(NSPredicate(
            format: "label == %@ OR label == %@", "Top campaign finishes", "First place is open."
        )).firstMatch
        let found = available.waitForExistence(timeout: 70)
        if !found { print("Production board status missing; UI tree: \(app.debugDescription)") }
        XCTAssertTrue(found, "Native production HTTPS GET failed")
        XCTAssertFalse(app.buttons["POST MY FINISH"].exists)
        app.terminate()
    }
}

final class RetentionSmoke: XCTestCase {
    func testLocalUnlockAndSettingsPersistAcrossRelaunch() throws {
        let app = XCUIApplication()
        func open(_ args: [String]) {
            app.launchArguments = ["-retention-qa"] + args
            app.launch()
            XCTAssertTrue(app.buttons["LET'S GO"].waitForExistence(timeout: 25))
        }
        let endless = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "ENDLESS ORBIT")).firstMatch
        open(["-reset-retention-qa"])
        XCTAssertFalse(endless.exists, "New local save must not skip the campaign")
        app.terminate()
        open(["-seed-legacy-completion"])
        XCTAssertTrue(endless.waitForExistence(timeout: 5), "A previously completed campaign qualifies for Endless")
        app.buttons["GARAGE"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Fuel Credits: 123")).firstMatch.waitForExistence(timeout: 5), "Legacy credits survive")
        XCTAssertTrue(app.buttons["RED ROCKET — OWNED"].exists, "Legacy earned vehicle survives")
        app.terminate()
        open(["-seed-retention-unlock"])
        XCTAssertTrue(endless.waitForExistence(timeout: 5), "Fixture represents a previously earned unlock")
        app.buttons["GARAGE"].tap()
        let sound = app.buttons["SOUND: ON"]
        XCTAssertTrue(sound.waitForExistence(timeout: 5))
        sound.tap()
        XCTAssertTrue(app.buttons["SOUND: OFF"].waitForExistence(timeout: 5))
        // Allow the async WebKit bridge to deliver the atomic disk write.
        Thread.sleep(forTimeInterval: 1)
        app.terminate()
        open([])
        XCTAssertTrue(endless.waitForExistence(timeout: 5), "Unlock must survive app relaunch")
        app.buttons["GARAGE"].tap()
        XCTAssertTrue(app.buttons["SOUND: OFF"].waitForExistence(timeout: 5), "Real UI setting must survive relaunch")
        app.buttons["BACK TO GAME"].tap()
        XCTAssertTrue(endless.waitForExistence(timeout: 5))
        endless.tap()
        let hud = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "ORBIT")).firstMatch
        XCTAssertTrue(hud.waitForExistence(timeout: 5), "Actual native Endless mode did not start")
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "Native Endless Orbit (QA fixture unlock)"
        capture.lifetime = .keepAlways
        add(capture)
        app.terminate()
    }
}


final class NativeCampaignSmoke: XCTestCase {
    // Real-duration WKWebView game loop, actual stage-button XCTest touches
    // and synthetic DOM pointer steering; not a physical-device touch test.
    // No seeded unlock or mutation of progress, fuel, score, RNG or collision.
    func testNativeFourStageCampaignEarnsUnlock() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        let play = app.buttons["LET'S GO"]
        let endless = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "ENDLESS ORBIT")).firstMatch
        func capture(_ name: String) {
            let image = XCTAttachment(screenshot: app.screenshot())
            image.name = name
            image.lifetime = .keepAlways
            add(image)
        }
        var lastFailure = "campaign did not start"
        func waitForGameplayControl(_ control: XCUIElement) -> Bool {
            if control.waitForExistence(timeout: 8) && control.isHittable { return true }
            // Probe retry only after readiness fails. Querying absent controls
            // and taking screenshots can consume an entire running stage on CI.
            let retry = app.buttons["RETRY CONNECTION"]
            guard retry.waitForExistence(timeout: 5), retry.isEnabled, retry.isHittable else {
                return false
            }
            retry.tap()
            return control.waitForExistence(timeout: 8) && control.isHittable
        }
        for attempt in 1...2 {
            app.launchArguments = ["-retention-qa", "-reset-retention-qa", "-native-campaign-qa", "-isolated-scores"]
            app.launch()
            XCTAssertTrue(play.waitForExistence(timeout: 25))
            XCTAssertFalse(endless.exists, "Fresh save must not skip campaign")
            // The HTML button can be exposed before the bundled scripts finish.
            // The native information controls are inserted at document end, after
            // the real campaign click handler is bound. Do not issue a premature tap.
            XCTAssertTrue(app.buttons["PRIVACY"].waitForExistence(timeout: 25), "Bundled page must finish initializing")
            XCTAssertTrue(play.isHittable, "Campaign start must be accessible to touch")
            play.tap()
            var completed = true
            for (stage, label) in ["ROAD", "SEA", "AIR", "SPACE"].enumerated() {
                if stage == 0 {
                    // Test the real pause touch immediately after entry. In the
                    // recorded failure, HUD/retry/screenshot queries delayed it
                    // until highway had already finished. No auto-pause fixture.
                    let pause = app.buttons["PAUSE GAME"]
                    // The pause button lives at bottom right (48pt minimum height,
                    // 12pt margin plus bottom safe area). Use an actual coordinate
                    // touch to avoid repeated slow AX queries consuming a stage.
                    Thread.sleep(forTimeInterval: 1)
                    app.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 1))
                        .withOffset(CGVector(dx: -65, dy: -62)).tap()
                    let resume = app.buttons["RESUME"]
                    guard resume.waitForExistence(timeout: 5) else {
                        lastFailure = "native pause did not open before stage advanced"
                        capture("Native pause timing failure attempt \(attempt)")
                        completed = false
                        break
                    }
                    let snapshot = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "QA pause state:")).firstMatch
                    XCTAssertTrue(snapshot.waitForExistence(timeout: 5), "Read-only live simulation snapshot must be accessible inside pause modal")
                    let frozen = snapshot.label
                    Thread.sleep(forTimeInterval: 0.5)
                    XCTAssertEqual(snapshot.label, frozen, "Native pause must freeze time, progress, fuel, score, movement and obstacles")
                    capture("Native manual pause attempt \(attempt)")
                    resume.tap()
                    XCTAssertTrue(waitForGameplayControl(pause), "Native resume must restore gameplay after reachability")
                }
                let hud = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
                // Pause is hidden during a connectivity pause. Require the
                // actual hittable gameplay control and the correct stage HUD;
                // keep retries on the failure path, not the live capture path.
                let enteredStage = waitForGameplayControl(app.buttons["PAUSE GAME"]) && hud.waitForExistence(timeout: 8)
                guard enteredStage else {
                    lastFailure = "missing stage \(stage) HUD or connectivity gate still visible"
                    capture("Native campaign missing HUD attempt \(attempt) stage \(stage)")
                    print("Native campaign transition failure: \(app.debugDescription)")
                    completed = false
                    break
                }
                capture("Native campaign attempt \(attempt) stage \(stage)")
                let next = app.buttons[stage == 3 ? "PLAY AGAIN" : "NEXT STAGE"]
                let crash = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "TRY AGAIN")).firstMatch
                let deadline = Date().addingTimeInterval(70)
                while Date() < deadline && !next.exists && !crash.exists {
                    Thread.sleep(forTimeInterval: 0.5)
                }
                guard next.exists && !crash.exists else {
                    lastFailure = "stage \(stage) failed or timed out"
                    capture("Native campaign failure attempt \(attempt) stage \(stage)")
                    completed = false
                    break
                }
                if stage < 3 { next.tap() }
            }
            if completed {
                let win = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "YOU WIN")).firstMatch
                XCTAssertTrue(win.waitForExistence(timeout: 5))
                let record = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "campaign points")).firstMatch
                XCTAssertTrue(record.waitForExistence(timeout: 5))
                let raw = record.label.split(separator: "·").last.map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) } ?? ""
                let duration = Double(raw.replacingOccurrences(of: "s", with: "")) ?? 0
                XCTAssertGreaterThanOrEqual(duration, 119.6, "All four stages must finish in real game time")
                XCTAssertTrue(endless.exists, "Victory must earn Endless Orbit")
                capture("Native earned victory")
                // A real, unposted finish must not autofocus initials or trap
                // the player behind the software keyboard. Exercise actual
                // taps, including Back while the keyboard is still open.
                let board = app.buttons["POST SCORE / LEADERBOARD"]
                XCTAssertTrue(board.waitForExistence(timeout: 5))
                if !board.isHittable { app.swipeUp() }
                XCTAssertTrue(board.isHittable)
                board.tap()
                let back = app.buttons["BACK"]
                XCTAssertTrue(back.waitForExistence(timeout: 8))
                let field = app.textFields["Racer initials"]
                XCTAssertTrue(field.waitForExistence(timeout: 5))
                let keyboard = app.keyboards.firstMatch
                XCTAssertFalse(keyboard.exists, "Opening the board must not raise the initials keyboard")
                field.tap()
                XCTAssertTrue(keyboard.waitForExistence(timeout: 8), "Tapping initials should raise the keyboard")
                XCTAssertTrue(back.isHittable, "Back must remain accessible while editing initials")
                XCTAssertLessThan(back.frame.midY, keyboard.frame.minY, "Back must be above the keyboard")
                back.tap()
                let closed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: back)
                XCTAssertEqual(XCTWaiter.wait(for: [closed], timeout: 10), .completed, "Back must close with the keyboard open")
                XCTAssertTrue(win.waitForExistence(timeout: 5))
                XCTAssertTrue(board.exists, "Closing must return to the earned victory")
                print("Native real-duration campaign passed: \(duration) seconds, attempt \(attempt)")
                Thread.sleep(forTimeInterval: 1)
                app.terminate()
                app.launchArguments = ["-retention-qa"]
                app.launch()
                XCTAssertTrue(play.waitForExistence(timeout: 25), "Relaunched game menu must be ready")
                XCTAssertTrue(endless.waitForExistence(timeout: 25), "Earned unlock persists after relaunch")
                XCTAssertTrue(endless.isHittable, "Earned Endless button must be directly accessible on the home menu")
                endless.tap()
                let orbitHUD = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "ORBIT ·")).firstMatch
                let entered = orbitHUD.waitForExistence(timeout: 10)
                if !entered {
                    capture("Native earned Endless entry failure")
                    print("Endless entry failure, UI tree: \(app.debugDescription)")
                }
                XCTAssertTrue(entered, "Earned Endless must actually start after relaunch")
                XCTAssertFalse(endless.exists, "Home menu must leave the screen when Endless starts")
                capture("Native earned Endless Orbit")
                app.terminate()
                return
            }
            print("Native real-duration campaign attempt \(attempt): \(lastFailure)")
            app.terminate()
        }
        XCTFail(lastFailure)
    }
}


final class InformationSmoke: XCTestCase {
    func testPrivacyAndSupportAccessibleOfflineAndAfterGarage() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let play = app.buttons["LET'S GO"]
        XCTAssertTrue(play.waitForExistence(timeout: 25))
        let privacy = app.buttons["PRIVACY"]
        let support = app.buttons["SUPPORT"]
        func open(_ button: XCUIElement, contains phrase: String) {
            XCTAssertTrue(button.waitForExistence(timeout: 10))
            if !button.isHittable { app.swipeUp() }
            XCTAssertTrue(button.isHittable)
            button.tap()
            let close = app.buttons["CLOSE INFORMATION"]
            XCTAssertTrue(close.waitForExistence(timeout: 5))
            let content = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", phrase)).firstMatch
            XCTAssertTrue(content.waitForExistence(timeout: 5))
            if phrase.contains("Connect to Wi-Fi") {
                XCTAssertTrue(app.buttons["REPORT INAPPROPRIATE AD"].waitForExistence(timeout: 5),
                              "Support must provide an explicit in-app advertisement reporting action")
            }
            if !close.isHittable { app.swipeUp() }
            XCTAssertTrue(close.isHittable)
            close.tap()
            XCTAssertFalse(close.exists)
        }
        open(privacy, contains: "No account is required")
        open(support, contains: "Connect to Wi-Fi or cellular internet")
        app.buttons["GARAGE"].tap()
        app.buttons["BACK TO GAME"].tap()
        open(privacy, contains: "No account is required")
        app.buttons["PLAY"].tap()
        XCTAssertTrue(app.buttons["RETRY CONNECTION"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["CLOSE INFORMATION"].exists)
        app.terminate()
    }
}
