import SwiftUI
import AppKit

@MainActor
struct DynamicAirView: View {
    @ObservedObject var state: DynamicAirState
    @ObservedObject var music: MusicActivity
    @ObservedObject var downloads: DownloadActivity
    @ObservedObject var alerts: AlertActivity
    @ObservedObject var notificationMirror: NotificationMirrorActivity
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
        .frame(width: expanded ? 410 : 178, height: expanded ? 270 : 38)
        .background(Color.clear)
        .animation(.spring(response: 0.38, dampingFraction: 0.82), value: expanded)
        .onHover(perform: onHoverChanged)
        .onChange(of: downloads.completedNotice) { name in
            guard !name.isEmpty else { return }
            alerts.add("Download complete", detail: name)
        }
    }

    private var compactIsland: some View {
        HStack(spacing: 9) {
            if state.isTimerRunning {
                Image(systemName: "timer").foregroundStyle(.green)
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    Text(clockString(state.remainingTime(at: context.date)))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .monospacedDigit().foregroundStyle(.white)
                }
            } else if let track = music.nowPlaying {
                Image(systemName: track.isPlaying ? "waveform" : "pause.fill")
                    .foregroundStyle(.green)
                Text(track.title)
                    .lineLimit(1)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white)
            } else {
                Image(systemName: "waveform")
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
        .font(.system(size: 12, weight: .semibold))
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
        VStack(spacing: 12) {
            islandHeader
            HStack(spacing: 5) {
                ForEach(DynamicAirState.Activity.allCases) { activity in
                    activityTab(activity)
                }
                Spacer(minLength: 0)
                Button(action: onPinToggle) {
                    Image(systemName: state.isPinned ? "pin.slash.fill" : "pin")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(state.isPinned ? .black : .white.opacity(0.75))
                        .frame(width: 28, height: 28)
                        .background(state.isPinned ? Color.white : Color.white.opacity(0.10), in: Circle())
                }
                .buttonStyle(.plain)
                .help(state.isPinned ? "Unpin island" : "Keep island open")
            }
            Group {
                switch state.selectedActivity {
                case .timer: timerActivity
                case .calendar: calendarActivity
                case .music: musicActivity
                case .downloads: downloadsActivity
                case .alerts: alertsActivity
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(15)
        .frame(width: 410, height: 270)
        .background {
            RoundedRectangle(cornerRadius: 27, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.075), .black, Color(white: 0.035)], startPoint: .topLeading, endPoint: .bottomTrailing))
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
            if activity == .music { music.refresh() }
            if activity == .downloads { downloads.scan() }
        } label: {
            Label(activity.rawValue, systemImage: activity.symbol)
                .labelStyle(.titleAndIcon)
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(state.selectedActivity == activity ? .black : .white.opacity(0.78))
                .padding(.horizontal, 7)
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
                            .monospacedDigit().foregroundStyle(.white)
                    }
                }
                Spacer()
                Button {
                    if state.isTimerRunning { state.pauseTimer() }
                    else if state.pausedTimerRemaining > 0 { state.startTimer() }
                    else { state.resetTimer(); state.startTimer() }
                } label: {
                    Image(systemName: state.isTimerRunning ? "pause.fill" : "play.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 35, height: 35).background(.white, in: Circle())
                }
                .buttonStyle(.plain)
                Button { state.resetTimer() } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 30, height: 30).background(.white.opacity(0.10), in: Circle())
                }
                .buttonStyle(.plain)
            }
            HStack(spacing: 7) {
                presetButton("1 min", seconds: 60)
                presetButton("5 min", seconds: 300)
                presetButton("10 min", seconds: 600)
                Spacer()
                Text(state.isTimerRunning ? "RUNNING" : (state.pausedTimerRemaining == 0 ? "COMPLETE" : "PAUSED"))
                    .font(.system(size: 8, weight: .bold)).tracking(1)
                    .foregroundStyle(state.isTimerRunning ? .green : .white.opacity(0.42))
            }
        }
    }

    private func presetButton(_ title: String, seconds: TimeInterval) -> some View {
        Button(title) { state.resetTimer(to: seconds); state.startTimer() }
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(.white.opacity(0.85))
            .padding(.horizontal, 9).frame(height: 24)
            .background(.white.opacity(0.09), in: Capsule())
            .buttonStyle(.plain)
    }

    private var calendarActivity: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Date.now.formatted(.dateTime.weekday(.wide)))
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(.white)
                Text(Date.now.formatted(.dateTime.month(.wide).day().year()))
                    .font(.system(size: 10)).foregroundStyle(.white.opacity(0.55))
                Button {
                    NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Calendar.app"))
                } label: {
                    Label("Open Calendar", systemImage: "arrow.up.right.square")
                        .font(.system(size: 9, weight: .semibold)).foregroundStyle(.white)
                }
                .buttonStyle(.plain).padding(.top, 4)
            }
            Spacer()
            Text(Date.now.formatted(.dateTime.day()))
                .font(.system(size: 42, weight: .light, design: .rounded))
                .foregroundStyle(.white.opacity(0.92))
        }
        .padding(.horizontal, 3)
    }

    private var musicActivity: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Group {
                    if let data = music.nowPlaying?.artworkData, let artwork = NSImage(data: data) {
                        Image(nsImage: artwork)
                            .resizable()
                            .scaledToFill()
                    } else {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(.white.opacity(0.10))
                            .overlay(Image(systemName: "music.note").font(.system(size: 19)).foregroundStyle(.white.opacity(0.8)))
                    }
                }
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 4) {
                    Text(music.nowPlaying?.title ?? "Nothing playing")
                        .font(.system(size: 12, weight: .semibold)).foregroundStyle(.white)
                        .lineLimit(1)
                    Text(music.nowPlaying.map { "\($0.artist) · \($0.appName)" } ?? music.statusMessage)
                        .font(.system(size: 9)).foregroundStyle(.white.opacity(0.55))
                        .lineLimit(1)
                }
                Spacer()
                Button { music.refresh() } label: {
                    Image(systemName: "arrow.clockwise").foregroundStyle(.white.opacity(0.7))
                }.buttonStyle(.plain).help("Refresh playback")
            }
            HStack(spacing: 25) {
                Spacer()
                Button(action: music.previous) {
                    Image(systemName: "backward.end.fill").font(.system(size: 15))
                }
                .buttonStyle(.plain)
                Button(action: music.playPause) {
                    Image(systemName: music.nowPlaying?.isPlaying == true ? "pause.fill" : "play.fill")
                        .font(.system(size: 14, weight: .bold)).foregroundStyle(.black)
                        .frame(width: 34, height: 34).background(.white, in: Circle())
                }
                .buttonStyle(.plain)
                Button(action: music.next) {
                    Image(systemName: "forward.end.fill").font(.system(size: 15))
                }
                .buttonStyle(.plain)
                Spacer()
            }
            .foregroundStyle(.white)
            Text("Controls Music.app or Spotify. macOS may ask you to allow automation.")
                .font(.system(size: 8)).foregroundStyle(.white.opacity(0.42))
                .lineLimit(2)
        }
    }

    private var downloadsActivity: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Download monitor").font(.system(size: 11, weight: .semibold)).foregroundStyle(.white)
                    Text(downloads.folderName).font(.system(size: 8)).foregroundStyle(.white.opacity(0.48))
                }
                Spacer()
                Button("Choose folder", action: downloads.chooseFolder)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9).frame(height: 25)
                    .background(.white.opacity(0.12), in: Capsule())
                    .buttonStyle(.plain)
            }
            if downloads.items.isEmpty {
                Text(downloads.message)
                    .font(.system(size: 10)).foregroundStyle(.white.opacity(0.55))
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
            } else {
                ForEach(downloads.items.prefix(4)) { item in
                    HStack(spacing: 7) {
                        Image(systemName: item.isInProgress ? "arrow.down.circle.fill" : "doc")
                            .foregroundStyle(item.isInProgress ? .green : .white.opacity(0.55))
                        Text(item.name).lineLimit(1)
                            .font(.system(size: 9, weight: .medium)).foregroundStyle(.white.opacity(0.9))
                        Spacer(minLength: 2)
                        Text(downloads.formatSize(item.size))
                            .font(.system(size: 8, design: .monospaced)).foregroundStyle(.white.opacity(0.5))
                    }
                }
            }
            Text("Tracks files in the selected folder. Some browsers use temporary file names.")
                .font(.system(size: 8)).foregroundStyle(.white.opacity(0.4))
                .lineLimit(2)
        }
    }

    private var alertsActivity: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Notification mirror")
                    .font(.system(size: 11, weight: .semibold)).foregroundStyle(.white)
                Spacer()
                Button(notificationMirror.isEnabled ? "Stop" : "Enable") {
                    notificationMirror.toggle()
                }
                .font(.system(size: 8, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
                .buttonStyle(.plain)
                Button("Clear") {
                    notificationMirror.clear()
                    alerts.clear()
                }
                .font(.system(size: 8, weight: .semibold)).foregroundStyle(.white.opacity(0.6))
                .buttonStyle(.plain)
            }
            Text(notificationMirror.statusMessage)
                .font(.system(size: 8)).foregroundStyle(.white.opacity(0.52)).lineLimit(2)
            if !notificationMirror.notifications.isEmpty {
                ForEach(notificationMirror.notifications.prefix(3)) { item in
                    HStack(alignment: .top, spacing: 7) {
                        Image(systemName: "bell.badge.fill").foregroundStyle(.green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title).font(.system(size: 9, weight: .semibold)).foregroundStyle(.white).lineLimit(1)
                            Text(item.body.isEmpty ? item.appIdentifier : item.body)
                                .font(.system(size: 8)).foregroundStyle(.white.opacity(0.55)).lineLimit(2)
                        }
                        Spacer(minLength: 2)
                        Text(item.receivedAt, style: .time)
                            .font(.system(size: 7)).foregroundStyle(.white.opacity(0.38))
                    }
                }
            } else if alerts.alerts.isEmpty {
                Text("No captured banners. Dynamic Air's own timer and download alerts remain available below.")
                    .font(.system(size: 8)).foregroundStyle(.white.opacity(0.45)).lineLimit(2)
            }
            ForEach(alerts.alerts.prefix(2)) { alert in
                HStack(spacing: 7) {
                    Image(systemName: "bell").foregroundStyle(.white.opacity(0.5))
                    Text(alert.title).font(.system(size: 8, weight: .medium)).foregroundStyle(.white.opacity(0.8))
                    Spacer()
                    Text(alert.date, style: .time).font(.system(size: 7)).foregroundStyle(.white.opacity(0.38))
                }
            }
            Text("Only currently visible banners are read. Requires Accessibility permission; no notification history is accessed.")
                .font(.system(size: 7)).foregroundStyle(.white.opacity(0.35)).lineLimit(2)
        }
    }

    private func clockString(_ interval: TimeInterval) -> String {
        let seconds = max(0, Int(interval.rounded(.up)))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}
