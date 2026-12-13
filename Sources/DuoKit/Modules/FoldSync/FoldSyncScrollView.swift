import SwiftUI
import Combine

/// Observable continuity state preserved across foldable outer <-> inner viewport transitions.
@MainActor
public final class FoldSyncState<ItemID: Hashable>: ObservableObject {
    @Published public var anchorID: ItemID?
    @Published public var selectedItemID: ItemID?
    @Published public var isUnfolded: Bool = false
    @Published public var transitionCount: Int = 0
    @Published public var lastViewportSize: CGSize = .zero
    
    public init(initialAnchor: ItemID? = nil, initialSelection: ItemID? = nil) {
        self.anchorID = initialAnchor
        self.selectedItemID = initialSelection
    }
    
    /// Updates stored geometry and returns `true` when a meaningful form-factor resize occurred.
    @discardableResult
    public func handleGeometryChange(to newSize: CGSize) -> Bool {
        guard newSize.width > 0, newSize.height > 0 else { return false }
        let profile = DuoGeometryProfile(containerSize: newSize)
        
        if lastViewportSize == .zero {
            lastViewportSize = newSize
            isUnfolded = profile.isUnfoldedCanvas
            return false
        }
        
        let widthDelta = abs(newSize.width - lastViewportSize.width)
        let heightDelta = abs(newSize.height - lastViewportSize.height)
        
        if widthDelta > 24 || heightDelta > 24 {
            lastViewportSize = newSize
            isUnfolded = profile.isUnfoldedCanvas
            transitionCount += 1
            return true
        }
        return false
    }
}

/// Drop-in ScrollView wrapper preserving scroll position and item focus across Duo fold transitions.
public struct FoldSyncScrollView<ItemID: Hashable, Content: View>: View {
    @ObservedObject public var state: FoldSyncState<ItemID>
    public let showsIndicators: Bool
    public let content: (DuoGeometryProfile) -> Content
    
    public init(
        state: FoldSyncState<ItemID>,
        showsIndicators: Bool = true,
        @ViewBuilder content: @escaping (DuoGeometryProfile) -> Content
    ) {
        self.state = state
        self.showsIndicators = showsIndicators
        self.content = content
    }
    
    public var body: some View {
        GeometryReader { geo in
            let profile = DuoGeometryProfile(containerSize: geo.size)
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: showsIndicators) {
                    content(profile)
                        .scrollTargetLayout()
                }
                .scrollPosition(id: $state.anchorID, anchor: .top)
                .onChange(of: geo.size) { _, newSize in
                    let preservedAnchor = state.anchorID ?? state.selectedItemID
                    if state.handleGeometryChange(to: newSize), let target = preservedAnchor {
                        DispatchQueue.main.async {
                            withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                                proxy.scrollTo(target, anchor: .center)
                            }
                        }
                    }
                }
            }
        }
    }
}
