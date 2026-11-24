import Foundation
import ImageIO
import UniformTypeIdentifiers

/// What a Paste takes from the clipboard (ADR 0010): files copied in Finder, or else image data, written to a PNG
/// that counts as a Capture because the next Share Link replaces it on the clipboard.
public enum Paste: Sendable {
    public enum Source: Equatable, Sendable {
        /// Files copied in Finder. They're queued like the files in a Drop, and non-media ones are refused.
        case files([URL])
        /// Image data with no file behind it, read from the clipboard as this type.
        case image(UTType)
        /// Only text (including a copied image address) or nothing at all.
        case nothing
    }

    public static let unreadableImageMessage = "The image on the clipboard couldn't be read"

    /// Copied files win over image data, since Finder also puts each file's icon on the clipboard and since the
    /// original file beats a re-encoded copy. Image data is taken as PNG if offered, then TIFF, then any image type.
    public static func source(fileURLs: [URL], types: [String]) -> Source {
        if !fileURLs.isEmpty { return .files(fileURLs) }
        let imageTypes = types.compactMap(UTType.init).filter { $0.conforms(to: .image) }
        guard let type = imageTypes.first(where: { $0 == .png }) ?? imageTypes.first(where: { $0 == .tiff }) ?? imageTypes.first
        else { return .nothing }
        return .image(type)
    }

    /// Styled after macOS's own screenshot names, so pasted images stay apart in the Link History.
    public static func filename(at date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        return "Clipboard Image \(formatter.string(from: date)).png"
    }

    /// The image data as a PNG, so every browser can show it: PNG data unchanged, anything else converted with its
    /// orientation and colour profile. Nil when it can't be decoded.
    public static func pngData(from data: Data, type: UTType) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceTypeIdentifierHint: type.identifier] as CFDictionary),
              CGImageSourceGetCount(source) > 0,
              CGImageSourceCreateImageAtIndex(source, 0, nil) != nil
        else { return nil }
        if type == .png { return data }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, UTType.png.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImageFromSource(destination, source, 0, nil)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return output as Data
    }

    /// Writes pasted image data into its own capture folder, so it's handled as a Capture from then on: saved to
    /// Downloads if it isn't uploaded, including by the sweep at quit and launch.
    public static func writeCapture(_ png: Data, named filename: String,
                                    in directory: URL = FileManager.default.temporaryDirectory) throws -> URL {
        let folder = TemporaryFiles.captureFolder(in: directory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent(filename)
        try png.write(to: file, options: .withoutOverwriting)
        return file
    }
}
