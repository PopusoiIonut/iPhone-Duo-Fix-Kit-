import XCTest
@testable import DuoKit

final class DuoKitTests: XCTestCase {
    
    func testGeometryProfileDetectsOuterSlabVsUnfoldedInner() {
        let outer = DuoGeometryProfile(containerSize: CGSize(width: 340, height: 640))
        XCTAssertFalse(outer.isUnfoldedCanvas)
        XCTAssertEqual(outer.hingeAxis, .horizontal)
        
        let inner = DuoGeometryProfile(containerSize: CGSize(width: 680, height: 540))
        XCTAssertTrue(inner.isUnfoldedCanvas)
        XCTAssertEqual(inner.hingeAxis, .vertical)
    }
    
    func testPillarBoxDeadMarginCalculationForFourByThreeInnerScreen() {
        // Classic 4:3 unfolded screen (e.g. 720 x 540) displaying a 16:9 video (720 x 405)
        let inner = DuoGeometryProfile(containerSize: CGSize(width: 720, height: 540))
        let margins = inner.deadMarginSize(fittingContentAspect: 16.0 / 9.0)
        
        XCTAssertEqual(margins.horizontalMargin, 0, accuracy: 0.1)
        XCTAssertEqual(margins.verticalMargin, 67.5, accuracy: 0.5)
    }
    
    func testPillarBoxDeadMarginCalculationForWideScreen() {
        // Ultra-wide screen (1000 x 400) displaying 16:9 (711.1 x 400) -> ~144.4pt horizontal pillarbox each side
        let wide = DuoGeometryProfile(containerSize: CGSize(width: 1000, height: 400))
        let margins = wide.deadMarginSize(fittingContentAspect: 16.0 / 9.0)
        
        XCTAssertEqual(margins.verticalMargin, 0, accuracy: 0.1)
        XCTAssertGreaterThan(margins.horizontalMargin, 140)
    }
    
    @MainActor
    func testFoldSyncTracksRealResizeTransitionsAndIgnoresJitter() {
        let syncState = FoldSyncState<Int>(initialAnchor: 12, initialSelection: 12)
        
        // Initial measurement sets baseline without counting a transition
        XCTAssertFalse(syncState.handleGeometryChange(to: CGSize(width: 340, height: 640)))
        XCTAssertEqual(syncState.transitionCount, 0)
        XCTAssertFalse(syncState.isUnfolded)
        
        // Tiny sub-threshold jitter should be ignored
        XCTAssertFalse(syncState.handleGeometryChange(to: CGSize(width: 344, height: 642)))
        XCTAssertEqual(syncState.transitionCount, 0)
        
        // Full outer -> inner unfold transition
        XCTAssertTrue(syncState.handleGeometryChange(to: CGSize(width: 680, height: 540)))
        XCTAssertEqual(syncState.transitionCount, 1)
        XCTAssertTrue(syncState.isUnfolded)
        XCTAssertEqual(syncState.anchorID, 12)
    }
    
    func testThumbReachMapperClampsAndSnapsToNearestTarget() {
        let bounds = CGSize(width: 680, height: 540)
        let start = CGPoint(x: 340, y: 270)
        
        // Huge drag top-left clamps neatly to edgePadding
        let clampedTopLeft = ThumbReachMapper.mapCursorPosition(
            startCursor: start,
            dragTranslation: CGSize(width: -400, height: -400),
            gain: 2.8,
            in: bounds,
            edgePadding: 14
        )
        XCTAssertEqual(clampedTopLeft.x, 14, accuracy: 0.01)
        XCTAssertEqual(clampedTopLeft.y, 14, accuracy: 0.01)
        
        var fired = false
        let target = ThumbReachTargetEntry(
            id: "topLeftAction",
            frame: CGRect(x: 20, y: 20, width: 60, height: 36),
            action: { fired = true }
        )
        
        let hit = ThumbReachMapper.nearestTarget(to: CGPoint(x: 50, y: 40), in: [target], snapRadius: 28)
        XCTAssertEqual(hit?.id, AnyHashable("topLeftAction"))
        hit?.action()
        XCTAssertTrue(fired)
        
        let miss = ThumbReachMapper.nearestTarget(to: CGPoint(x: 400, y: 400), in: [target], snapRadius: 28)
        XCTAssertNil(miss)
    }
    
    @MainActor
    func testHingeActionsResolvesZonesAndLogsImmediateMacroEvents() {
        XCTAssertEqual(HingeAngleZone.resolve(angleDegrees: 5), .closed)
        XCTAssertEqual(HingeAngleZone.resolve(angleDegrees: 35), .nightstand)
        XCTAssertEqual(HingeAngleZone.resolve(angleDegrees: 65), .tentPresentation)
        XCTAssertEqual(HingeAngleZone.resolve(angleDegrees: 95), .deskSplit)
        XCTAssertEqual(HingeAngleZone.resolve(angleDegrees: 140), .openReview)
        XCTAssertEqual(HingeAngleZone.resolve(angleDegrees: 180), .unfoldedFlat)
        
        let engine = HingeActionsEngine(debounceInterval: 0, initialAngle: 180)
        XCTAssertEqual(engine.activeZone, .unfoldedFlat)
        
        engine.evaluateAngle(35, immediate: true)
        XCTAssertEqual(engine.activeZone, .nightstand)
        XCTAssertEqual(engine.eventLog.count, 1)
        XCTAssertEqual(engine.eventLog.first?.zone, .nightstand)
        
        engine.triggerQuickSnap(actionName: "Custom Flashlight Snap")
        XCTAssertEqual(engine.eventLog.count, 2)
        XCTAssertEqual(engine.eventLog.first?.macroTitle, "Custom Flashlight Snap")
    }
}
