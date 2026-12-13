# DuoKit

> **Open-Source Foldable & Dual-Screen UI Toolkit for iOS 17+**  
> Built by **BitForge Labs** ([bitforge-labs.co.uk](https://bitforge-labs.co.uk))

`DuoKit` is a zero-dependency Swift Package providing five drop-in SwiftUI & CoreMotion modules engineered to solve the everyday UX ergonomics gaps of foldable iPhone hardware (such as the 5.4" outer → 7.6" 4:3 inner form factor):

1. **`FoldSync`** — Preserves exact scroll anchors and selection state across outer ↔ inner viewport resize transitions.
2. **`ThumbReach`** — Edge-activated floating thumb trackpad + magnetic virtual precision cursor for effortless one-handed corner reach on 7.6" screens.
3. **`PillarBox+`** — Converts 4:3 letterbox / pillarbox dead bars around 16:9 media into active micro-dashboards (scrubbers, volume, quick controls).
4. **`HingeActions`** — Debounced posture-to-macro engine mapping hinge angles (`35°` nightstand, `90°` desk split, Quick-Snap) + Shortcuts `AppIntents`.
5. **`CreaseShift`** — Optical inverse-luminance gradient overlay aligned along the center hinge axis to reduce fold-seam glare and contrast.

---

## Installation (Swift Package Manager)

Add `DuoKit` in Xcode (**File → Add Package Dependencies…**) or in `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/PopusoiIonut/iPhone-Duo-Fix-Kit-.git", from: "1.0.0")
]
```

---

## Quick Usage

### 1. `FoldSyncScrollView`
```swift
import DuoKit

struct FeedView: View {
    @StateObject private var syncState = FoldSyncState<Int>(initialAnchor: 1)

    var body: some View {
        FoldSyncScrollView(state: syncState) { profile in
            LazyVStack(spacing: 12) {
                ForEach(1...50, id: \.self) { index in
                    RowView(index: index, isWide: profile.isUnfoldedCanvas)
                        .id(index)
                }
            }
        }
    }
}
```

### 2. `.thumbReachable()` & `.thumbReachTarget()`
```swift
@State private var showPad = false

MyCanvasView()
    .thumbReachable(isTrackpadVisible: $showPad, handedness: .rightHand)
```

### 3. `PillarBoxContainer`
```swift
PillarBoxContainer(targetAspectRatio: 16.0 / 9.0) {
    MySixteenByNineVideoPlayer()
} marginWidget: { slot, size in
    MarginControlsBar(slot: slot, availableSize: size)
}
```

### 4. `HingeActionsEngine` & `.creaseShift()`
```swift
let engine = HingeActionsEngine()
engine.evaluateAngle(35.0) // Triggers .nightstand macro

MyContentView()
    .creaseShift(axis: .vertical, bandWidth: 28, intensity: 0.55)
```

---

## Interactive Companion App (`App/DuoKitStudio`)

Generate and open the interactive showcase & testing app using XcodeGen:

```bash
cd App
xcodegen generate
open DuoKitStudio.xcodeproj
```

## License

MIT License — Copyright (c) 2026 BitForge Labs
