import SwiftUI
import AppKit

@MainActor
struct DynamicAirView: View {
    @ObservedObject var state: DynamicAirState
    let onHoverChanged: (Bool) -> Void
    let onExpansionToggle: () -> Void
    let onPinToggle: () -> Void

    private var expanded: Bool { state.isExpanded }

    var body: some View {
        ZStack {
            if expanded {
                expandedIsland
                    .transition(.asymmetric(insertion: .scale(scale: 0.92, anchor: .top).combined(with: .opacity), removal: .scale(scale: 0.96, anchor: .top).combined(with: .opacity)))
            } else {
                compactIsland
                    .transition(.scale(scale: 0.88, anchor: .top).combined(with: .opacity))
            }
        }
        .frame(width: expanded ? 390 : 178, height: expanded ? 224 : 38)
        .background(Color.clear)
        .animation(.spring(response: 0.38, dampingFraction: 0.82), value: expanded)
        .onHover(perform: onHoverChanged)
    }

    private var compactIsland: some View {
        HStack(spacing: 9) {
            if state.isTimerRunning {
                Image(systemName: "timer")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.green)
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    Text(clockString(state.remainingTime(at: context.date)))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }
            } else {
                Image(systemName: "waveform")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                Text("DYNAMIC AIR")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .tracking(1.1)
                    .foregroundStyle(.white.opacity(0.92))
            }
            Spacer(minLength: 2)
            Circle()
                .fill(state.isPinned ? Color.green : Color.white.opacity(0.5))
                .frame(width: 5, height: 5)
        }
        .padding(.horizontal, 14)
        .frame(width: 178, height: 38)
        .background(Color.black, in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.09), lineWidth: 1))
        .contentShape(Capsule())
        .onTapGesture(perform: onExpansionToggle)
        .help("Expand Dynamic Air")
        .accessibilityLabel("Dynamic Air island. Activate to expand.")
    }

    private var expandedIsland: some View {
        VStack(spacing: 14) {
            islandHeader

            HStack(spacing: 7) {
                ForEach(DynamicAirState.Activity.allCases) { activity in
                    activityTab(activity)
                }
                Spacer()
                Button(action: onPinToggle) {
                    Image(systemName: state.isPinned ? "pin.slash.fill" : "pin")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(state.isPinned ? .black : .white.opacity(0.75))
                        .frame(width: 29, height: 29)
                        .background(state.isPinned ? Color.white : Color.white.opacity(0.10), in: Circle())
                }
                .buttonStyle(.plain)
                .help(state.isPinned ? "Unpin island" : "Keep island open")
            }

            Group {
                switch state.selectedActivity {
                case .timer:
                    timerActivity
                case .calendar:
                    calendarActivity
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(16)
        .frame(width: 390, height: 224)
        .background {
            RoundedRectangle(cornerRadius: 27, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(white: 0.075), .black, Color(white: 0.035)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 27, style: .continuous)
                        .stroke(.white.opacity(0.13), lineWidth: 1)
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: 27, style: .continuous))
        .shadow(color: .black.opacity(0.32), radius: 20, y: 9)
    }

    private var islandHeader: some View {
        HStack(spacing: 9) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(.white.opacity(0.10))
                    .frame(width: 34, height: 34)
                Image(systemName: state.selectedActivity.symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Dynamic Air")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                Text("LIVE ACTIVITIES")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.42))
            }
            Spacer()
            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(context.date, format: .dateTime.hour().minute())
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
    }

    private func activityTab(_ activity: DynamicAirState.Activity) -> some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                state.selectedActivity = activity
            }
        } label: {
            Label(activity.rawValue, systemImage: activity.symbol)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(state.selectedActivity == activity ? .black : .white.opacity(0.78))
                .padding(.horizontal, 10)
                .frame(height: 27)
                .background(state.selectedActivity == activity ? Color.white : Color.white.opacity(0.09), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var timerActivity: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Focus timer")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.72))
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text(clockString(state.remainingTime(at: context.date)))
                            .font(.system(size: 29, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .onChange(of: context.date) { date in
                                state.synchroniseTimer(at: date)
                            }
                    }
                }
                Spacer()
                Button {
                    if state.isTimerRunning {
                        state.pauseTimer()
                    } else if state.pausedTimerRemaining > 0 {
                        state.startTimer()
                    } else {
                        state.resetTimer()
                        state.startTimer()
                    }
                } label: {
                    Image(systemName: state.isTimerRunning ? "pause.fill" : "play.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 35, height: 35)
                        .background(.white, in: Circle())
                }
                .buttonStyle(.plain)
                .help(state.isTimerRunning ? "Pause timer" : "Start timer")
                Button {
                    state.resetTimer()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 30, height: 30)
                        .background(.white.opacity(0.10), in: Circle())
                }
                .buttonStyle(.plain)
                .help("Reset timer")
            }
            HStack(spacing: 7) {
                presetButton("1 min", seconds: 60)
                presetButton("5 min", seconds: 300)
                presetButton("10 min", seconds: 600)
                Spacer()
                Text(state.isTimerRunning ? "RUNNING" : (state.pausedTimerRemaining == 0 ? "COMPLETE" : "PAUSED"))
                    .font(.system(size: 8, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(state.isTimerRunning ? .green : .white.opacity(0.42))
            }
        }
    }

    private func presetButton(_ title: String, seconds: TimeInterval) -> some View {
        Button(title) {
            state.resetTimer(to: seconds)
            state.startTimer()
        }
        .font(.system(size: 9, weight: .semibold))
        .foregroundStyle(.white.opacity(0.85))
        .padding(.horizontal, 9)
        .frame(height: 24)
        .background(.white.opacity(0.09), in: Capsule())
        .buttonStyle(.plain)
    }

    private var calendarActivity: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Date.now.formatted(.dateTime.weekday(.wide)))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                Text(Date.now.formatted(.dateTime.month(.wide).day().year()))
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.55))
                Button {
                    NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Calendar.app"))
                } label: {
                    Label("Open Calendar", systemImage: "arrow.up.right.square")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            Spacer()
            Text(Date.now.formatted(.dateTime.day()))
                .font(.system(size: 42, weight: .light, design: .rounded))
                .foregroundStyle(.white.opacity(0.92))
        }
        .padding(.horizontal, 3)
    }

    private func clockString(_ interval: TimeInterval) -> String {
        let seconds = max(0, Int(interval.rounded(.up)))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}
