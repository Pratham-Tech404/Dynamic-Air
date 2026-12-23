import Foundation
import AppKit

/// Runs the MediaRemote Adapter through Apple's system Perl interpreter.
/// The app itself never loads Apple's private MediaRemote framework.
@MainActor
final class MediaRemoteAdapterClient {
    var onUpdate: ((NowPlaying?) -> Void)?
    var onStatus: ((String) -> Void)?

    private var process: Process?
    private var outputPipe: Pipe?
    private var outputBuffer = Data()

    var isRunning: Bool { process?.isRunning == true }

    private var adapterDirectory: URL? {
        Bundle.main.resourceURL?.appendingPathComponent("MediaRemoteAdapter", isDirectory: true)
    }

    func start() {
        guard !isRunning else { return }
        guard let directory = adapterDirectory else {
            onStatus?("MediaRemote helper resources are missing.")
            return
        }

        let script = directory.appendingPathComponent("mediaremote-adapter.pl")
        let framework = directory.appendingPathComponent("MediaRemoteAdapter.framework", isDirectory: true)
        let testClient = directory.appendingPathComponent("MediaRemoteAdapterTestClient")

        guard FileManager.default.isExecutableFile(atPath: "/usr/bin/perl"),
              FileManager.default.fileExists(atPath: script.path),
              FileManager.default.fileExists(atPath: framework.appendingPathComponent("MediaRemoteAdapter").path) else {
            onStatus?("MediaRemote helper is not bundled. Using player automation fallback.")
            return
        }

        let child = Process()
        let pipe = Pipe()
        child.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
        child.arguments = [
            script.path,
            framework.path,
            testClient.path,
            "stream",
            "--no-diff",
            "--debounce=250"
        ]
        child.standardOutput = pipe
        child.standardError = FileHandle.nullDevice

        outputBuffer.removeAll(keepingCapacity: true)
        process = child
        outputPipe = pipe

        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty else {
                handle.readabilityHandler = nil
                return
            }
            Task { @MainActor [weak self] in
                self?.consume(data)
            }
        }

        child.terminationHandler = { [weak self] terminated in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.outputPipe?.fileHandleForReading.readabilityHandler = nil
                self.outputPipe = nil
                self.process = nil
                self.onStatus?("MediaRemote helper stopped (exit \(terminated.terminationStatus)). Using player automation fallback.")
            }
        }

        do {
            try child.run()
            onStatus?("Connected to MediaRemote helper.")
        } catch {
            pipe.fileHandleForReading.readabilityHandler = nil
            process = nil
            outputPipe = nil
            onStatus?("MediaRemote helper failed to launch: \(error.localizedDescription)")
        }
    }

    func stop() {
        outputPipe?.fileHandleForReading.readabilityHandler = nil
        if let process, process.isRunning {
            process.terminate()
        }
        process = nil
        outputPipe = nil
        outputBuffer.removeAll(keepingCapacity: false)
    }

    private func consume(_ data: Data) {
        outputBuffer.append(data)
        let newline = Data([0x0A])

        while let range = outputBuffer.range(of: newline) {
            let line = Data(outputBuffer[..<range.lowerBound])
            outputBuffer.removeSubrange(..<range.upperBound)
            parse(line)
        }
    }

    private func parse(_ line: Data) {
        guard !line.isEmpty,
              let object = try? JSONSerialization.jsonObject(with: line) else { return }

        if object is NSNull {
            onUpdate?(nil)
            return
        }

        guard let info = object as? [String: Any] else { return }
        let title = info["title"] as? String ?? ""
        guard !title.isEmpty else {
            onUpdate?(nil)
            return
        }

        let bundleIdentifier = info["bundleIdentifier"] as? String ?? ""
        let appName: String
        if bundleIdentifier == "com.apple.Music" {
            appName = "Music"
        } else if bundleIdentifier == "com.spotify.client" {
            appName = "Spotify"
        } else if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            appName = appURL.deletingPathExtension().lastPathComponent
        } else {
            appName = bundleIdentifier.isEmpty ? "System Player" : bundleIdentifier
        }

        let playbackRate = (info["playbackRate"] as? NSNumber)?.doubleValue ?? 0
        let isPlaying = (info["playing"] as? Bool) ?? (playbackRate > 0)
        let artworkData = (info["artworkData"] as? String).flatMap { Data(base64Encoded: $0) }

        onUpdate?(NowPlaying(
            appName: appName,
            title: title,
            artist: info["artist"] as? String ?? "",
            album: info["album"] as? String ?? "",
            isPlaying: isPlaying,
            artworkData: artworkData
        ))
    }
}
