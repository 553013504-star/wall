# 桌面壁挂电视 WallTV（四角透视版）

在桌面壁纸右侧壁炉上方的墙面上挂一台电视，实时播放央视直播；在电视画面上点三下弹出节目单换台（也可用菜单栏的电视图标）。
画面用 Core Image 透视变换贴到四个可拖动的角点上，像 PS 透视裁剪一样调位置与墙面透视。

## 效果

| 桌面实拍（播放 CCTV-13） | 四角透视调整模式 |
| --- | --- |
| ![实拍](桌面实拍-电视.jpg) | ![调整](透视调整模式.jpg) |

节目单（三击电视弹出）：

![节目单](节目单.jpg)

## 实现要点
- 单只全屏透明 `NSWindow`，层级压在桌面图标层下方，因此它像"印在壁纸上"一样，不挡 Finder 图标。
- 播放用 `AVPlayerItemVideoOutput` 抽帧，经 Core Image `CIPerspectiveTransform` 把整块电视（机身 + 画面）透视贴合到用户拖出来的四边形，再作为 `CALayer.contents` 贴回窗口。
- 四角调整模式：标记文件 `~/Library/Application Support/WallTV/edit.on` 触发，窗口临时抬到 `.floating` 才能拿到鼠标事件；确认后直接重建窗口，避免降层级后不可见。
- 换台点击：另开一只跟电视同尺寸的隐形窗口（壁纸层本身拿不到点击），只在电视这块区域接管鼠标事件；三击用自己记时间戳的方式判定，不完全依赖 `clickCount`。
- 命中窗的层级是动态的：前台是访达/自己时抬到普通层（0），保证点击一定落到它身上；别的 App 在前台时退回桌面图标层上方，不挡正常窗口；每 0.8s 巡检一次层级并重新置顶。
- 三道兜底：① 命中窗三击；② `NSEvent` 全局鼠标监听（命中窗没接住时兜住"连点三下"）；③ 菜单栏电视图标 → 节目单。
- 画面每帧用 `CIPerspectiveTransform` 把「机身 + 直播帧（+ 频道名横幅）」整块变形后作为 `CALayer.contents` 贴回，避免 `CATransform3D` 的坐标约定坑。

## 已知限制
- 直播源来自公开的第三方 IPTV 聚合列表，不是 CCTV 官方源，随时可能失效；某一路挂了会自动切到 `backup`，两路都挂就在节目的 `url` 换成新的。
- 只做了单屏（主屏）适配，多屏 / 分辨率变化需要重新拖四角。
- ad-hoc 签名，未公证；首次运行可能需要在"隐私与安全性"里放行。

## 许可
[MIT](LICENSE) © 2026 553013504-star

## 安装位置
- App：`~/Applications/WallTV.app`
- 配置：`~/Library/Application Support/WallTV/config.json`
- 开机自启：`~/Library/LaunchAgents/local.walltv.plist`
- 调整入口：双击 `~/Applications/摆位电视.command`（或 `touch "~/Library/Application Support/WallTV/edit.on"`）

## 换台
三种方式，任选其一：

1. **在电视画面上连点三下**（1.6 秒内三下），弹出节目单，点选频道即可切换；
2. **菜单栏右侧的电视小图标** → 节目单 / 调整位置… / 重新连接 / 退出；
3. 双击 `~/Applications/换台.command`（不方便点鼠标时用）。

切换后画面左下角会短暂显示频道名（2.5 秒）。

节目单里的 17 项（CCTV-1~15、17，外加 CCTV-5+ 体育赛事）都是从新直播源逐台抓帧核对过台标的，确认是央视对应频道；CCTV-16 奥林匹克在该列表里两路都失效，暂缺。默认停在 CCTV-13 新闻。

## 调位置 / 调透视
1. 双击 `摆位电视.command`，电视四周出现四颗圆手柄 + 蓝色虚线框；
2. 拖四角：自由改变大小与透视（可做梯形，贴合墙面后退的透视）；
3. 拖画面中间：整体平移，不变形；
4. 回车 / Esc / 双击空白处：保存四角并退出，窗口自动重建回壁纸层。

## config.json 字段
| 字段 | 说明 |
| --- | --- |
| channels | 节目单：`[{name, url, backup} ...]`，顺序即菜单顺序 |
| selected | 当前频道在 channels 里的下标（默认 12 = CCTV-13） |
| muted / volume | 静音与音量（默认静音） |
| corners | 四个角 `[[x,y]×4]`，顺序=左上、右上、右下、左下；单位=点；坐标=屏幕左上角原点 |

旧版 config（只有 url/urls）可直接用：缺的字段会取默认值。
想加别的源，往 `channels` 里加一条 `{name, url, backup}` 即可，菜单会自动多一项。

默认四角 `[[2184,606],[2521,649],[2496,839],[2159,795]]`，约等于 v1 的 340×191、7.37° 倾斜关系。

## 直播源
频道列表取自公开聚合：`https://cdn.jsdelivr.net/gh/Qingyxiong/live-sources@main/live.m3u`（492 条），
按频道挑出实测可用的一路主力 + 一路备用，写死在 `Channel.defaults` 里。

以 CCTV-13 为例：
- 主：`http://120.76.248.139/live/bfgd/4200000067.m3u8`（1080p，约 900 KB/s，冷启动首帧 1~2s）
- 备：`http://120.198.95.220:9901/tsfile/live/1028_1.m3u8?key=txiptv&playlive=1&down=1`

选源方法：先 `curl` 探活（跟随 302、按 206 分片判定），再用 AVFoundation 抓一帧核对台标——
之前踩过的坑是"能播但画面是测试卡/别的频道"，所以每条源都要求抓到能认出频道的画面。

## 构建
`./build.sh` — 编译 → 打包 → ad-hoc 签名 → 覆盖安装 → killall + open。
