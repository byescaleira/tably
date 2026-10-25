import AppKit

struct Layer {
    let image: NSImage
    let color: NSColor
    let scale: CGFloat
    let translation: CGPoint
    let shadowOpacity: CGFloat
    let opacity: CGFloat
}

struct IconDocument {
    let top: NSColor
    let bottom: NSColor
    let groups: [[Layer]]

    init(url: URL) throws {
        let data = try Data(contentsOf: url.appendingPathComponent("icon.json"))
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        let gradient = Self.lightValue(json["fill-specializations"])?["linear-gradient"] as? [String] ?? []
        top = Self.color(gradient.first ?? "srgb:1,1,1,1")
        bottom = Self.color(gradient.last ?? "srgb:1,1,1,1")
        let groups = json["groups"] as? [[String: Any]] ?? []
        self.groups = groups.reversed().map { group -> [Layer] in
            let shadow = (group["shadow"] as? [String: Any])?["opacity"] as? Double ?? 0
            return (group["layers"] as? [[String: Any]] ?? []).reversed().compactMap { layer in
                guard let name = layer["image-name"] as? String,
                    let image = NSImage(contentsOf: url.appendingPathComponent("Assets/\(name)"))
                else { return nil }
                let solid = Self.lightValue(layer["fill-specializations"])?["solid"] as? String
                let position = layer["position"] as? [String: Any] ?? [:]
                let offset = position["translation-in-points"] as? [Double] ?? [0, 0]
                return Layer(
                    image: image, color: Self.color(solid ?? "srgb:0,0,0,1"),
                    scale: CGFloat(position["scale"] as? Double ?? 1),
                    translation: CGPoint(x: offset.first ?? 0, y: offset.last ?? 0),
                    shadowOpacity: CGFloat(shadow),
                    opacity: CGFloat(layer["opacity"] as? Double ?? 1))
            }
        }
    }

    private static func lightValue(_ value: Any?) -> [String: Any]? {
        let specializations = value as? [[String: Any]] ?? []
        return specializations.first { $0["appearance"] == nil }?["value"] as? [String: Any]
    }

    private static func color(_ text: String) -> NSColor {
        let parts = text.replacingOccurrences(of: "srgb:", with: "").split(separator: ",")
        let values = parts.compactMap { Double($0) }.map { CGFloat($0) }
        guard values.count == 4 else { return .black }
        return NSColor(srgbRed: values[0], green: values[1], blue: values[2], alpha: values[3])
    }
}

enum Content {
    case background
    case group([Layer])
    case flat
}

struct Renderer {
    let document: IconDocument

    func png(width: Int, height: Int, content: Content, artRatio: CGFloat) throws -> Data {
        guard
            let bitmap = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
                samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                bytesPerRow: 0, bitsPerPixel: 0),
            let context = NSGraphicsContext(bitmapImageRep: bitmap)
        else { throw CocoaError(.fileWriteUnknown) }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        let canvas = CGRect(x: 0, y: 0, width: width, height: height)
        let side = CGFloat(height) * artRatio
        switch content {
        case .background:
            drawBackground(in: canvas)
        case .group(let layers):
            layers.forEach { draw($0, in: canvas, side: side) }
        case .flat:
            drawBackground(in: canvas)
            document.groups.joined().forEach { draw($0, in: canvas, side: side) }
        }
        NSGraphicsContext.restoreGraphicsState()
        guard let data = bitmap.representation(using: .png, properties: [:]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        return data
    }

    private func drawBackground(in canvas: CGRect) {
        NSGradient(starting: document.top, ending: document.bottom)?.draw(in: canvas, angle: -90)
    }

    private func draw(_ layer: Layer, in canvas: CGRect, side: CGFloat) {
        let unit = side / 1024
        let size = CGSize(
            width: layer.image.size.width * layer.scale * unit,
            height: layer.image.size.height * layer.scale * unit)
        let rect = CGRect(
            x: canvas.midX - size.width / 2 + layer.translation.x * unit,
            y: canvas.midY - size.height / 2 - layer.translation.y * unit,
            width: size.width, height: size.height)
        let tinted = NSImage(size: size, flipped: false) { bounds in
            layer.image.draw(in: bounds)
            layer.color.set()
            bounds.fill(using: .sourceAtop)
            return true
        }
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(layer.shadowOpacity)
        shadow.shadowBlurRadius = side * 0.03
        shadow.shadowOffset = CGSize(width: 0, height: -side * 0.012)
        shadow.set()
        tinted.draw(in: rect, from: .zero, operation: .sourceOver, fraction: layer.opacity)
        NSGraphicsContext.restoreGraphicsState()
    }
}

struct Catalog {
    let root: URL
    let renderer: Renderer

    func write() throws {
        try? FileManager.default.removeItem(at: root)
        try json(["assets": [
            asset("App Icon - App Store.imagestack", role: "primary-app-icon", size: "1280x768"),
            asset("App Icon.imagestack", role: "primary-app-icon", size: "400x240"),
            asset("Top Shelf Image Wide.imageset", role: "top-shelf-image-wide", size: "2320x720"),
            asset("Top Shelf Image.imageset", role: "top-shelf-image", size: "1920x720"),
        ]], at: root)
        try stack("App Icon - App Store.imagestack", width: 1280, height: 768, scales: [1])
        try stack("App Icon.imagestack", width: 400, height: 240, scales: [1, 2])
        try flat("Top Shelf Image Wide.imageset", width: 2320, height: 720)
        try flat("Top Shelf Image.imageset", width: 1920, height: 720)
    }

    private func asset(_ name: String, role: String, size: String) -> [String: String] {
        ["filename": name, "idiom": "tv", "role": role, "size": size]
    }

    private func stack(_ name: String, width: Int, height: Int, scales: [Int]) throws {
        let folder = root.appendingPathComponent(name)
        let contents: [(String, Content)] =
            [("Back", .background)]
            + renderer.document.groups.enumerated().map { ("Layer \($0.offset + 1)", .group($0.element)) }
        try json(
            ["layers": contents.reversed().map { ["filename": "\($0.0).imagestacklayer"] }],
            at: folder)
        for (title, content) in contents {
            let layer = folder.appendingPathComponent("\(title).imagestacklayer")
            try json([:], at: layer)
            try images(
                at: layer.appendingPathComponent("Content.imageset"), width: width, height: height,
                scales: scales, content: content, artRatio: 1)
        }
    }

    private func flat(_ name: String, width: Int, height: Int) throws {
        try images(
            at: root.appendingPathComponent(name), width: width, height: height, scales: [1, 2],
            content: .flat, artRatio: 0.7)
    }

    private func images(
        at folder: URL, width: Int, height: Int, scales: [Int], content: Content, artRatio: CGFloat
    ) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var entries: [[String: String]] = []
        for scale in scales {
            let file = "image@\(scale)x.png"
            let data = try renderer.png(
                width: width * scale, height: height * scale, content: content, artRatio: artRatio)
            try data.write(to: folder.appendingPathComponent(file))
            entries.append(["filename": file, "idiom": "tv", "scale": "\(scale)x"])
        }
        try json(["images": entries], at: folder)
    }

    private func json(_ body: [String: Any], at folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var object = body
        object["info"] = ["author": "xcode", "version": 1]
        let data = try JSONSerialization.data(
            withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
        try data.write(to: folder.appendingPathComponent("Contents.json"))
    }
}

struct VisionCatalog {
    let root: URL
    let renderer: Renderer

    func write() throws {
        try? FileManager.default.removeItem(at: root)
        let groups = renderer.document.groups
        let contents: [(String, Content)] = [
            ("Front", .group(groups.last ?? [])),
            ("Middle", .group(Array(groups.dropLast().joined()))),
            ("Back", .background),
        ]
        try json(["layers": contents.map { ["filename": "\($0.0).solidimagestacklayer"] }], at: root)
        for (title, content) in contents {
            let layer = root.appendingPathComponent("\(title).solidimagestacklayer")
            try json([:], at: layer)
            let images = layer.appendingPathComponent("Content.imageset")
            try FileManager.default.createDirectory(at: images, withIntermediateDirectories: true)
            let data = try renderer.png(width: 1024, height: 1024, content: content, artRatio: 0.85)
            try data.write(to: images.appendingPathComponent("\(title).png"))
            try json(
                ["images": [["filename": "\(title).png", "idiom": "vision", "scale": "2x"]]],
                at: images)
        }
    }

    private func json(_ body: [String: Any], at folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var object = body
        object["info"] = ["author": "xcode", "version": 1]
        let data = try JSONSerialization.data(
            withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
        try data.write(to: folder.appendingPathComponent("Contents.json"))
    }
}

let arguments = CommandLine.arguments
guard arguments.count == 5 else {
    FileHandle.standardError.write(
        Data("usage: tv-icons.swift <icon> <catalog> <tv name> <vision name>\n".utf8))
    exit(1)
}
let document = try IconDocument(url: URL(fileURLWithPath: arguments[1]))
let assets = URL(fileURLWithPath: arguments[2])
let renderer = Renderer(document: document)
try Catalog(root: assets.appendingPathComponent("\(arguments[3]).brandassets"), renderer: renderer)
    .write()
try VisionCatalog(
    root: assets.appendingPathComponent("\(arguments[4]).solidimagestack"), renderer: renderer
).write()
print(arguments[3])
