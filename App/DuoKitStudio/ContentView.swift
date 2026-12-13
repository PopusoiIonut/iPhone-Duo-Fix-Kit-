import SwiftUI
import DuoKit

public enum DuoModuleTab: String, CaseIterable, Identifiable {
    case foldSync = "FoldSync"
    case thumbReach = "ThumbReach"
    case pillarBox = "PillarBox+"
    case hingeActions = "HingeActions"
    case creaseShift = "CreaseShift"
    
    public var id: String { rawValue }
    
    public var iconName: String {
        switch self {
        case .foldSync: return "arrow.up.left.and.arrow.down.right"
        case .thumbReach: return "hand.point.up.left.fill"
        case .pillarBox: return "aspectratio.fill"
        case .hingeActions: return "angle"
        case .creaseShift: return "wand.and.stars"
        }
    }
}

public struct ContentView: View {
    @State private var selectedTab: DuoModuleTab = .foldSync
    @State private var simulatedMode: DuoDisplayMode = .unfoldedInner
    @State private var useNativeViewport: Bool = true
    
    public init() {}
    
    public var body: some View {
        VStack(spacing: 0) {
            // Top Studio Header & Viewport Switcher
            VStack(spacing: 8) {
                HStack {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 9, height: 9)
                        Text("DUOKIT STUDIO")
                            .font(.system(size: 13, weight: .black, design: .monospaced))
                            .foregroundColor(.white)
                    }
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            useNativeViewport.toggle()
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: useNativeViewport ? "viewfinder" : "iphone.gen3")
                                .font(.system(size: 10))
                            Text(useNativeViewport ? "NATIVE SCREEN" : "SIMULATED DUO")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(.black)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.cyan))
                    }
                }
                
                // Quick Viewport / Module Bar
                if !useNativeViewport {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(DuoDisplayMode.allCases) { mode in
                                Button(action: {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                        simulatedMode = mode
                                    }
                                }) {
                                    HStack(spacing: 4) {
                                        Image(systemName: mode.iconName)
                                            .font(.system(size: 9))
                                        Text(mode.rawValue.uppercased())
                                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    }
                                    .foregroundColor(simulatedMode == mode ? .black : .white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(simulatedMode == mode ? Color.orange : Color(white: 0.16)))
                                }
                            }
                        }
                    }
                }
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(DuoModuleTab.allCases) { tab in
                            Button(action: { selectedTab = tab }) {
                                HStack(spacing: 5) {
                                    Image(systemName: tab.iconName)
                                        .font(.system(size: 10))
                                    Text(tab.rawValue.uppercased())
                                        .font(.system(size: 10, weight: .heavy, design: .monospaced))
                                }
                                .foregroundColor(selectedTab == tab ? .black : .white.opacity(0.75))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 8).fill(selectedTab == tab ? Color.orange : Color(white: 0.14)))
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(red: 0.08, green: 0.09, blue: 0.11))
            .overlay(Divider().background(Color(white: 0.2)), alignment: .bottom)
            
            // Main Viewport Stage (either Native Screen or Scaled Simulated Duo Frame)
            GeometryReader { geo in
                ZStack {
                    Color(red: 0.04, green: 0.04, blue: 0.05).ignoresSafeArea()
                    
                    if useNativeViewport {
                        activeModuleView
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        let target = simulatedMode.simulatedViewportSize
                        let widthScale = (geo.size.width - 24) / target.width
                        let heightScale = (geo.size.height - 24) / target.height
                        let scale = min(1.0, min(widthScale, heightScale))
                        
                        activeModuleView
                            .frame(width: target.width, height: target.height)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18)
                                    .stroke(Color.orange.opacity(0.65), lineWidth: 2)
                            )
                            .scaleEffect(scale)
                    }
                }
            }
        }
        .background(Color.black.ignoresSafeArea())
    }
    
    @ViewBuilder
    private var activeModuleView: some View {
        switch selectedTab {
        case .foldSync:
            FoldSyncDemoView()
        case .thumbReach:
            ThumbReachDemoView()
        case .pillarBox:
            PillarBoxDemoView()
        case .hingeActions:
            HingeActionsDemoView()
        case .creaseShift:
            CreaseShiftDemoView()
        }
    }
}

// MARK: - 1. FoldSync Demo
private struct FoldSyncDemoView: View {
    @StateObject private var syncState = FoldSyncState<Int>(initialAnchor: 1, initialSelection: 1)
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ANCHOR #\(syncState.anchorID ?? 1) PRESERVED")
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .foregroundColor(.orange)
                    Text("Layout: \(syncState.isUnfolded ? "7.6\" 2-Column Unfolded" : "5.4\" Single-Column") · Resizes: \(syncState.transitionCount)")
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundColor(.white.opacity(0.65))
                }
                Spacer()
            }
            .padding(10)
            .background(Color(white: 0.1))
            
            FoldSyncScrollView(state: syncState) { profile in
                let columns = profile.isUnfoldedCanvas
                    ? [GridItem(.flexible()), GridItem(.flexible())]
                    : [GridItem(.flexible())]
                
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(1...50, id: \.self) { idx in
                        Button(action: {
                            syncState.anchorID = idx
                            syncState.selectedItemID = idx
                        }) {
                            HStack {
                                Text(String(format: "#%02d", idx))
                                    .font(.system(size: 13, weight: .black, design: .monospaced))
                                    .foregroundColor(.orange)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Telemetry Card \(idx)")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(.white)
                                    Text("Scroll anywhere, then flip Outer ↔ Inner above.")
                                        .font(.system(size: 9))
                                        .foregroundColor(.white.opacity(0.6))
                                }
                                Spacer()
                            }
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(syncState.selectedItemID == idx ? Color.orange.opacity(0.2) : Color(white: 0.13))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(syncState.selectedItemID == idx ? Color.orange : Color(white: 0.22), lineWidth: 1)
                                    )
                            )
                        }
                        .id(idx)
                    }
                }
                .padding(12)
            }
        }
        .background(Color(red: 0.05, green: 0.06, blue: 0.08))
    }
}

// MARK: - 2. ThumbReach Demo
private struct ThumbReachDemoView: View {
    @State private var isPadVisible: Bool = true
    @State private var handedness: ThumbReachHandedness = .rightHand
    @State private var lastTriggeredLabel: String = "Drag floating pad & tap to hit any corner"
    @State private var hitCount: Int = 0
    
    var body: some View {
        VStack {
            HStack {
                targetButton(id: "topLeft", title: "TOP LEFT MENU", color: .cyan)
                Spacer()
                targetButton(id: "topRight", title: "TOP RIGHT SAVE", color: .orange)
            }
            .padding(16)
            
            Spacer()
            
            VStack(spacing: 10) {
                Image(systemName: "hand.point.up.left.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.orange)
                Text(lastTriggeredLabel)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                Text("REMOTE TAPS TRIGGERED: \(hitCount)")
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundColor(.cyan)
                
                Picker("Handedness", selection: $handedness) {
                    ForEach(ThumbReachHandedness.allCases) { hand in
                        Text(hand.rawValue).tag(hand)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 240)
            }
            .padding()
            
            Spacer()
            
            HStack {
                targetButton(id: "midLeft", title: "FILTER", color: .green)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 80)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.05, green: 0.06, blue: 0.08))
        .thumbReachable(isTrackpadVisible: $isPadVisible, handedness: handedness)
    }
    
    private func targetButton(id: String, title: String, color: Color) -> some View {
        Button(action: {
            hitCount += 1
            lastTriggeredLabel = "Triggered: \(title)"
        }) {
            Text(title)
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundColor(.black)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 8).fill(color))
        }
        .thumbReachTarget(id: id) {
            hitCount += 1
            lastTriggeredLabel = "Cursor Activated: \(title)"
        }
    }
}

// MARK: - 3. PillarBox+ Demo
private struct PillarBoxDemoView: View {
    @State private var scrubProgress: Double = 0.35
    @State private var volumeTrim: Double = 0.78
    @State private var isPlaying: Bool = true
    
    var body: some View {
        PillarBoxContainer(targetAspectRatio: 16.0 / 9.0, minimumActiveMargin: 44) {
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.09, green: 0.14, blue: 0.24), Color(red: 0.04, green: 0.05, blue: 0.09)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                
                VStack(spacing: 8) {
                    Image(systemName: isPlaying ? "play.rectangle.fill" : "pause.rectangle.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.orange)
                    Text("16:9 CINEMA STAGE")
                        .font(.system(size: 13, weight: .black, design: .monospaced))
                        .foregroundColor(.white)
                    Text("Switch to Simulated Inner 7.6\" (4:3) to see top/bottom dead bars turn into active controls.")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.65))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
            }
        } marginWidget: { slot, _ in
            if slot == .leadingOrTop {
                HStack {
                    Text("PILLARBOX+ TELEMETRY MARGIN")
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .foregroundColor(.cyan)
                    Spacer()
                    Text("VOL \(Int(volumeTrim * 100))% · TC 00:01:42")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.8))
                }
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(red: 0.09, green: 0.1, blue: 0.13))
            } else {
                HStack(spacing: 12) {
                    Button(action: { isPlaying.toggle() }) {
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .foregroundColor(.orange)
                    }
                    Slider(value: $scrubProgress)
                        .tint(.orange)
                    Slider(value: $volumeTrim)
                        .frame(width: 90)
                        .tint(.cyan)
                }
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(red: 0.09, green: 0.1, blue: 0.13))
            }
        }
    }
}

// MARK: - 4. HingeActions Demo
private struct HingeActionsDemoView: View {
    @StateObject private var tracker = DuoPostureTracker.shared
    @StateObject private var engine = HingeActionsEngine(debounceInterval: 0.15, initialAngle: 180)
    @State private var sliderAngle: Double = 180
    
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                // Live Zone Card (Turns Red OLED mode when in Nightstand!)
                VStack(spacing: 6) {
                    Text(engine.activeZone.rawValue.uppercased())
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .foregroundColor(engine.activeZone == .nightstand ? .red : .cyan)
                    
                    if engine.activeZone == .nightstand {
                        Text(Date(), style: .time)
                            .font(.system(size: 38, weight: .bold, design: .monospaced))
                            .foregroundColor(.red)
                    }
                    
                    Text("ACTIVE MACRO: \(engine.macroName(for: engine.activeZone))")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(engine.activeZone == .nightstand ? Color.black : Color(white: 0.12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(engine.activeZone == .nightstand ? Color.red.opacity(0.6) : Color.cyan.opacity(0.4), lineWidth: 1)
                        )
                )
                
                // Simulated Angle Slider + CoreMotion Switch
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("HINGE ANGLE: \(Int(sliderAngle))°")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(.orange)
                        Spacer()
                        Button(action: {
                            if tracker.isLiveSensorActive {
                                tracker.stopLiveSensors()
                            } else {
                                tracker.startLiveSensors()
                            }
                        }) {
                            Text(tracker.isLiveSensorActive ? "GYRO LIVE" : "USE LIVE GYRO")
                                .font(.system(size: 9, weight: .black, design: .monospaced))
                                .foregroundColor(.black)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(tracker.isLiveSensorActive ? Color.green : Color.orange))
                        }
                    }
                    
                    Slider(value: $sliderAngle, in: 0...180)
                        .tint(.orange)
                        .onChange(of: sliderAngle) { _, newVal in
                            tracker.setSimulatedAngle(newVal)
                            engine.evaluateAngle(newVal, immediate: true)
                        }
                    
                    Button(action: { engine.triggerQuickSnap() }) {
                        Label("TRIGGER QUICK-SNAP MACRO", systemImage: "bolt.fill")
                            .font(.system(size: 11, weight: .black, design: .monospaced))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.orange))
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(white: 0.11)))
                
                // Macro Log
                VStack(alignment: .leading, spacing: 6) {
                    Text("RECENT MACRO TRIGGERS")
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .foregroundColor(.white.opacity(0.6))
                    
                    if engine.eventLog.isEmpty {
                        Text("Move the hinge slider across angle zones to test posture triggers.")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.45))
                    } else {
                        ForEach(engine.eventLog) { item in
                            HStack {
                                Text("\(Int(item.angleDegrees))°")
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .foregroundColor(.orange)
                                    .frame(width: 34, alignment: .leading)
                                Text(item.macroTitle)
                                    .font(.system(size: 11))
                                    .foregroundColor(.white)
                                Spacer()
                                Text(item.timestamp, style: .time)
                                    .font(.system(size: 9, design: .monospaced))
                                    .foregroundColor(.white.opacity(0.5))
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(white: 0.11)))
            }
            .padding(14)
        }
        .onChange(of: tracker.hingeAngleDegrees) { _, newAngle in
            if tracker.isLiveSensorActive {
                sliderAngle = newAngle
                engine.evaluateAngle(newAngle)
            }
        }
    }
}

// MARK: - 5. CreaseShift Demo
private struct CreaseShiftDemoView: View {
    @State private var isEnabled: Bool = true
    @State private var surfaceTone: CreaseSurfaceTone = .lightUI
    @State private var bandWidth: Double = 30
    @State private var intensity: Double = 0.65
    
    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                (surfaceTone == .darkUI ? Color(white: 0.16) : Color(white: 0.94))
                
                HStack(spacing: 24) {
                    VStack(spacing: 6) {
                        Text("LEFT DISPLAY")
                            .font(.system(size: 11, weight: .black, design: .monospaced))
                        Text("Uniform surface test")
                            .font(.system(size: 11))
                            .opacity(0.7)
                    }
                    
                    VStack(spacing: 6) {
                        Text("RIGHT DISPLAY")
                            .font(.system(size: 11, weight: .black, design: .monospaced))
                        Text("Crease band: \(Int(bandWidth))pt")
                            .font(.system(size: 11))
                            .opacity(0.7)
                    }
                }
                .foregroundColor(surfaceTone == .darkUI ? .white : .black)
            }
            .frame(maxHeight: .infinity)
            .creaseShift(
                axis: .vertical,
                bandWidth: bandWidth,
                intensity: intensity,
                surfaceTone: surfaceTone,
                isEnabled: isEnabled
            )
            
            VStack(spacing: 10) {
                HStack {
                    Toggle("CreaseShift Active", isOn: $isEnabled)
                        .font(.system(size: 12, weight: .bold))
                        .tint(.orange)
                }
                
                Picker("Surface", selection: $surfaceTone) {
                    ForEach(CreaseSurfaceTone.allCases) { tone in
                        Text(tone.rawValue).tag(tone)
                    }
                }
                .pickerStyle(.segmented)
                
                HStack {
                    Text("Band: \(Int(bandWidth))pt")
                        .font(.system(size: 10, design: .monospaced))
                        .frame(width: 72, alignment: .leading)
                    Slider(value: $bandWidth, in: 12...56)
                        .tint(.orange)
                }
                
                HStack {
                    Text("Intensity: \(Int(intensity * 100))%")
                        .font(.system(size: 10, design: .monospaced))
                        .frame(width: 88, alignment: .leading)
                    Slider(value: $intensity, in: 0.1...1.0)
                        .tint(.cyan)
                }
            }
            .padding(14)
            .background(Color(red: 0.08, green: 0.09, blue: 0.11))
        }
    }
}
