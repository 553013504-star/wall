import AppKit
import AVFoundation

// MARK: - 配置

struct Channel: Codable {
    var name: String
    var url: String
    var backup: String

    /// 480P 版清单（2026-12-29 实测）：每条都用独立探测器连续播 8~14 秒验证过，
    /// 要求 AVPlayerItem 状态到 ready、画面时间轴持续推进；台标用抓帧放大逐个核对。
    ///
    /// 挑选逻辑：优先用 gaoyitv 那组 640×360 的低码率源（比 480P 还轻，秒开且不掉帧），
    /// 该源没有的频道才退回 1080P 中继；不作为的源一律不进表。
    /// 结论：卡不卡主要取决于服务器，而不是分辨率——同是 1080P，有的源稳定 24fps，
    /// 有的源（bfgd、223.112.114.228、39.165.39.49:85 等）在 AVFoundation 里永远停在
    /// unknown、只出 1 帧，已被剔除。
    static let defaults: [Channel] = [
        Channel(name: "CCTV-1 综合",
                url: "http://120.70.60.179:9901/tsfile/live/1007_1.m3u8",
                backup: ""),
        Channel(name: "CCTV-2 财经",
                url: "http://gaoyitv.6600.org:9901/tsfile/live/faacts/0002_1.m3u8",
                backup: "http://120.70.60.179:9901/tsfile/live/1014_1.m3u8"),
        Channel(name: "CCTV-3 综艺",
                url: "http://gaoyitv.6600.org:9901/tsfile/live/faacts/0003_1.m3u8",
                backup: "http://120.70.60.179:9901/tsfile/live/1015_1.m3u8"),
        Channel(name: "CCTV-4 中文国际",
                url: "http://gaoyitv.6600.org:9901/tsfile/live/faacts/0004_1.m3u8",
                backup: "http://221.14.142.118:9003/hls/4/index.m3u8"),
        Channel(name: "CCTV-5 体育",
                url: "http://120.70.60.179:9901/tsfile/live/1013_1.m3u8",
                backup: ""),
        Channel(name: "CCTV-6 电影",
                url: "http://gaoyitv.6600.org:9901/tsfile/live/faacts/0006_1.m3u8",
                backup: "http://120.70.60.179:9901/tsfile/live/1009_1.m3u8"),
        Channel(name: "CCTV-7 国防军事",
                url: "http://gaoyitv.6600.org:9901/tsfile/live/faacts/0007_1.m3u8",
                backup: "http://120.70.60.179:9901/tsfile/live/1016_1.m3u8"),
        Channel(name: "CCTV-8 电视剧",
                url: "http://gaoyitv.6600.org:9901/tsfile/live/faacts/0008_1.m3u8",
                backup: "http://120.70.60.179:9901/tsfile/live/1008_1.m3u8"),
        Channel(name: "CCTV-9 纪录",
                url: "http://gaoyitv.6600.org:9901/tsfile/live/faacts/0009_1.m3u8",
                backup: "http://120.70.60.179:9901/tsfile/live/1017_1.m3u8"),
        Channel(name: "CCTV-10 科教",
                url: "http://gaoyitv.6600.org:9901/tsfile/live/faacts/0010_1.m3u8",
                backup: "http://120.70.60.179:9901/tsfile/live/1018_1.m3u8"),
        Channel(name: "CCTV-11 戏曲",
                url: "http://gaoyitv.6600.org:9901/tsfile/live/faacts/0011_1.m3u8",
                backup: ""),
        Channel(name: "CCTV-12 社会与法",
                url: "http://gaoyitv.6600.org:9901/tsfile/live/faacts/0012_1.m3u8",
                backup: "http://192.151.150.154/live/cctv12hd.m3u8"),
        Channel(name: "CCTV-13 新闻",
                url: "http://gaoyitv.6600.org:9901/tsfile/live/faacts/0013_1.m3u8",
                backup: "http://120.198.95.220:9901/tsfile/live/1028_1.m3u8?key=txiptv&playlive=1&down=1"),
        Channel(name: "CCTV-14 少儿",
                url: "http://gaoyitv.6600.org:9901/tsfile/live/faacts/0014_1.m3u8",
                backup: ""),
        Channel(name: "CCTV-15 音乐",
                url: "http://gaoyitv.6600.org:9901/tsfile/live/faacts/0015_1.m3u8",
                backup: "http://107.150.60.122/live/cctv15hd.m3u8")
    ]
    static let defaultIndex = 12        // CCTV-13 新闻
}

struct TVConfig: Codable {
    var muted: Bool = true
    var volume: Double = 0
    // 四个角：左上、右上、右下、左下（屏幕坐标，点，左上原点）
    var corners: [[Double]] = [[2184, 606], [2521, 649], [2496, 839], [2159, 795]]
    var channels: [Channel] = Channel.defaults
    var selected: Int = Channel.defaultIndex
    /// 电视开关：由茶几上的黑色马克杯控制（点一下杯子＝开/关）
    var power: Bool = true
    /// 马克杯中心点（屏幕坐标，点，左上原点）
    var mug: [Double] = [1231, 1126]
    /// 马克杯边长（点）；素材是正方形，改这个就是整只杯子等比缩放
    var mugSize: Double = 104
    /// 天花板两只射灯的黄光位置：每项 [中心x, 中心y, 亮斑宽, 亮斑高]
    var lamps: [[Double]] = [[1917, 169, 76, 42], [1780, 293, 62, 36]]

    static let path = ("~/Library/Application Support/WallTV/config.json" as NSString).expandingTildeInPath

    init() {}

    // 兼容旧版 config：缺字段就用默认值
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        muted = try c.decodeIfPresent(Bool.self, forKey: .muted) ?? true
        volume = try c.decodeIfPresent(Double.self, forKey: .volume) ?? 0
        corners = try c.decodeIfPresent([[Double]].self, forKey: .corners)
            ?? [[2184, 606], [2521, 649], [2496, 839], [2159, 795]]
        channels = try c.decodeIfPresent([Channel].self, forKey: .channels) ?? Channel.defaults
        selected = try c.decodeIfPresent(Int.self, forKey: .selected) ?? Channel.defaultIndex
        power = try c.decodeIfPresent(Bool.self, forKey: .power) ?? true
        mug = try c.decodeIfPresent([Double].self, forKey: .mug) ?? [1231, 1126]
        if mug.count != 2 { mug = [1231, 1126] }
        mugSize = try c.decodeIfPresent(Double.self, forKey: .mugSize) ?? 104
        mugSize = min(max(mugSize, 40), 400)
        lamps = try c.decodeIfPresent([[Double]].self, forKey: .lamps)
            ?? [[1917, 169, 76, 42], [1780, 293, 62, 36]]
        if channels.isEmpty { channels = Channel.defaults }
        selected = min(max(selected, 0), channels.count - 1)
    }

    var current: Channel { channels[min(max(selected, 0), channels.count - 1)] }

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
    private var channel: Channel = TVConfig.load().current
    var onQuadChange: (([CGPoint]) -> Void)?
    /// 每来一帧新的直播画面就往外递一份（幕布要用同一份帧，只有一只播放器）
    var onFrame: ((CIImage) -> Void)?
    /// 幕布放下后电视要"黑屏"：照常拉帧（幕布要播），但电视画成黑玻璃
    var blackout = false
    private var banner: String?
    private var bannerUntil = Date.distantPast
    private var bannerCache: [String: CIImage] = [:]
    private var quad: [CGPoint] = []
    private var loggedFrame = false
    private let ctx = CIContext(options: [.useSoftwareRenderer: false])
    private let nominal = CGSize(width: 680, height: 382)   // 2x 的机身画布
    // 解码上限：电视可见区约 800×870 像素，480P（854×480）够用，不必解 1080P
    private let maxDecode = CGSize(width: 854, height: 480)
    /// 连续这么久没有新画面就重建播放器（低清源起播要缓冲几秒，阈值别设太紧）
    private let stallTimeout: TimeInterval = 9
    private var lastFrameAt = Date()
    /// 电视开关状态（关＝屏幕黑，像拔了电）
    private var powerOn = TVConfig.load().power
    private lazy var offImage: CIImage = makeOffScreen()
    private lazy var bodyImage: CIImage = makeBody()

    init() {
        screenLayer.contentsGravity = .resize
        screenLayer.masksToBounds = false
        screenLayer.contentsScale = 2
        if powerOn { startPlayback() } else { render() }
    }

    var isPowerOn: Bool { powerOn }

    /// 开关电视：关＝暂停并画一帧黑屏；开＝重新起播
    func setPower(_ on: Bool) {
        guard on != powerOn else { return }
        powerOn = on
        if on {
            startPlayback()
        } else {
            player?.pause()
            retryTimer?.invalidate()
            timer?.invalidate()
            render()          // 画一帧“关机黑屏”就停住
        }
        Debug.log("power \(on ? "on" : "off")")
    }

    // MARK: 画面驱动

    private var sources: [String] { [channel.url, channel.backup].filter { !$0.isEmpty } }

    /// 换台：重建播放器，并在画面上短暂显示频道名
    func play(_ ch: Channel) {
        channel = ch
        sourceIndex = 0
        failures = 0
        player?.pause()
        player = nil
        item = nil
        output = nil
        banner = ch.name
        bannerUntil = Date().addingTimeInterval(2.5)
        Debug.log("play \(ch.name) src=\(ch.url)")
        startPlayback()
    }

    /// 短暂闪一条提示（如"画面已摆正"）
    func flashBanner(_ text: String, seconds: Double = 1.8) {
        banner = text
        bannerUntil = Date().addingTimeInterval(seconds)
    }

    /// 重连当前频道（不清横幅）
    /// 音响（声音）开关：直接作用在当前 player 上，不用重连
    func applyAudio(muted: Bool, volume: Double) {
        config.muted = muted
        config.volume = volume
        player?.isMuted = muted
        player?.volume = Float(volume)
        Debug.log("audio muted=\(muted) vol=\(String(format: "%.2f", volume))")
    }

    func reconnect() {
        player?.pause()
        player = nil
        item = nil
        output = nil
        Debug.log("reconnect \(channel.name)")
        startPlayback()
    }

    func startPlayback() {
        retryTimer?.invalidate()
        guard powerOn else { return }
        guard !sources.isEmpty, let u = URL(string: sources[min(sourceIndex, sources.count - 1)]) else { return }
        let it = AVPlayerItem(url: u)
        it.preferredMaximumResolution = maxDecode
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
        lastFrameAt = Date()

        // 看门狗：不看 player.rate（有种源永远停在 unknown、rate 却报 1.0），
        // 只认“多久没拿到新像素”。静音超过 stallTimeout 就重建，第二次换备源。
        retryTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            guard let self, self.powerOn else { return }
            guard let cur = self.player, let curItem = cur.currentItem else { return }
            let silent = Date().timeIntervalSince(self.lastFrameAt)
            let dead = curItem.status == .failed || silent > self.stallTimeout
            guard dead else { return }
            self.failures += 1
            Debug.log("stall x\(self.failures) silent=\(Int(silent))s src=\(self.sourceIndex) st=\(curItem.status.rawValue)")
            if self.failures >= 2, self.sources.count > 1 {
                self.sourceIndex = (self.sourceIndex + 1) % self.sources.count
                self.failures = 0
                Debug.log("failover -> src=\(self.sourceIndex) \(self.sources[self.sourceIndex])")
            }
            self.player?.pause()
            self.startPlayback()
        }
        RunLoop.main.add(retryTimer!, forMode: .common)

        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 25.0, repeats: true) { [weak self] _ in
            self?.render()
        }
        RunLoop.main.add(timer!, forMode: .common)
    }

    // MARK: 频道名横幅

    private func bannerImage(_ text: String) -> CIImage {
        if let c = bannerCache[text] { return c }
        let w = Int(nominal.width), h = Int(nominal.height)
        let ns = NSImage(size: NSSize(width: w, height: h))
        ns.lockFocus()
        NSColor.clear.setFill()
        NSBezierPath(rect: NSRect(x: 0, y: 0, width: w, height: h)).fill()
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 30, weight: .semibold),
            .foregroundColor: NSColor.white
        ]
        let ts = (text as NSString).size(withAttributes: attrs)
        let pad: CGFloat = 16
        let box = NSRect(x: 26, y: 26, width: ts.width + pad * 2, height: ts.height + pad)
        NSColor.black.withAlphaComponent(0.66).setFill()
        NSBezierPath(roundedRect: box, xRadius: 9, yRadius: 9).fill()
        (text as NSString).draw(at: NSPoint(x: box.minX + pad, y: box.minY + pad / 2), withAttributes: attrs)
        ns.unlockFocus()
        // Retina 下 tiff 是 2 倍像素，这里统一缩回机身画布尺寸
        let raw = CIImage(data: ns.tiffRepresentation!)!
        let k = nominal.width / raw.extent.width
        let ci = k == 1 ? raw : raw.transformed(by: CGAffineTransform(scaleX: k, y: k))
        bannerCache[text] = ci
        return ci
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

    /// 关机画面：黑色玻璃，带一点上方的反光和极淡的轮廓，像面板断了电
    private func makeOffScreen() -> CIImage {
        let w = Int(nominal.width), h = Int(nominal.height)
        let inset: CGFloat = 12
        let inner = CGRect(x: inset, y: inset,
                           width: nominal.width - inset * 2, height: nominal.height - inset * 2)
        guard let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return CIImage(color: .black).cropped(to: CGRect(origin: .zero, size: nominal))
        }
        c.clear(CGRect(x: 0, y: 0, width: w, height: h))
        // 玻璃底色：中间略亮、四角更暗
        let colors = [NSColor(srgbRed: 0.055, green: 0.058, blue: 0.066, alpha: 1).cgColor,
                      NSColor(srgbRed: 0.028, green: 0.030, blue: 0.036, alpha: 1).cgColor,
                      NSColor(srgbRed: 0.012, green: 0.013, blue: 0.016, alpha: 1).cgColor] as CFArray
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors,
                              locations: [0, 0.55, 1]) {
            c.saveGState()
            c.addPath(CGPath(roundedRect: inner, cornerWidth: 3, cornerHeight: 3, transform: nil))
            c.clip()
            c.drawLinearGradient(g, start: CGPoint(x: inner.midX, y: inner.maxY),
                                 end: CGPoint(x: inner.midX, y: inner.minY), options: [])
            // 斜向的一道弱反光
            c.setFillColor(NSColor.white.withAlphaComponent(0.035).cgColor)
            c.beginPath()
            c.move(to: CGPoint(x: inner.minX, y: inner.maxY * 0.62))
            c.addLine(to: CGPoint(x: inner.maxX, y: inner.maxY))
            c.addLine(to: CGPoint(x: inner.maxX, y: inner.maxY))
            c.addLine(to: CGPoint(x: inner.minX, y: inner.maxY * 0.62))
            c.closePath()
            c.fillPath()
            c.restoreGState()
        }
        // 面板边缘一圈极细的亮边
        c.setStrokeColor(NSColor.white.withAlphaComponent(0.09).cgColor)
        c.setLineWidth(1.5)
        c.addPath(CGPath(roundedRect: inner.insetBy(dx: 0.75, dy: 0.75),
                         cornerWidth: 3, cornerHeight: 3, transform: nil))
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
        onQuadChange?(q)
        render()
    }

    private func render() {
        guard quad.count == 4 else { return }
        let video: CIImage
        if powerOn {
            guard let out = output, let player else { return }
            // 直播流必须按主机时钟换算成 item time 取帧；
            // 直接用 player.currentTime() 在播放列表滚动后会失配，画面就卡住不动。
            let t = out.itemTime(forHostTime: CACurrentMediaTime())
            guard t.isValid else { return }
            _ = player
            guard out.hasNewPixelBuffer(forItemTime: t),
                  let buf = out.copyPixelBuffer(forItemTime: t, itemTimeForDisplay: nil) else {
                return   // 没有新帧就沿用上一张
            }
            lastFrameAt = Date()          // 有画面就续命，看门狗据此判断是否卡死
            let frame = CIImage(cvPixelBuffer: buf)
            onFrame?(frame)               // 幕布要用同一帧
            video = blackout ? offImage : frame
        } else {
            video = offImage             // 关机：只画一帧黑色玻璃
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

        if let b = banner, Date() < bannerUntil {
            composed = bannerImage(b).composited(over: composed)
        }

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
            if !loggedFrame {
                loggedFrame = true
                Debug.log("first frame out=\(cg.width)x\(cg.height) src=\(Int(video.extent.width))x\(Int(video.extent.height))")
            }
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
        let pill = NSRect(x: (bounds.width - ts.width - 26) / 2, y: 34,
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

    override func mouseUp(with event: NSEvent) {
        dragIndex = nil
        moveStart = nil
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 36 || event.keyCode == 53 || event.keyCode == 76 { onDone?() }
    }
}

// MARK: - 杯子调整视图（拖动移位 / 拖角缩放）

final class MugEditView: NSView {
    var center: CGPoint = .zero { didSet { needsDisplay = true } }
    var side: CGFloat = 104 { didSet { needsDisplay = true } }
    /// 高/宽比；天花板透视里的吸顶件是椭圆的，杯子保持 1
    var aspect: CGFloat = 1 { didSet { needsDisplay = true } }
    var label = "拖杯子挪位置 · 拖四角缩放"
    var onChange: ((CGPoint, CGFloat) -> Void)?
    var onDone: (() -> Void)?
    private var draggingCorner = false
    private var moving = false
    private var lastPoint: CGPoint = .zero
    private let hitRadius: CGFloat = 22

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    private var rect: CGRect {
        let h = side * aspect
        return CGRect(x: center.x - side / 2, y: center.y - h / 2, width: side, height: h)
    }
    private func cornerPoints() -> [CGPoint] {
        let r = rect
        return [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.minY),
                CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY)]
    }

    override func draw(_ dirtyRect: NSRect) {
        let r = rect
        let path = NSBezierPath(rect: r)
        NSColor(srgbRed: 0.35, green: 0.75, blue: 1, alpha: 0.95).setStroke()
        path.lineWidth = 1.4
        path.setLineDash([6, 4], count: 2, phase: 0)
        path.stroke()

        for c in cornerPoints() {
            let dot = NSBezierPath(ovalIn: CGRect(x: c.x - 7, y: c.y - 7, width: 14, height: 14).insetBy(dx: 2.5, dy: 2.5))
            NSColor.white.setFill(); dot.fill()
            NSColor(srgbRed: 0.18, green: 0.55, blue: 1, alpha: 1).setStroke()
            dot.lineWidth = 2.2; dot.stroke()
        }

        let hint = "\(label) · 回车确认（\(Int(side))pt）"
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: NSColor.white
        ]
        let ts = (hint as NSString).size(withAttributes: attrs)
        let pill = NSRect(x: (bounds.width - ts.width - 26) / 2, y: 34,
                          width: ts.width + 26, height: ts.height + 11)
        NSColor(srgbRed: 0.11, green: 0.12, blue: 0.14, alpha: 0.92).setFill()
        NSBezierPath(roundedRect: pill, xRadius: pill.height / 2, yRadius: pill.height / 2).fill()
        (hint as NSString).draw(at: NSPoint(x: pill.minX + 13, y: pill.minY + 5.5), withAttributes: attrs)
    }

    override func mouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        lastPoint = p
        draggingCorner = cornerPoints().contains { hypot($0.x - p.x, $0.y - p.y) < hitRadius }
        moving = !draggingCorner && rect.insetBy(dx: -2, dy: -2).contains(p)
        if !draggingCorner && !moving && event.clickCount == 2 { onDone?() }
    }

    override func mouseDragged(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        if draggingCorner {
            // 中心不动，按到中心的距离等比缩放
            let d = max(abs(p.x - center.x), abs(p.y - center.y) / max(aspect, 0.2)) * 2
            side = min(max(d, 40), 400)
            onChange?(center, side)
        } else if moving {
            center = CGPoint(x: center.x + (p.x - lastPoint.x), y: center.y + (p.y - lastPoint.y))
            lastPoint = p
            onChange?(center, side)
        }
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 36 || event.keyCode == 53 || event.keyCode == 76 { onDone?() }
    }
}

enum Debug {
    static func log(_ msg: String) {
        let line = "\(Date()) \(msg)\n"
        let p = ("~/Library/Application Support/WallTV/debug.log" as NSString).expandingTildeInPath
        if let fh = FileHandle(forWritingAtPath: p) {
            fh.seekToEndOfFile(); fh.write(line.data(using: .utf8)!); try? fh.close()
        } else {
            try? line.write(toFile: p, atomically: true, encoding: .utf8)
        }
    }
}

// MARK: - 点电视换台（隐形命中窗）

final class HitView: NSView {
    var quad: [CGPoint] = []              // 屏幕坐标，左上原点
    var onTripleClick: ((NSPoint) -> Void)?
    var onDoubleClick: (() -> Void)?      // 双击：放下幕布 / 收起幕布
    private var taps: [Date] = []         // 自己数三击，不依赖 clickCount
    private var pendingDouble: DispatchWorkItem?

    override var acceptsFirstResponder: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }

    /// 整窗可点：不再用多边形判定。窗口本身就跟电视同尺寸，
    /// 少这点判定比"点击被 hitTest 吞掉"划算得多。
    override func hitTest(_ point: NSPoint) -> NSView? { self }

    override func mouseDown(with event: NSEvent) {
        let sp = window?.convertPoint(toScreen: event.locationInWindow) ?? .zero
        Debug.log("click n=\(event.clickCount) screen=(\(Int(sp.x)),\(Int(sp.y)))")

        // 三击判定：1.6s 内连点三下即算，clickCount 只作参考
        let now = Date()
        taps = taps.filter { now.timeIntervalSince($0) < 1.6 }
        taps.append(now)
        pendingDouble?.cancel()           // 有新点击就先撤掉待执行的"双击摆正"
        pendingDouble = nil

        if event.clickCount >= 3 || taps.count >= 3 {
            taps.removeAll()
            Debug.log("triple -> menu")
            onTripleClick?(NSEvent.mouseLocation)
            return
        }

        // 双击判定：等 0.42s，确认没有第三下再动作（否则三击换台会被抢先）
        if event.clickCount == 2 || taps.count == 2 {
            let work = DispatchWorkItem { [weak self] in
                guard let self, self.taps.count == 2 else { return }
                self.taps.removeAll()
                Debug.log("double -> straighten")
                self.onDoubleClick?()
            }
            pendingDouble = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.42, execute: work)
        }
    }
}

// MARK: - 电源开关：茶几上的黑色马克杯

final class MugHitView: NSView {
    var onTap: (() -> Void)?
    override var acceptsFirstResponder: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
    override func hitTest(_ point: NSPoint) -> NSView? { self }

    override func mouseDown(with event: NSEvent) {
        Debug.log("mug click")
        onTap?()
    }
}

// MARK: - 幕布美术（投影幕布：暗色哑光布面 + 卷轴 + 下坠配重杆）

enum CurtainArt {
    private static func ctx(_ w: Int, _ h: Int) -> CGContext? {
        CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                  space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    }

    /// 布面四周的黑边（点）：左右 / 底（顶边藏在卷轴盒里）
    static let sideBorder: CGFloat = 17
    static let bottomBorder: CGFloat = 40

    /// 布面：黑色包边 + 中间一块哑光白投影面（带织纹与贴边内阴影）
    static func fabric(size: CGSize) -> CGImage? {
        let s: CGFloat = 2
        let w = Int(size.width * s), h = Int(size.height * s)
        guard w > 2, h > 2, let c = ctx(w, h) else { return nil }
        let W = CGFloat(w), H = CGFloat(h)
        let board = CGRect(x: sideBorder * s, y: bottomBorder * s,
                           width: W - sideBorder * s * 2, height: H - bottomBorder * s)
        guard board.width > 4, board.height > 4 else { return nil }

        // 包边：近黑，带一点绒面渐变
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [NSColor(srgbRed: 0.078, green: 0.079, blue: 0.088, alpha: 1).cgColor,
                                       NSColor(srgbRed: 0.040, green: 0.041, blue: 0.046, alpha: 1).cgColor] as CFArray,
                              locations: [0, 1]) {
            c.drawLinearGradient(g, start: CGPoint(x: 0, y: H), end: CGPoint(x: 0, y: 0), options: [])
        }

        // 投影面：哑光白，微暖，上亮下暗
        c.saveGState()
        c.clip(to: board)
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [NSColor(srgbRed: 0.858, green: 0.850, blue: 0.834, alpha: 1).cgColor,
                                       NSColor(srgbRed: 0.792, green: 0.785, blue: 0.770, alpha: 1).cgColor,
                                       NSColor(srgbRed: 0.702, green: 0.696, blue: 0.684, alpha: 1).cgColor] as CFArray,
                              locations: [0, 0.6, 1]) {
            c.drawLinearGradient(g, start: CGPoint(x: 0, y: board.maxY), end: CGPoint(x: 0, y: board.minY),
                                 options: [])
        }
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [NSColor.white.withAlphaComponent(0.10).cgColor,
                                       NSColor.white.withAlphaComponent(0.0).cgColor] as CFArray,
                              locations: [0, 1]) {
            c.drawRadialGradient(g, startCenter: CGPoint(x: board.midX, y: board.midY + board.height * 0.1),
                                 startRadius: 0,
                                 endCenter: CGPoint(x: board.midX, y: board.midY + board.height * 0.1),
                                 endRadius: board.width * 0.8, options: [])
        }

        // 织纹：极细的经纬噪点 + 竖向拉丝
        var seed: UInt64 = 0x2545F4914F6CDD1D
        func rnd() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double((seed >> 33) % 10000) / 10000.0
        }
        for _ in 0..<5200 {
            let x = board.minX + rnd() * board.width
            let y = board.minY + rnd() * board.height
            let light = rnd() > 0.45
            let a = 0.020 + rnd() * 0.020
            c.setFillColor((light ? NSColor.white : NSColor.black).withAlphaComponent(a).cgColor)
            c.fill(CGRect(x: x, y: y, width: 1.3, height: 1.3))
        }
        var sx = board.minX
        while sx < board.maxX {
            c.setFillColor(NSColor.black.withAlphaComponent(0.012).cgColor)
            c.fill(CGRect(x: sx, y: board.minY, width: 0.9, height: board.height))
            sx += 4
        }

        // 贴边内阴影：布面绷在框上，四周压一点暗
        let d: CGFloat = 26 * s
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [NSColor.black.withAlphaComponent(0.20).cgColor,
                                       NSColor.black.withAlphaComponent(0.0).cgColor] as CFArray,
                              locations: [0, 1]) {
            c.drawLinearGradient(g, start: CGPoint(x: board.minX, y: board.midY),
                                 end: CGPoint(x: board.minX + d, y: board.midY), options: [])
            c.drawLinearGradient(g, start: CGPoint(x: board.maxX, y: board.midY),
                                 end: CGPoint(x: board.maxX - d, y: board.midY), options: [])
            c.drawLinearGradient(g, start: CGPoint(x: board.midX, y: board.minY),
                                 end: CGPoint(x: board.midX, y: board.minY + d * 0.8), options: [])
            c.drawLinearGradient(g, start: CGPoint(x: board.midX, y: board.maxY),
                                 end: CGPoint(x: board.midX, y: board.maxY - d * 1.1), options: [])
        }
        c.restoreGState()

        // 白面外沿一道极细的暗缝，像布面收边
        c.setStrokeColor(NSColor.black.withAlphaComponent(0.55).cgColor)
        c.setLineWidth(1.2)
        c.stroke(board.insetBy(dx: -0.6, dy: -0.6))
        return c.makeImage()
    }

    /// 下坠配重杆（幕布前沿的那根金属边）
    static func bar(width: CGFloat) -> CGImage? {
        let s: CGFloat = 2
        let w = Int(width * s), h = 36
        guard w > 2, let c = ctx(w, h) else { return nil }
        let W = CGFloat(w), H = CGFloat(h)
        let r = CGRect(x: 0, y: 0, width: W, height: H)
        let path = CGPath(roundedRect: r.insetBy(dx: 1, dy: 1), cornerWidth: 5, cornerHeight: 5, transform: nil)
        c.saveGState()
        c.addPath(path)
        c.clip()
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [NSColor(srgbRed: 0.255, green: 0.262, blue: 0.278, alpha: 1).cgColor,
                                       NSColor(srgbRed: 0.115, green: 0.118, blue: 0.128, alpha: 1).cgColor] as CFArray,
                              locations: [0, 1]) {
            c.drawLinearGradient(g, start: CGPoint(x: 0, y: H), end: CGPoint(x: 0, y: 0), options: [])
        }
        c.setFillColor(NSColor.white.withAlphaComponent(0.16).cgColor)
        c.fill(CGRect(x: 0, y: H - 3, width: W, height: 1.6))
        c.setFillColor(NSColor.black.withAlphaComponent(0.35).cgColor)
        c.fill(CGRect(x: 0, y: 0, width: W, height: 4))
        c.restoreGState()
        return c.makeImage()
    }

    /// 卷轴盒（挂在天花板下方，布从这里吐出来）
    static func cassette(width: CGFloat) -> CGImage? {
        let s: CGFloat = 2
        let w = Int(width * s), h = 30
        guard w > 2, let c = ctx(w, h) else { return nil }
        let W = CGFloat(w), H = CGFloat(h)
        c.saveGState()
        c.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: W, height: H),
                         cornerWidth: 3, cornerHeight: 3, transform: nil))
        c.clip()
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [NSColor(srgbRed: 0.175, green: 0.180, blue: 0.192, alpha: 1).cgColor,
                                       NSColor(srgbRed: 0.088, green: 0.090, blue: 0.098, alpha: 1).cgColor] as CFArray,
                              locations: [0, 1]) {
            c.drawLinearGradient(g, start: CGPoint(x: 0, y: H), end: CGPoint(x: 0, y: 0), options: [])
        }
        c.setFillColor(NSColor.white.withAlphaComponent(0.14).cgColor)
        c.fill(CGRect(x: 0, y: H - 2, width: W, height: 1.4))
        c.setFillColor(NSColor.black.withAlphaComponent(0.55).cgColor)
        c.fill(CGRect(x: 0, y: 0, width: W, height: 5))
        c.restoreGState()
        return c.makeImage()
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, CAAnimationDelegate {
    var window: NSWindow!
    var renderer = TVRenderer()
    var editView: EditView!
    var config = TVConfig.load()
    var hitWindow: NSWindow?
    var hitView: HitView?
    var statusItem: NSStatusItem?
    var mugWindow: NSWindow?
    var mugLayer: CALayer?
    var mugEditView: MugEditView!
    private var editingMug = false
    var lampOn: [CALayer] = []
    var lampOff: [CALayer] = []
    var lampWindows: [NSWindow] = []
    let mugEditFlag = ("~/Library/Application Support/WallTV/mugedit.on" as NSString).expandingTildeInPath
    // 幕布（双击电视放下 / 再双击收起）
    var curtainContainer: CALayer?
    var curtainMask: CALayer?
    var curtainVideo: CALayer?
    var curtainBar: CALayer?
    var curtainCassette: CALayer?
    var curtainWindow: NSWindow?
    private var curtainDown = false
    private var curtainAnimating = false
    private var frameCtx: CIContext?
    /// 幕布降下 / 收起各用多久（秒）
    let dropDuration: CFTimeInterval = 2.2
    let liftDuration: CFTimeInterval = 1.6
    let curtainFlag = ("~/Library/Application Support/WallTV/curtain.on" as NSString).expandingTildeInPath
    private var editing = false
    private var globalMonitor: Any?
    private var globalTaps: [Date] = []
    private var tick = 0
    private var timer: Timer?
    let editFlag = ("~/Library/Application Support/WallTV/edit.on" as NSString).expandingTildeInPath
    let menuFlag = ("~/Library/Application Support/WallTV/menu.on" as NSString).expandingTildeInPath

    static func pointInQuad(_ quad: [CGPoint], _ p: CGPoint) -> Bool {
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

    /// 兜底：即使命中窗收不到点击，也能靠全局鼠标监听发现"在电视上连点三下"
    func installGlobalClickWatcher() {
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown]) { [weak self] _ in
            guard let self, !self.editing else { return }
            let screen = NSScreen.screens.first { $0.frame.minX == 0 } ?? NSScreen.main!
            let poly = self.config.quad.map { CGPoint(x: $0.x, y: screen.frame.maxY - $0.y) }
            let p = NSEvent.mouseLocation
            guard Self.pointInQuad(poly, p) else { return }
            let now = Date()
            self.globalTaps = self.globalTaps.filter { now.timeIntervalSince($0) < 1.6 }
            self.globalTaps.append(now)
            Debug.log("global click in tv n=\(self.globalTaps.count)")
            if self.globalTaps.count >= 3 {
                self.globalTaps.removeAll()
                self.showChannelMenu(at: p)
            }
        }
        Debug.log("global monitor=\(globalMonitor != nil)")
    }

    /// 节目单弹出的锚点：电视中心偏左，避免贴着屏幕右边缘
    func menuAnchor() -> NSPoint {
        let screen = NSScreen.screens.first { $0.frame.minX == 0 } ?? NSScreen.main!
        let q = config.quad
        let cx = q.map { $0.x }.reduce(0, +) / 4
        let cy = q.map { $0.y }.reduce(0, +) / 4
        return NSPoint(x: cx, y: screen.frame.maxY - cy)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Debug.log("launched v3")
        NSApp.setActivationPolicy(.accessory)
        buildWindow()
        buildStatusItem()
        installGlobalClickWatcher()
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

        mugEditView = MugEditView(frame: NSRect(origin: .zero, size: f.size))
        mugEditView.center = CGPoint(x: config.mug[0], y: config.mug[1])
        mugEditView.side = CGFloat(config.mugSize)
        mugEditView.isHidden = true
        mugEditView.onChange = { [weak self] c, sz in
            guard let self else { return }
            self.config.mug = [Double(c.x), Double(c.y)]
            self.config.mugSize = Double(sz)
            self.mugLayer?.frame = self.mugRect()
        }
        mugEditView.onDone = { [weak self] in self?.endMugEditing(save: true) }
        view.addSubview(mugEditView)


        window.contentView = view
        window.orderFrontRegardless()
        renderer.onQuadChange = { [weak self] q in self?.syncHitWindow(q) }
        renderer.onFrame = { [weak self] img in self?.pushCurtainFrame(img) }
        renderer.blackout = false
        curtainDown = false
        curtainAnimating = false
        curtainWindow?.orderOut(nil)
        curtainWindow = nil
        renderer.apply(quad: config.quad)
        buildMug()
        buildLamps()
        buildCurtain()
    }

    // MARK: 电源开关（黑色马克杯）

    /// 马克杯在屏幕上的矩形（AppKit 坐标，y 向上）
    func mugRect() -> NSRect {
        let screen = NSScreen.screens.first { $0.frame.minX == 0 } ?? NSScreen.main!
        let side = CGFloat(config.mugSize)
        let cx = config.mug[0]
        let cy = screen.frame.maxY - config.mug[1]
        return NSRect(x: cx - side / 2, y: cy - side / 2, width: side, height: side)
    }

    /// 开机＝黑杯，关机＝白杯（两种状态的轮廓逐像素一致，切换时不会跳）
    func mugImage(powerOn: Bool) -> NSImage? {
        let name = powerOn ? "mug.png" : "mug-white.png"
        if let u = Bundle.main.resourceURL?.appendingPathComponent(name),
           let i = NSImage(contentsOf: u) { return i }
        let p = ("~/Library/Application Support/WallTV/" as NSString)
            .appendingPathComponent(name)
        return NSImage(contentsOfFile: p)
    }

    func buildMug() {
        guard let img = mugImage(powerOn: config.power) else { Debug.log("mug image missing"); return }
        let r = mugRect()
        let l = CALayer()
        l.frame = r
        l.contents = img
        l.contentsGravity = .resizeAspect
        l.contentsScale = 2
        window.contentView?.layer?.addSublayer(l)
        mugLayer = l

        let w = NSWindow(contentRect: r, styleMask: [.borderless], backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.ignoresMouseEvents = false
        w.isMovable = false
        w.level = NSWindow.Level(rawValue: hitLevel())
        w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        let v = MugHitView(frame: NSRect(origin: .zero, size: r.size))
        v.onTap = { [weak self] in self?.togglePower() }
        w.contentView = v
        w.orderFrontRegardless()
        mugWindow = w
        Debug.log("mug window=\(r) level=\(hitLevel()) power=\(config.power ? "on" : "off")")
    }

    // MARK: 天花板射灯＝声音开关（亮灯有声 / 灯灭无声）

    /// 一只灯的贴图矩形：中心(逻辑点) + 贴图宽高(点)
    func lampRect(_ l: [Double]) -> NSRect {
        let screen = NSScreen.screens.first { $0.frame.minX == 0 } ?? NSScreen.main!
        let w = CGFloat(l[2]), h = CGFloat(l[3])
        return NSRect(x: l[0] - w / 2, y: screen.frame.maxY - l[1] - h / 2, width: w, height: h)
    }

    /// 贴图直接取自壁纸原像素：亮灯＝截取原灯，熄灯＝从上方干净天花板借一块补上
    func lampImage(_ i: Int, on: Bool) -> NSImage? {
        let name = "lamp\(i)-\(on ? "on" : "off").png"
        if let u = Bundle.main.resourceURL?.appendingPathComponent(name),
           let img = NSImage(contentsOf: u) { return img }
        let p = ("~/Library/Application Support/WallTV/" as NSString).appendingPathComponent(name)
        return NSImage(contentsOfFile: p)
    }

    func buildLamps() {
        for w in lampWindows { w.orderOut(nil) }
        lampWindows.removeAll()
        lampOn.removeAll()
        lampOff.removeAll()
        for (i, l) in config.lamps.enumerated() where l.count == 4 {
            guard let onImg = lampImage(i, on: true), let offImg = lampImage(i, on: false) else {
                Debug.log("lamp \(i) image missing"); continue
            }
            let r = lampRect(l)
            let off = CALayer()
            off.frame = r
            off.contents = offImg
            off.contentsGravity = .resize
            off.contentsScale = 2
            window.contentView?.layer?.addSublayer(off)
            lampOff.append(off)

            let on = CALayer()
            on.frame = CGRect(origin: .zero, size: r.size)   // 相对父图层，不是屏幕坐标
            on.contents = onImg
            on.contentsGravity = .resize
            on.contentsScale = 2
            on.isHidden = config.muted
            off.addSublayer(on)
            lampOn.append(on)

            // 点击区：贴图的中间部分，够点又不挡别处
            let hit = NSRect(x: r.midX - r.width * 0.35, y: r.midY - r.height * 0.35,
                             width: r.width * 0.70, height: r.height * 0.70)
            let w = NSWindow(contentRect: hit, styleMask: [.borderless], backing: .buffered, defer: false)
            w.isOpaque = false
            w.backgroundColor = .clear
            w.hasShadow = false
            w.ignoresMouseEvents = false
            w.isMovable = false
            w.level = NSWindow.Level(rawValue: hitLevel())
            w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
            let v = MugHitView(frame: NSRect(origin: .zero, size: hit.size))
            v.onTap = { [weak self] in self?.toggleSound() }
            w.contentView = v
            w.orderFrontRegardless()
            lampWindows.append(w)
            Debug.log("lamp \(i) rect=\(r) hit=\(hit) muted=\(config.muted)")
        }
    }

    // MARK: 幕布（双击电视缓缓降下，画面转到幕布上；再双击收起）

    /// 幕布几何：卷轴盒挂在电视上方 40 点，布面兜到电视下沿往下 26 点
    func curtainLayout() -> (cassette: CGRect, fabric: CGRect) {
        let screen = NSScreen.screens.first { $0.frame.minX == 0 } ?? NSScreen.main!
        let H = screen.frame.height
        let q = config.quad
        let minX = q.map { $0.x }.min()!, maxX = q.map { $0.x }.max()!
        let minY = q.map { $0.y }.min()!, maxY = q.map { $0.y }.max()!
        let cx = (minX + maxX) / 2
        var w = (maxX - minX) + 64          // 比电视略宽，能把电视整个盖住
        let topY = H - minY
        let botY = H - maxY
        let cassH: CGFloat = 15
        // 别越过屏幕边（电视本来就贴右墙，右边只剩几十点）
        let margin: CGFloat = 10
        if cx + w / 2 > screen.frame.width - margin {
            w = (screen.frame.width - margin - cx) * 2
        }
        if cx - w / 2 < margin { w = (cx - margin) * 2 }
        let cassette = CGRect(x: cx - w / 2 - 7, y: topY + 40 - cassH, width: w + 14, height: cassH)
        let fabricTop = cassette.minY - 1
        let fabricBot = botY - 58      // 下沿拖到壁炉上方一点，才像一块挂下来的布
        let fabric = CGRect(x: cx - w / 2, y: fabricBot, width: w,
                            height: max(30, fabricTop - fabricBot))
        return (cassette, fabric)
    }

    func buildCurtain() {
        curtainContainer?.removeFromSuperlayer()
        curtainCassette?.removeFromSuperlayer()
        curtainContainer = nil; curtainCassette = nil; curtainMask = nil
        curtainVideo = nil; curtainBar = nil
        guard let root = window.contentView?.layer else { return }
        let L = curtainLayout()

        let container = CALayer()
        container.frame = L.fabric
        container.isHidden = true
        // 幕布挂在墙前面：给个软阴影，才不会像贴在墙上的一块板
        container.shadowColor = NSColor.black.cgColor
        container.shadowOpacity = 0.55
        container.shadowRadius = 22
        container.shadowOffset = CGSize(width: -8, height: -6)

        // 遮罩：布面从卷轴处一点点"吐"出来（高度 0 → 全高）
        let mask = CALayer()
        mask.backgroundColor = NSColor.black.cgColor
        mask.anchorPoint = CGPoint(x: 0, y: 1)
        mask.position = CGPoint(x: 0, y: L.fabric.height)
        mask.bounds = CGRect(x: 0, y: 0, width: L.fabric.width, height: 0)
        container.mask = mask

        let fabric = CALayer()
        fabric.frame = CGRect(origin: .zero, size: L.fabric.size)
        fabric.contents = CurtainArt.fabric(size: L.fabric.size)
        fabric.contentsGravity = .resize
        fabric.contentsScale = 2
        container.addSublayer(fabric)

        // 画面区：正好落在布面中间那块白投影面上（和电视上看到的是同一块构图）
        let vw = max(40, L.fabric.width - CurtainArt.sideBorder * 2)
        let vh = max(40, L.fabric.height - CurtainArt.bottomBorder)
        let video = CALayer()
        video.frame = CGRect(x: CurtainArt.sideBorder, y: CurtainArt.bottomBorder,
                             width: vw, height: vh)
        video.contentsGravity = .resize
        video.backgroundColor = NSColor.black.cgColor
        video.opacity = 0
        container.addSublayer(video)

        // 前沿配重杆
        let bar = CALayer()
        bar.bounds = CGRect(x: 0, y: 0, width: L.fabric.width + 4, height: 18)
        bar.position = CGPoint(x: L.fabric.width / 2, y: 0)
        bar.contents = CurtainArt.bar(width: L.fabric.width + 4)
        bar.contentsGravity = .resize
        bar.contentsScale = 2
        container.addSublayer(bar)

        let cass = CALayer()
        cass.frame = L.cassette
        cass.contents = CurtainArt.cassette(width: L.cassette.width)
        cass.contentsGravity = .resize
        cass.contentsScale = 2
        cass.isHidden = true

        root.addSublayer(container)
        root.addSublayer(cass)
        curtainContainer = container
        curtainMask = mask
        curtainVideo = video
        curtainBar = bar
        curtainCassette = cass
        Debug.log("curtain build fabric=\(L.fabric) cassette=\(L.cassette)")
    }

    func lowerCurtain() {
        guard !curtainDown, !curtainAnimating, !editing, !editingMug else { return }
        buildCurtain()
        guard let c = curtainContainer, let mask = curtainMask, let bar = curtainBar,
              let cass = curtainCassette else { return }
        let W = c.bounds.width, Hh = c.bounds.height
        curtainAnimating = true
        c.isHidden = false
        cass.isHidden = false
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        mask.bounds = CGRect(x: 0, y: 0, width: W, height: 0)
        bar.position = CGPoint(x: W / 2, y: 0)
        curtainVideo?.opacity = 0
        curtainVideo?.contents = nil
        cass.opacity = 0
        CATransaction.commit()

        // 落下的那一秒多：只在 CATransaction 完成回调里接下一步
        let t = CAMediaTimingFunction(name: .easeInEaseOut)
        let grow = CABasicAnimation(keyPath: "bounds.size.height")
        grow.fromValue = 0
        grow.toValue = Hh
        grow.duration = dropDuration
        grow.timingFunction = t
        grow.delegate = self
        mask.bounds = CGRect(x: 0, y: 0, width: W, height: Hh)    // 模型层同步到终值
        mask.add(grow, forKey: "drop")

        let slide = CABasicAnimation(keyPath: "position.y")
        slide.fromValue = 0
        slide.toValue = Hh
        slide.duration = dropDuration
        slide.timingFunction = t
        bar.position = CGPoint(x: W / 2, y: Hh)
        bar.add(slide, forKey: "drop")

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0
        fade.toValue = 1
        fade.duration = 0.25
        cass.opacity = 1
        cass.add(fade, forKey: "in")
        Debug.log("curtain lowering h=\(Hh) w=\(W)")
    }

    private func curtainDidLower() {
        guard curtainDown == false else { return }
        curtainAnimating = false
        curtainDown = true
        renderer.blackout = true          // 电视同时变黑屏（拉流不停，帧给幕布）
        renderer.apply(quad: config.quad)
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.4)
        curtainVideo?.opacity = 1
        CATransaction.commit()
        hitWindow?.orderOut(nil)          // 幕布在前面，双击要落到幕布上
        buildCurtainHit()
        Debug.log("curtain down")
    }

    func raiseCurtain() {
        guard curtainDown, !curtainAnimating else { return }
        curtainAnimating = true
        curtainVideo?.opacity = 0
        curtainVideo?.contents = nil
        renderer.blackout = false
        renderer.apply(quad: config.quad)
        guard let c = curtainContainer, let mask = curtainMask,
              let bar = curtainBar, let cass = curtainCassette else {
            curtainDown = false; curtainAnimating = false; return
        }
        let W = c.bounds.width
        let t = CAMediaTimingFunction(name: .easeInEaseOut)
        let shrink = CABasicAnimation(keyPath: "bounds.size.height")
        shrink.fromValue = mask.bounds.height
        shrink.toValue = 0
        shrink.duration = liftDuration
        shrink.timingFunction = t
        shrink.delegate = self
        mask.bounds = CGRect(x: 0, y: 0, width: W, height: 0)
        mask.add(shrink, forKey: "lift")

        let slide = CABasicAnimation(keyPath: "position.y")
        slide.fromValue = bar.position.y
        slide.toValue = 0
        slide.duration = liftDuration
        slide.timingFunction = t
        bar.position = CGPoint(x: W / 2, y: 0)
        bar.add(slide, forKey: "lift")

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 1
        fade.toValue = 0
        fade.duration = 0.2
        fade.beginTime = CACurrentMediaTime() + liftDuration - 0.2
        fade.fillMode = .backwards
        cass.opacity = 1
        cass.add(fade, forKey: "out")

        Debug.log("curtain raising")
    }

    private func curtainDidRaise() {
        curtainContainer?.isHidden = true
        curtainCassette?.isHidden = true
        curtainDown = false
        curtainAnimating = false
        curtainWindow?.orderOut(nil)
        curtainWindow = nil
        hitWindow?.orderFrontRegardless()
        Debug.log("curtain up")
    }

    // 动画结束回调：curtainDown 此时还没翻，据此判断是"降完"还是"收完"
    func animationDidStop(_ anim: CAAnimation, finished flag: Bool) {
        guard flag, (anim as? CABasicAnimation)?.keyPath == "bounds.size.height" else { return }
        if curtainDown { curtainDidRaise() } else { curtainDidLower() }
    }

    func toggleCurtain() {
        if curtainDown { raiseCurtain() } else { lowerCurtain() }
    }

    /// 幕布上的画面：跟电视共用同一只播放器的同一帧
    func pushCurtainFrame(_ img: CIImage) {
        guard curtainDown, !curtainAnimating, let v = curtainVideo else { return }
        let e = img.extent
        guard e.width > 1, e.height > 1 else { return }
        if frameCtx == nil { frameCtx = CIContext(options: [.useSoftwareRenderer: false]) }
        if let cg = frameCtx!.createCGImage(img, from: e) { v.contents = cg }
    }

    func buildCurtainHit() {
        curtainWindow?.orderOut(nil)
        curtainWindow = nil
        guard let c = curtainContainer else { return }
        let r = c.frame
        let w = NSWindow(contentRect: r, styleMask: [.borderless], backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.ignoresMouseEvents = false
        w.isMovable = false
        w.level = NSWindow.Level(rawValue: hitLevel())
        w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        let v = HitView(frame: NSRect(origin: .zero, size: r.size))
        v.quad = config.quad
        v.onDoubleClick = { [weak self] in self?.raiseCurtain() }
        w.contentView = v
        w.orderFrontRegardless()
        curtainWindow = w
        Debug.log("curtain hit=\(r)")
    }

    /// 亮灯＝有声，灯灭＝无声
    func toggleSound() {
        config.muted.toggle()
        if !config.muted && config.volume < 0.05 { config.volume = 0.8 }
        config.save()
        renderer.applyAudio(muted: config.muted, volume: config.volume)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for l in lampOn { l.isHidden = config.muted }
        CATransaction.commit()
        for w in lampWindows { w.orderFrontRegardless() }
        Debug.log("sound -> \(config.muted ? "灯灭/无声" : "亮灯/有声")")
    }

    /// 点杯子＝按电源键
    func togglePower() {
        config.power.toggle()
        config.save()
        renderer.setPower(config.power)
        // 黑杯＝开机，白杯＝关机；关掉隐式动画，避免切换时闪一下
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        mugLayer?.contents = mugImage(powerOn: config.power)
        CATransaction.commit()
        mugWindow?.orderFrontRegardless()
        Debug.log("mug -> power \(config.power ? "on" : "off")")
    }

    /// 隐形命中窗：跟电视同尺寸，只为接住点电视的鼠标事件
    func buildHitWindow(_ quad: [CGPoint]) {
        let screen = NSScreen.screens.first { $0.frame.minX == 0 } ?? NSScreen.main!
        let minX = quad.map { $0.x }.min()!, maxX = quad.map { $0.x }.max()!
        let minY = quad.map { $0.y }.min()!, maxY = quad.map { $0.y }.max()!
        let frame = NSRect(x: minX, y: screen.frame.maxY - maxY,
                           width: maxX - minX, height: maxY - minY)
        let w = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.ignoresMouseEvents = false
        w.isMovable = false
        w.level = NSWindow.Level(rawValue: hitLevel())

        w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        let v = HitView(frame: NSRect(origin: .zero, size: frame.size))
        v.quad = quad
        v.onTripleClick = { [weak self] p in self?.showChannelMenu(at: p) }
        v.onDoubleClick = { [weak self] in self?.lowerCurtain() }
        w.contentView = v
        w.orderFrontRegardless()
        hitWindow = w
        hitView = v
        Debug.log("hit window level=\(hitLevel()) frame=\(frame)")
    }

    /// 桌面在前台时把命中窗抬到 0，保证点击一定能落到它身上；
    /// 其它 App 在前台时留在壁纸层上方，避免挡住正常窗口。
    private func frontIsDesktop() -> Bool {
        let id = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        return id == "com.apple.finder" || id == Bundle.main.bundleIdentifier
    }

    private func hitLevel() -> Int {
        let base = Int(CGWindowLevelForKey(.desktopIconWindow))
        return frontIsDesktop() ? 0 : base + 3
    }

    func syncHitWindow(_ quad: [CGPoint]) {
        hitWindow?.orderOut(nil)
        hitWindow = nil
        hitView = nil
        guard !editing else { return }
        buildHitWindow(quad)
    }

    // MARK: 节目单

    func channelMenu() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.font = NSFont.systemFont(ofSize: 13)
        menu.delegate = self
        for (i, ch) in config.channels.enumerated() {
            let mi = NSMenuItem(title: ch.name, action: #selector(pickChannel(_:)), keyEquivalent: "")
            mi.target = self
            mi.tag = i
            mi.state = (i == config.selected) ? .on : .off
            menu.addItem(mi)
        }
        return menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        for mi in menu.items where mi.tag >= 0 {
            mi.state = (mi.tag == config.selected) ? .on : .off
        }
    }

    func showChannelMenu(at point: NSPoint) {
        NSApp.activate(ignoringOtherApps: true)
        channelMenu().popUp(positioning: nil, at: point, in: nil)
    }

    @objc func pickChannel(_ sender: NSMenuItem) {
        guard sender.tag >= 0, sender.tag < config.channels.count else { return }
        config.selected = sender.tag
        config.save()
        renderer.play(config.channels[sender.tag])
        // 切台后把命中窗再顶一次，免得被桌面盖回去
        hitWindow?.orderFrontRegardless()
    }

    // MARK: 菜单栏图标（点击换台的保底入口）

    func buildStatusItem() {
        let it = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = it.button {
            btn.image = NSImage(systemSymbolName: "tv", accessibilityDescription: "壁挂电视")
            btn.toolTip = "壁挂电视"
        }
        let menu = NSMenu()
        menu.autoenablesItems = false
        let tv = NSMenuItem(title: "节目单", action: nil, keyEquivalent: "")
        tv.submenu = channelMenu()
        menu.addItem(tv)
        let edit = NSMenuItem(title: "调整位置…", action: #selector(editFromMenu), keyEquivalent: "")
        edit.target = self
        menu.addItem(edit)
        let re = NSMenuItem(title: "重新连接", action: #selector(reconnectFromMenu), keyEquivalent: "")
        re.target = self
        menu.addItem(re)
        let pw = NSMenuItem(title: "电视开关（点茶几上的杯子）", action: #selector(togglePowerFromMenu), keyEquivalent: "")
        pw.target = self
        menu.addItem(pw)
        let mg = NSMenuItem(title: "调整杯子…", action: #selector(editMugFromMenu), keyEquivalent: "")
        mg.target = self
        menu.addItem(mg)
        let sk = NSMenuItem(title: "声音开关", action: #selector(toggleSoundFromMenu), keyEquivalent: "")
        sk.target = self
        menu.addItem(sk)
        let cu = NSMenuItem(title: "幕布放下 / 收起（双击电视）", action: #selector(toggleCurtainFromMenu), keyEquivalent: "")
        cu.target = self
        menu.addItem(cu)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "退出", action: #selector(quitFromMenu), keyEquivalent: "")
        quit.target = self
        menu.addItem(quit)
        it.menu = menu
        statusItem = it
        Debug.log("status item ok")
    }

    @objc func editFromMenu() { startEditing() }
    @objc func reconnectFromMenu() { renderer.reconnect() }
    @objc func togglePowerFromMenu() { togglePower() }
    @objc func editMugFromMenu() { startMugEditing() }
    @objc func toggleSoundFromMenu() { toggleSound() }
    @objc func toggleCurtainFromMenu() { toggleCurtain() }

    // MARK: 杯子调整

    func startMugEditing() {
        guard !editing else { return }
        editingMug = true
        for w in lampWindows { w.orderOut(nil) }
        hitWindow?.orderOut(nil)
        hitWindow = nil
        hitView = nil
        mugWindow?.orderOut(nil)
        mugWindow = nil
        mugEditView.center = CGPoint(x: config.mug[0], y: config.mug[1])
        mugEditView.side = CGFloat(config.mugSize)
        mugEditView.isHidden = false
        window.level = .floating
        window.ignoresMouseEvents = false
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(mugEditView)
        NSApp.activate(ignoringOtherApps: true)
        Debug.log("mug edit start center=\(config.mug) side=\(config.mugSize)")
    }

    func endMugEditing(save: Bool) {
        editingMug = false
        try? FileManager.default.removeItem(atPath: mugEditFlag)
        if save {
            config.save()
            Debug.log("mug edit save center=\(config.mug) side=\(config.mugSize)")
        }
        window?.orderOut(nil)
        window = nil
        editView = nil
        mugEditView = nil
        mugLayer = nil
        buildWindow()
    }
    @objc func quitFromMenu() { NSApp.terminate(nil) }

    // MARK: 定时巡检

    func timerTick() {
        tick += 1
        guard tick % 2 == 0 else { return }

        // 两只灯的点击窗也要跟着抬层
        if !editing, !editingMug {
            let want = hitLevel()
            for w in lampWindows {
                if Int(w.level.rawValue) != want { w.level = NSWindow.Level(rawValue: want) }
                w.orderFrontRegardless()
            }
        }

        // 让命中窗一直待在自己该在的层级、别被桌面盖住（幕布放下时让位给幕布）
        if let w = hitWindow, !editing, !editingMug, !curtainDown, !curtainAnimating {
            let want = hitLevel()
            if Int(w.level.rawValue) != want {
                w.level = NSWindow.Level(rawValue: want)
                w.orderFrontRegardless()
                Debug.log("hit level -> \(want)")
            } else if want != 0 {
                w.orderFrontRegardless()
            }
        }

        // 幕布的命中窗（双击收起）
        if let w = curtainWindow, !editing, !editingMug {
            let want = hitLevel()
            if Int(w.level.rawValue) != want { w.level = NSWindow.Level(rawValue: want) }
            w.orderFrontRegardless()
        }

        // 马克杯的命中窗也跟着巡检，别被桌面盖住
        if let w = mugWindow, !editing, !editingMug {
            let want = hitLevel()
            if Int(w.level.rawValue) != want { w.level = NSWindow.Level(rawValue: want) }
            w.orderFrontRegardless()
        }

        let want = FileManager.default.fileExists(atPath: editFlag)
        if want && !editing { startEditing() }

        if FileManager.default.fileExists(atPath: mugEditFlag), !editing, !editingMug {
            try? FileManager.default.removeItem(atPath: mugEditFlag)
            startMugEditing()
        }

        if FileManager.default.fileExists(atPath: menuFlag), !editing, !editingMug {
            try? FileManager.default.removeItem(atPath: menuFlag)
            showChannelMenu(at: menuAnchor())
        }

        if FileManager.default.fileExists(atPath: curtainFlag), !editing, !editingMug {
            try? FileManager.default.removeItem(atPath: curtainFlag)
            toggleCurtain()
        }
    }

    func startEditing() {
        editing = true
        hitWindow?.orderOut(nil)
        hitWindow = nil
        hitView = nil
        mugWindow?.orderOut(nil)
        mugWindow = nil
        for w in lampWindows { w.orderOut(nil) }
        mugEditView?.isHidden = true
        editingMug = false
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
