import AppKit
import CDeview
import XCTest
@testable import Deview

/// A `ViewerView` with a frame drawn into it, and the events a window would have sent it.
///
/// There is no window, so nothing here needs a window server. The view is drawn into a bitmap,
/// which is what says where everything is, and handed its events directly. Its origin is zero and
/// it has no superview, so a point in it is also a point in the coordinates an event carries.
///
/// What the view reports goes to `Runtime.shared`, which is the only one there is, so each test
/// begins and ends with nothing left in it.
class ViewTestCase: XCTestCase {
    let size = CGSize(width: 900, height: 500)
    let runtime = Runtime.shared
    private(set) var passedOn: PassedOn!
    private(set) var renderer: Renderer!
    private(set) var view: ViewerView!

    override func setUp() {
        super.setUp()
        clear()
        renderer = Renderer(fontData: nil, size: 14)
        view = ViewerView(renderer: renderer, frame: NSRect(origin: .zero, size: size))
        // Held here, since a view does not keep the responder after it alive
        passedOn = PassedOn()
        view.nextResponder = passedOn
    }

    override func tearDown() {
        view.nextResponder = nil
        clear()
        super.tearDown()
    }

    private func clear() {
        runtime.shutdown()
        runtime.resetInput()
    }

    // MARK: Frames

    /// Three pending entries and two panes of five lines, scrolled ten lines down.
    func sample() -> Frame {
        var frame = Frame()
        frame.title = "Sample.Test"
        frame.queue = ["first", "second", "third"].map { Frame.QueueItem(label: $0) }
        frame.pendingCount = 3
        frame.buttons = ["Accept", "Discard"].map { Frame.Button(label: $0, enabled: true) }
        frame.left = pane("received")
        frame.right = pane("verified")
        return frame
    }

    private func pane(_ header: String) -> Frame.Pane {
        var pane = Frame.Pane()
        pane.header = header
        pane.rows = (0 ..< 5).map { Frame.Row(lineNumber: Int32(11 + $0), text: "line \($0)") }
        pane.scrollTop = 10
        pane.totalRows = 100
        return pane
    }

    /// Draws `frame` as AppKit would have the view draw it, which is what fills in its layout.
    ///
    /// Drawn as a capture first, because a capture decodes a picture there and then and keeps it.
    /// The view's own draw would only start the decode, and lay out a spinner.
    func draw(_ frame: Frame) throws {
        let context = try XCTUnwrap(
            CGContext(
                data: nil,
                width: Int(size.width),
                height: Int(size.height),
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        renderer.draw(frame, in: context, size: size, capturing: true)

        view.model = frame
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        view.draw(view.bounds)
        NSGraphicsContext.restoreGraphicsState()
    }

    /// The path of a blank picture, deleted when the test is over.
    func picture(width: Int, height: Int) throws -> String {
        let bitmap = try XCTUnwrap(
            NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: width,
                pixelsHigh: height,
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: true,
                isPlanar: false,
                colorSpaceName: .deviceRGB,
                bytesPerRow: 0,
                bitsPerPixel: 0))
        let png = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
        let path = NSTemporaryDirectory() + "DeviewTests-\(UUID().uuidString).png"
        try png.write(to: URL(fileURLWithPath: path))
        addTeardownBlock {
            try? FileManager.default.removeItem(atPath: path)
        }
        return path
    }

    // MARK: Points

    /// The middle of a row a pane drew, a quarter of a cell past the boundary before `column`.
    func point(side: Int, row: Int, column: Int) -> CGPoint {
        CGPoint(
            x: view.layout.panes[side].textLeft + (CGFloat(column) + 0.25) * renderer.cell.width,
            y: view.layout.body.maxY - (CGFloat(row) + 0.5) * renderer.cell.height)
    }

    func middle(of rect: CGRect) -> CGPoint {
        CGPoint(x: rect.midX.rounded(), y: rect.midY.rounded())
    }

    // MARK: Events

    func mouse(
        _ type: NSEvent.EventType,
        at point: CGPoint,
        _ modifiers: NSEvent.ModifierFlags = []) throws -> NSEvent {
        try XCTUnwrap(
            NSEvent.mouseEvent(
                with: type,
                location: point,
                modifierFlags: modifiers,
                timestamp: 0,
                windowNumber: 0,
                context: nil,
                eventNumber: 0,
                clickCount: 1,
                pressure: 1))
    }

    func press(at point: CGPoint, _ modifiers: NSEvent.ModifierFlags = []) throws {
        view.mouseDown(with: try mouse(.leftMouseDown, at: point, modifiers))
    }

    func drag(to point: CGPoint) throws {
        view.mouseDragged(with: try mouse(.leftMouseDragged, at: point))
    }

    func release(at point: CGPoint) throws {
        view.mouseUp(with: try mouse(.leftMouseUp, at: point))
    }

    /// A key going down. `typed` is what the modifiers make of it, where that is not what is
    /// printed on it, and `code` is for the keys known by where they are rather than by what they
    /// type.
    func key(
        _ printed: String,
        typed: String? = nil,
        _ modifiers: NSEvent.ModifierFlags = [],
        code: UInt16 = 0,
        held: Bool = false) throws -> NSEvent {
        try XCTUnwrap(
            NSEvent.keyEvent(
                with: .keyDown,
                location: .zero,
                modifierFlags: modifiers,
                timestamp: 0,
                windowNumber: 0,
                context: nil,
                characters: typed ?? printed,
                charactersIgnoringModifiers: printed,
                isARepeat: held,
                keyCode: code))
    }

    /// The command a key is handed over as, which is `DEVIEW_KEY_NONE` for one that is none.
    func command(for event: NSEvent) -> Int32 {
        view.keyDown(with: event)
        return runtime.takeInput().key
    }
}

/// What the view did not answer and passed on. In front of nothing, so that a key nobody answers
/// does not reach the end of the responder chain, which beeps.
final class PassedOn: NSResponder {
    private(set) var keys = 0

    override func keyDown(with event: NSEvent) {
        keys += 1
    }
}
