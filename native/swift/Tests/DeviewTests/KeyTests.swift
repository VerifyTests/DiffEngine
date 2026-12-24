import AppKit
import CDeview
import XCTest
@testable import Deview

/// The keymap the docs publish, as the other two heads answer it, by the event the window hands
/// the view for each key.
final class KeyTests: ViewTestCase {
    private func assert(
        _ event: NSEvent,
        is expected: DeviewKey,
        _ message: String = "",
        file: StaticString = #filePath,
        line: UInt = #line) {
        XCTAssertEqual(command(for: event), expected.value, message, file: file, line: line)
    }

    func testTheLetters() throws {
        let letters: [(String, DeviewKey)] = [
            ("a", DEVIEW_KEY_ACCEPT),
            ("d", DEVIEW_KEY_DISCARD),
            ("v", DEVIEW_KEY_NEXT_VARIANT),
            ("n", DEVIEW_KEY_NEXT_CHANGE),
            ("p", DEVIEW_KEY_PREVIOUS_CHANGE),
            ("m", DEVIEW_KEY_TOGGLE_MINIMAL),
            ("r", DEVIEW_KEY_TOGGLE_DRAWING),
            ("j", DEVIEW_KEY_NEXT_PROJECTION),
            ("q", DEVIEW_KEY_QUIT),
            ("[", DEVIEW_KEY_PREVIOUS_PAGE),
            ("]", DEVIEW_KEY_NEXT_PAGE),
            ("=", DEVIEW_KEY_ZOOM_IN),
            ("-", DEVIEW_KEY_ZOOM_OUT),
            ("0", DEVIEW_KEY_ZOOM_RESET)
        ]
        for (letter, expected) in letters {
            assert(try key(letter), is: expected, letter)
        }
    }

    /// The keys that type nothing anyone would match on, known by where they are.
    func testTheKeysKnownByTheirPosition() throws {
        let positions: [(UInt16, DeviewKey)] = [
            (126, DEVIEW_KEY_SCROLL_UP),
            (125, DEVIEW_KEY_SCROLL_DOWN),
            (116, DEVIEW_KEY_PAGE_UP),
            (121, DEVIEW_KEY_PAGE_DOWN),
            (115, DEVIEW_KEY_HOME),
            (119, DEVIEW_KEY_END),
            (48, DEVIEW_KEY_NEXT_ITEM),
            (53, DEVIEW_KEY_QUIT)
        ]
        for (code, expected) in positions {
            assert(try key("", code: code), is: expected, "\(code)")
        }

        assert(try key("", .shift, code: 48), is: DEVIEW_KEY_PREVIOUS_ITEM)
    }

    /// By the key and not by the letter, which Caps Lock makes a capital as well.
    func testOnlyShiftMakesAcceptAcceptAll() throws {
        assert(try key("A", .shift), is: DEVIEW_KEY_ACCEPT_ALL)
        assert(try key("A", .capsLock), is: DEVIEW_KEY_ACCEPT)
    }

    /// With control held a letter types a control character, and the letter is still what decides
    /// which chord it is. Control+a, taken for its letter alone, accepted the entry on screen.
    func testAChordIsNotItsLetter() throws {
        for modifier in [NSEvent.ModifierFlags.command, .control] {
            assert(try key("a", typed: "\u{1}", modifier), is: DEVIEW_KEY_SELECT_ALL)
            assert(try key("c", typed: "\u{3}", modifier), is: DEVIEW_KEY_COPY)
            assert(try key("=", modifier), is: DEVIEW_KEY_ZOOM_IN)
            assert(try key("-", modifier), is: DEVIEW_KEY_ZOOM_OUT)
            assert(try key("0", modifier), is: DEVIEW_KEY_ZOOM_RESET)
            assert(try key("d", typed: "\u{4}", modifier), is: DEVIEW_KEY_NONE)
        }
    }

    /// Where the brackets are behind Option, as on a German keyboard, the key they are on has a
    /// digit printed on it.
    func testBracketsAreReadByWhatWasTyped() throws {
        assert(try key("5", typed: "[", .option), is: DEVIEW_KEY_PREVIOUS_PAGE)
        assert(try key("6", typed: "]", .option), is: DEVIEW_KEY_NEXT_PAGE)
    }

    func testPlusZoomsInWithShiftHeldOrNot() throws {
        assert(try key("+", .shift), is: DEVIEW_KEY_ZOOM_IN)
        assert(try key("+"), is: DEVIEW_KEY_ZOOM_IN)
    }

    /// Held, a would accept the entry on screen and then every one that took its place. It is
    /// still this view's key, so it is not passed on either.
    func testAHeldKeyChangesTheQueueOnce() throws {
        let events = [
            try key("a", held: true),
            try key("A", .shift, held: true),
            try key("d", held: true)
        ]
        for event in events {
            assert(event, is: DEVIEW_KEY_NONE, event.characters ?? "")
        }

        XCTAssertEqual(passedOn.keys, 0)
    }

    func testAHeldKeyGoesOnScrolling() throws {
        for _ in 0 ..< 3 {
            assert(try key("", code: 125, held: true), is: DEVIEW_KEY_SCROLL_DOWN)
        }
    }

    func testAKeyThatIsNoCommandIsPassedOn() throws {
        assert(try key("x"), is: DEVIEW_KEY_NONE)
        assert(try key("d", .command), is: DEVIEW_KEY_NONE)

        XCTAssertEqual(passedOn.keys, 2)
    }
}
