import SwiftUI

/// Surface background tone used to compute inverse optical crease compensation.
public enum CreaseSurfaceTone: String, CaseIterable, Identifiable, Sendable {
    case darkUI = "Dark Canvas"
    case lightUI = "Light Canvas"
    
    public var id: String { rawValue }
}

/// Subtle optical gradient compensation band aligned over the center fold seam to soften ambient specular crease contrast.
public struct CreaseShiftModifier: ViewModifier {
    public let axis: DuoHingeAxis
    public let bandWidth: CGFloat
    public let intensity: Double
    public let surfaceTone: CreaseSurfaceTone
    public let isEnabled: Bool
    
    public init(
        axis: DuoHingeAxis = .vertical,
        bandWidth: CGFloat = 28,
        intensity: Double = 0.55,
        surfaceTone: CreaseSurfaceTone = .darkUI,
        isEnabled: Bool = true
    ) {
        self.axis = axis
        self.bandWidth = bandWidth
        self.intensity = intensity
        self.surfaceTone = surfaceTone
        self.isEnabled = isEnabled
    }
    
    public func body(content: Content) -> some View {
        ZStack {
            content
            
            if isEnabled {
                compensationOverlay
                    .allowsHitTesting(false)
            }
        }
    }
    
    @ViewBuilder
    private var compensationOverlay: some View {
        let clampedIntensity = min(1.0, max(0.0, intensity))
        let peakAlpha = surfaceTone == .darkUI ? (0.14 * clampedIntensity) : (0.11 * clampedIntensity)
        let edgeAlpha = 0.0
        
        // Center inverse-luminance feather cancels out light reflection along the physical fold dip
        let bandColor = surfaceTone == .darkUI ? Color.black : Color.white
        let innerFeatherColor = surfaceTone == .darkUI ? Color(white: 0.14) : Color(white: 0.94)
        
        let stops: [Gradient.Stop] = [
            .init(color: bandColor.opacity(edgeAlpha), location: 0.0),
            .init(color: innerFeatherColor.opacity(peakAlpha * 0.45), location: 0.28),
            .init(color: bandColor.opacity(peakAlpha), location: 0.50),
            .init(color: innerFeatherColor.opacity(peakAlpha * 0.45), location: 0.72),
            .init(color: bandColor.opacity(edgeAlpha), location: 1.0)
        ]
        
        if axis == .vertical {
            Rectangle()
                .fill(LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing))
                .frame(width: bandWidth)
                .frame(maxHeight: .infinity)
        } else {
            Rectangle()
                .fill(LinearGradient(stops: stops, startPoint: .top, endPoint: .bottom))
                .frame(height: bandWidth)
                .frame(maxWidth: .infinity)
        }
    }
}

public extension View {
    /// Applies CreaseShift optical luminance compensation centered along the foldable hinge seam.
    func creaseShift(
        axis: DuoHingeAxis = .vertical,
        bandWidth: CGFloat = 28,
        intensity: Double = 0.55,
        surfaceTone: CreaseSurfaceTone = .darkUI,
        isEnabled: Bool = true
    ) -> some View {
        modifier(CreaseShiftModifier(
            axis: axis,
            bandWidth: bandWidth,
            intensity: intensity,
            surfaceTone: surfaceTone,
            isEnabled: isEnabled
        ))
    }
}
