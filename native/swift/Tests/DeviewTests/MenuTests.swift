import AppKit
import CDeview
import XCTest
@testable import Deview

/// The menu bar, and the clicks that ask for a context menu. The context menu itself is not here:
/// popping one holds the thread in AppKit's own loop until somebody answers it.
final class MenuTests: ViewTestCase {
    /// Held for the length of a test, because a menu item does not keep its target alive.
    private let target = ControlTarget()
    private var bar: NSMenu!

    override func setUp() {
        super.setUp()
        bar = MainMenu.build(target)
    }

    private func menu(_ title: String) throws -> NSMenu {
        try XCTUnwrap(bar.items.first(where: { $0.title == title })?.submenu)
    }

    /// The command an item is handed over as when it is chosen.
    private func chosen(_ item: NSMenuItem) throws -> Int32 {
        let sent = try XCTUnwrap(item.target as? ControlTarget)
        _ = sent.perform(try XCTUnwrap(item.action), with: item)
        return runtime.takeInput().key
    }

    // MARK: The bar

    /// Each title ends with the key that does the same, which is how the keys are found. So the
    /// key is read out of the title, pressed, and has to be the command the item sends.
    func testTheKeyAnItemNamesDoesWhatTheItemDoes() throws {
        let items = try menu("Snapshot").items.filter { !$0.isSeparatorItem }
        XCTAssertFalse(items.isEmpty)

        for item in items {
            let command = try chosen(item)
            XCTAssertNotEqual(command, DEVIEW_KEY_NONE.value, item.title)
            XCTAssertEqual(self.command(for: try keyNamed(by: item)), command, item.title)
        }
    }

    /// `(⇧A)` at the end of a title is A with shift held.
    private func keyNamed(by item: NSMenuItem) throws -> NSEvent {
        let opening = try XCTUnwrap(item.title.range(of: " (", options: .backwards), item.title)
        var name = String(item.title[opening.upperBound...].dropLast())
        var modifiers: NSEvent.ModifierFlags = []
        if name.hasPrefix("⇧") {
            name.removeFirst()
            modifiers = .shift
        }

        return try name == "⇥" ? key("\t", modifiers, code: 48) : key(name, modifiers)
    }

    /// The keys are plain letters. As key equivalents they would be the menu's, and the view would
    /// never be sent one.
    func testNoLetterIsAKeyEquivalent() throws {
        for item in try menu("Snapshot").items {
            XCTAssertEqual(item.keyEquivalent, "", item.title)
        }
    }

    func testCopyAndSelectAllAreTheChordsTheyAreEverywhere() throws {
        let items = try menu("Edit").items
        XCTAssertEqual(items.map { $0.title }, ["Copy", "Select All"])
        XCTAssertEqual(items.map { $0.keyEquivalent }, ["c", "a"])
        XCTAssertEqual(items.map { $0.keyEquivalentModifierMask }, [.command, .command])

        XCTAssertEqual(try chosen(items[0]), DEVIEW_KEY_COPY.value)
        XCTAssertEqual(try chosen(items[1]), DEVIEW_KEY_SELECT_ALL.value)
    }

    /// Never `terminate`, which would end the process under the managed loop.
    func testQuitIsTheKeyThatQuits() throws {
        let quit = try XCTUnwrap(bar.items.first?.submenu?.items.last)
        XCTAssertEqual(quit.keyEquivalent, "q")

        XCTAssertEqual(try chosen(quit), DEVIEW_KEY_QUIT.value)
    }

    /// `performClose` asks the window's delegate, where hide or exit is decided, and with no target
    /// it goes to whichever window is in front.
    func testCloseAsksTheWindow() throws {
        let close = try XCTUnwrap(try menu("Window").items.last)

        XCTAssertEqual(close.keyEquivalent, "w")
        XCTAssertEqual(close.action, #selector(NSWindow.performClose(_:)))
        XCTAssertNil(close.target)
    }

    // MARK: The context menu

    func testAContextItemIsReportedByItsPlace() {
        let item = NSMenuItem(title: "Discard", action: nil, keyEquivalent: "")
        item.tag = 2

        target.contextItem(item)

        XCTAssertEqual(runtime.takeInput().clickedMenuItem, 2)
    }

    func testARightClickOnAnEntryAsksForItsMenu() throws {
        try draw(sample())

        try rightClick(at: middle(of: view.layout.queueItems[1]))

        let input = runtime.takeInput()
        XCTAssertEqual(input.rightClickedQueueItem, 1)
        XCTAssertEqual(input.rightClickedPane, -1)
    }

    /// Anywhere in the pane, under its text as well, and the point is kept, since the menu hangs
    /// where the pointer was.
    func testARightClickInAPaneAsksForThatPanesMenu() throws {
        try draw(sample())
        for side in 0 ..< 2 {
            let point = CGPoint(x: view.layout.panes[side].textLeft + 20, y: view.layout.body.minY + 20)

            try rightClick(at: point)

            let input = runtime.takeInput()
            XCTAssertEqual(input.rightClickedPane, Int32(side))
            XCTAssertEqual(input.rightClickedQueueItem, -1)
            XCTAssertEqual(runtime.paneMenuPoint, point)
        }
    }

    /// The same click on a Mac. It selected the entry, or began a selection in the pane, as well.
    func testAControlClickIsARightClickAndNothingElse() throws {
        try draw(sample())

        try press(at: middle(of: view.layout.queueItems[1]), .control)
        var input = runtime.takeInput()
        XCTAssertEqual(input.rightClickedQueueItem, 1)
        XCTAssertEqual(input.clickedQueueItem, -1)

        try press(at: point(side: 1, row: 1, column: 3), .control)
        input = runtime.takeInput()
        XCTAssertEqual(input.rightClickedPane, 1)
        XCTAssertEqual(input.dragSide, -1)
    }

    /// A button is no place a menu is offered, and the click does not press it instead.
    func testAControlClickOnAButtonIsNothing() throws {
        try draw(sample())

        try press(at: middle(of: view.layout.buttons[0]), .control)

        let input = runtime.takeInput()
        XCTAssertEqual(input.clickedButton, -1)
        XCTAssertEqual(input.rightClickedPane, -1)
    }

    private func rightClick(at point: CGPoint) throws {
        view.rightMouseDown(with: try mouse(.rightMouseDown, at: point))
    }
}
