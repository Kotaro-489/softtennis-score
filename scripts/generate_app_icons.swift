import AppKit
import ImageIO
import UniformTypeIdentifiers

/// コートと白いボールを組み合わせた独自図形を、透明部分のないPNGへ描画する。
func iconPNG(size: Int) throws -> Data {
  guard let context = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8,
    bytesPerRow: size * 4, space: CGColorSpaceCreateDeviceRGB(),
    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
  ) else { throw NSError(domain: "AppIcon", code: 1) }
  context.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)
  context.setFillColor(NSColor(srgbRed: 0.02, green: 0.20, blue: 0.21, alpha: 1).cgColor)
  context.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
  context.setStrokeColor(NSColor(srgbRed: 0.27, green: 0.71, blue: 0.62, alpha: 1).cgColor)
  context.setLineWidth(24)
  context.setLineJoin(.round)
  context.addRect(CGRect(x: 190, y: 210, width: 644, height: 604))
  context.move(to: CGPoint(x: 190, y: 512))
  context.addLine(to: CGPoint(x: 834, y: 512))
  context.move(to: CGPoint(x: 512, y: 210))
  context.addLine(to: CGPoint(x: 512, y: 814))
  context.strokePath()
  context.setFillColor(NSColor(srgbRed: 0.02, green: 0.20, blue: 0.21, alpha: 1).cgColor)
  context.fillEllipse(in: CGRect(x: 324, y: 324, width: 376, height: 376))
  context.setFillColor(NSColor.white.cgColor)
  context.fillEllipse(in: CGRect(x: 356, y: 356, width: 312, height: 312))
  context.setStrokeColor(NSColor(srgbRed: 0.68, green: 0.85, blue: 0.81, alpha: 1).cgColor)
  context.setLineWidth(14)
  context.move(to: CGPoint(x: 376, y: 436))
  context.addCurve(to: CGPoint(x: 598, y: 647), control1: CGPoint(x: 556, y: 426), control2: CGPoint(x: 595, y: 520))
  context.strokePath()
  let data = NSMutableData()
  guard let image = context.makeImage(),
        let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)
  else { throw NSError(domain: "AppIcon", code: 2) }
  CGImageDestinationAddImage(destination, image, nil)
  guard CGImageDestinationFinalize(destination) else { throw NSError(domain: "AppIcon", code: 3) }
  return data as Data
}

/// Xcodeの各アイコン定義から必要サイズを読み、iPhoneとWatchへ同じ図案を出力する。
func generateIcons() throws {
  let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
  for target in ["Runner", "SoftTennisScoreWatch"] {
    let directory = root.appendingPathComponent("app/ios/\(target)/Assets.xcassets/AppIcon.appiconset")
    let data = try Data(contentsOf: directory.appendingPathComponent("Contents.json"))
    let catalog = try JSONSerialization.jsonObject(with: data) as! [String: Any]
    for item in catalog["images"] as! [[String: String]] {
      guard let filename = item["filename"], let dimensions = item["size"] else { continue }
      let points = Double(dimensions.components(separatedBy: "x")[0])!
      let scale = Double((item["scale"] ?? "1x").replacingOccurrences(of: "x", with: ""))!
      try iconPNG(size: Int(points * scale)).write(to: directory.appendingPathComponent(filename))
    }
  }
}

try generateIcons()
