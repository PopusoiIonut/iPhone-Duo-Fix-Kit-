import SwiftUI

/// Margin slot position relative to the primary centered stage.
public enum PillarBoxMarginSlot: Sendable {
    case leadingOrTop
    case trailingOrBottom
}

/// Adaptive container that repurposes 4:3 letterbox / pillarbox dead space into live micro-dashboards.
public struct PillarBoxContainer<StageContent: View, MarginWidget: View>: View {
    public let targetAspectRatio: CGFloat
    public let minimumActiveMargin: CGFloat
    public let stageContent: () -> StageContent
    public let marginWidget: (PillarBoxMarginSlot, CGSize) -> MarginWidget
    
    public init(
        targetAspectRatio: CGFloat = 16.0 / 9.0,
        minimumActiveMargin: CGFloat = 56,
        @ViewBuilder stageContent: @escaping () -> StageContent,
        @ViewBuilder marginWidget: @escaping (PillarBoxMarginSlot, CGSize) -> MarginWidget
    ) {
        self.targetAspectRatio = targetAspectRatio
        self.minimumActiveMargin = minimumActiveMargin
        self.stageContent = stageContent
        self.marginWidget = marginWidget
    }
    
    public var body: some View {
        GeometryReader { geo in
            let profile = DuoGeometryProfile(containerSize: geo.size)
            let margins = profile.deadMarginSize(fittingContentAspect: targetAspectRatio)
            
            ZStack {
                Color.black
                
                if margins.verticalMargin >= minimumActiveMargin {
                    let slotSize = CGSize(width: geo.size.width, height: margins.verticalMargin)
                    // Unfolded 4:3 passport display with top & bottom letterbox active docks
                    VStack(spacing: 0) {
                        marginWidget(.leadingOrTop, slotSize)
                            .frame(width: slotSize.width, height: slotSize.height)
                        
                        stageContent()
                            .frame(width: geo.size.width, height: max(120, geo.size.width / targetAspectRatio))
                            .clipped()
                        
                        marginWidget(.trailingOrBottom, slotSize)
                            .frame(width: slotSize.width, height: slotSize.height)
                    }
                } else if margins.horizontalMargin >= minimumActiveMargin {
                    let slotSize = CGSize(width: margins.horizontalMargin, height: geo.size.height)
                    // Wide container with left & right pillarbox active docks
                    HStack(spacing: 0) {
                        marginWidget(.leadingOrTop, slotSize)
                            .frame(width: slotSize.width, height: slotSize.height)
                        
                        stageContent()
                            .frame(width: max(160, geo.size.height * targetAspectRatio), height: geo.size.height)
                            .clipped()
                        
                        marginWidget(.trailingOrBottom, slotSize)
                            .frame(width: slotSize.width, height: slotSize.height)
                    }
                } else {
                    // Tight fit or compact slab -> clean full-bleed stage
                    stageContent()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
    }
}
