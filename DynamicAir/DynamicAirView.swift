import SwiftUI

struct DynamicAirView: View {
    @ObservedObject var state: DynamicAirState
    let onExpansionChanged: (Bool) -> Void

    @State private var isPlaying = false

    private var expanded: Bool { state.isExpanded }

    var body: some View {
        VStack(spacing: 13) {
            compactHeader

            if expanded {
                expandedContent
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            RoundedRectangle(cornerRadius: expanded ? 25 : 22, style: .continuous)
                .fill(.black.gradient)
                .overlay {
                    RoundedRectangle(cornerRadius: expanded ? 25 : 22, style: .continuous)
                        .stroke(.white.opacity(0.13), lineWidth: 1)
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: expanded ? 25 : 22, style: .continuous))
        .animation(.spring(response: 0.34, dampingFraction: 0.82), value: expanded)
        .onHover { hovering in
            setExpanded(hovering)
        }
        .onChange(of: expanded) { newValue in
            onExpansionChanged(newValue)
        }
        .frame(width: expanded ? 360 : 190, height: expanded ? 154 : 44)
    }

    private var compactHeader: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(Color.green)
                .frame(width: 7, height: 7)

            Text("DYNAMIC AIR")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .tracking(1.15)
                .foregroundStyle(.white.opacity(0.9))

            Spacer(minLength: 4)

            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(context.date, format: .dateTime.hour().minute())
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.8))
            }

            Image(systemName: expanded ? "chevron.up" : "chevron.down")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white.opacity(0.55))
        }
        .contentShape(Rectangle())
        .onTapGesture {
            setExpanded(!expanded)
        }
    }

    private var expandedContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.white.opacity(0.12))
                        .frame(width: 39, height: 39)
                    Image(systemName: "waveform")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Now Playing")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Your audio controls will live here")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.55))
                }

                Spacer()

                Button {
                    isPlaying.toggle()
                } label: {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 31, height: 31)
                        .background(.white, in: Circle())
                }
                .buttonStyle(.plain)
                .help(isPlaying ? "Pause" : "Play")
            }

            Rectangle()
                .fill(.white.opacity(0.12))
                .frame(height: 1)

            HStack {
                Label("Dynamic Air is running", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Spacer()
                Text("EARLY BUILD")
                    .tracking(0.8)
                    .foregroundStyle(.white.opacity(0.4))
            }
            .font(.system(size: 9, weight: .medium))
        }
    }

    private func setExpanded(_ value: Bool) {
        guard expanded != value else { return }
        state.isExpanded = value
    }
}
