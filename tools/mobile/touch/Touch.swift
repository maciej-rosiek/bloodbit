// Real fingers for a game in the iPhone simulator. Only a test of Xcode can give them, so this is not Blood.
import XCTest

final class Touch: XCTestCase {
    let game = XCUIApplication(bundleIdentifier: "org.bloodbit.coins")

    /// A place in the points of the window.
    func at(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        game.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }

    /// The menus lie around the middle and count in pixels.
    func tapMenu(_ right: CGFloat, _ down: CGFloat) {
        let size = game.frame.size
        let scale = XCUIScreen.main.screenshot().image.scale
        at(size.width / 2 + right / scale, size.height / 2 + down / scale).tap()
        sleep(1)
    }

    func keep(_ name: String) throws {
        let folder = try XCTUnwrap(ProcessInfo.processInfo.environment["PICTURES"])
        try XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(folder)/\(name).png"))
        XCTAssertEqual(game.state, .runningForeground, name)
    }

    /// A slow computer says late that the game sleeps or wakes.
    func waitUntil(open: Bool) {
        for _ in 0..<60 where (game.state == .runningForeground) != open { usleep(500_000) }
        XCTAssertEqual(game.state == .runningForeground, open, open ? "the game does not wake" : "the game does not sleep")
    }

    func testFingersSleepAndSaves() throws {
        game.launch()
        sleep(6)
        try keep("touch-1-start")
        let size = game.frame.size
        let stick = at(86, size.height - 114)
        stick.press(forDuration: 0.1, thenDragTo: stick.withOffset(CGVector(dx: 60, dy: 0)), withVelocity: .fast, thenHoldForDuration: 2)
        sleep(1)
        try keep("touch-2-moved")
        XCUIDevice.shared.press(.home)
        waitUntil(open: false)
        sleep(4)
        game.activate()
        waitUntil(open: true)
        sleep(3)
        try keep("touch-3-woken")
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(3)
        try keep("touch-4-turned")
        XCUIDevice.shared.orientation = .portrait
        sleep(3)
        at(size.width - 38, 38).tap()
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
