import UIKit

enum ImageTools {
    /// Turns a picked photo upright, crops it to the card shape from the centre (aspect = width / height,
    /// nil = keep), shrinks the longest side to 900 px and returns a JPEG of about 60-150 KB.
    static func preparedJPEG(from data: Data, aspect: CGFloat? = 4.0 / 5.0) -> Data? {
        guard let source = UIImage(data: data) else { return nil }
        // Drawing the image turns it upright (camera rotation), so no black or sideways crops.
        let upright = UIGraphicsImageRenderer(size: source.size).image { _ in source.draw(at: .zero) }
        var image = upright
        if let aspect, let cg = upright.cgImage {
            let w = CGFloat(cg.width), h = CGFloat(cg.height)
            let rect: CGRect = w / h > aspect
                ? CGRect(x: (w - h * aspect) / 2, y: 0, width: h * aspect, height: h)
                : CGRect(x: 0, y: (h - w / aspect) / 2, width: w, height: w / aspect)
            if let cropped = cg.cropping(to: rect.integral) { image = UIImage(cgImage: cropped) }
        }
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, 900 / longest)
        let size = CGSize(width: (image.size.width * scale).rounded(), height: (image.size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let small = UIGraphicsImageRenderer(size: size, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        return small.jpegData(compressionQuality: 0.6)
    }
}
