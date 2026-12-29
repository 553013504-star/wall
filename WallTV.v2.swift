import AppKit
import AVFoundation

// MARK: - 配置

struct TVConfig: Codable {
    var url: String = "http://118.122.144.115:8888/newlive/live/hls/13/live.m3u8"
    var urls: [String] = ["http://120.40.39.246:352/newlive/live/hls/13/live.m3u8"]
    var muted: Bool = true
    var volume: Double = 0
    // 四个角：左上、右上、右下、左下（屏幕坐标，点，左上原点）
    var corners: [[Double]] = [[2184, 606], [2521, 649], [2496, 839], [2159, 795]]

    static let path = ("~/Library/Application Support/WallTV/config.json" as NSString).expandingTildeInPath

    static func load() -> TVConfig {
        if let d = FileManager.default.contents(atPath: path),
           let c = try? JSONDecoder().decode(TVConfig.self, from: d) { return c }
        let c = TVConfig()
        c.save()
        return c
    }

    func save() {
        guard let out = try? JSONEncoder().encode(self) else { return }
        try? FileManager.default.createDirectory(atPath: (TVConfig.path as NSString).deletingLastPathComponent,
                                                 withIntermediateDirectories: true)
        try? out.write(to: URL(fileURLWithPath: TVConfig.path))
    }

    var quad: [CGPoint] { corners.map { CGPoint(x: $0[0], y: $0[1]) } }
}

// MARK: - 透视（homography → CATransform3D）

enum Homography {
    /// 求把 src 四点映射到 dst 四点的 3x3 矩阵（h33 归一为 1）
    static func solve(src: [CGPoint], dst: [CGPoint]) -> [Double]? {
        guard src.count == 4, dst.count == 4 else { return nil }
        var a = [[Double]](repeating: [Double](repeating: 0, count: 9), count: 8)
        for i in 0..<4 {
            let x = Double(src[i].x), y = Double(src[i].y)
            let u = Double(dst[i].x), v = Double(dst[i].y)
            a[2 * i] =     [x, y, 1, 0, 0, 0, -u * x, -u * y, u]
            a[2 * i + 1] = [0, 0, 0, x, y, 1, -v * x, -v * y, v]
        }
        // 高斯消元
        for col in 0..<8 {
            var pivot = col
            for r in col..<8 where abs(a[r][col]) > abs(a[pivot][col]) { pivot = r }
            if abs(a[pivot][col]) < 1e-12 { return nil }
            a.swapAt(col, pivot)
            let p = a[col][col]
            for c in col...8 { a[col][c] /= p }
            for r in 0..<8 where r != col {
                let f = a[r][col]
                if f == 0 { continue }
                for c in col...8 { a[r][c] -= f * a[col][c] }
            }
        }
        let h = (0..<8).map { a[$0][8] }
        return [h[0], h[1], h[2], h[3], h[4], h[5], h[6], h[7], 1]
    }

    static func transform(src: [CGPoint], dst: [CGPoint]) -> CATransform3D? {
        guard let h = solve(src: src, dst: dst) else { return nil }
        var t = CATransform3DIdentity
        t.m11 = CGFloat(h[0]); t.m12 = CGFloat(h[3]); t.m41 = CGFloat(h[2])
        t.m21 = CGFloat(h[1]); t.m22 = CGFloat(h[4]); t.m42 = CGFloat(h[5])
        t.m14 = CGFloat(h[6]); t.m24 = CGFloat(h[7]); t.m44 = CGFloat(h[8])
        return t
    }
}

// MARK: - 电视渲染（Core Image 透视变形）

final class TVRenderer {
    let screenLayer = CALayer()
    private var player: AVPlayer?
    private var item: AVPlayerItem?
    private var output: AVPlayerItemVideoOutput?
    private var timer: Timer?
    private var retryTimer: Timer?
    private var sourceIndex = 0
    private var failures = 0
    private var config = TVConfig.load()
    private var quad: [CGPoint] = []
    private let ctx = CIContext(options: [.useSoftwareRenderer: false])
    private let nominal = CGSize(width: 680, height: 382)   // 2x 的机身画布
    private lazy var bodyImage: CIImage = makeBody()

    init() {
        screenLayer.contentsGravity = .resize
        screenLayer.masksToBounds = false
        screenLayer.contentsScale = 2
        startPlayback()
    }

    // MARK: 画面驱动

    private var sources: [String] { ([config.url] + config.urls).filter { !$0.isEmpty } }

    func startPlayback() {
        retryTimer?.invalidate()
        guard !sources.isEmpty, let u = URL(string: sources[min(sourceIndex, sources.count - 1)]) else { return }
        let it = AVPlayerItem(url: u)
        let out = AVPlayerItemVideoOutput(pixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)
        ])
        it.add(out)
        let p = AVPlayer(playerItem: it)
        p.isMuted = config.muted
        p.volume = Float(config.volume)
        p.play()
        player = p
        item = it
        output = out

        retryTimer = Timer.scheduledTimer(withTimeInterval: 6, repeats: true) { [weak self] _ in
            guard let self, let cur = self.player, let curItem = cur.currentItem else { return }
            let bad = curItem.status == .failed || (cur.rate == 0 && !curItem.isPlaybackLikelyToKeepUp)
            if bad {
                self.failures += 1
                if self.failures >= 2, self.sources.count > 1 {
                    self.sourceIndex = (self.sourceIndex + 1) % self.sources.count
                    self.failures = 0
                }
                self.player?.pause()
                self.startPlayback()
            } else { self.failures = 0 }
        }
        RunLoop.main.add(retryTimer!, forMode: .common)

        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            self?.render()
        }
        RunLoop.main.add(timer!, forMode: .common)
    }

    // MARK: 机身

    private func makeBody() -> CIImage {
        let w = Int(nominal.width), h = Int(nominal.height)
        guard let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return CIImage(color: .black).cropped(to: CGRect(origin: .zero, size: nominal))
        }
        c.setFillColor(NSColor(srgbRed: 0.045, green: 0.045, blue: 0.05, alpha: 1).cgColor)
        c.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h)),
                         cornerWidth: 6, cornerHeight: 6, transform: nil))
        c.fillPath()
        // 内侧一圈细亮边，像玻璃反光
        c.setStrokeColor(NSColor.white.withAlphaComponent(0.10).cgColor)
        c.setLineWidth(2)
        c.addPath(CGPath(roundedRect: CGRect(x: 10, y: 10, width: CGFloat(w) - 20, height: CGFloat(h) - 20),
                         cornerWidth: 4, cornerHeight: 4, transform: nil))
        c.strokePath()
        return CIImage(cgImage: c.makeImage()!)
    }

    // MARK: 贴到墙面

    func apply(quad q: [CGPoint]) {
        guard q.count == 4 else { return }
        quad = q
        let minX = q.map { $0.x }.min()!, maxX = q.map { $0.x }.max()!
        let minY = q.map { $0.y }.min()!, maxY = q.map { $0.y }.max()!
        let H = screenLayer.superlayer?.bounds.height ?? 1440
        screenLayer.frame = CGRect(x: minX, y: H - maxY, width: maxX - minX, height: maxY - minY)
        render()
    }

    private lazy var testCard: CIImage = makeTestCard()

    private func makeTestCard() -> CIImage {
        let w = Int(nominal.width), h = Int(nominal.height)
        let img = NSImage(size: NSSize(width: w, height: h))
        img.lockFocus()
        NSColor(calibratedWhite: 0.95, alpha: 1).setFill()
        NSBezierPath(rect: NSRect(x: 0, y: 0, width: w, height: h)).fill()
        NSColor.red.setFill()
        NSBezierPath(rect: NSRect(x: 0, y: 0, width: 120, height: h)).fill()   // 左侧红条（应为画面左边）
        let a: [NSAttributedString.Key: Any] = [.font: NSFont.boldSystemFont(ofSize: 46), .foregroundColor: NSColor.black]
        ("TL" as NSString).draw(at: NSPoint(x: 6, y: CGFloat(h) - 60), withAttributes: a)
        ("TR" as NSString).draw(at: NSPoint(x: CGFloat(w) - 120, y: CGFloat(h) - 60), withAttributes: a)
        ("BL" as NSString).draw(at: NSPoint(x: 6, y: 8), withAttributes: a)
        ("BR" as NSString).draw(at: NSPoint(x: CGFloat(w) - 120, y: 8), withAttributes: a)
        img.unlockFocus()
        return CIImage(data: img.tiffRepresentation!)!
    }

    private func render() {
        guard quad.count == 4, let out = output, let player else { return }
        let t = player.currentTime()
        let useCard = FileManager.default.fileExists(atPath: "/tmp/testcard.on")
        var video: CIImage
        if useCard {
            video = testCard
        } else {
            guard out.hasNewPixelBuffer(forItemTime: t),
                  let buf = out.copyPixelBuffer(forItemTime: t, itemTimeForDisplay: nil) else {
                return   // 没有新帧就沿用上一张
            }
            video = CIImage(cvPixelBuffer: buf)
        }

        // 视频铺满机身内侧（16:9 填充）
        let inset: CGFloat = 12           // 2x 下的边框厚度
        let inner = CGRect(x: inset, y: inset,
                           width: nominal.width - inset * 2, height: nominal.height - inset * 2)
        let scale = max(inner.width / video.extent.width, inner.height / video.extent.height)
        let scaled = video.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let dx = inner.midX - scaled.extent.midX
        let dy = inner.midY - scaled.extent.midY
        let fitted = scaled.transformed(by: CGAffineTransform(translationX: dx, y: dy))
            .cropped(to: inner)

        var composed = fitted.composited(over: bodyImage)

        // 透视：把机身矩形的四角映射到用户拖的四个点（坐标系为 Quartz，y 向上）
        let h = screenLayer.superlayer?.bounds.height ?? 0
        func p(_ g: CGPoint) -> CIVector { CIVector(x: g.x * 2, y: (h - g.y) * 2) }
        let f = CIFilter(name: "CIPerspectiveTransform")!
        f.setValue(composed, forKey: kCIInputImageKey)
        f.setValue(p(quad[0]), forKey: "inputTopLeft")
        f.setValue(p(quad[1]), forKey: "inputTopRight")
        f.setValue(p(quad[3]), forKey: "inputBottomLeft")
        f.setValue(p(quad[2]), forKey: "inputBottomRight")
        guard let warped = f.outputImage else { return }
        composed = warped

        let bbox = CGRect(x: screenLayer.frame.minX * 2, y: screenLayer.frame.minY * 2,
                          width: screenLayer.frame.width * 2, height: screenLayer.frame.height * 2)
        if let cg = ctx.createCGImage(composed, from: bbox) {
            screenLayer.contents = cg
        }
    }
}

// MARK: - 四角手柄

final class EditView: NSView {
    var quad: [CGPoint] = [] { didSet { needsDisplay = true } }
    var onChange: (([CGPoint]) -> Void)?
    var onDone: (() -> Void)?
    private var dragIndex: Int?
    private var moveStart: CGPoint?
    private var moveOrigin: [CGPoint] = []
    private let hitRadius: CGFloat = 18

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }

    private func cornerRects() -> [CGRect] {
        quad.map { CGRect(x: $0.x - 7, y: $0.y - 7, width: 14, height: 14) }
    }

    override func draw(_ dirtyRect: NSRect) {
        guard quad.count == 4 else { return }
        let path = NSBezierPath()
        path.move(to: quad[0])
        for p in quad.dropFirst() { path.line(to: p) }
        path.close()
        NSColor(srgbRed: 0.35, green: 0.75, blue: 1, alpha: 0.95).setStroke()
        path.lineWidth = 1.4
        let dash: [CGFloat] = [6, 4]
        path.setLineDash(dash, count: 2, phase: 0)
        path.stroke()

        for r in cornerRects() {
            let dot = NSBezierPath(ovalIn: r.insetBy(dx: 2.5, dy: 2.5))
            NSColor.white.setFill()
            dot.fill()
            NSColor(srgbRed: 0.18, green: 0.55, blue: 1, alpha: 1).setStroke()
            dot.lineWidth = 2.2
            dot.stroke()
        }

        let hint = "拖四角调透视 · 拖画面中间整体挪 · 回车确认"
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: NSColor.white
        ]
        let ts = (hint as NSString).size(withAttributes: attrs)
        let pill = NSRect(x: (bounds.width - ts.width - 26) / 2, y: bounds.height - ts.height - 34,
                          width: ts.width + 26, height: ts.height + 11)
        NSColor(srgbRed: 0.11, green: 0.12, blue: 0.14, alpha: 0.92).setFill()
        NSBezierPath(roundedRect: pill, xRadius: pill.height / 2, yRadius: pill.height / 2).fill()
        (hint as NSString).draw(at: NSPoint(x: pill.minX + 13, y: pill.minY + 5.5), withAttributes: attrs)
    }

    override func mouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        var best = -1
        var bestD = hitRadius
        for (i, c) in quad.enumerated() {
            let d = hypot(c.x - p.x, c.y - p.y)
            if d < bestD { bestD = d
                best = i }
        }
        dragIndex = best >= 0 ? best : nil
        if dragIndex == nil {
            if quad.count == 4, quadPathContains(p) {
                moveStart = p
                moveOrigin = quad
            } else if event.clickCount == 2 {
                onDone?()
            }
        }
    }

    private func quadPathContains(_ p: CGPoint) -> Bool {
        var inside = false
        var j = quad.count - 1
        for i in 0..<quad.count {
            let a = quad[i], b = quad[j]
            if (a.y > p.y) != (b.y > p.y),
               p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x { inside = true }
            j = i
        }
        return inside
    }

    override func mouseDragged(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        if let i = dragIndex {
            quad[i] = p
            onChange?(quad)
        } else if let s = moveStart {
            let dx = p.x - s.x, dy = p.y - s.y
            quad = moveOrigin.map { CGPoint(x: $0.x + dx, y: $0.y + dy) }
            onChange?(quad)
        }
    }

    override func mouseUp(with event: NSEvent) { dragIndex = nil; moveStart = nil }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 36 || event.keyCode == 53 || event.keyCode == 76 { onDone?() }
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var renderer = TVRenderer()
    var editView: EditView!
    var config = TVConfig.load()
    private var editing = false
    private var tick = 0
    private var timer: Timer?
    let editFlag = ("~/Library/Application Support/WallTV/edit.on" as NSString).expandingTildeInPath

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        buildWindow()
        timer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.timerTick()
        }
        RunLoop.main.add(timer!, forMode: .common)
    }

    func buildWindow() {
        let screen = NSScreen.screens.first { $0.frame.minX == 0 } ?? NSScreen.main!
        let f = screen.frame

        window = NSWindow(contentRect: f, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]

        let view = NSView(frame: NSRect(origin: .zero, size: f.size))
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.clear.cgColor
        view.layer?.contentsScale = 2
        view.layer?.addSublayer(renderer.screenLayer)

        editView = EditView(frame: NSRect(origin: .zero, size: f.size))
        editView.quad = config.quad
        editView.isHidden = true
        editView.onChange = { [weak self] q in self?.renderer.apply(quad: q) }
        editView.onDone = { [weak self] in self?.endEditing(save: true) }
        view.addSubview(editView)

        window.contentView = view
        window.orderFrontRegardless()
        renderer.apply(quad: config.quad)
    }

    func timerTick() {
        tick += 1
        guard tick % 2 == 0 else { return }
        let want = FileManager.default.fileExists(atPath: editFlag)
        if want && !editing { startEditing() }
    }

    func startEditing() {
        editing = true
        editView.quad = config.quad
        renderer.apply(quad: config.quad)
        editView.isHidden = false
        window.level = .floating
        window.ignoresMouseEvents = false
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(editView)
        NSApp.activate(ignoringOtherApps: true)
    }

    func endEditing(save: Bool) {
        if save {
            config.corners = editView.quad.map { [Double($0.x), Double($0.y)] }
            config.save()
            renderer.apply(quad: config.quad)
        }
        editing = false
        try? FileManager.default.removeItem(atPath: editFlag)
        // 直接重建窗口，避免把层级降回壁纸层后窗口不可见（挂钟那次踩过的坑）
        window?.orderOut(nil)
        window = nil
        editView = nil
        buildWindow()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
