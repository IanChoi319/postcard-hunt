import XCTest

@MainActor
final class PostcardHuntUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // UI tests must never depend on the live GitHub Pages manifest.
        app.launchArguments = ["--reset-progress", "--content-offline"]
    }

    // MARK: - Helpers

    private func snap(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func any(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func waitForLabel(_ element: XCUIElement, containing text: String, timeout: TimeInterval = 8) {
        let predicate = NSPredicate(format: "label CONTAINS[c] %@", text)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        let result = XCTWaiter().wait(for: [expectation], timeout: timeout)
        XCTAssertEqual(result, .completed, "Expected label containing \(text), got \(element.label)")
    }

    private func tapTab(_ label: String) {
        let tab = app.tabBars.buttons[label].exists ? app.tabBars.buttons[label] : app.buttons[label].firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout: 5), "Missing tab \(label)")
        tab.tap()
    }

    /// Opens the Map title menu and picks a trail. SwiftUI's Menu can
    /// occasionally swallow the first tap while the map is still settling, so
    /// retry the open before failing.
    private func selectTrailFromMapMenu(_ label: String) {
        let menu = any("map.trail.menu")
        XCTAssertTrue(menu.waitForExistence(timeout: 8), "Missing map trail menu")
        let item = app.buttons[label].firstMatch
        for attempt in 0..<3 {
            menu.tap()
            if item.waitForExistence(timeout: 3) {
                item.tap()
                return
            }
            Thread.sleep(forTimeInterval: 0.8)
            if attempt == 2 {
                XCTFail("Missing map trail menu item: \(label)")
            }
        }
    }

    // MARK: - Test

    func testCompleteHuntThenMapAndStamps() {
        app.launch()

        // Home
        XCTAssertTrue(any("home.hero").waitForExistence(timeout: 10))
        snap("01-home")
        any("home.hero").tap()

        // Trail detail
        XCTAssertTrue(any("trail.cta").waitForExistence(timeout: 8))
        snap("02-trail-detail")
        any("trail.cta").tap()

        // Hunt: eight stops, each with a sample photo and a claimed stamp.
        let more = any("hunt.more")
        XCTAssertTrue(more.waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["STOP 01 / 08"].waitForExistence(timeout: 5))
        snap("03-hunt-first-stop")

        for step in 0..<8 {
            if step > 0 {
                let stopLabel = String(format: "STOP %02d / 08", step + 1)
                XCTAssertTrue(app.staticTexts[stopLabel].waitForExistence(timeout: 6), "Did not reach \(stopLabel)")
            }

            more.tap()
            let sample = app.buttons["Use sample photo"].firstMatch
            XCTAssertTrue(sample.waitForExistence(timeout: 5), "Missing sample photo menu item")
            sample.tap()

            let primary = any("hunt.primary")
            waitForLabel(primary, containing: "Claim this postcard")
            if step == 0 {
                snap("04-photo-ready")
            }
            primary.tap()

            let continueButton = any("stamp.continue")
            XCTAssertTrue(continueButton.waitForExistence(timeout: 6), "Missing stamp confirmation at stop \(step + 1)")
            if step == 0 {
                snap("05-stamp-collected")
            }
            continueButton.tap()
        }

        // Recap
        XCTAssertTrue(any("recap.close").waitForExistence(timeout: 8), "Recap did not appear")
        snap("06-recap")
        any("recap.close").tap()

        // Back on detail, then back to home.
        XCTAssertTrue(any("trail.cta").waitForExistence(timeout: 8))
        let backButton = app.navigationBars.firstMatch.buttons.firstMatch
        XCTAssertTrue(backButton.waitForExistence(timeout: 5))
        backButton.tap()

        XCTAssertTrue(any("home.hero").waitForExistence(timeout: 6))

        // Map tab
        tapTab("Map")
        XCTAssertTrue(app.staticTexts["TRAIL 001 · MAP"].waitForExistence(timeout: 6))
        snap("07-map")
        app.swipeUp()
        sleep(1)
        snap("08-map-scrolled")

        // Stamps tab
        tapTab("Stamps")
        XCTAssertTrue(app.staticTexts["STAMP BOOK"].waitForExistence(timeout: 6))
        snap("09-stamp-book")
        app.swipeUp()
        sleep(1)
        snap("10-stamp-book-grid")
    }

    func testEmptyStampBookAndHuntLowerSections() {
        app.launch()

        // Empty stamp book first.
        tapTab("Stamps")
        XCTAssertTrue(app.staticTexts["STAMP BOOK"].waitForExistence(timeout: 6))
        snap("12-stamp-book-empty")
        app.swipeUp()
        sleep(1)
        snap("13-stamp-book-empty-grid")

        // Back to the hunt; scroll down to check clue, location and capture card.
        tapTab("Hunt")
        XCTAssertTrue(any("home.hero").waitForExistence(timeout: 6))
        any("home.hero").tap()
        XCTAssertTrue(any("trail.cta").waitForExistence(timeout: 8))
        any("trail.cta").tap()
        XCTAssertTrue(any("hunt.more").waitForExistence(timeout: 8))
        app.swipeUp()
        sleep(1)
        snap("14-hunt-lower")
        app.swipeUp()
        sleep(1)
        snap("15-hunt-capture")
    }


    func testTrailDetailLowerSections() {
        app.launch()
        XCTAssertTrue(any("home.hero").waitForExistence(timeout: 10))
        any("home.hero").tap()
        XCTAssertTrue(any("trail.cta").waitForExistence(timeout: 8))

        app.swipeUp()
        sleep(1)
        snap("16-trail-detail-route")
        app.swipeUp()
        sleep(1)
        snap("17-trail-detail-stops")
        app.swipeUp()
        sleep(1)
        snap("18-trail-detail-tips")
    }

    func testMoreTrailsAndCentralTrail() {
        app.launch()
        XCTAssertTrue(any("home.hero").waitForExistence(timeout: 10))

        // The "More ways to wander" carousel sits below the hero.
        app.swipeUp()
        sleep(1)
        // The HK background and top bar (stamp counter + info) stay pinned.
        XCTAssertTrue(any("home.stamps").waitForExistence(timeout: 3))
        XCTAssertTrue(any("home.stamps").isHittable, "Stamp counter should stay pinned while scrolling")
        XCTAssertTrue(any("home.info").isHittable, "Info button should stay pinned while scrolling")
        snap("19-more-trails")

        let central = any("more.trail.2")
        XCTAssertTrue(central.waitForExistence(timeout: 6), "Missing Trail 002 card")
        central.tap()

        XCTAssertTrue(app.staticTexts["Central & Sheung Wan"].waitForExistence(timeout: 8))
        XCTAssertTrue(any("trail.cta").waitForExistence(timeout: 6))
        snap("20-central-detail")

        any("trail.cta").tap()
        XCTAssertTrue(app.staticTexts["STOP 01 / 08"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Central Market"].waitForExistence(timeout: 5))
        snap("21-central-hunt")

        // Close the hunt, go back, then confirm Map follows the selected trail.
        app.buttons["Close the hunt"].tap()
        XCTAssertTrue(any("trail.cta").waitForExistence(timeout: 6))
        app.navigationBars.firstMatch.buttons.firstMatch.tap()
        XCTAssertTrue(any("home.hero").waitForExistence(timeout: 6))

        tapTab("Map")
        XCTAssertTrue(app.staticTexts["TRAIL 002 · MAP"].waitForExistence(timeout: 8))
        snap("22-central-map")
    }

    func testYauMaTeiAndKowloonCityTrailsFromMap() {
        app.launch()
        tapTab("Map")

        // Switch to Trail 003 from the map title menu.
        XCTAssertTrue(any("map.trail.menu").waitForExistence(timeout: 8))
        selectTrailFromMapMenu("003 · Yau Ma Tei & Jordan")
        XCTAssertTrue(app.staticTexts["TRAIL 003 · MAP"].waitForExistence(timeout: 8))
        snap("23-yau-map")

        any("map.openTrail").tap()
        XCTAssertTrue(any("trail.cta").waitForExistence(timeout: 8))
        snap("24-yau-detail")
        any("trail.cta").tap()
        XCTAssertTrue(app.staticTexts["STOP 01 / 08"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Yau Ma Tei Theatre"].waitForExistence(timeout: 5))
        snap("25-yau-hunt")

        // Back to map and switch to Trail 004.
        app.buttons["Close the hunt"].tap()
        XCTAssertTrue(any("trail.cta").waitForExistence(timeout: 6))
        app.navigationBars.firstMatch.buttons.firstMatch.tap()
        XCTAssertTrue(any("map.trail.menu").waitForExistence(timeout: 8))

        selectTrailFromMapMenu("004 · Kowloon City")
        XCTAssertTrue(app.staticTexts["TRAIL 004 · MAP"].waitForExistence(timeout: 8))
        snap("26-kowloon-city-map")

        any("map.openTrail").tap()
        XCTAssertTrue(any("trail.cta").waitForExistence(timeout: 8))
        snap("27-kowloon-city-detail")
        any("trail.cta").tap()
        XCTAssertTrue(app.staticTexts["STOP 01 / 07"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Hau Wong Temple"].waitForExistence(timeout: 5))
        snap("28-kowloon-city-hunt")
    }

    func testSwappedStopsJadeMarketAndHoiShamPark() {
        app.launch()
        tapTab("Map")

        // Trail 003: open the trail and scroll to the Jade Market stop row.
        XCTAssertTrue(any("map.trail.menu").waitForExistence(timeout: 8))
        selectTrailFromMapMenu("003 · Yau Ma Tei & Jordan")
        XCTAssertTrue(app.staticTexts["TRAIL 003 · MAP"].waitForExistence(timeout: 8))
        any("map.openTrail").tap()
        XCTAssertTrue(any("trail.cta").waitForExistence(timeout: 8))

        let jade = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Jade Market")).firstMatch
        for _ in 0..<10 where !jade.isHittable {
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.4)
        }
        XCTAssertTrue(jade.isHittable, "Never scrolled to the Jade Market stop")
        snap("29-jade-market-stop")
        jade.tap()

        XCTAssertTrue(app.staticTexts["STOP 07 / 08"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Jade Market"].waitForExistence(timeout: 5))
        snap("30-jade-market-hunt")

        // Back to the map, then Trail 004: scroll to the Hoi Sham Park stop row.
        app.buttons["Close the hunt"].tap()
        XCTAssertTrue(any("trail.cta").waitForExistence(timeout: 6))
        app.navigationBars.firstMatch.buttons.firstMatch.tap()
        XCTAssertTrue(any("map.trail.menu").waitForExistence(timeout: 8))

        selectTrailFromMapMenu("004 · Kowloon City")
        XCTAssertTrue(app.staticTexts["TRAIL 004 · MAP"].waitForExistence(timeout: 8))
        any("map.openTrail").tap()
        XCTAssertTrue(any("trail.cta").waitForExistence(timeout: 8))

        let hoiSham = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Hoi Sham Park")).firstMatch
        for _ in 0..<10 where !hoiSham.isHittable {
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.4)
        }
        XCTAssertTrue(hoiSham.isHittable, "Never scrolled to the Hoi Sham Park stop")
        snap("31-hoi-sham-park-stop")
        hoiSham.tap()

        XCTAssertTrue(app.staticTexts["STOP 07 / 07"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Hoi Sham Park"].waitForExistence(timeout: 5))
        snap("32-hoi-sham-park-hunt")
    }


    func testCreditsShowsContentSourceAndPhotoCredits() {
        app.launch()
        XCTAssertTrue(any("home.hero").waitForExistence(timeout: 10))

        let info = any("home.info")
        XCTAssertTrue(info.waitForExistence(timeout: 5), "Missing info button on Home")
        info.tap()

        XCTAssertTrue(app.staticTexts["Credits & sources"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["TRAIL CONTENT"].waitForExistence(timeout: 5))
        snap("33-credits-content")
        let contentStatus = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS[c] %@", "snapshot bundled")
        ).firstMatch
        XCTAssertTrue(contentStatus.waitForExistence(timeout: 5), "Credits should say when bundled fallback content is in use")

        app.swipeUp()
        sleep(1)
        let credit = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS[c] %@", "CC BY-SA 4.0")
        ).firstMatch
        XCTAssertTrue(credit.waitForExistence(timeout: 5), "Photo credits should appear below content status")
        snap("34-credits-photos")

        let privacyHeading = app.staticTexts["PRIVACY & SUPPORT"]
        for _ in 0..<16 where !privacyHeading.isHittable {
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.35)
        }
        XCTAssertTrue(privacyHeading.isHittable, "Privacy & support section should be reachable in Credits")
        let privacyLink = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "Privacy policy")).firstMatch
        let supportLink = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "Support")).firstMatch
        XCTAssertTrue(privacyLink.waitForExistence(timeout: 5), "Missing privacy policy link")
        XCTAssertTrue(supportLink.waitForExistence(timeout: 5), "Missing support link")
        snap("35-credits-privacy")
    }


    func testHomeQuestBoardAndDirectHuntStart() {
        app.launch()
        XCTAssertTrue(app.staticTexts["Your next hunt"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["CURRENT HUNT"].waitForExistence(timeout: 5))
        let nextStop = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Apliu Street")).firstMatch
        XCTAssertTrue(nextStop.waitForExistence(timeout: 5), "Home should show the next stop")
        XCTAssertTrue(any("home.continue").waitForExistence(timeout: 5), "Missing primary hunt CTA")
        XCTAssertFalse(app.staticTexts["HOW A HUNT WORKS"].exists, "Home should not repeat the how-it-works strip")
        snap("36-home-quest-board")

        // Primary CTA starts the hunt directly at the next uncompleted stop.
        any("home.continue").tap()
        XCTAssertTrue(app.staticTexts["STOP 01 / 08"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Apliu Street"].waitForExistence(timeout: 5))
        snap("37-hunt-direct-from-home")
    }


}
