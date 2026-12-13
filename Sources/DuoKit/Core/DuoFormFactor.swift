import SwiftUI
import CoreMotion
import Combine

/// Represents the logical hardware form factor of a foldable or dual-screen iOS device.
public enum DuoDisplayMode: String, CaseIterable, Identifiable, Sendable {
    case compactOuter = "Outer 5.4\""
    case unfoldedInner = "Inner 7.6\""
    case tabletopFold = "Tabletop 90°"
    case nightstandTent = "Nightstand 35°"
    
    public var id: String { rawValue }
    
    public var iconName: String {
        switch self {
        case .compactOuter: return "iphone"
        case .unfoldedInner: return "rectangle.split.2x1"
        case .tabletopFold: return "laptopcomputer"
        case .nightstandTent: return "moon.stars.fill"
        }
    }
    
    /// Target simulated container aspect ratio when previewing Duo form factors.
    public var simulatedViewportSize: CGSize {
        switch self {
        case .compactOuter:
            return CGSize(width: 340, height: 640)
        case .unfoldedInner:
            return CGSize(width: 680, height: 540)
        case .tabletopFold:
            return CGSize(width: 580, height: 520)
        case .nightstandTent:
            return CGSize(width: 600, height: 340)
        }
    }
}

/// Axis along which a foldable hinge bisects the canvas.
public enum DuoHingeAxis: String, CaseIterable, Sendable {
    case vertical
    case horizontal
}

/// Pure geometry analyzer converting container dimensions into foldable layout telemetry.
public struct DuoGeometryProfile: Equatable, Sendable {
    public let containerSize: CGSize
    public let aspectRatio: CGFloat
    public let isUnfoldedCanvas: Bool
    public let hingeAxis: DuoHingeAxis
    
    public init(containerSize: CGSize) {
        self.containerSize = containerSize
        let safeHeight = max(1, containerSize.height)
        let safeWidth = max(1, containerSize.width)
        self.aspectRatio = safeWidth / safeHeight
        
        // Unfolded passport inner canvas (~4:3 or wide) vs tall compact slab (~9:19)
        self.isUnfoldedCanvas = safeWidth >= 500 || (self.aspectRatio >= 0.85 && self.aspectRatio <= 1.55)
        self.hingeAxis = safeWidth >= safeHeight ? .vertical : .horizontal
    }
    
    /// Computes unused dead margin size when fitting a target content aspect ratio (e.g. 16:9) inside this container.
    public func deadMarginSize(fittingContentAspect contentAspect: CGFloat = 16.0 / 9.0) -> (horizontalMargin: CGFloat, verticalMargin: CGFloat) {
        let w = containerSize.width
        let h = containerSize.height
        guard w > 0, h > 0, contentAspect > 0 else { return (0, 0) }
        
        if aspectRatio > contentAspect {
            // Container is wider than 16:9 -> left/right pillarboxing
            let contentWidth = h * contentAspect
            let totalHoriz = max(0, w - contentWidth)
            return (totalHoriz / 2.0, 0)
        } else {
            // Container is taller than 16:9 (classic 4:3 inner unfolded) -> top/bottom letterboxing
            let contentHeight = w / contentAspect
            let totalVert = max(0, h - contentHeight)
            return (0, totalVert / 2.0)
        }
    }
}

/// Live posture and physical pitch sensor tracker with Simulator override support.
@MainActor
public final class DuoPostureTracker: ObservableObject {
    public static let shared = DuoPostureTracker()
    
    @Published public var hingeAngleDegrees: Double = 180.0
    @Published public var pitchDegrees: Double = 0.0
    @Published public var rollDegrees: Double = 0.0
    @Published public var isLiveSensorActive: Bool = false
    
    private let motionManager = CMMotionManager()
    
    public init() {}
    
    public func startLiveSensors() {
        guard motionManager.isDeviceMotionAvailable else {
            isLiveSensorActive = false
            return
        }
        isLiveSensorActive = true
        motionManager.deviceMotionUpdateInterval = 1.0 / 30.0
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let motion = motion else { return }
            let pitch = motion.attitude.pitch * (180.0 / .pi)
            let roll = motion.attitude.roll * (180.0 / .pi)
            Task { @MainActor [weak self] in
                guard let self = self, self.isLiveSensorActive else { return }
                self.pitchDegrees = pitch
                self.rollDegrees = roll
                self.hingeAngleDegrees = min(180.0, max(15.0, abs(pitch) * 2.0))
            }
        }
    }
    
    public func stopLiveSensors() {
        motionManager.stopDeviceMotionUpdates()
        isLiveSensorActive = false
    }
    
    public func setSimulatedAngle(_ angle: Double) {
        isLiveSensorActive = false
        hingeAngleDegrees = min(180.0, max(0.0, angle))
    }
}
