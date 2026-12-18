// Renders Rex's tab program icons for SketchyBar. Rex ships them as glyph
// masks (block-glyph-<name>) in an asset catalog and tints them itself, so
// this draws a glyph's shape filled with one color, as a 2x PNG.
//
//   rex-icon list                      every glyph name, one per line
//   rex-icon render DIR RRGGBB NAME...  write DIR/NAME-RRGGBB.png for each
//
// Built and cached by rex.sh (swiftc -O); rebuilt when this file changes.
import AppKit

let bundlePath = "/Applications/Rex.app/Contents/Resources/SuperBlockIcons_SuperBlockIcons.bundle"
let prefix = "block-glyph-"
let points = 16.0  // drawn size; the PNG is twice this for Retina

func fail(_ message: String) -> Never {
  FileHandle.standardError.write((message + "\n").data(using: .utf8)!)
  exit(1)
}

guard let bundle = Bundle(path: bundlePath) else { fail("no Rex icon bundle at \(bundlePath)") }
let args = Array(CommandLine.arguments.dropFirst())

switch args.first {
case "list":
  // Asset catalogs can't be enumerated through Bundle; ask assetutil.
  let task = Process()
  task.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
  task.arguments = ["assetutil", "--info", bundlePath + "/Contents/Resources/Assets.car"]
  let pipe = Pipe()
  task.standardOutput = pipe
  try task.run()
  let data = pipe.fileHandleForReading.readDataToEndOfFile()
  task.waitUntilExit()
  let entries = (try JSONSerialization.jsonObject(with: data)) as? [[String: Any]] ?? []
  let names = Set(entries.compactMap { $0["Name"] as? String }.filter { $0.hasPrefix(prefix) })
  for name in names.sorted() { print(name.dropFirst(prefix.count)) }

case "render" where args.count >= 4:
  let dir = args[1], hex = args[2]
  guard hex.count == 6, let rgb = UInt32(hex, radix: 16) else { fail("color must be RRGGBB") }
  let color = NSColor(
    srgbRed: CGFloat((rgb >> 16) & 0xff) / 255, green: CGFloat((rgb >> 8) & 0xff) / 255,
    blue: CGFloat(rgb & 0xff) / 255, alpha: 1)
  for name in args[3...] {
    guard let glyph = bundle.image(forResource: prefix + name) else { fail("no glyph \(name)") }
    let px = Int(points * 2)
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
      samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
      bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    // Fit the glyph in the square, keeping its aspect ratio.
    let size = glyph.size, scale = Double(px) / max(size.width, size.height)
    let w = size.width * scale, h = size.height * scale
    let rect = NSRect(x: (Double(px) - w) / 2, y: (Double(px) - h) / 2, width: w, height: h)
    glyph.draw(in: rect)
    // Keep the glyph's coverage, replace its color.
    color.set()
    rect.fill(using: .sourceIn)
    NSGraphicsContext.restoreGraphicsState()
    let url = URL(fileURLWithPath: "\(dir)/\(name)-\(hex).png")
    try rep.representation(using: .png, properties: [:])!.write(to: url)
  }

default:
  fail("usage: rex-icon list | rex-icon render DIR RRGGBB NAME...")
}
