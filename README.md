# 桌面壁挂电视 WallTV（四角透视版）

在桌面壁纸右侧壁炉上方的墙面上挂一台电视，实时播放 CCTV-13 新闻频道。
画面用 Core Image 透视变换贴到四个可拖动的角点上，像 PS 透视裁剪一样调位置与墙面透视。

## 效果

| 桌面实拍（播放 CCTV-13） | 四角透视调整模式 |
| --- | --- |
| ![实拍](桌面实拍-电视.png) | ![调整](透视调整模式.png) |

## 实现要点
- 单只全屏透明 `NSWindow`，层级压在桌面图标层下方，因此它像"印在壁纸上"一样，不挡 Finder 图标。
- 播放用 `AVPlayerItemVideoOutput` 抽帧，经 Core Image `CIPerspectiveTransform` 把整块电视（机身 + 画面）透视贴合到用户拖出来的四边形，再作为 `CALayer.contents` 贴回窗口。
- 四角调整模式：标记文件 `~/Library/Application Support/WallTV/edit.on` 触发，窗口临时抬到 `.floating` 才能拿到鼠标事件；确认后直接重建窗口，避免降层级后不可见。

## 已知限制
- 直播源是第三方 IPTV 中继，不是 CCTV 官方源，随时可能失效；失效时换 `url` / `urls` 即可（该服务器 `hls/NN` 里 NN 是频道号）。
- 只做了单屏（主屏）适配，多屏 / 分辨率变化需要重新拖四角。
- ad-hoc 签名，未公证；首次运行可能需要在"隐私与安全性"里放行。

## 许可
[MIT](LICENSE) © 2026 553013504-star

## 安装位置
- App：`~/Applications/WallTV.app`
- 配置：`~/Library/Application Support/WallTV/config.json`
- 开机自启：`~/Library/LaunchAgents/local.walltv.plist`
- 调整入口：双击 `~/Applications/摆位电视.command`（或 `touch "~/Library/Application Support/WallTV/edit.on"`）

## 调位置 / 调透视
1. 双击 `摆位电视.command`，电视四周出现四颗圆手柄 + 蓝色虚线框；
2. 拖四角：自由改变大小与透视（可做梯形，贴合墙面后退的透视）；
3. 拖画面中间：整体平移，不变形；
4. 回车 / Esc / 双击空白处：保存四角并退出，窗口自动重建回壁纸层。

## config.json 字段
| 字段 | 说明 |
| --- | --- |
| url | 主直播源 |
| urls | 备用源，主源连续失败两次后自动轮换 |
| muted / volume | 静音与音量（默认静音） |
| corners | 四个角 `[[x,y]×4]`，顺序=左上、右上、右下、左下；单位=点；坐标=屏幕左上角原点 |

默认四角 `[[2184,606],[2521,649],[2496,839],[2159,795]]`，约等于 v1 的 340×191、7.37° 倾斜关系。

## 直播源
- 主：`http://118.122.144.115:8888/newlive/live/hls/13/live.m3u8`
- 备：`http://120.40.39.246:352/newlive/live/hls/13/live.m3u8`
- 规律：该服务器 `hls/NN` 即频道号（13=CCTV-13，14=CCTV-14）。

## 构建
`./build.sh` — 编译 → 打包 → ad-hoc 签名 → 覆盖安装 → killall + open。
