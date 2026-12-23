import AppKit
import CoreFoundation
import Foundation

/// Optional, undocumented system-wide media metadata bridge.
/// Every symbol is resolved at runtime so the app still launches if Apple changes it.
/// Playback controls intentionally remain on the existing user-authorized Apple Events path.
final class DynamicAirPrivateMediaRemote {
    private typealias GetNowPlayingInfo = @convention(c) (
        DispatchQueue,
        @escaping ([String: Any]?) -> Void
    ) -> Void

    private let bundle: CFBundle? = {
        let url = URL(fileURLWithPath: "/System/Library/PrivateFrameworks/MediaRemote.framework") as CFURL
        return CFBundleCreate(kCFAllocatorDefault, url)
    }()

    private lazy var getInfo: GetNowPlayingInfo? = {
        guard let bundle,
              let pointer = CFBundleGetFunctionPointerForName(
                bundle,
                "MRMediaRemoteGetNowPlayingInfo" as CFString
              ) else { return nil }
        return unsafeBitCast(pointer, to: GetNowPlayingInfo.self)
    }()

    func fetchNowPlaying(completion: @escaping (NowPlaying?) -> Void) {
        guard let getInfo else {
            DispatchQueue.main.async { completion(nil) }
            return
        }

        getInfo(.main) { info in
            guard let info else {
                DispatchQueue.main.async { completion(nil) }
                return
            }

            let title = Self.string(info["kMRMediaRemoteNowPlayingInfoTitle"])
            let artist = Self.string(info["kMRMediaRemoteNowPlayingInfoArtist"])
            let album = Self.string(info["kMRMediaRemoteNowPlayingInfoAlbum"])
            let rate = (info["kMRMediaRemoteNowPlayingInfoPlaybackRate"] as? NSNumber)?.doubleValue
            guard !title.isEmpty else {
                DispatchQueue.main.async { completion(nil) }
                return
            }

            let item = NowPlaying(
                appName: "System Player",
                title: title,
                artist: artist,
                album: album,
                isPlaying: (rate ?? 0) > 0
            )
            DispatchQueue.main.async { completion(item) }
        }
    }

    private static func string(_ value: Any?) -> String {
        guard let value, !(value is NSNull) else { return "" }
        return String(describing: value)
    }
}
