import CoreGraphics
import Vision
import VisionKit

/// Reads text out of captured pixels on device and offline, through the system's Live Text engine.
// Live Text replaced a direct Vision request (Dec 2026): Vision reloaded its model in ~27 s on the first read after idle, Live Text answers in well under a second.
@MainActor
enum ScreenshotTextRecognizer {
    /// Chinese must lead: an English-first list misreads the Chinese in mixed lines ("你好世界" → "1547Ш").
    static var supportedLanguages: [String] {
        if usesLiveText { return ImageAnalyzer.supportedTextRecognitionLanguages }
        return (try? VNRecognizeTextRequest().supportedRecognitionLanguages()) ?? ["zh-Hans", "en-US"]
    }

    static func languages(for preference: String) -> [String] {
        let available = supportedLanguages
        if available.contains(preference) {
            return preference == "en-US" ? [preference] : [preference, "en-US"]
        }
        let first = ["zh-Hans", "en-US"]
        return first + available.filter { !first.contains($0) }
    }
    private static let analyzer: ImageAnalyzer? = ImageAnalyzer.isSupported ? ImageAnalyzer() : nil

    static var usesLiveText: Bool { analyzer != nil }

    static func text(in image: CGImage, preference: String = "auto") async throws -> String {
        let languages = languages(for: preference)
        guard let analyzer else {
            return try await Task.detached(priority: .userInitiated) { try visionText(in: image, languages: languages) }.value
        }
        var configuration = ImageAnalyzer.Configuration([.text])
        configuration.locales = languages
        let analysis = try await analyzer.analyze(image, orientation: .up, configuration: configuration)
        return ScreenshotTextLayout.text(fromTranscript: analysis.transcript)
    }

    /// Only for a Mac whose hardware Live Text does not support.
    nonisolated static func visionText(in image: CGImage, languages: [String]) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = languages
        request.automaticallyDetectsLanguage = languages.count > 2
        try VNImageRequestHandler(cgImage: image).perform([request])
        let fragments = (request.results ?? []).compactMap { observation in
            observation.topCandidates(1).first.map {
                ScreenshotTextLayout.Fragment(string: $0.string, box: observation.boundingBox)
            }
        }
        return ScreenshotTextLayout.text(from: fragments)
    }
}
