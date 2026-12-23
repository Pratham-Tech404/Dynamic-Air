import AppKit
import Combine
import Foundation
import UserNotifications

struct NowPlaying: Equatable {
    var appName: String
    var title: String
    var artist: String
    var album: String
    var isPlaying: Bool
    var artworkData: Data? = nil
}

@MainActor
final class MusicActivity: ObservableObject {
    @Published private(set) var nowPlaying: NowPlaying?
    @Published private(set) var statusMessage = "Starting MediaRemote helper…"

    private var pollTimer: Timer?
    private let mediaRemoteAdapter = MediaRemoteAdapterClient()

    init() {
        mediaRemoteAdapter.onUpdate = { [weak self] result in
            guard let self else { return }
            if let result {
                self.nowPlaying = result
                self.statusMessage = "MediaRemote · \(result.appName)"
            } else {
                self.queryFallback()
            }
        }
        mediaRemoteAdapter.onStatus = { [weak self] message in
            self?.statusMessage = message
        }

        mediaRemoteAdapter.start()
        if !mediaRemoteAdapter.isRunning { queryFallback() }

        pollTimer = Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.mediaRemoteAdapter.start()
                if !self.mediaRemoteAdapter.isRunning { self.queryFallback() }
            }
        }
    }

    func refresh() {
        mediaRemoteAdapter.start()
        if !mediaRemoteAdapter.isRunning { queryFallback() }
    }

    func playPause() { send(command: "playpause") }
    func next() { send(command: "next track") }
    func previous() { send(command: "previous track") }

    private func send(command: String) {
        let app = nowPlaying?.appName ?? "Music"
        guard app == "Music" || app == "Spotify" else {
            statusMessage = "Playback controls are available for Music and Spotify."
            return
        }
        runAppleScript("tell application \"\(app)\" to \(command)") { [weak self] _ in
            self?.refresh()
        }
    }

    private func queryFallback() {
        query(app: "Music") { [weak self] result in
            guard let self else { return }
            if let result {
                self.nowPlaying = result
                self.statusMessage = "Connected to Music · fallback"
                return
            }
            self.query(app: "Spotify") { [weak self] result in
                guard let self else { return }
                self.nowPlaying = result
                self.statusMessage = result == nil
                    ? "No player detected. Helper or Music/Spotify can provide playback."
                    : "Connected to Spotify · fallback"
            }
        }
    }

    private func query(app: String, completion: @escaping (NowPlaying?) -> Void) {
        let script = """
        if application "\(app)" is running then
            tell application "\(app)"
                try
                    set playbackState to (player state as string)
                    set trackName to name of current track
                    set trackArtist to artist of current track
                    set trackAlbum to album of current track
                    return playbackState & "¦" & trackName & "¦" & trackArtist & "¦" & trackAlbum
                on error
                    return "EMPTY"
                end try
            end tell
        else
            return "NOT_RUNNING"
        end if
        """
        runAppleScript(script) { output in
            guard let output, output != "EMPTY", output != "NOT_RUNNING" else {
                completion(nil)
                return
            }
            let parts = output.components(separatedBy: "¦")
            guard parts.count >= 4 else {
                completion(nil)
                return
            }
            completion(NowPlaying(
                appName: app,
                title: parts[1],
                artist: parts[2],
                album: parts[3],
                isPlaying: parts[0].lowercased() == "playing"
            ))
        }
    }

    private func runAppleScript(_ source: String, completion: @escaping (String?) -> Void) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", source]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        process.terminationHandler = { process in
            let data = output.fileHandleForReading.readDataToEndOfFile()
            let string = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            DispatchQueue.main.async {
                completion(process.terminationStatus == 0 ? string : nil)
            }
        }
        do {
            try process.run()
        } catch {
            completion(nil)
        }
    }
}

struct DownloadItem: Identifiable, Equatable {
    let id: String
    let name: String
    let size: Int64
    let isInProgress: Bool
    let modified: Date
}

@MainActor
final class DownloadActivity: ObservableObject {
    @Published private(set) var items: [DownloadItem] = []
    @Published private(set) var folderName = "No folder selected"
    @Published private(set) var permissionGranted = false
    @Published private(set) var message = "Choose a folder to monitor downloads."
    @Published private(set) var completedNotice = ""

    private var folderURL: URL?
    private var timer: Timer?
    private var previousSizes: [String: Int64] = [:]
    private var knownFiles = Set<String>()
    private var growingFiles = Set<String>()

    init() {
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.scan() }
        }
    }

    func chooseFolder() {
        let picker = NSOpenPanel()
        picker.title = "Choose your downloads folder"
        picker.message = "Dynamic Air can track files in this folder while it is running."
        picker.prompt = "Monitor Folder"
        picker.canChooseFiles = false
        picker.canChooseDirectories = true
        picker.allowsMultipleSelection = false
        guard picker.runModal() == .OK, let url = picker.url else { return }

        folderURL = url
        folderName = url.lastPathComponent
        permissionGranted = true
        UserDefaults.standard.set(url.path, forKey: "DynamicAir.DownloadFolderPath")
        previousSizes.removeAll()
        knownFiles.removeAll()
        growingFiles.removeAll()
        scan()
    }

    func restoreFolder() {
        guard let path = UserDefaults.standard.string(forKey: "DynamicAir.DownloadFolderPath") else { return }
        let url = URL(fileURLWithPath: path)
        guard FileManager.default.isReadableFile(atPath: url.path) else {
            message = "Folder access expired. Choose the folder again."
            return
        }
        folderURL = url
        folderName = url.lastPathComponent
        permissionGranted = true
        scan()
    }

    func scan() {
        guard let folderURL else { return }
        do {
            let urls = try FileManager.default.contentsOfDirectory(
                at: folderURL,
                includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey, .isRegularFileKey],
                options: [.skipsHiddenFiles]
            )
            var found: [DownloadItem] = []
            var nextSizes: [String: Int64] = [:]
            var nextKnown = Set<String>()

            for url in urls {
                let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey, .isRegularFileKey])
                guard values?.isRegularFile == true else { continue }
                let name = url.lastPathComponent
                let size = Int64(values?.fileSize ?? 0)
                let key = url.path
                let lower = name.lowercased()
                let partialSuffixes = [".crdownload", ".download", ".part", ".partial", ".opdownload", ".tmp"]
                let isPartial = partialSuffixes.contains(where: { lower.hasSuffix($0) })
                let wasKnown = knownFiles.contains(key)
                let wasGrowing = growingFiles.contains(key)
                let hasGrown = previousSizes[key].map { size > $0 } ?? false
                if hasGrown { growingFiles.insert(key) }
                if wasGrowing && !hasGrown && !isPartial {
                    completedNotice = name
                    growingFiles.remove(key)
                }
                let isActive = isPartial || hasGrown || wasGrowing

                nextSizes[key] = size
                nextKnown.insert(key)
                found.append(DownloadItem(
                    id: key,
                    name: name,
                    size: size,
                    isInProgress: isActive,
                    modified: values?.contentModificationDate ?? .distantPast
                ))

                if wasKnown && previousSizes[key] != nil && !isPartial && !isActive {
                    // A stable completed file remains visible in the recent-files list.
                }
            }

            previousSizes = nextSizes
            knownFiles = nextKnown
            growingFiles = growingFiles.intersection(nextKnown)
            items = found.sorted { $0.modified > $1.modified }.prefix(8).map { $0 }
            message = items.isEmpty ? "No files found in this folder yet." : "Monitoring \(folderName)"
        } catch {
            permissionGranted = false
            message = "Cannot read this folder. Choose it again to grant access."
        }
    }

    func formatSize(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}

struct DynamicAlert: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let detail: String
    let date: Date
}

@MainActor
final class AlertActivity: ObservableObject {
    @Published private(set) var alerts: [DynamicAlert] = []

    func add(_ title: String, detail: String) {
        alerts.insert(DynamicAlert(title: title, detail: detail, date: .now), at: 0)
        alerts = Array(alerts.prefix(12))
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = detail
            let request = UNNotificationRequest(
                identifier: UUID().uuidString,
                content: content,
                trigger: nil
            )
            UNUserNotificationCenter.current().add(request)
        }
    }

    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func clear() { alerts.removeAll() }
}
