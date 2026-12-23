import SwiftUI
import AppKit

@MainActor
struct DynamicAirView: View {
    @ObservedObject var state: DynamicAirState
    let onHoverChanged: (Bool) -> Void
    let onPinToggle: () -> Void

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
            RoundedRectangle(cornerRadius: expanded ? 25 : 23, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.10, green: 0.10, blue: 0.12), .black],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: expanded ? 25 : 23, style: .continuous)
                        .stroke(.white.opacity(0.14), lineWidth: 1)
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: expanded ? 25 : 23, style: .continuous))
        .shadow(color: .black.opacity(0.24), radius: 18, y: 7)
        .animation(.spring(response: 0.34, dampingFraction: 0.84), value: expanded)
        .onHover(perform: onHoverChanged)
        .frame(width: expanded ? 352 : 196, height: expanded ? 166 : 46)
        .accessibilityElement(children: .contain)
    }

    private var compactHeader: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(Color(red: 0.32, green: 0.88, blue: 0.58))
                .frame(width: 7, height: 7)
                .shadow(color: .green.opacity(0.55), radius: 5)

            Text("DYNAMIC AIR")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.92))

            Spacer(minLength: 4)

            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(context.date, format: .dateTime.hour().minute())
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.82))
            }

            Image(systemName: expanded ? "chevron.up" : "chevron.down")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white.opacity(0.55))
        }
        .contentShape(Rectangle())
        .onTapGesture {
            onPinToggle()
        }
        .help(state.isPinned ? "Unpin Dynamic Air" : "Pin Dynamic Air open")
        .accessibilityLabel("Dynamic Air. Click to pin or unpin the panel.")
    }

    private var expandedContent: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(.white.opacity(0.09))
                        .frame(width: 43, height: 43)
                    Image(systemName: "calendar")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(.white.opacity(0.9))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(Date.now.formatted(.dateTime.weekday(.wide)))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(Date.now.formatted(.dateTime.month(.wide).day().year()))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.56))
                }

                Spacer(minLength: 4)

                VStack(alignment: .trailing, spacing: 3) {
                    Text(Date.now, format: .dateTime.hour().minute())
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text("LOCAL TIME")
                        .font(.system(size: 8, weight: .bold))
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.42))
                }
            }

            Rectangle()
                .fill(.white.opacity(0.12))
                .frame(height: 1)

            HStack(spacing: 9) {
                actionButton("Calendar", systemImage: "calendar") {
                    openCalendar()
                }

                actionButton("Copy date", systemImage: "doc.on.doc") {
                    copyDate()
                }

                Spacer(minLength: 0)

                Button(action: onPinToggle) {
                    Image(systemName: state.isPinned ? "pin.slash" : "pin")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(state.isPinned ? .black : .white.opacity(0.82))
                        .frame(width: 29, height: 29)
                        .background(state.isPinned ? Color.white : Color.white.opacity(0.10), in: Circle())
                }
                .buttonStyle(.plain)
                .help(state.isPinned ? "Unpin panel" : "Keep panel open")
                .accessibilityLabel(state.isPinned ? "Unpin panel" : "Pin panel")
            }

            HStack(spacing: 5) {
                Circle()
                    .fill(Color.green)
                    .frame(width: 5, height: 5)
                Text(state.isPinned ? "PINNED OPEN" : "READY")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(.white.opacity(0.48))
                Spacer()
                Text("PRATHAM TECH")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(.white.opacity(0.34))
            }
        }
    }

    private func actionButton(
        _ title: String,
        systemImage: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.88))
                .padding(.horizontal, 10)
                .frame(height: 29)
                .background(.white.opacity(0.10), in: Capsule())
        }
        .buttonStyle(.plain)
        .help(title)
    }

    private func openCalendar() {
        let calendarURL = URL(fileURLWithPath: "/System/Applications/Calendar.app")
        NSWorkspace.shared.open(calendarURL)
    }

    private func copyDate() {
        let text = Date.now.formatted(
            .dateTime.weekday(.wide).month(.wide).day().year()
        )
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}
