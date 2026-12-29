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
    /// 投影幕布：[中心x, 中心y, 宽度]（屏幕坐标／点／左上原点）；空＝按电视自动算
    var screen: [Double] = []
    /// 下面所有点坐标是按多大的屏幕记下来的（点）。换显示器 / 改"缩放"后按比例换算，
    /// 否则电视、杯子、射灯会跑到屏幕外面去
    var refW: Double = 2560
    var refH: Double = 1440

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
        screen = try c.decodeIfPresent([Double].self, forKey: .screen) ?? []
        if screen.count != 3 { screen = [] }
        refW = try c.decodeIfPresent(Double.self, forKey: .refW) ?? 2560
        refH = try c.decodeIfPresent(Double.self, forKey: .refH) ?? 1440
        if channels.isEmpty { channels = Channel.defaults }
        selected = min(max(selected, 0), channels.count - 1)
    }

    var current: Channel { channels[min(max(selected, 0), channels.count - 1)] }

    /// 屏幕分辨率（点）和配置记录的参考分辨率不一致时，按比例把全部坐标换算到当前屏幕
    mutating func fit(to size: CGSize) -> Bool {
        let W = Double(size.width), H = Double(size.height)
        guard W > 100, H > 100 else { return false }
        if abs(refW - W) < 1 && abs(refH - H) < 1 { return false }
        let sx = W / refW, sy = H / refH, s = min(sx, sy)
        corners = corners.map { [$0[0] * sx, $0[1] * sy] }
        mug = [mug[0] * sx, mug[1] * sy]
        mugSize = min(max((mugSize * s).rounded(), 40), 400)
        lamps = lamps.map { [$0[0] * sx, $0[1] * sy, $0[2] * s, $0[3] * s] }
        if screen.count == 3 { screen = [screen[0] * sx, screen[1] * sy, screen[2] * s] }
        refW = W; refH = H
        return true
    }

    static func load() -> TVConfig {
        if let d = FileManager.default.contents(atPath: path),
           var c = try? JSONDecoder().decode(TVConfig.self, from: d) {
            let scr = NSScreen.screens.first { $0.frame.minX == 0 } ?? NSScreen.main
            if let f = scr?.frame, c.fit(to: f.size) {
                Debug.log("config refit -> \(Int(c.refW))x\(Int(c.refH))")
                c.save()
            }
            return c
        }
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
    /// 允许的边长范围（杯子 40~400，幕布可以大得多）
    var sideRange: ClosedRange<CGFloat> = 40...400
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
            side = min(max(d, sideRange.lowerBound), sideRange.upperBound)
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
    var onDoubleClick: (() -> Void)?      // 只有幕布命中窗用（双击收起幕布）
    private var taps: [Date] = []         // 自己数三击，不依赖 clickCount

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

        if event.clickCount >= 3 || taps.count >= 3 {
            taps.removeAll()
            Debug.log("triple -> menu")
            onTripleClick?(NSEvent.mouseLocation)
            return
        }
        if event.clickCount == 2 {
            Debug.log("double -> curtain up")
            onDoubleClick?()
        }
    }
}

// MARK: - 电源开关：茶几上的黑色马克杯

/// 常驻在桌面上的幕布卷轴盒：双击＝放下 / 收起幕布
final class CaseHitView: NSView {
    var onDouble: (() -> Void)?
    override var acceptsFirstResponder: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
    override func hitTest(_ point: NSPoint) -> NSView? { self }

    override func mouseDown(with event: NSEvent) {
        Debug.log("case click n=\(event.clickCount)")
        if event.clickCount == 2 { onDouble?() }
    }
    override func rightMouseDown(with event: NSEvent) { onDouble?() }
}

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

    private static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
        NSColor(srgbRed: r, green: g, blue: b, alpha: a).cgColor
    }

    private static func vgrad(_ c: CGContext, _ yTop: CGFloat, _ yBot: CGFloat,
                              _ colors: [CGColor], _ locs: [CGFloat]) {
        guard let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: colors as CFArray, locations: locs) else { return }
        c.drawLinearGradient(g, start: CGPoint(x: 0, y: yTop), end: CGPoint(x: 0, y: yBot), options: [])
    }

    /// 幕布布面：黑绒包边 + 亚光白投影面（家用下拉式投影幕）
    static func fabric(size: CGSize, border: CGFloat, barH: CGFloat) -> CGImage? {
        let s: CGFloat = 2
        let w = Int(size.width * s), h = Int(size.height * s)
        guard w > 4, h > 4, let c = ctx(w, h) else { return nil }
        let W = CGFloat(w), H = CGFloat(h)
        let b = border * s, bh = barH * s
        let face = CGRect(x: b, y: bh, width: W - b * 2, height: H - bh - b)
        guard face.width > 6, face.height > 6 else { return nil }

        // 黑绒包边
        vgrad(c, H, 0, [rgb(0.090, 0.092, 0.100), rgb(0.040, 0.042, 0.047)], [0, 1])
        c.setFillColor(rgb(0.040, 0.042, 0.047))
        c.fill(CGRect(x: 0, y: 0, width: W, height: bh))

        // 投影面：几乎纯白，只有极淡的上下过渡
        c.saveGState()
        c.clip(to: face)
        vgrad(c, face.maxY, face.minY,
              [rgb(0.982, 0.982, 0.974), rgb(0.958, 0.958, 0.949), rgb(0.974, 0.974, 0.966)],
              [0, 0.62, 1])
        var seed: UInt64 = 0x2545F4914F6CDD1D
        func rnd() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double((seed >> 33) % 10000) / 10000.0
        }
        for _ in 0..<2600 {
            let x = face.minX + rnd() * face.width
            let y = face.minY + rnd() * face.height
            let light = rnd() > 0.5
            c.setFillColor((light ? NSColor.white : NSColor.black).withAlphaComponent(0.008 + rnd() * 0.012).cgColor)
            c.fill(CGRect(x: x, y: y, width: 1.2, height: 1.2))
        }
        let d: CGFloat = 13 * s
        for (p0, p1) in [(CGPoint(x: face.minX, y: face.midY), CGPoint(x: face.minX + d, y: face.midY)),
                         (CGPoint(x: face.maxX, y: face.midY), CGPoint(x: face.maxX - d, y: face.midY)),
                         (CGPoint(x: face.midX, y: face.minY), CGPoint(x: face.midX, y: face.minY + d * 0.7)),
                         (CGPoint(x: face.midX, y: face.maxY), CGPoint(x: face.midX, y: face.maxY - d * 0.6))] {
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                  colors: [rgb(0, 0, 0, 0.075), rgb(0, 0, 0, 0)] as CFArray, locations: [0, 1]) {
                c.drawLinearGradient(g, start: p0, end: p1, options: [])
            }
        }
        c.restoreGState()

        // 幕面与包边之间的一线暗缝
        c.setStrokeColor(rgb(0, 0, 0, 0.55))
        c.setLineWidth(1.0)
        c.stroke(face.insetBy(dx: -0.5, dy: -0.5))
        return c.makeImage()
    }

    /// 底杆：和卷轴盒同色的银白铝杆（上沿一道暗缝）
    static func bar(width: CGFloat, height barH: CGFloat) -> CGImage? {
        let s: CGFloat = 2
        let w = Int(width * s), h = Int(max(barH * s, 8))
        guard w > 2, h > 2, let c = ctx(w, h) else { return nil }
        let W = CGFloat(w), H = CGFloat(h)
        c.saveGState()
        c.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: W, height: H),
                         cornerWidth: 1.6 * s, cornerHeight: 1.6 * s, transform: nil))
        c.clip()
        vgrad(c, H, 0, [rgb(0.905, 0.910, 0.918), rgb(0.972, 0.975, 0.980),
                        rgb(0.845, 0.852, 0.862), rgb(0.735, 0.742, 0.755)],
              [0, 0.30, 0.72, 1])
        c.setFillColor(rgb(0, 0, 0, 0.60))
        c.fill(CGRect(x: 0, y: H - 1.8, width: W, height: 1.8))
        c.setFillColor(rgb(1, 1, 1, 0.55))
        c.fill(CGRect(x: 0, y: H - 3.4, width: W, height: 1.0))
        c.setFillColor(rgb(0, 0, 0, 0.22))
        c.fill(CGRect(x: 0, y: 0, width: W, height: 1.6))
        c.restoreGState()
        return c.makeImage()
    }

    /// 拉绳：底杆中间垂下来的浅色细绳，尾端一个小环
    static func cord(width cw: CGFloat, height ch: CGFloat) -> CGImage? {
        let s: CGFloat = 2
        let w = Int(cw * s), h = Int(max(ch * s, 8))
        guard w > 4, h > 4, let c = ctx(w, h) else { return nil }
        let W = CGFloat(w), H = CGFloat(h)
        let mid = W / 2
        c.setLineCap(.round)
        let tail: CGFloat = 5 * s
        c.setStrokeColor(rgb(0.90, 0.91, 0.92, 0.92))
        c.setLineWidth(1.7 * s)
        c.move(to: CGPoint(x: mid, y: H))
        c.addLine(to: CGPoint(x: mid, y: tail + 6 * s))
        c.strokePath()
        let rl: CGFloat = 3.4 * s
        c.setStrokeColor(rgb(0.92, 0.93, 0.94, 0.95))
        c.setLineWidth(1.5 * s)
        c.strokeEllipse(in: CGRect(x: mid - rl, y: tail + 6 * s - rl * 2, width: rl * 2, height: rl * 2))
        c.setFillColor(rgb(0.55, 0.56, 0.58, 0.95))
        c.fillEllipse(in: CGRect(x: mid - 1.6 * s, y: tail, width: 3.2 * s, height: 3.2 * s))
        return c.makeImage()
    }

    /// 卷轴盒：银白铝壳
    static func cassette(width: CGFloat, height ch: CGFloat) -> CGImage? {
        let s: CGFloat = 2
        let w = Int(width * s), h = Int(max(ch * s, 10))
        guard w > 2, h > 2, let c = ctx(w, h) else { return nil }
        let W = CGFloat(w), H = CGFloat(h)
        c.saveGState()
        c.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: W, height: H),
                         cornerWidth: 2.5 * s, cornerHeight: 2.5 * s, transform: nil))
        c.clip()
        vgrad(c, H, 0, [rgb(0.972, 0.975, 0.980), rgb(0.878, 0.884, 0.893),
                        rgb(0.756, 0.763, 0.775), rgb(0.905, 0.910, 0.918)],
              [0, 0.34, 0.82, 1])
        c.setFillColor(rgb(1, 1, 1, 0.75))
        c.fill(CGRect(x: 0, y: H - 2.0, width: W, height: 1.2))
        c.setFillColor(rgb(0, 0, 0, 0.55))
        c.fill(CGRect(x: 0, y: 0, width: W, height: 2.6))
        let capW = 4.5 * s
        c.setFillColor(rgb(0.845, 0.852, 0.862))
        c.fill(CGRect(x: 0, y: 0, width: capW, height: H))
        c.fill(CGRect(x: W - capW, y: 0, width: capW, height: H))
        c.setFillColor(rgb(0, 0, 0, 0.20))
        c.fill(CGRect(x: capW, y: 0, width: 0.9, height: H))
        c.fill(CGRect(x: W - capW - 0.9, y: 0, width: 0.9, height: H))
        c.restoreGState()
        return c.makeImage()
    }
}

// MARK: - App

/// 无边框窗口默认不接受键盘焦点；编辑模式要靠它接住回车 / Esc，所以放开这一条
final class KeyableWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, CAAnimationDelegate {
    var window: NSWindow!
    var renderer = TVRenderer()
    var editView: EditView!
    var config = TVConfig.load()
    var hitWindow: NSWindow?
    var hitView: HitView?
    var statusItem: NSStatusItem?
    var statusMenu: NSMenu?
    private var statusPoppingUp = false
    var mugWindow: NSWindow?
    var mugLayer: CALayer?
    var mugEditView: MugEditView!
    private var editingMug = false
    var lampOn: [CALayer] = []
    var lampOff: [CALayer] = []
    var lampWindows: [NSWindow] = []
    let mugEditFlag = ("~/Library/Application Support/WallTV/mugedit.on" as NSString).expandingTildeInPath
    let screenEditFlag = ("~/Library/Application Support/WallTV/screenedit.on" as NSString).expandingTildeInPath
    let lampEditFlag = ("~/Library/Application Support/WallTV/lampedit.on" as NSString).expandingTildeInPath
    /// 键盘不方便时，用标记文件结束射灯调整（保存）
    let lampDoneFlag = ("~/Library/Application Support/WallTV/lampdone.on" as NSString).expandingTildeInPath
    // 幕布（双击电视放下 / 再双击收起）
    var curtainContainer: CALayer?
    var curtainMask: CALayer?
    var curtainVideo: CALayer?
    var curtainBar: CALayer?
    var curtainCassette: CALayer?
    var curtainCord: CALayer?
    var curtainWindow: NSWindow?
    var caseWindow: NSWindow?
    var caseView: CaseHitView?
    private var curtainDown = false
    private var curtainAnimating = false
    private var frameCtx: CIContext?
    // 神奇效果（genie）：画面从电视里被吸进幕布下缘，再从那条缝里绽开铺满幕布
    private var curtainLogged = false
    // 幕布摆位（拖动移位 / 拖四角缩放）
    var screenEditView: MugEditView!
    private var editingScreen = false
    /// 射灯编辑框（每只灯一个）
    var lampEditViews: [MugEditView] = []
    private var editingLamps = false
    private let genieCtx = CIContext(options: [.useSoftwareRenderer: false])
    /// 幕布降下 / 收起各用多久（秒）
    let dropDuration: CFTimeInterval = 2.2
    let liftDuration: CFTimeInterval = 1.6
    let curtainFlag = ("~/Library/Application Support/WallTV/curtain.on" as NSString).expandingTildeInPath
    /// 手动的"重新适配屏幕"入口：touch 一下就按当前屏幕重算全部坐标并重启
    let screenNudgeFlag = ("~/Library/Application Support/WallTV/screenfit.on" as NSString).expandingTildeInPath
    private var editing = false
    private var globalMonitor: Any?
    private var globalTaps: [Date] = []
    private var lastPowerFlip = Date.distantPast
    private var tick = 0
    private var timer: Timer?
    // 菜单栏图标自检用
    private var statusMissTicks = 0
    private var statusFixCount = 0
    private var lastStatusFix = Date.distantPast
    let editFlag = ("~/Library/Application Support/WallTV/edit.on" as NSString).expandingTildeInPath
    let menuFlag = ("~/Library/Application Support/WallTV/menu.on" as NSString).expandingTildeInPath
    let powerFlag = ("~/Library/Application Support/WallTV/power.on" as NSString).expandingTildeInPath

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
            // 杯子的兜底：命中窗没接住时，靠全局监听照样能开关电视
            if self.mugRect().insetBy(dx: -10, dy: -10).contains(p) {
                Debug.log("global click in mug")
                self.togglePower()
                return
            }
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
        // 只允许一只实例：开机自启 + 手动打开同时发生时，别叠出两套窗口
        // 自我重启会留一张 relaunch.on 的纸条（新进程 PID 会变），那种情况要放行
        let relaunchFlag = ("~/Library/Application Support/WallTV/relaunch.on" as NSString).expandingTildeInPath
        let flagRelaunch = FileManager.default.fileExists(atPath: relaunchFlag)
        if flagRelaunch { try? FileManager.default.removeItem(atPath: relaunchFlag) }
        let isRelaunch = flagRelaunch || ProcessInfo.processInfo.environment["WALLTV_RELAUNCH"] == "1"
        unsetenv("WALLTV_RELAUNCH")
        let me = ProcessInfo.processInfo.processIdentifier
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: "local.walltv")
            .filter { $0.processIdentifier != me }
        if !others.isEmpty, !isRelaunch {
            Debug.log("another instance running, quitting")
            NSApp.terminate(nil)
            return
        }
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
        // 系统"缩放" / 换显示器 / 分辨率变化：立刻按比例换算配置并自我重启，重摆所有挂件
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            self?.screenParametersChanged()
        }
    }

    /// 当前主屏尺寸（点）
    func currentScreenSize() -> CGSize {
        let s = NSScreen.screens.first { $0.frame.minX == 0 } ?? NSScreen.main!
        return s.frame.size
    }

    func screenParametersChanged(force: Bool = false) {
        let size = currentScreenSize()
        if !force, abs(config.refW - Double(size.width)) < 1, abs(config.refH - Double(size.height)) < 1 { return }
        _ = config.fit(to: size)
        config.save()
        Debug.log("screen fit -> \(Int(size.width))x\(Int(size.height)); relaunch")
        relaunchSelf()
    }

    /// 重启自己：新开一个进程再退出本进程（PID 会变）。
    /// 早先用 execv 原地换进程镜像，PID 不变，但系统菜单栏服务不会重新登记状态栏项，
    /// 结果是重启完菜单栏那颗图标就没了 —— 所以改成起新进程 + 自己退出。
    func relaunchSelf() {
        let flag = ("~/Library/Application Support/WallTV/relaunch.on" as NSString).expandingTildeInPath
        try? "1".write(toFile: flag, atomically: true, encoding: .utf8)
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        p.arguments = ["-n", Bundle.main.bundlePath]
        do {
            try p.run()
            p.waitUntilExit()
            Debug.log("relaunch via open -n \(Bundle.main.bundlePath)")
        } catch {
            Debug.log("relaunch spawn failed: \(error)")
        }
        exit(0)
    }

    func buildWindow() {
        let screen = NSScreen.screens.first { $0.frame.minX == 0 } ?? NSScreen.main!
        let f = screen.frame

        window = KeyableWindow(contentRect: f, styleMask: [.borderless], backing: .buffered, defer: false)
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

        screenEditView = MugEditView(frame: NSRect(origin: .zero, size: f.size))
        screenEditView.label = "拖幕布挪位置 · 拖四角缩放"
        screenEditView.sideRange = 180...2100
        screenEditView.isHidden = true
        screenEditView.onChange = { [weak self] c, sz in
            guard let self else { return }
            self.config.screen = [Double(c.x), Double(c.y), Double(sz)]
            self.buildCurtain()
            self.showScreenStatic()
            self.curtainCord?.isHidden = false
            self.curtainCassette?.isHidden = false
            self.curtainCassette?.opacity = 1
        }
        screenEditView.onDone = { [weak self] in self?.endScreenEditing(save: true) }
        view.addSubview(screenEditView)

        // 射灯编辑框：每只灯一个，拖动移位、拖四角等比缩放（宽高比沿用原来那块亮斑）
        lampEditViews = []
        for (i, l) in config.lamps.enumerated() where l.count == 4 {
            let v = MugEditView(frame: NSRect(origin: .zero, size: f.size))
            v.label = "拖射灯挪位置 · 拖四角缩放"
            v.aspect = CGFloat(l[3] / max(l[2], 1))
            v.sideRange = 16...400
            v.center = CGPoint(x: l[0], y: l[1])
            v.side = CGFloat(l[2])
            v.isHidden = true
            v.onChange = { [weak self] c, w in
                guard let self, i < self.config.lamps.count, self.config.lamps[i].count == 4 else { return }
                let ratio = self.config.lamps[i][3] / max(self.config.lamps[i][2], 1)
                self.config.lamps[i] = [Double(c.x), Double(c.y), Double(w), Double(w) * ratio]
                self.applyLampFrames()
            }
            v.onDone = { [weak self] in self?.endLampEditing(save: true) }
            view.addSubview(v)
            lampEditViews.append(v)
        }


        window.contentView = view
        window.orderFrontRegardless()
        renderer.onQuadChange = { [weak self] q in self?.syncHitWindow(q) }
        renderer.onFrame = { [weak self] img in
            guard let self else { return }
            self.pushCurtainFrame(img)
        }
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

        // 命中区比杯子本身略大一圈，边缘点不中也算点中
        let hit = r.insetBy(dx: -8, dy: -8)
        let w = NSWindow(contentRect: hit, styleMask: [.borderless], backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.ignoresMouseEvents = false
        w.isMovable = false
        w.level = NSWindow.Level(rawValue: hitLevel())
        w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        let v = MugHitView(frame: NSRect(origin: .zero, size: hit.size))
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

    /// 拖射灯时实时跟手：只挪图层，不重建窗口
    func applyLampFrames() {
        for (i, l) in config.lamps.enumerated() where l.count == 4 {
            guard i < lampOff.count, i < lampOn.count else { continue }
            let r = lampRect(l)
            lampOff[i].frame = r
            lampOn[i].frame = CGRect(origin: .zero, size: r.size)
            if i < lampWindows.count {
                lampWindows[i].setFrame(NSRect(x: r.midX - r.width * 0.35, y: r.midY - r.height * 0.35,
                                               width: r.width * 0.70, height: r.height * 0.70), display: false)
            }
        }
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
    struct ScreenGeo {
        var width: CGFloat
        var border: CGFloat
        var barH: CGFloat
        var cordH: CGFloat
        var fabric: CGRect        // 幕布整体（含包边与底杆），屏幕坐标／点／左上原点
        var cassette: CGRect      // 卷轴盒
        var inner: CGRect         // 画面区，容器坐标（未翻转，原点在左下）
        var innerSize: CGSize
        var fabricLayer: CGRect   // 同上，但换成图层坐标（原点左下，给 CALayer 用）
        var cassetteLayer: CGRect
    }

    /// 幕面固定 16:9；位置与宽度可被用户拖动并写进 config.screen
    func screenGeo() -> ScreenGeo {
        let screen = NSScreen.screens.first { $0.frame.minX == 0 } ?? NSScreen.main!
        let q = config.quad
        let minX = q.map { $0.x }.min()!, maxX = q.map { $0.x }.max()!
        let minY = q.map { $0.y }.min()!, maxY = q.map { $0.y }.max()!
        var cx = (minX + maxX) / 2
        var cy = minY               // 默认把卷轴盒挂在电视上沿一点点（像真挂在墙上）
        var w = (maxX - minX) + 20          // 默认比电视略宽一点点
        if config.screen.count == 3 {
            cx = CGFloat(config.screen[0]); cy = CGFloat(config.screen[1]); w = CGFloat(config.screen[2])
        }
        let margin: CGFloat = 10
        w = min(max(w, 180), screen.frame.width - margin * 2)

        let b = max(5, (w * 0.013).rounded())
        let innerW = w - b * 2
        let innerH = (innerW * 9 / 16).rounded()
        let barH = max(10, (w * 0.022).rounded())
        let cordH = max(18, (w * 0.070).rounded())
        let cassH = max(13, (w * 0.038).rounded())
        let fabricH = b + innerH + barH

        cx = min(max(cx, margin + w / 2), screen.frame.width - margin - w / 2)
        if config.screen.count != 3 { cy = cy - 6 + fabricH / 2 }
        cy = min(max(cy, cassH + fabricH / 2), screen.frame.height - fabricH / 2 - margin)

        let fabric = CGRect(x: (cx - w / 2).rounded(), y: (cy - fabricH / 2).rounded(),
                            width: w, height: fabricH)
        let cassette = CGRect(x: fabric.minX - 5, y: fabric.minY - cassH + 3,
                              width: w + 10, height: cassH)
        let inner = CGRect(x: b, y: barH, width: innerW, height: innerH)
        let SH = screen.frame.height
        func flipY(_ r: CGRect) -> CGRect {
            CGRect(x: r.minX, y: SH - r.maxY, width: r.width, height: r.height)
        }
        return ScreenGeo(width: w, border: b, barH: barH, cordH: cordH,
                         fabric: fabric, cassette: cassette, inner: inner,
                         innerSize: CGSize(width: innerW, height: innerH),
                         fabricLayer: flipY(fabric), cassetteLayer: flipY(cassette))
    }

    func buildCurtain() {
        curtainContainer?.removeFromSuperlayer()
        curtainCassette?.removeFromSuperlayer()
        curtainCord?.removeFromSuperlayer()
        curtainContainer = nil; curtainCassette = nil; curtainMask = nil
        curtainVideo = nil; curtainBar = nil; curtainCord = nil
        guard let root = window.contentView?.layer else { return }
        let g = screenGeo()

        let container = CALayer()
        container.frame = g.fabricLayer
        container.isHidden = true
        // 幕布挂在墙前面：给个软阴影，才不会像贴在墙上的一块板
        container.shadowColor = NSColor.black.cgColor
        container.shadowOpacity = 0.5
        container.shadowRadius = 18
        container.shadowOffset = CGSize(width: -7, height: -5)

        // 遮罩：布面从卷轴处一点点"吐"出来（高度 0 → 全高）
        let mask = CALayer()
        mask.backgroundColor = NSColor.black.cgColor
        mask.anchorPoint = CGPoint(x: 0, y: 1)
        mask.position = CGPoint(x: 0, y: g.fabric.height)
        mask.bounds = CGRect(x: 0, y: 0, width: g.fabric.width, height: 0)
        container.mask = mask

        let fabric = CALayer()
        fabric.frame = CGRect(origin: .zero, size: g.fabric.size)
        fabric.contents = CurtainArt.fabric(size: g.fabric.size, border: g.border, barH: g.barH)
        fabric.contentsGravity = .resize
        fabric.contentsScale = 2
        container.addSublayer(fabric)

        // 画面区：正好落在白投影面上
        let video = CALayer()
        video.frame = g.inner
        video.contentsGravity = .resize
        video.backgroundColor = NSColor.black.cgColor
        video.opacity = 0
        container.addSublayer(video)

        // 前沿底杆
        let bar = CALayer()
        bar.bounds = CGRect(x: 0, y: 0, width: g.fabric.width, height: g.barH)
        bar.position = CGPoint(x: g.fabric.width / 2, y: g.fabric.height + g.barH / 2)
        bar.contents = CurtainArt.bar(width: g.fabric.width, height: g.barH)
        bar.contentsGravity = .resize
        bar.contentsScale = 2
        container.addSublayer(bar)

        // 底杆中间垂下来的拉绳（放在遮罩之外，才会自然垂在幕布前面）
        let cordW = max(16, (g.width * 0.055).rounded())
        let cord = CALayer()
        cord.anchorPoint = CGPoint(x: 0.5, y: 1)
        cord.bounds = CGRect(x: 0, y: 0, width: cordW, height: g.cordH)
        cord.position = CGPoint(x: g.fabricLayer.midX, y: g.fabricLayer.minY + g.fabric.height)
        cord.contents = CurtainArt.cord(width: cordW, height: g.cordH)
        cord.contentsGravity = .resize
        cord.contentsScale = 2
        cord.opacity = 0

        let cass = CALayer()
        cass.frame = g.cassetteLayer
        cass.contents = CurtainArt.cassette(width: g.cassette.width, height: g.cassette.height)
        cass.contentsGravity = .resize
        cass.contentsScale = 2
        cass.isHidden = false        // 卷轴盒常驻在桌面上
        cass.opacity = 1

        root.addSublayer(container)
        root.addSublayer(cord)
        root.addSublayer(cass)
        curtainContainer = container
        curtainMask = mask
        curtainVideo = video
        curtainBar = bar
        curtainCassette = cass
        curtainCord = cord
        buildCaseHit()
        Debug.log("curtain build fabric=\(g.fabric) cassette=\(g.cassette)")
    }

    /// 直接摆成"完全落下"的静态样子（编辑幕布时用）
    func showScreenStatic() {
        guard let c = curtainContainer, let mask = curtainMask, let cass = curtainCassette else { return }
        let g = screenGeo()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        c.isHidden = false
        cass.isHidden = false
        cass.opacity = 1
        mask.bounds = CGRect(x: 0, y: 0, width: g.fabric.width, height: g.fabric.height)
        curtainBar?.position = CGPoint(x: g.fabric.width / 2, y: g.barH / 2)
        curtainCord?.isHidden = false
        curtainCord?.opacity = 1
        curtainCord?.position = CGPoint(x: c.frame.midX, y: c.frame.minY)
        curtainVideo?.opacity = (curtainDown && !editingScreen) ? 1 : 0
        CATransaction.commit()
    }

    func lowerCurtain() {
        guard !curtainDown, !curtainAnimating, !editing, !editingMug, !editingScreen else { return }
        buildCurtain()
        guard let c = curtainContainer, let mask = curtainMask, let bar = curtainBar,
              let cass = curtainCassette, let cord = curtainCord else { return }
        let g = screenGeo()
        let W = g.fabric.width, Hh = g.fabric.height
        let botY = c.frame.minY
        curtainAnimating = true
        c.isHidden = false
        cass.isHidden = false
        cord.isHidden = false
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        mask.bounds = CGRect(x: 0, y: 0, width: W, height: 0)
        bar.position = CGPoint(x: W / 2, y: Hh + g.barH / 2)
        cord.position = CGPoint(x: c.frame.midX, y: botY + Hh)
        cord.opacity = 0
        curtainVideo?.opacity = 0
        curtainVideo?.contents = nil
        cass.opacity = 0
        CATransaction.commit()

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
        slide.fromValue = Hh + g.barH / 2
        slide.toValue = g.barH / 2
        slide.duration = dropDuration
        slide.timingFunction = t
        bar.position = CGPoint(x: W / 2, y: g.barH / 2)
        bar.add(slide, forKey: "drop")

        // 拉绳跟着底杆往下垂
        let cslide = CABasicAnimation(keyPath: "position.y")
        cslide.fromValue = botY + Hh
        cslide.toValue = botY
        cslide.duration = dropDuration
        cslide.timingFunction = t
        cord.position = CGPoint(x: c.frame.midX, y: botY)
        cord.add(cslide, forKey: "drop")
        let cfade = CABasicAnimation(keyPath: "opacity")
        cfade.fromValue = 0
        cfade.toValue = 1
        cfade.duration = 0.2
        cord.opacity = 1
        cord.add(cfade, forKey: "in")

        cass.opacity = 1
        Debug.log("curtain lowering h=\(Hh) w=\(W)")
    }

    private func curtainDidLower() {
        guard curtainDown == false else { return }
        curtainAnimating = false
        curtainDown = true
        renderer.blackout = true          // 电视同时变黑屏（拉流不停，帧给幕布）
        renderer.apply(quad: config.quad)
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.25)
        curtainVideo?.opacity = 1         // 画面直接出现在幕布上
        CATransaction.commit()
        finishCurtainLanding()
        Debug.log("curtain down")
    }

    private func finishCurtainLanding() {
        hitWindow?.orderOut(nil)          // 幕布在前面，双击要落到幕布上
        buildCurtainHit()
        Debug.log("curtain landed")
    }

    func raiseCurtain() {
        guard curtainDown, !curtainAnimating else { return }
        curtainVideo?.opacity = 1
        curtainAnimating = true
        curtainVideo?.opacity = 0
        curtainVideo?.contents = nil
        renderer.blackout = false
        renderer.apply(quad: config.quad)
        guard let c = curtainContainer, let mask = curtainMask, let bar = curtainBar,
              let cass = curtainCassette, let cord = curtainCord else {
            curtainDown = false; curtainAnimating = false; return
        }
        let g = screenGeo()
        let W = c.bounds.width
        let Hh = c.bounds.height
        let botY = c.frame.minY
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
        slide.toValue = Hh + g.barH / 2
        slide.duration = liftDuration
        slide.timingFunction = t
        bar.position = CGPoint(x: W / 2, y: Hh + g.barH / 2)
        bar.add(slide, forKey: "lift")

        // 拉绳跟着底杆往回抽
        let cslide = CABasicAnimation(keyPath: "position.y")
        cslide.fromValue = cord.position.y
        cslide.toValue = botY + Hh
        cslide.duration = liftDuration
        cslide.timingFunction = t
        cord.position = CGPoint(x: c.frame.midX, y: botY + Hh)
        cord.add(cslide, forKey: "lift")
        let cfade = CABasicAnimation(keyPath: "opacity")
        cfade.fromValue = cord.opacity
        cfade.toValue = 0
        cfade.duration = 0.25
        cfade.beginTime = CACurrentMediaTime() + liftDuration - 0.25
        cfade.fillMode = .backwards
        cord.opacity = 0
        cord.add(cfade, forKey: "out")

        cass.opacity = 1
        Debug.log("curtain raising")
    }

    private func curtainDidRaise() {
        curtainContainer?.isHidden = true
        curtainCassette?.isHidden = false      // 卷轴盒常驻
        curtainCord?.isHidden = true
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
        if !curtainLogged { curtainLogged = true
            Debug.log("push frame curtainDown=\(curtainDown) anim=\(curtainAnimating) video=\(curtainVideo == nil ? "nil" : "ok")") }
        guard curtainDown, !curtainAnimating, let v = curtainVideo else { return }
        let e = img.extent
        guard e.width > 1, e.height > 1 else { return }
        if frameCtx == nil { frameCtx = CIContext(options: [.useSoftwareRenderer: false]) }
        if let cg = frameCtx!.createCGImage(img, from: e) { v.contents = cg }
    }

    /// 卷轴盒的命中窗（跟盒子同位置，常驻）
    func buildCaseHit() {
        caseWindow?.orderOut(nil)
        caseWindow = nil
        guard let cass = curtainCassette else { return }
        let f = cass.frame
        guard f.width > 10, f.height > 4 else { return }
        let w = NSWindow(contentRect: f.insetBy(dx: -6, dy: -8), styleMask: [.borderless],
                         backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.ignoresMouseEvents = false
        w.isMovable = false
        w.level = NSWindow.Level(rawValue: hitLevel())
        w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        let v = CaseHitView(frame: NSRect(origin: .zero, size: w.frame.size))
        v.onDouble = { [weak self] in self?.toggleCurtain() }
        w.contentView = v
        w.orderFrontRegardless()
        caseWindow = w
        caseView = v
        Debug.log("case hit=\(f)")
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
        // 命中窗和全局监听都可能是同一次点击，0.45 秒内只认一次
        let now = Date()
        if now.timeIntervalSince(lastPowerFlip) < 0.45 { return }
        lastPowerFlip = now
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
        // 幕布还放着的时候关电视，幕布一起卷回去（否则幕布上会留一张黑屏）
        if !config.power && curtainDown {
            Debug.log("power off -> raise curtain")
            raiseCurtain()
        }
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
            btn.toolTip = "壁挂电视：左键＝幕布放下/收起，右键＝菜单"
            // 左键当快捷按钮用，右键才弹菜单（menu 平时置空，右键时临时挂上）
            btn.target = self
            btn.action = #selector(statusItemClicked(_:))
            btn.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        let menu = NSMenu()
        menu.autoenablesItems = false
        let tv = NSMenuItem(title: "节目单", action: nil, keyEquivalent: "")
        tv.submenu = channelMenu()
        menu.addItem(tv)

        // 位置调整：电视 / 茶杯 / 射灯 / 幕布 都能从菜单里进编辑模式
        let pos = NSMenuItem(title: "位置调整", action: nil, keyEquivalent: "")
        let pm = NSMenu()
        pm.autoenablesItems = false
        func posItem(_ title: String, _ sel: Selector) {
            let mi = NSMenuItem(title: title, action: sel, keyEquivalent: "")
            mi.target = self
            pm.addItem(mi)
        }
        posItem("电视（拖四角调透视）…", #selector(editFromMenu))
        posItem("茶杯（拖动 / 拖四角缩放）…", #selector(editMugFromMenu))
        posItem("射灯（两只一起拖动 / 缩放）…", #selector(editLampsFromMenu))
        posItem("幕布（拖动 / 拖四角缩放）…", #selector(editScreenFromMenu))
        pos.submenu = pm
        menu.addItem(pos)

        let re = NSMenuItem(title: "重新连接", action: #selector(reconnectFromMenu), keyEquivalent: "")
        re.target = self
        menu.addItem(re)
        let pw = NSMenuItem(title: "电视开关（点茶几上的杯子）", action: #selector(togglePowerFromMenu), keyEquivalent: "")
        pw.target = self
        menu.addItem(pw)
        let sk = NSMenuItem(title: "声音开关", action: #selector(toggleSoundFromMenu), keyEquivalent: "")
        sk.target = self
        menu.addItem(sk)
        let cu = NSMenuItem(title: "幕布放下 / 收起（双击卷轴盒）", action: #selector(toggleCurtainFromMenu), keyEquivalent: "")
        cu.target = self
        menu.addItem(cu)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "退出", action: #selector(quitFromMenu), keyEquivalent: "")
        quit.target = self
        menu.addItem(quit)
        statusMenu = menu
        it.menu = nil          // 平时不挂菜单，左键才是快捷动作
        statusItem = it
        Debug.log("status item ok")
    }

    /// 状态栏那颗 "tv" 图标：左键＝幕布放下/收起（快捷操作），右键或 ⌥ 点＝完整菜单
    @objc func statusItemClicked(_ sender: NSStatusBarButton) {
        if statusPoppingUp { return }
        let e = NSApp.currentEvent
        let flags = e?.modifierFlags ?? []
        // 只有"干净的左键"才算快捷操作；右键 / ⌃点 / ⌥点 / 判断不出事件时都走菜单，保证菜单永远进得去
        let plainLeft = (e?.type == .leftMouseUp) && !flags.contains(.option) && !flags.contains(.control)
        let wantsMenu = !plainLeft
        if wantsMenu, let m = statusMenu {
            statusPoppingUp = true
            statusItem?.menu = m
            sender.performClick(nil)
            statusItem?.menu = nil
            statusPoppingUp = false
        } else if curtainAnimating {
            Debug.log("status quick click ignored: curtain animating")
        } else {
            Debug.log("status quick click -> curtain")
            toggleCurtain()
        }
    }

    @objc func editFromMenu() { startEditing() }
    @objc func reconnectFromMenu() { renderer.reconnect() }
    @objc func togglePowerFromMenu() { togglePower() }
    @objc func editMugFromMenu() { startMugEditing() }
    @objc func toggleSoundFromMenu() { toggleSound() }
    @objc func toggleCurtainFromMenu() { toggleCurtain() }

    // MARK: 射灯调整

    @objc func editLampsFromMenu() {
        window.level = .floating
        window.orderFrontRegardless()
        startLampEditing()
    }

    func startLampEditing() {
        guard !editing, !editingMug, !editingScreen, !editingLamps, !curtainAnimating else { return }
        guard !lampEditViews.isEmpty else { return }
        editingLamps = true
        for w in lampWindows { w.orderOut(nil) }
        hitWindow?.orderOut(nil); hitWindow = nil; hitView = nil
        mugWindow?.orderOut(nil); mugWindow = nil
        curtainWindow?.orderOut(nil); curtainWindow = nil
        caseWindow?.orderOut(nil); caseWindow = nil
        // 编辑框按当前灯位摆好
        for (i, v) in lampEditViews.enumerated() where i < config.lamps.count {
            let l = config.lamps[i]
            guard l.count == 4 else { continue }
            v.aspect = CGFloat(l[3] / max(l[2], 1))
            v.center = CGPoint(x: l[0], y: l[1])
            v.side = CGFloat(l[2])
            v.isHidden = false
        }
        window.level = .floating
        window.ignoresMouseEvents = false
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(lampEditViews[0])
        NSApp.activate(ignoringOtherApps: true)
        Debug.log("lamp edit start \(config.lamps)")
    }

    func endLampEditing(save: Bool) {
        editingLamps = false
        if save {
            config.save()
            Debug.log("lamp edit save \(config.lamps)")
        }
        window?.orderOut(nil)
        window = nil
        editView = nil
        mugEditView = nil
        screenEditView = nil
        lampEditViews = []
        mugLayer = nil
        lampOn = []
        lampOff = []
        buildWindow()
    }

    // MARK: 杯子调整

    func startScreenEditing() {
        guard !editing, !editingMug, !editingScreen, !curtainAnimating else { return }
        editingScreen = true
        for w in lampWindows { w.orderOut(nil) }
        hitWindow?.orderOut(nil); hitWindow = nil; hitView = nil
        mugWindow?.orderOut(nil); mugWindow = nil
        curtainWindow?.orderOut(nil); curtainWindow = nil
        caseWindow?.orderOut(nil); caseWindow = nil
        buildCurtain()
        showScreenStatic()
        let g = screenGeo()
        screenEditView.center = CGPoint(x: g.fabric.midX, y: g.fabric.midY)
        screenEditView.side = g.width
        screenEditView.aspect = g.fabric.height / g.width
        screenEditView.isHidden = false
        window.level = .floating
        window.ignoresMouseEvents = false
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(screenEditView)
        NSApp.activate(ignoringOtherApps: true)
        Debug.log("screen edit start center=\(g.fabric.midX),\(g.fabric.midY) w=\(g.width)")
    }

    func endScreenEditing(save: Bool) {
        editingScreen = false
        try? FileManager.default.removeItem(atPath: screenEditFlag)
        if save {
            config.save()
            Debug.log("screen edit save screen=\(config.screen)")
        }
        screenEditView.isHidden = true
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)
        window.ignoresMouseEvents = true
        buildCurtain()
        if curtainDown {
            showScreenStatic()
            curtainWindow?.orderFrontRegardless()
        } else {
            curtainContainer?.isHidden = true
            curtainCassette?.isHidden = true
            curtainCord?.isHidden = true
            buildHitWindow(config.quad)
        }
        Debug.log("screen edit end down=\(curtainDown)")
    }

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
    @objc func editScreenFromMenu() {
        window.level = .floating
        window.orderFrontRegardless()
        startScreenEditing()
    }

    @objc func quitFromMenu() { NSApp.terminate(nil) }

    // MARK: 定时巡检

    func timerTick() {
        tick += 1
        guard tick % 2 == 0 else { return }

        // 菜单栏图标自检：系统菜单栏偶尔会把图标弄丢（换缩放、重建菜单栏、重启进程镜像），
        // 连续一段时间找不到按钮所在的窗口就重建一次，避免"菜单栏里找不到 WallTV"
        if let si = statusItem {
            if si.button?.window == nil {
                statusMissTicks += 1
                if statusMissTicks >= 10,
                   Date().timeIntervalSince(lastStatusFix) > 60,
                   statusFixCount < 5 {
                    Debug.log("status item lost (miss=\(statusMissTicks)), rebuilding")
                    NSStatusBar.system.removeStatusItem(si)
                    statusItem = nil
                    statusMenu = nil
                    buildStatusItem()
                    lastStatusFix = Date()
                    statusFixCount += 1
                    statusMissTicks = 0
                }
            } else {
                statusMissTicks = 0
                if statusFixCount > 0, Date().timeIntervalSince(lastStatusFix) > 300 { statusFixCount = 0 }
            }
        }

        // 两只灯的点击窗也要跟着抬层
        if !editing, !editingMug, !editingScreen, !editingLamps {
            let want = hitLevel()
            for w in lampWindows {
                if Int(w.level.rawValue) != want { w.level = NSWindow.Level(rawValue: want) }
                w.orderFrontRegardless()
            }
        }

        // 让命中窗一直待在自己该在的层级、别被桌面盖住（幕布放下时让位给幕布）
        if let w = hitWindow, !editing, !editingMug, !editingLamps, !curtainDown, !curtainAnimating {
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
        if let w = curtainWindow, !editing, !editingMug, !editingLamps {
            let want = hitLevel()
            if Int(w.level.rawValue) != want { w.level = NSWindow.Level(rawValue: want) }
            w.orderFrontRegardless()
        }

        // 马克杯的命中窗也跟着巡检，别被桌面盖住
        if let w = caseWindow, !editing, !editingMug, !editingScreen, !editingLamps {
            let want = hitLevel()
            if Int(w.level.rawValue) != want { w.level = NSWindow.Level(rawValue: want) }
            w.orderFrontRegardless()
            if curtainDown { curtainWindow?.orderFrontRegardless() }
        }

        if let w = mugWindow, !editing, !editingMug, !editingScreen, !editingLamps {
            let want = hitLevel()
            if Int(w.level.rawValue) != want { w.level = NSWindow.Level(rawValue: want) }
            w.orderFrontRegardless()
        }

        let want = FileManager.default.fileExists(atPath: editFlag)
        if want && !editing { startEditing() }

        if FileManager.default.fileExists(atPath: screenEditFlag), !editing, !editingMug, !editingScreen, !editingLamps {
            try? FileManager.default.removeItem(atPath: screenEditFlag)
            startScreenEditing()
        }

        if FileManager.default.fileExists(atPath: mugEditFlag), !editing, !editingMug, !editingScreen, !editingLamps {
            try? FileManager.default.removeItem(atPath: mugEditFlag)
            startMugEditing()
        }

        if FileManager.default.fileExists(atPath: lampEditFlag), !editing, !editingMug, !editingScreen, !editingLamps {
            try? FileManager.default.removeItem(atPath: lampEditFlag)
            startLampEditing()
        }

        if FileManager.default.fileExists(atPath: lampDoneFlag) {
            try? FileManager.default.removeItem(atPath: lampDoneFlag)
            if editingLamps { endLampEditing(save: true) }
        }

        if FileManager.default.fileExists(atPath: menuFlag), !editing, !editingMug, !editingScreen, !editingLamps {
            try? FileManager.default.removeItem(atPath: menuFlag)
            showChannelMenu(at: menuAnchor())
        }

        if FileManager.default.fileExists(atPath: powerFlag), !editing, !editingMug, !editingScreen, !editingLamps {
            try? FileManager.default.removeItem(atPath: powerFlag)
            togglePower()
        }

        if FileManager.default.fileExists(atPath: curtainFlag), !editing, !editingMug, !editingScreen, !editingLamps {
            try? FileManager.default.removeItem(atPath: curtainFlag)
            toggleCurtain()
        }

        if FileManager.default.fileExists(atPath: screenNudgeFlag) {
            try? FileManager.default.removeItem(atPath: screenNudgeFlag)
            screenParametersChanged(force: true)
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
