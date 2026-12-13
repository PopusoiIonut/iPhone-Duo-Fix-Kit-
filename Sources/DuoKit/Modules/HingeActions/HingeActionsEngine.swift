import Foundation
import Combine
import AppIntents

/// Physical hinge angle zone used to trigger system or app-level macros.
public enum HingeAngleZone: String, CaseIterable, Identifiable, Sendable {
    case closed = "Closed / Pocket"
    case nightstand = "Nightstand (15°–49°)"
    case tentPresentation = "Tent Mode (50°–79°)"
    case deskSplit = "Desk Split (80°–119°)"
    case openReview = "Open Reading (120°–159°)"
    case unfoldedFlat = "Full Flat (160°–180°)"
    
    public var id: String { rawValue }
    
    public var defaultMacroTitle: String {
        switch self {
        case .closed: return "Lock & Standby Low-Power"
        case .nightstand: return "1-Nit Red OLED Bedside Clock"
        case .tentPresentation: return "Hands-Free Presentation / Media"
        case .deskSplit: return "Split Workspace + Quick Notes"
        case .openReview: return "Adaptive Two-Column Reader"
        case .unfoldedFlat: return "Full 7.6\" Canvas Workspace"
        }
    }
    
    /// Pure angle resolver safe for direct unit testing.
    public static func resolve(angleDegrees: Double) -> HingeAngleZone {
        let clamped = min(180.0, max(0.0, angleDegrees))
        switch clamped {
        case ..<15.0: return .closed
        case 15.0..<50.0: return .nightstand
        case 50.0..<80.0: return .tentPresentation
        case 80.0..<120.0: return .deskSplit
        case 120.0..<160.0: return .openReview
        default: return .unfoldedFlat
        }
    }
}

public struct HingeMacroEvent: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let timestamp: Date
    public let angleDegrees: Double
    public let zone: HingeAngleZone
    public let macroTitle: String
    
    public init(id: UUID = UUID(), timestamp: Date = Date(), angleDegrees: Double, zone: HingeAngleZone, macroTitle: String) {
        self.id = id
        self.timestamp = timestamp
        self.angleDegrees = angleDegrees
        self.zone = zone
        self.macroTitle = macroTitle
    }
}

/// Posture-to-Macro engine mapping foldable hinge angles to customizable app actions & Shortcuts.
@MainActor
public final class HingeActionsEngine: ObservableObject {
    @Published public var activeZone: HingeAngleZone = .unfoldedFlat
    @Published public var customMacroNames: [HingeAngleZone: String] = [:]
    @Published public var eventLog: [HingeMacroEvent] = []
    @Published public var isAutoMacrosEnabled: Bool = true
    
    private var pendingZone: HingeAngleZone?
    private var pendingZoneWorkItem: DispatchWorkItem?
    public let debounceInterval: TimeInterval
    
    public var onMacroTriggered: ((HingeMacroEvent) -> Void)?
    
    public init(debounceInterval: TimeInterval = 0.35, initialAngle: Double = 180.0) {
        self.debounceInterval = debounceInterval
        self.activeZone = HingeAngleZone.resolve(angleDegrees: initialAngle)
    }
    
    public func macroName(for zone: HingeAngleZone) -> String {
        customMacroNames[zone] ?? zone.defaultMacroTitle
    }
    
    public func setMacroName(_ name: String, for zone: HingeAngleZone) {
        customMacroNames[zone] = name
    }
    
    /// Evaluates a new hinge angle, applying debounce unless `immediate` is true.
    public func evaluateAngle(_ angleDegrees: Double, immediate: Bool = false) {
        guard isAutoMacrosEnabled else { return }
        let resolved = HingeAngleZone.resolve(angleDegrees: angleDegrees)
        guard resolved != activeZone else {
            pendingZoneWorkItem?.cancel()
            pendingZone = nil
            return
        }
        
        if immediate || debounceInterval <= 0 {
            commitTransition(to: resolved, angle: angleDegrees)
            return
        }
        
        if pendingZone != resolved {
            pendingZoneWorkItem?.cancel()
            pendingZone = resolved
            let item = DispatchWorkItem { [weak self] in
                Task { @MainActor [weak self] in
                    self?.commitTransition(to: resolved, angle: angleDegrees)
                }
            }
            pendingZoneWorkItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + debounceInterval, execute: item)
        }
    }
    
    /// Triggers a simulated Quick-Snap macro (rapid fold & unfold gesture).
    public func triggerQuickSnap(actionName: String = "Quick-Snap Voice Memo / Torch") {
        let event = HingeMacroEvent(
            angleDegrees: 0,
            zone: activeZone,
            macroTitle: actionName
        )
        eventLog.insert(event, at: 0)
        onMacroTriggered?(event)
    }
    
    private func commitTransition(to zone: HingeAngleZone, angle: Double) {
        pendingZone = nil
        pendingZoneWorkItem = nil
        activeZone = zone
        
        let event = HingeMacroEvent(
            angleDegrees: angle,
            zone: zone,
            macroTitle: macroName(for: zone)
        )
        eventLog.insert(event, at: 0)
        if eventLog.count > 25 {
            eventLog.removeLast(eventLog.count - 25)
        }
        onMacroTriggered?(event)
    }
}

/// App Intent exposing DuoKit posture evaluation to Apple Shortcuts automation.
public struct EvaluateDuoPostureIntent: AppIntent {
    public static var title: LocalizedStringResource = "Evaluate DuoKit Posture Macro"
    public static var description = IntentDescription("Evaluates a hinge angle in DuoKit and triggers its mapped posture macro.")
    
    @Parameter(title: "Hinge Angle (Degrees)", default: 90.0)
    public var angleDegrees: Double
    
    public init() {}
    
    public func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let zone = HingeAngleZone.resolve(angleDegrees: angleDegrees)
        await MainActor.run {
            DuoPostureTracker.shared.setSimulatedAngle(angleDegrees)
        }
        return .result(value: "\(zone.rawValue): \(zone.defaultMacroTitle)")
    }
}
