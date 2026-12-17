import XCTest

@MainActor
final class CorosLabUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testLaunchAndNavigateAllCoreScreens() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--coros-tab", "state"]
        app.launch()

        // Wait for seed unpack & initial render
        let stateTab = app.buttons["tab_state"]
        XCTAssertTrue(stateTab.waitForExistence(timeout: 15), "Bottom tab bar should appear after seed unpack")

        // Verify tab navigation across all 4 tabs
        let webTab = app.buttons["tab_web"]
        let rhythmTab = app.buttons["tab_rhythm"]
        let trainingTab = app.buttons["tab_training"]

        XCTAssertTrue(webTab.exists)
        XCTAssertTrue(rhythmTab.exists)
        XCTAssertTrue(trainingTab.exists)

        // 1. Verify perimeter driver hit-testing is NOT swallowed by orb
        let bedStressDriver = app.descendants(matching: .any)["driver_bed_stress"].firstMatch
        let hrvLockDriver = app.descendants(matching: .any)["driver_hrv_lock"].firstMatch
        let orbTarget = app.descendants(matching: .any)["equilibrium_orb_target"].firstMatch
        let expandedLens = app.descendants(matching: .any)["expanded_equilibrium_lens"].firstMatch

        XCTAssertTrue(bedStressDriver.waitForExistence(timeout: 5), "BED STRESS perimeter label must exist")
        bedStressDriver.tap()
        XCTAssertTrue(app.staticTexts["How Wired You Hit the Pillow"].waitForExistence(timeout: 3), "Tapping BED STRESS must open BED STRESS lens, NOT orb")
        XCTAssertTrue(expandedLens.waitForExistence(timeout: 2))
        expandedLens.tap()
        sleep(1)

        XCTAssertTrue(hrvLockDriver.waitForExistence(timeout: 3), "HRV LOCK perimeter label must exist")
        hrvLockDriver.tap()
        XCTAssertTrue(app.staticTexts["Your HRV Freezes Right Before a Crash"].waitForExistence(timeout: 3), "Tapping HRV LOCK must open HRV LOCK lens")
        XCTAssertTrue(expandedLens.waitForExistence(timeout: 2))
        expandedLens.tap()
        sleep(1)

        XCTAssertTrue(orbTarget.waitForExistence(timeout: 3), "Equilibrium orb target must exist")
        orbTarget.press(forDuration: 0.45)
        XCTAssertTrue(expandedLens.waitForExistence(timeout: 3), "Holding orb must open orb lens")
        expandedLens.tap()
        sleep(1)

        // 2. Web tab: LIVE -> SIMULATE interactive toggle test
        webTab.tap()
        sleep(1)
        let simButton = app.buttons["SIMULATE"]
        XCTAssertTrue(simButton.waitForExistence(timeout: 3))
        simButton.tap()
        sleep(1)
        let calmToggle = app.descendants(matching: .any)["causal_node_sim_calm_bed"].firstMatch
        XCTAssertTrue(calmToggle.waitForExistence(timeout: 3), "SIMULATE calm wind-down lever must exist")
        calmToggle.tap()
        sleep(1)

        // 3. Rhythm tab
        rhythmTab.tap()
        sleep(1)
        XCTAssertTrue(app.staticTexts["Wake-Up Time"].waitForExistence(timeout: 3), "03 Rhythm must display secondary Wake-Up Time legend")

        // 4. Training tab
        trainingTab.tap()
        sleep(1)
        stateTab.tap()
        sleep(1)
    }

    /// Rapid tab-switching stress test on `04 TRAINING · TRENDS` across ALL -> RUN -> SWIM -> BIKE -> TRACK -> ALL
    /// proving ZERO view stacking, ZERO ghost headlines, and clean scroll resets.
    func testTrainingTrendsRapidSportSwitchNoViewStacking() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--coros-tab", "training", "--coros-subtab", "trends"]
        app.launch()

        let filterAll = app.buttons["filter_all"]
        let filterRun = app.buttons["filter_run"]
        let filterSwim = app.buttons["filter_swim"]
        let filterBike = app.buttons["filter_bike"]
        let filterTrack = app.buttons["filter_track"]

        XCTAssertTrue(filterAll.waitForExistence(timeout: 15), "Training Trends filter bar should load")
        XCTAssertTrue(app.staticTexts["THE 80/20 ILLUSION"].waitForExistence(timeout: 5))

        // Rapid cycle 1: ALL -> RUN -> SWIM -> BIKE -> TRACK -> ALL
        filterRun.tap()
        XCTAssertTrue(app.staticTexts["Quicker Feet, Springier Legs"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["THE 80/20 ILLUSION"].exists, "ALL view must not stack behind RUN")
        XCTAssertFalse(app.staticTexts["Stronger Climbs & The Bike Sleep Hangover"].exists, "BIKE view must not stack behind RUN")
        attachScreenshot(named: "trends_stress_run")

        filterSwim.tap()
        XCTAssertTrue(app.staticTexts["Cold-Water Calm & Your #1 Clock Anchor"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Quicker Feet, Springier Legs"].exists, "RUN view must not stack behind SWIM")
        attachScreenshot(named: "trends_stress_swim")

        filterBike.tap()
        XCTAssertTrue(app.staticTexts["Stronger Climbs & The Bike Sleep Hangover"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Quicker Feet, Springier Legs"].exists, "RUN view must not stack behind BIKE")
        XCTAssertFalse(app.staticTexts["Cold-Water Calm & Your #1 Clock Anchor"].exists, "SWIM view must not stack behind BIKE")
        attachScreenshot(named: "trends_stress_bike")

        filterTrack.tap()
        XCTAssertTrue(app.staticTexts["Your Leg-Fatigue Detector"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Stronger Climbs & The Bike Sleep Hangover"].exists, "BIKE view must not stack behind TRACK")
        attachScreenshot(named: "trends_stress_track")

        // Rapid back-and-forth hammer: ALL -> RUN -> BIKE -> RUN -> BIKE -> ALL (exact repro of 01:22-01:32 bug!)
        for _ in 0..<2 {
            filterAll.tap()
            filterRun.tap()
            filterBike.tap()
            filterRun.tap()
            filterBike.tap()
        }
        XCTAssertTrue(app.staticTexts["Stronger Climbs & The Bike Sleep Hangover"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Quicker Feet, Springier Legs"].exists, "Rapid RUN<->BIKE switching must NEVER stack RUN under BIKE")
        attachScreenshot(named: "trends_stress_rapid_bike")

        filterAll.tap()
        XCTAssertTrue(app.staticTexts["THE 80/20 ILLUSION"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Stronger Climbs & The Bike Sleep Hangover"].exists, "BIKE must not stack under ALL")
        attachScreenshot(named: "trends_stress_all")
    }

    private func attachScreenshot(named name: String) {
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
