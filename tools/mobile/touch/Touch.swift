// Real fingers for a game in the iPhone simulator. Only a test of Xcode can give them, so this is not Blood.
import XCTest

final class Touch: XCTestCase {
    let game = XCUIApplication(bundleIdentifier: "org.bloodbit.coins")

    /// A place in the points of the window.
    func at(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        game.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }

    /// Buttons and menus stay so far away from the top and the bottom of a phone that stands.
    let notch: CGFloat = 60

    /// The menus lie around the middle.
    func tapMenu(_ right: CGFloat, _ down: CGFloat) {
        let size = game.frame.size
        at(size.width / 2 + right, size.height / 2 + down).tap()
        sleep(1)
    }

    /// `away`: the game sleeps. Xcode says on a slow computer half a minute late that a game sleeps or wakes, so only the picture and the sound tell it.
    func keep(_ name: String, away: Bool = false) throws {
        let folder = try XCTUnwrap(ProcessInfo.processInfo.environment["PICTURES"])
        try XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(folder)/\(name).png"))
        if !away { XCTAssertNotEqual(game.state, .notRunning, name) }
    }

    func testFingersSleepAndSaves() throws {
        game.launch()
        sleep(6)
        try keep("touch-1-start")
        let size = game.frame.size
        let stick = at(86, size.height - notch - 114)
        stick.press(forDuration: 0.1, thenDragTo: stick.withOffset(CGVector(dx: 60, dy: 0)), withVelocity: .fast, thenHoldForDuration: 2)
        sleep(1)
        try keep("touch-2-moved")
        XCUIDevice.shared.press(.home)
        sleep(5)
        try keep("touch-2-home", away: true)
        game.activate()
        sleep(3)
        try keep("touch-3-woken")
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(3)
        try keep("touch-4-turned")
        XCUIDevice.shared.orientation = .portrait
        sleep(3)
        at(size.width - 38, notch + 38).tap()
        sleep(1)
        try keep("touch-5-paused")
        tapMenu(0, -1)
        try keep("touch-6-settings")
        tapMenu(57, 11)
        try keep("touch-7-german")
        tapMenu(0, 131)
        game.terminate()
        game.launch()
        sleep(6)
        try keep("touch-8-again")
    }
}
