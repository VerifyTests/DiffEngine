import AppKit
import CDeview
import XCTest
@testable import Deview

/// Where a drag of an enlarged picture leaves the centre the two panes share. The numbers are the
/// WinForms head's `PicturePlacementTests`, since the two heads have to agree, with a drag up the
/// screen positive here and negative there.
final class PictureDragTests: XCTestCase {
    /// A picture of `width` by `height` at eight times its size, in a space of 400 by 300.
    private func space(_ width: CGFloat, _ height: CGFloat, y: CGFloat = 0.5) -> Renderer.PictureSpace {
        space(whole: CGSize(width: width * 8, height: height * 8), y: y)
    }

    private func space(whole: CGSize, y: CGFloat) -> Renderer.PictureSpace {
        let across = min(1, 400 / whole.width)
        let down = min(1, 300 / whole.height)
        return Renderer.PictureSpace(
            bounds: CGRect(x: 0, y: 0, width: 400, height: 300),
            enlarged: true,
            whole: whole,
            centre: CGPoint(x: 0.5, y: min(max(y, down / 2), 1 - down / 2)),
            across: across,
            down: down,
            asked: CGPoint(x: 0.5, y: y),
            movesAcross: across < 1,
            movesDown: down < 1)
    }

    private func assert(
        _ centre: CGPoint,
        is x: CGFloat,
        _ y: CGFloat,
        file: StaticString = #filePath,
        line: UInt = #line) {
        XCTAssertEqual(centre.x, x, accuracy: 0.0001, file: file, line: line)
        XCTAssertEqual(centre.y, y, accuracy: 0.0001, file: file, line: line)
    }

    /// Dragged right and up, what shows is further left in the picture and further down it.
    func testADragMovesThePictureWithThePointer() {
        assert(space(200, 100).dragged(by: CGSize(width: 160, height: 80), other: nil), is: 0.4, 0.6)
    }

    func testADragStopsAtTheEdgeOfThePicture() {
        let far = CGSize(width: 100_000, height: 100_000)

        assert(space(200, 100).dragged(by: far, other: nil), is: 0.125, 0.8125)
    }

    /// The centre is one point for both panes, and here it is further down than the wide picture
    /// can go and the tall one can. Dragging the wide one sideways leaves the tall one there.
    func testADragAcrossLeavesThePaneBesideWhereItIsDown() {
        let wide = space(200, 100, y: 0.875)
        let tall = space(100, 200, y: 0.875)

        XCTAssertEqual(wide.centre.y, 0.8125)
        XCTAssertEqual(tall.centre.y, 0.875)
        assert(wide.dragged(by: CGSize(width: 160, height: 0), other: tall), is: 0.4, 0.875)
    }

    /// The wide picture's range across and the tall one's down, whichever is under the pointer.
    func testADragStopsWhereThePaneThatGoesFurtherDoes() {
        let wide = space(200, 100)
        let tall = space(100, 200)
        let far = CGSize(width: 100_000, height: 100_000)

        assert(wide.dragged(by: far, other: tall), is: 0.125, 0.90625)
        assert(tall.dragged(by: far, other: wide), is: 0.125, 0.90625)
    }

    /// A way the picture cannot move, because all of it shows, is reported as the frame had it.
    func testAWayThePictureCannotMoveIsLeftAsItWasAsked() {
        let flat = space(whole: CGSize(width: 800, height: 200), y: 0.875)

        XCTAssertEqual(flat.centre.y, 0.5)
        assert(flat.dragged(by: CGSize(width: 80, height: 50), other: nil), is: 0.4, 0.875)
    }

    func testAPictureThatFitsStaysWhereItIs() {
        var fitted = space(200, 100)
        fitted.enlarged = false

        assert(fitted.dragged(by: CGSize(width: 160, height: 80), other: nil), is: 0.5, 0.5)
    }
}

/// A press, a move and a release over what a frame drew, as the view reports them.
final class DragTests: ViewTestCase {
    /// The sample with a picture under the rows of each pane: a wide one of 200 by 100 on the left
    /// and a tall one of 100 by 200 on the right.
    private func pictures(zoom: Float, y: Float = 0.5) throws -> Frame {
        var frame = sample()
        frame.left.imagePath = try picture(width: 200, height: 100)
        frame.left.imageWidth = 200
        frame.left.imageHeight = 100
        frame.right.imagePath = try picture(width: 100, height: 200)
        frame.right.imageWidth = 100
        frame.right.imageHeight = 200
        for pane in [\Frame.left, \Frame.right] {
            frame[keyPath: pane].imageZoom = zoom
            frame[keyPath: pane].imageCenterY = y
        }
        return frame
    }

    // MARK: Pictures

    /// Both moves are from where the button went down, so the second is not added to the first.
    func testAPictureIsMovedByHowFarThePointerIsFromThePress() throws {
        try draw(pictures(zoom: 8))
        let start = middle(of: view.layout.pictures[0].bounds)

        try press(at: start)
        try drag(to: CGPoint(x: start.x + 80, y: start.y - 40))
        var input = runtime.takeInput()
        XCTAssertEqual(input.panX, 0.45, accuracy: 0.0001)
        XCTAssertEqual(input.panY, 0.45, accuracy: 0.0001)

        try drag(to: CGPoint(x: start.x + 160, y: start.y - 40))
        input = runtime.takeInput()
        XCTAssertEqual(input.panX, 0.4, accuracy: 0.0001)
        XCTAssertEqual(input.panY, 0.45, accuracy: 0.0001)

        // A picture taken hold of is not also a selection begun
        XCTAssertEqual(input.dragSide, -1)
    }

    /// The other pane's picture goes further down than the one being dragged, and stays there.
    func testAPictureDragAllowsForTheOtherPane() throws {
        try draw(pictures(zoom: 8, y: 0.875))
        let start = middle(of: view.layout.pictures[0].bounds)

        try press(at: start)
        try drag(to: CGPoint(x: start.x + 160, y: start.y))

        let input = runtime.takeInput()
        XCTAssertEqual(input.panX, 0.4, accuracy: 0.0001)
        XCTAssertEqual(input.panY, 0.875, accuracy: 0.0001)
    }

    func testAReleaseLetsGoOfThePicture() throws {
        try draw(pictures(zoom: 8))
        let start = middle(of: view.layout.pictures[0].bounds)

        try press(at: start)
        try release(at: start)
        try drag(to: CGPoint(x: start.x + 160, y: start.y))

        XCTAssertEqual(runtime.takeInput().panX, -1)
    }

    /// One that fits has nowhere to go, so a press on it is a press on the pane it is in.
    func testAPictureThatFitsIsNotTakenHoldOf() throws {
        try draw(pictures(zoom: 1))
        let start = middle(of: view.layout.pictures[1].bounds)

        try press(at: start)
        try drag(to: CGPoint(x: start.x + 80, y: start.y))

        let input = runtime.takeInput()
        XCTAssertEqual(input.panX, -1)
        XCTAssertEqual(input.dragSide, 1)
    }

    // MARK: Text

    /// Rows are rows of the whole side, so the ten the pane is scrolled by are counted.
    func testASelectionIsBothOfItsEnds() throws {
        try draw(sample())

        try press(at: point(side: 1, row: 1, column: 3))
        try drag(to: point(side: 1, row: 3, column: 6))

        assertSelection(side: 1, anchor: (11, 3), focus: (13, 6))
    }

    /// Every poll for as long as the button is held, so a selection is whole whichever of them the
    /// managed side acts on.
    func testASelectionStillNamesItsAnchorAfterAPoll() throws {
        try draw(sample())

        try press(at: point(side: 0, row: 1, column: 3))
        assertSelection(side: 0, anchor: (11, 3), focus: (11, 3))

        try drag(to: point(side: 0, row: 2, column: 5))
        assertSelection(side: 0, anchor: (11, 3), focus: (12, 5))

        // The managed side is holding it by now, so a release has nothing to say
        try release(at: point(side: 0, row: 2, column: 5))
        XCTAssertEqual(runtime.takeInput().dragSide, -1)
    }

    /// The other pane is another document, so a drag into it goes on selecting in the first.
    func testASelectionStaysInThePaneItBeganIn() throws {
        try draw(sample())

        try press(at: point(side: 0, row: 1, column: 3))
        try drag(to: point(side: 1, row: 2, column: 0))

        let input = runtime.takeInput()
        XCTAssertEqual(input.dragSide, 0)
        XCTAssertEqual(input.dragFocusRow, 12)
        XCTAssertGreaterThan(input.dragFocusColumn, 30)
    }

    /// Past either end of what the pane drew is the row at that end, not one nobody can see.
    func testASelectionStopsAtTheRowsThatWereDrawn() throws {
        try draw(sample())
        let body = view.layout.body
        let left = point(side: 0, row: 0, column: 0).x

        try press(at: point(side: 0, row: 2, column: 0))
        try drag(to: CGPoint(x: left, y: body.minY - 40))
        assertSelection(side: 0, anchor: (12, 0), focus: (14, 0))

        try drag(to: CGPoint(x: left, y: body.maxY + 40))
        assertSelection(side: 0, anchor: (12, 0), focus: (10, 0))
    }

    /// Left of the text, in the gutter, is the start of the line. The right pane's, since the edge
    /// of the left one's is the splitter's to grab.
    func testTheGutterIsTheStartOfTheLine() throws {
        try draw(sample())
        let row = point(side: 1, row: 1, column: 0)

        try press(at: CGPoint(x: view.layout.panes[1].cellLeft + 1, y: row.y))

        assertSelection(side: 1, anchor: (11, 0), focus: (11, 0))
    }

    private func assertSelection(
        side: Int32,
        anchor: (row: Int32, column: Int32),
        focus: (row: Int32, column: Int32),
        file: StaticString = #filePath,
        line: UInt = #line) {
        let input = runtime.takeInput()
        XCTAssertEqual(input.dragSide, side, "side", file: file, line: line)
        XCTAssertEqual(input.dragAnchorRow, anchor.row, "anchor row", file: file, line: line)
        XCTAssertEqual(input.dragAnchorColumn, anchor.column, "anchor column", file: file, line: line)
        XCTAssertEqual(input.dragFocusRow, focus.row, "focus row", file: file, line: line)
        XCTAssertEqual(input.dragFocusColumn, focus.column, "focus column", file: file, line: line)
    }

    // MARK: The splitter

    /// It overlaps the edge of the queue, so the press is not also a click on the row under it.
    func testTheSplitterGoesWhereItIsDragged() throws {
        try draw(sample())
        let before = view.layout.splitter
        let start = CGPoint(x: before.minX + 4, y: view.layout.queueItems[1].midY)

        try press(at: start)
        try drag(to: CGPoint(x: start.x + 40, y: start.y))
        try release(at: CGPoint(x: start.x + 40, y: start.y))
        try draw(sample())

        XCTAssertEqual(view.layout.splitter.minX, before.minX + 40, accuracy: 0.0001)
        let input = runtime.takeInput()
        XCTAssertEqual(input.clickedQueueItem, -1)
        XCTAssertEqual(input.dragSide, -1)
    }

    /// Dragged to the edge of the window, it still leaves the panes something.
    func testTheSplitterLeavesThePanesRoom() throws {
        try draw(sample())
        let start = CGPoint(x: view.layout.splitter.minX + 4, y: view.layout.queueItems[1].midY)

        try press(at: start)
        try drag(to: CGPoint(x: size.width, y: start.y))
        try draw(sample())

        for pane in view.layout.panes {
            XCTAssertGreaterThanOrEqual(pane.width, renderer.cell.width * 12)
        }
    }
}
