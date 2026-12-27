import CoreImage
import Vision

/// Each committed edit stores just its changed pixels, in top-left image coordinates.
enum ScreenshotEffect: Sendable {
    case mosaic, blur, erase, hideText

    enum Failure: Error { case noText, processing }
    private static let renderer = CIContext(options: [.cacheIntermediates: false])

    func patch(in image: CGImage, rect: CGRect) throws -> CGImage {
        guard let crop = image.cropping(to: rect) else { throw Failure.processing }
        let bounds = CGRect(x: 0, y: 0, width: crop.width, height: crop.height)
        switch self {
        case .mosaic, .blur:
            let input = CIImage(cgImage: crop).clampedToExtent()
            let filtered = self == .mosaic
                ? input.applyingFilter("CIPixellate", parameters: [kCIInputScaleKey: 16])
                : input.applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: 12])
            guard let output = Self.renderer.createCGImage(filtered, from: bounds) else { throw Failure.processing }
            return output
        case .hideText:
            // Detect lines without transcribing them, including scripts outside the user's OCR preferences.
            let request = VNDetectTextRectanglesRequest()
            try VNImageRequestHandler(cgImage: crop).perform([request])
            guard let lines = request.results, !lines.isEmpty else { throw Failure.noText }
            let context = try Self.bitmap(crop)
            context.setFillColor(CGColor(gray: 0, alpha: 1))
            for line in lines {
                let box = VNImageRectForNormalizedRect(line.boundingBox, crop.width, crop.height)
                context.fill(box.insetBy(dx: -3, dy: -3).integral)
            }
            guard let output = context.makeImage() else { throw Failure.processing }
            return output
        case .erase:
            return try Self.reconstruct(image, rect: rect)
        }
    }

    private static func bitmap(_ image: CGImage) throws -> CGContext {
        guard let context = CGContext(data: nil, width: image.width, height: image.height,
            bitsPerComponent: 8, bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { throw Failure.processing }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return context
    }

    /// Continue the surrounding background across the hole. Prefer the axis whose
    /// opposite edges agree, preserving horizontal dividers and vertical gradients.
    private static func reconstruct(_ image: CGImage, rect: CGRect) throws -> CGImage {
        let area = rect.insetBy(dx: -1, dy: -1).intersection(
            CGRect(x: 0, y: 0, width: image.width, height: image.height))
        guard area != rect, let source = image.cropping(to: area) else { throw Failure.processing }
        let context = try bitmap(source)
        guard let pixels = context.data?.assumingMemoryBound(to: UInt8.self) else { throw Failure.processing }
        let x0 = Int(rect.minX - area.minX), y0 = Int(rect.minY - area.minY)
        let x1 = x0 + Int(rect.width), y1 = y0 + Int(rect.height)
        let stride = context.bytesPerRow
        let left = x0 > 0, right = x1 < source.width
        let top = y0 > 0, bottom = y1 < source.height
        func weight(_ a: Int, _ b: Int, _ available: Bool) -> Double {
            guard available else { return 0 }
            var difference = 0.0
            for i in 0..<4 {
                difference += abs(Double(pixels[a+i]) - Double(pixels[b+i]))
            }
            return 1 / (8 + difference)
        }
        for y in y0..<y1 {
            let l = y * stride + (left ? 0 : x1 * 4)
            let r = right ? y * stride + x1 * 4 : l
            let fy = Double(y - y0 + 1) / Double(y1 - y0 + 1)
            for x in x0..<x1 {
                let t = x * 4 + (top ? 0 : y1 * stride)
                let b = bottom ? x * 4 + y1 * stride : t
                let fx = Double(x - x0 + 1) / Double(x1 - x0 + 1)
                let wx = weight(l, r, left || right) / min(fx, 1 - fx)
                let wy = weight(t, b, top || bottom) / min(fy, 1 - fy)
                for i in 0..<4 {
                    let h = wx == 0 ? 0 : Double(pixels[l+i]) * (1-fx) + Double(pixels[r+i]) * fx
                    let v = wy == 0 ? 0 : Double(pixels[t+i]) * (1-fy) + Double(pixels[b+i]) * fy
                    pixels[y * stride + x * 4 + i] = UInt8(clamping: Int(((wx*h + wy*v) / (wx+wy)).rounded()))
                }
            }
        }
        guard let result = context.makeImage()?.cropping(to: rect.offsetBy(dx: -area.minX, dy: -area.minY))
        else { throw Failure.processing }
        return result
    }
}
