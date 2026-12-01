import XCTest
import RushCore

final class PadContactsTests: XCTestCase {
    func testTwoHandsAndChangingDirectionMidJump() {
        var touches = PadContacts<Int>()
        touches.set(1, on: .left)
        touches.set(2, on: .jump)
        XCTAssertTrue(touches.isHeld(.left))
        XCTAssertTrue(touches.isHeld(.jump))
        XCTAssertTrue(touches.takeJumpPress())
        touches.set(1, on: .right)
        XCTAssertFalse(touches.isHeld(.left))
        XCTAssertTrue(touches.isHeld(.right))
        XCTAssertTrue(touches.isHeld(.jump))
        XCTAssertFalse(touches.takeJumpPress())
        touches.set(2, on: nil)
        XCTAssertTrue(touches.isHeld(.right))
        XCTAssertFalse(touches.isHeld(.jump))
    }

    func testShortTouchSurvivesBetweenRenderTicks() {
        var touches = PadContacts<Int>()
        touches.set(1, on: .jump)
        touches.set(1, on: nil)
        XCTAssertTrue(touches.takeJumpPress())
        XCTAssertFalse(touches.takeJumpPress())
        XCTAssertFalse(touches.isHeld(.jump))
    }

    func testReusedTouchIdentityDoesNotCancelAnEarlierCompletedTap() {
        var touches = PadContacts<Int>()
        touches.begin(1, on: .jump)
        touches.move(1, to: .rush)
        touches.end(1)
        touches.begin(1, on: .jump)
        touches.cancel(1)
        XCTAssertTrue(touches.takeJumpPress())
        XCTAssertTrue(touches.takeRushPress())
        XCTAssertFalse(touches.takeJumpPress())
        XCTAssertFalse(touches.takeRushPress())
    }

    func testOneFingerLeavingSharedPadAndInterruptedInput() {
        var touches = PadContacts<Int>()
        touches.set(1, on: .right)
        touches.set(2, on: .right)
        touches.set(1, on: nil)
        XCTAssertTrue(touches.isHeld(.right))
        touches.set(3, on: .jump)
        touches.cancelAll()
        XCTAssertFalse(touches.isHeld(.right))
        XCTAssertFalse(touches.isHeld(.jump))
        XCTAssertFalse(touches.takeJumpPress())
    }

    func testThreeFingersMoveJumpRushAndReleaseInAnyOrder() {
        for firstRelease in [1, 2, 3] {
            var c = PadContacts<Int>()
            c.begin(1, on: .right); c.begin(2, on: .jump); c.begin(3, on: .rush)
            XCTAssertTrue(c.isHeld(.right) && c.isHeld(.jump) && c.isHeld(.rush))
            XCTAssertTrue(c.takeJumpPress()); XCTAssertTrue(c.takeRushPress())
            c.end(firstRelease)
            XCTAssertEqual(c.isHeld(.right), firstRelease != 1)
            XCTAssertEqual(c.isHeld(.jump), firstRelease != 2)
            XCTAssertEqual(c.isHeld(.rush), firstRelease != 3)
            XCTAssertFalse(c.takeJumpPress()); XCTAssertFalse(c.takeRushPress())
        }
    }

    func testEnteringTheMovementBandAndDraggingToTheOtherDirection() {
        var c = PadContacts<Int>()
        c.begin(1, on: nil)
        c.move(1, to: .right)
        XCTAssertTrue(c.isHeld(.right))
        c.begin(2, on: .left)
        XCTAssertTrue(c.isHeld(.left) && c.isHeld(.right))
        c.move(1, to: .left)
        XCTAssertFalse(c.isHeld(.right)); XCTAssertTrue(c.isHeld(.left))
        c.move(1, to: .jump)
        XCTAssertFalse(c.takeJumpPress()); XCTAssertTrue(c.isHeld(.left))
        c.end(2)
        XCTAssertFalse(c.isHeld(.left))
        c.move(1, to: nil); c.move(1, to: .right)
        XCTAssertTrue(c.isHeld(.right))
    }

    func testSlidingAnActionFingerCanUseEachActionOnlyOnce() {
        var c = PadContacts<Int>()
        c.begin(3, on: .rush)
        XCTAssertTrue(c.takeRushPress())
        c.move(3, to: .jump)
        XCTAssertTrue(c.takeJumpPress()); XCTAssertTrue(c.isHeld(.jump))
        for pad: RushPad? in [.rush, nil, .jump, .left, .jump] {
            c.move(3, to: pad)
            XCTAssertFalse(c.takeJumpPress()); XCTAssertFalse(c.takeRushPress())
            XCTAssertFalse(c.isHeld(.jump)); XCTAssertFalse(c.isHeld(.left))
        }
        c.end(3); c.begin(3, on: .jump)
        XCTAssertTrue(c.takeJumpPress()); XCTAssertTrue(c.isHeld(.jump))
    }

    func testCancelledFingerWithdrawsOnlyItsOwnUnsampledPress() {
        var c = PadContacts<Int>()
        c.begin(1, on: .jump); c.begin(2, on: .rush); c.begin(3, on: .right)
        c.cancel(1)
        XCTAssertFalse(c.takeJumpPress()); XCTAssertTrue(c.takeRushPress())
        XCTAssertTrue(c.isHeld(.right)); XCTAssertTrue(c.isHeld(.rush))
        c.begin(4, on: .jump); c.begin(5, on: .jump); c.cancel(4)
        XCTAssertTrue(c.takeJumpPress())
        c.cancelAll()
        for pad in RushPad.allCases {
            c.move(3, to: pad)
            XCTAssertFalse(c.isHeld(pad))
        }
        XCTAssertFalse(c.takeJumpPress()); XCTAssertFalse(c.takeRushPress())
    }
}
