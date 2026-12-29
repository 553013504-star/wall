import AppKit
import AVFoundation

struct TVConfig: Codable {
    var url: String = "http://118.122.144.115:8888/newlive/live/hls/13/live.m3u8"
    var urls: [String] = []

    var centerX: Double = 2355          // 屏幕中心 X（点，左上原点）
    var centerY: Double = 730           // 屏幕中心 Y（点，距顶部）
    var width: Double = 300             // 电视宽度（点）
    var height: Double = 169            // 电视高度（点）
    var rotation: Double = 7.37         // 顺时针倾角（度），对齐壁炉上沿的透视
    var bezel: Double = 6               // 边框宽度（点）
    var volume: Double = 0
    var muted: Bool = true

    static func load() -> TVConfig {
        let path = ("~/Library/Application Support/WallTV/config.json" as NSString).expandingTildeInPath
        if let d = FileManager.default.contents(atPath: path),
           let c = try? JSONDecoder().decode(TVConfig.self, from: d) { return c }
        let c = TVConfig()
        // 首次运行时写一份默认配置
        if let out = try? JSONEncoder().encode(c) {
            try? FileManager.default.createDirectory(atPath: (path as NSString).deletingLastPathComponent,
                                                     withIntermediateDirectories: true)
            try? out.write(to: URL(fileURLWithPath: path))
        }
        return c
    }
}

final class TVView: NSView {
    var config = TVConfig()
    var player: AVPlayer?
    var playerLayer: AVPlayerLayer?
    private var retryTimer: Timer?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.masksToBounds = false
        rebuildLayers()
    }
    required init?(coder: NSCoder) { fatalError() }

    func rebuildLayers() {
        layer?.sublayers?.forEach { $0.removeFromSuperlayer() }

        let b = CGFloat(config.bezel)
        let body = CALayer()
        body.frame = bounds
        body.backgroundColor = NSColor(srgbRed: 0.055, green: 0.055, blue: 0.06, alpha: 1).cgColor
        body.cornerRadius = 3
        body.shadowColor = NSColor.black.cgColor
        body.shadowOpacity = 0.40
        body.shadowRadius = 16
        body.shadowOffset = CGSize(width: 0, height: -5)
        body.shadowPath = CGPath(roundedRect: bounds, cornerWidth: 3, cornerHeight: 3, transform: nil)
        layer?.addSublayer(body)

        // 屏幕
        let screenRect = bounds.insetBy(dx: b, dy: b)
        let pl = AVPlayerLayer()
        pl.frame = screenRect
        pl.videoGravity = .resizeAspect
        pl.backgroundColor = NSColor.black.cgColor
        body.addSublayer(pl)
        playerLayer = pl

        // 面框高光：上沿一条细亮线，像玻璃反射
        let glass = CAGradientLayer()
        glass.frame = screenRect
        glass.colors = [
            NSColor.white.withAlphaComponent(0.055).cgColor,
            NSColor.clear.cgColor,
            NSColor.clear.cgColor,
            NSColor.white.withAlphaComponent(0.02).cgColor
        ]
        glass.locations = [0, 0.35, 0.8, 1]
        body.addSublayer(glass)

        startPlayback()
    }

    private var sourceIndex = 0
    private var failures = 0
    private var sources: [String] { ([config.url] + config.urls).filter { !$0.isEmpty } }

    func startPlayback() {
        retryTimer?.invalidate()
        guard !sources.isEmpty else { return }
        let current = sources[min(sourceIndex, sources.count - 1)]
        guard let u = URL(string: current) else { return }
        let item = AVPlayerItem(url: u)
        let p = AVPlayer(playerItem: item)
        p.isMuted = config.muted
        p.volume = Float(config.volume)
        p.automaticallyWaitsToMinimizeStalling = true
        playerLayer?.player = p
        player = p
        p.play()

        // 断流重连
        retryTimer = Timer.scheduledTimer(withTimeInterval: 6, repeats: true) { [weak self] _ in
            guard let self, let pl = self.playerLayer, let cur = self.player,
                  let item = cur.currentItem else { return }
            let bad = item.status == .failed || (cur.rate == 0 && item.isPlaybackLikelyToKeepUp == false)
            if bad {
                self.failures += 1
                if self.failures >= 2, self.sources.count > 1 {
                    self.sourceIndex = (self.sourceIndex + 1) % self.sources.count
                    self.failures = 0
                }
                pl.player = nil
                self.startPlayback()
            } else {
                self.failures = 0
            }
            _ = pl
        }
        RunLoop.main.add(retryTimer!, forMode: .common)
    }

    override func draw(_ dirtyRect: NSRect) {
        // 背景透明，电视本体由 CALayer 画
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow?
    var tvView: TVView?
    var config = TVConfig.load()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        build()
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                              object: nil, queue: .main) { [weak self] _ in self?.build() }
    }

    func build() {
        window?.orderOut(nil)
        let screen = NSScreen.screens.first { $0.frame.minX == 0 } ?? NSScreen.main!
        let f = screen.frame

        let w = CGFloat(config.width), h = CGFloat(config.height)
        let a = CGFloat(config.rotation) * .pi / 180
        let bw = w * cos(a) + h * sin(a)
        let bh = w * sin(a) + h * cos(a)

        let cx = f.minX + CGFloat(config.centerX)
        let cy = f.maxY - CGFloat(config.centerY)
        let rect = NSRect(x: cx - bw / 2, y: cy - bh / 2, width: bw, height: bh)

        let win = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
        win.isOpaque = false
        win.backgroundColor = .clear
        win.hasShadow = false
        win.ignoresMouseEvents = true
        win.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)
        win.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]

        let container = NSView(frame: NSRect(origin: .zero, size: rect.size))
        container.wantsLayer = true
        container.layer?.backgroundColor = NSColor.clear.cgColor
        // 顺时针倾斜，贴合墙面透视
        container.layer?.transform = CATransform3DMakeRotation(-a, 0, 0, 1)

        let tv = TVView(frame: NSRect(x: (bw - w) / 2, y: (bh - h) / 2, width: w, height: h))
        tv.config = config
        tv.frame = NSRect(x: (bw - w) / 2, y: (bh - h) / 2, width: w, height: h)
        container.addSubview(tv)
        tv.rebuildLayers()

        win.contentView = container
        win.orderFrontRegardless()
        window = win
        tvView = tv
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
