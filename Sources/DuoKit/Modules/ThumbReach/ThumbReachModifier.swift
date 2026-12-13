import SwiftUI
import UIKit

/// Preferred one-handed grip corner for the floating thumb trackpad.
public enum ThumbReachHandedness: String, CaseIterable, Identifiable, Sendable {
    case rightHand = "Right Thumb"
    case leftHand = "Left Thumb"
    
    public var id: String { rawValue }
}

/// Pure coordinate math & snap-target mapper for unit-tested one-handed cursor physics.
public enum ThumbReachMapper {
    /// Converts a relative trackpad drag delta into clamped full-canvas cursor coordinates.
    public static func mapCursorPosition(
        startCursor: CGPoint,
        dragTranslation: CGSize,
        gain: CGFloat = 2.8,
        in bounds: CGSize,
        edgePadding: CGFloat = 14
    ) -> CGPoint {
        let minX = min(edgePadding, bounds.width / 2)
        let maxX = max(minX, bounds.width - edgePadding)
        let minY = min(edgePadding, bounds.height / 2)
        let maxY = max(minY, bounds.height - edgePadding)
        
        let rawX = startCursor.x + dragTranslation.width * gain
        let rawY = startCursor.y + dragTranslation.height * gain
        
        return CGPoint(
            x: min(maxX, max(minX, rawX)),
            y: min(maxY, max(minY, rawY))
        )
    }
    
    /// Returns the nearest registered target frame within `snapRadius` of `cursor`.
    public static func nearestTarget(
        to cursor: CGPoint,
        in targets: [ThumbReachTargetEntry],
        snapRadius: CGFloat = 28
    ) -> ThumbReachTargetEntry? {
        var best: ThumbReachTargetEntry?
        var bestDistance = CGFloat.greatestFiniteMagnitude
        
        for entry in targets {
            let expanded = entry.frame.insetBy(dx: -snapRadius, dy: -snapRadius)
            guard expanded.contains(cursor) else { continue }
            let center = CGPoint(x: entry.frame.midX, y: entry.frame.midY)
            let dist = hypot(cursor.x - center.x, cursor.y - center.y)
            if dist < bestDistance {
                bestDistance = dist
                best = entry
            }
        }
        return best
    }
}

public struct ThumbReachTargetEntry: Equatable {
    public let id: AnyHashable
    public let frame: CGRect
    public let action: () -> Void
    
    public init(id: AnyHashable, frame: CGRect, action: @escaping () -> Void) {
        self.id = id
        self.frame = frame
        self.action = action
    }
    
    public static func == (lhs: ThumbReachTargetEntry, rhs: ThumbReachTargetEntry) -> Bool {
        lhs.id == rhs.id && lhs.frame == rhs.frame
    }
}

private struct ThumbReachTargetsPreferenceKey: PreferenceKey {
    static var defaultValue: [ThumbReachTargetEntry] = []
    static func reduce(value: inout [ThumbReachTargetEntry], nextValue: () -> [ThumbReachTargetEntry]) {
        value.append(contentsOf: nextValue())
    }
}

private let thumbReachCoordinateSpace = "DuoKitThumbReachSpace"

/// Registers any SwiftUI view as a magnetically snappable target for the ThumbReach floating cursor.
public struct ThumbReachTargetModifier<ID: Hashable>: ViewModifier {
    let id: ID
    let action: () -> Void
    
    public func body(content: Content) -> some View {
        content.background(
            GeometryReader { geo in
                Color.clear.preference(
                    key: ThumbReachTargetsPreferenceKey.self,
                    value: [
                        ThumbReachTargetEntry(
                            id: AnyHashable(id),
                            frame: geo.frame(in: .named(thumbReachCoordinateSpace)),
                            action: action
                        )
                    ]
                )
            }
        )
    }
}

/// Edge-activated floating thumb trackpad + virtual cursor for one-handed operation on unfolded Duo displays.
public struct ThumbReachModifier: ViewModifier {
    @Binding public var isTrackpadVisible: Bool
    public let handedness: ThumbReachHandedness
    public let sensitivityGain: CGFloat
    
    @State private var cursorPosition: CGPoint = CGPoint(x: 180, y: 180)
    @State private var dragStartCursor: CGPoint? = nil
    @State private var registeredTargets: [ThumbReachTargetEntry] = []
    @State private var hoveredTargetID: AnyHashable? = nil
    @State private var tapFlashVisible: Bool = false
    
    public init(
        isTrackpadVisible: Binding<Bool>,
        handedness: ThumbReachHandedness = .rightHand,
        sensitivityGain: CGFloat = 2.8
    ) {
        self._isTrackpadVisible = isTrackpadVisible
        self.handedness = handedness
        self.sensitivityGain = sensitivityGain
    }
    
    public func body(content: Content) -> some View {
        GeometryReader { geo in
            let containerSize = geo.size
            let activeSnap = ThumbReachMapper.nearestTarget(to: cursorPosition, in: registeredTargets)
            let snappedPoint = activeSnap.map { CGPoint(x: $0.frame.midX, y: $0.frame.midY) } ?? cursorPosition
            
            ZStack {
                content
                    .coordinateSpace(name: thumbReachCoordinateSpace)
                    .onPreferenceChange(ThumbReachTargetsPreferenceKey.self) { entries in
                        registeredTargets = entries
                    }
                
                // Virtual Cursor Reticle
                if isTrackpadVisible {
                    ZStack {
                        if let snap = activeSnap {
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.cyan, lineWidth: 2)
                                .frame(width: snap.frame.width + 8, height: snap.frame.height + 8)
                                .position(x: snap.frame.midX, y: snap.frame.midY)
                        }
                        
                        Circle()
                            .fill(tapFlashVisible ? Color.cyan : Color.amberAccent.opacity(0.9))
                            .frame(width: tapFlashVisible ? 26 : 18, height: tapFlashVisible ? 26 : 18)
                            .overlay(
                                Circle()
                                    .stroke(Color.white, lineWidth: 2)
                            )
                            .shadow(color: Color.black.opacity(0.55), radius: 6)
                            .position(snappedPoint)
                    }
                    .allowsHitTesting(false)
                    .animation(.interactiveSpring(response: 0.16, dampingFraction: 0.78), value: snappedPoint)
                }
                
                // Floating Thumb Pad / Edge Handle
                VStack {
                    Spacer()
                    HStack {
                        if handedness == .rightHand { Spacer() }
                        
                        if isTrackpadVisible {
                            floatingTrackpad(in: containerSize, activeSnap: activeSnap, windowFrame: geo.frame(in: .global))
                        } else {
                            edgeActivationPill
                        }
                        
                        if handedness == .leftHand { Spacer() }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 16)
                }
            }
            .onAppear {
                cursorPosition = CGPoint(x: containerSize.width * 0.5, y: containerSize.height * 0.25)
            }
        }
    }
    
    private var edgeActivationPill: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                isTrackpadVisible = true
            }
        }) {
            HStack(spacing: 6) {
                Image(systemName: "hand.point.up.left.fill")
                    .font(.system(size: 11, weight: .bold))
                Text("REACH PAD")
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
            }
            .foregroundColor(.black)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Capsule().fill(Color.amberAccent))
            .shadow(color: Color.black.opacity(0.45), radius: 8, y: 3)
        }
        .accessibilityLabel("Activate ThumbReach floating trackpad")
    }
    
    private func floatingTrackpad(in bounds: CGSize, activeSnap: ThumbReachTargetEntry?, windowFrame: CGRect) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Text("THUMB PAD")
                    .font(.system(size: 8, weight: .black, design: .monospaced))
                    .foregroundColor(.white.opacity(0.75))
                
                Spacer()
                
                Button(action: {
                    withAnimation(.easeOut(duration: 0.2)) {
                        isTrackpadVisible = false
                    }
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .frame(width: 96)
            
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(red: 0.11, green: 0.12, blue: 0.15).opacity(0.92))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(activeSnap != nil ? Color.cyan : Color.amberAccent.opacity(0.65), lineWidth: 1.5)
                    )
                    .frame(width: 102, height: 102)
                
                // Subtle crosshair grid inside trackpad
                Image(systemName: "plus.viewfinder")
                    .font(.system(size: 22))
                    .foregroundColor(activeSnap != nil ? .cyan : .white.opacity(0.35))
            }
            .contentShape(RoundedRectangle(cornerRadius: 16))
            .gesture(
                DragGesture(minimumDistance: 2)
                    .onChanged { value in
                        if dragStartCursor == nil {
                            dragStartCursor = cursorPosition
                        }
                        let base = dragStartCursor ?? cursorPosition
                        cursorPosition = ThumbReachMapper.mapCursorPosition(
                            startCursor: base,
                            dragTranslation: value.translation,
                            gain: sensitivityGain,
                            in: bounds
                        )
                        if let snap = ThumbReachMapper.nearestTarget(to: cursorPosition, in: registeredTargets),
                           snap.id != hoveredTargetID {
                            hoveredTargetID = snap.id
                            UISelectionFeedbackGenerator().selectionChanged()
                        } else if ThumbReachMapper.nearestTarget(to: cursorPosition, in: registeredTargets) == nil {
                            hoveredTargetID = nil
                        }
                    }
                    .onEnded { _ in
                        dragStartCursor = nil
                    }
            )
            .onTapGesture {
                triggerCursorTap(activeSnap: activeSnap, windowFrame: windowFrame)
            }
            
            Text(activeSnap != nil ? "TAP TO CLICK" : "DRAG · TAP")
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .foregroundColor(activeSnap != nil ? .cyan : .white.opacity(0.6))
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.black.opacity(0.75))
                .shadow(color: .black.opacity(0.55), radius: 14, y: 4)
        )
    }
    
    private func triggerCursorTap(activeSnap: ThumbReachTargetEntry?, windowFrame: CGRect) {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        tapFlashVisible = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            tapFlashVisible = false
        }
        
        if let snap = activeSnap {
            snap.action()
            return
        }
        
        // Fallback: UIKit accessibility activation at the window coordinate under the cursor
        let globalPoint = CGPoint(
            x: windowFrame.minX + cursorPosition.x,
            y: windowFrame.minY + cursorPosition.y
        )
        guard let windowScene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
              let keyWindow = windowScene.windows.first(where: { $0.isKeyWindow }),
              var hitView = keyWindow.hitTest(globalPoint, with: nil) else {
            return
        }
        
        if let control = hitView as? UIControl {
            control.sendActions(for: .touchUpInside)
            return
        }
        while let parent = hitView.superview {
            if hitView.accessibilityActivate() {
                return
            }
            if let control = parent as? UIControl {
                control.sendActions(for: .touchUpInside)
                return
            }
            hitView = parent
        }
    }
}

private extension Color {
    static let amberAccent = Color(red: 1.0, green: 0.65, blue: 0.0)
}

public extension View {
    /// Adds an edge-activated floating thumb trackpad and virtual precision cursor for one-handed reach.
    func thumbReachable(
        isTrackpadVisible: Binding<Bool>,
        handedness: ThumbReachHandedness = .rightHand,
        sensitivityGain: CGFloat = 2.8
    ) -> some View {
        modifier(ThumbReachModifier(
            isTrackpadVisible: isTrackpadVisible,
            handedness: handedness,
            sensitivityGain: sensitivityGain
        ))
    }
    
    /// Registers this view as a snap-target for the ThumbReach floating cursor.
    func thumbReachTarget<ID: Hashable>(id: ID, action: @escaping () -> Void) -> some View {
        modifier(ThumbReachTargetModifier(id: id, action: action))
    }
}
