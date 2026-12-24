import AppKit
import CDeview
import XCTest
@testable import Deview

/// What a poll hands over. Keys, clicks and menu events wait in line, one a poll, and what adds up
/// or says where something is now goes over whole.
final class InputQueueTests: ViewTestCase {
    /// Tab and then a is the next entry accepted. Handed over together, the managed side applies
    /// them in the order it reads a frame's fields, and accepted the one the reader had skipped.
    func testEventsAreHandedOverOneAPollInTheOrderTheyHappened() throws {
        try draw(sample())
        view.keyDown(with: try key("", code: 48))
        try press(at: middle(of: view.layout.queueItems[2]))
        view.keyDown(with: try key("a"))

        var input = runtime.takeInput()
        XCTAssertEqual(input.key, DEVIEW_KEY_NEXT_ITEM.value)
        XCTAssertEqual(input.clickedQueueItem, -1)

        input = runtime.takeInput()
        XCTAssertEqual(input.key, DEVIEW_KEY_NONE.value)
        XCTAssertEqual(input.clickedQueueItem, 2)

        input = runtime.takeInput()
        XCTAssertEqual(input.key, DEVIEW_KEY_ACCEPT.value)
        XCTAssertEqual(input.clickedQueueItem, -1)

        assertNothing(runtime.takeInput())
    }

    /// Two of the same kind used to share a slot, and the second overwrote the first.
    func testTwoPressesOfAKeyAreTwoKeys() throws {
        view.keyDown(with: try key("", code: 125))
        view.keyDown(with: try key("", code: 125))

        XCTAssertEqual(runtime.takeInput().key, DEVIEW_KEY_SCROLL_DOWN.value)
        XCTAssertEqual(runtime.takeInput().key, DEVIEW_KEY_SCROLL_DOWN.value)
        assertNothing(runtime.takeInput())
    }

    func testEachKindOfEventIsInItsOwnField() {
        let kinds: [(Runtime.Discrete, (DeviewInput) -> Int32)] = [
            (.key(4), { $0.key }),
            (.button(4), { $0.clickedButton }),
            (.queueItem(4), { $0.clickedQueueItem }),
            (.rightClickedQueueItem(4), { $0.rightClickedQueueItem }),
            (.rightClickedPane(4), { $0.rightClickedPane }),
            (.menuItem(4), { $0.clickedMenuItem })
        ]
        for (event, field) in kinds {
            runtime.post(event)
            XCTAssertEqual(field(runtime.takeInput()), 4, "\(event)")
            assertNothing(runtime.takeInput())
        }

        runtime.post(.menuClosed)
        XCTAssertEqual(runtime.takeInput().menuClosed, 1)
        assertNothing(runtime.takeInput())
    }

    /// The wheel is not in the line, so it does not wait behind the keys in it, and is not handed
    /// over again with the next of them.
    func testWhatAddsUpGoesWithTheFirstPoll() throws {
        view.keyDown(with: try key("n"))
        view.keyDown(with: try key("p"))
        view.scrollWheel(with: try wheel(1))
        view.scrollWheel(with: try wheel(1))

        var input = runtime.takeInput()
        XCTAssertEqual(input.key, DEVIEW_KEY_NEXT_CHANGE.value)
        XCTAssertEqual(input.scrollDelta, 2)

        input = runtime.takeInput()
        XCTAssertEqual(input.key, DEVIEW_KEY_PREVIOUS_CHANGE.value)
        XCTAssertEqual(input.scrollDelta, 0)
    }

    /// A notch is for the rows or for the picture and never both.
    func testTheWheelZoomsWithCommandOrControlHeld() throws {
        for flags in [CGEventFlags.maskCommand, .maskControl] {
            view.scrollWheel(with: try wheel(-1, flags))

            let input = runtime.takeInput()
            XCTAssertEqual(input.zoomDelta, -1)
            XCTAssertEqual(input.scrollDelta, 0)
        }
    }

    /// The size of the window is a state and not an event, so a poll leaves it.
    func testTheGridOutlastsAPoll() {
        runtime.input.columns = 120
        runtime.input.rows = 40

        for _ in 0 ..< 2 {
            let input = runtime.takeInput()
            XCTAssertEqual(input.columns, 120)
            XCTAssertEqual(input.rows, 40)
        }
    }

    /// Row zero is somewhere to go, so a scroller at the top is told from one nobody touched.
    func testTheScrollersKnobIsAFirstVisibleRow() throws {
        try draw(sample())
        runtime.view = view

        runtime.knobDragged(to: 1)
        XCTAssertEqual(runtime.takeInput().scrollTo, 95)

        runtime.knobDragged(to: 0)
        XCTAssertEqual(runtime.takeInput().scrollTo, 0)
        XCTAssertEqual(runtime.takeInput().scrollTo, -1)
    }

    func testAClickOnAButtonIsWhichButton() throws {
        try draw(sample())

        try press(at: middle(of: view.layout.buttons[1]))

        XCTAssertEqual(runtime.takeInput().clickedButton, 1)
    }

    /// The panes have more rows than the queue has entries, and the column is as tall as they are.
    func testAClickUnderTheLastEntryIsNothing() throws {
        try draw(sample())
        XCTAssertGreaterThan(view.layout.queueItems.count, 3)

        try press(at: middle(of: view.layout.queueItems[3]))

        assertNothing(runtime.takeInput())
    }

    /// A window opened after one was closed does not begin with what the last one was sent.
    func testShuttingDownDropsWhatIsWaiting() {
        runtime.post(.key(DEVIEW_KEY_ACCEPT.value))

        runtime.shutdown()

        assertNothing(runtime.takeInput())
    }

    private func wheel(_ lines: Int32, _ flags: CGEventFlags = []) throws -> NSEvent {
        let event = try XCTUnwrap(
            CGEvent(
                scrollWheelEvent2Source: nil,
                units: .line,
                wheelCount: 1,
                wheel1: lines,
                wheel2: 0,
                wheel3: 0))
        event.flags = flags
        return try XCTUnwrap(NSEvent(cgEvent: event))
    }

    /// Every field that says something happened says that nothing did.
    private func assertNothing(_ input: DeviewInput, file: StaticString = #filePath, line: UInt = #line) {
        let fields: [(String, Int32, Int32)] = [
            ("key", input.key, DEVIEW_KEY_NONE.value),
            ("clickedButton", input.clickedButton, -1),
            ("clickedQueueItem", input.clickedQueueItem, -1),
            ("rightClickedQueueItem", input.rightClickedQueueItem, -1),
            ("rightClickedPane", input.rightClickedPane, -1),
            ("clickedMenuItem", input.clickedMenuItem, -1),
            ("menuClosed", input.menuClosed, 0),
            ("scrollDelta", input.scrollDelta, 0),
            ("scrollTo", input.scrollTo, -1),
            ("zoomDelta", input.zoomDelta, 0),
            ("dragSide", input.dragSide, -1),
            ("closeRequested", input.closeRequested, 0)
        ]
        for (name, actual, expected) in fields {
            XCTAssertEqual(actual, expected, name, file: file, line: line)
        }

        XCTAssertEqual(input.panX, -1, "panX", file: file, line: line)
    }
}
