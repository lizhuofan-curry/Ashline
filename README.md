<h1 align="center"><img src="docs/icons/train.svg" width="38" alt=""> 灰烬桥 · ASHLINE</h1>

<p align="center"><strong>风暴还有 70 秒。桥长 810 米。要交的 10 块钢板，一块都还没炼。</strong></p>

<p align="center"><img src="docs/ride.gif" width="100%" alt="灰烬桥游戏实录：雪山列车在行驶中炼钢，工程师进入蓄电厢灭火并焊修"></p>

<p align="center">
  <a href="https://github.com/lizhuofan-curry/Ashline/releases/download/v0.22.2/Ashline-0.22.2-Windows-x64.zip"><b>🪟 Windows x64</b></a>　│　
  <a href="https://github.com/lizhuofan-curry/Ashline/releases/download/v0.22.2/Ashline-0.22.2-macOS.zip"><b>🍎 macOS</b></a>　│　
  <a href="https://github.com/lizhuofan-curry/Ashline/releases/download/v0.21.0/Ashline-0.21-Android.apk"><b>📱 Android APK</b></a>
</p>
<p align="center">单人离线 · 简体中文 · Godot 4.8　/　Windows 与 macOS 已更新至 v0.22.2　/　<a href="https://github.com/lizhuofan-curry/Ashline/releases/tag/v0.22.2">v0.22.2 UI 优化与源码说明</a></p>

## <img src="docs/icons/bolt.svg" width="28" alt=""> 刚好够电。前提是你舍得关炉。

你开着一列移动钢厂，赶在风暴前给北境送货。机车、熔炉和水泵共用一组电池。开炉太早，列车未必爬得上坡。关炉太晚，最后一段只能靠惯性滑过去。要是开得太快，你可能已经过桥了，订单还差两块。

![行驶中制板，熔炉占用 540 kW，牵引只剩 460 kW](docs/screens/forge.png)

**第一趟，试试保住尾厢。** 进「新手试驾」发车，等金色角标亮起，点熔炉或按 2。做满 10 块再点一次。两个操作点都会停表。第二趟选「开始驾驶」，自己把握时机，保住尾厢并带 **14 块** 到站就能拿金章。

## <img src="docs/icons/junction.svg" width="28" alt=""> 过桥之后，电台响了

<table>
<tr><td width="50%"><img src="docs/screens/radio.png" alt="沿线电台收到两封急电"></td><td width="50%"><img src="docs/screens/repair.png" alt="蓄电厢着火，乘员正在进行抢修"></td></tr>
<tr><td><strong>接听急电</strong><br>普通单局交货成功后，选一封急电。去扑救尾厢，或者拦截正在追击货运队的黑旗列车。</td><td><strong>走进车厢</strong><br>把机械师派到火场，先灭火，再修理。两场演练都能反复练习，不消耗远征存档里的物资。</td></tr>
<tr><td><img src="docs/screens/title.png" alt="像素字标和四块铁路站牌"></td><td><img src="docs/screens/phone_tutorial.png" alt="横屏试驾，点火开关与计时暂停提示"></td></tr>
<tr><td><strong>挑一条长线</strong><br>「更多玩法」里可以自己编组、接三站联运，或带着乘员踏上六段生存远征。</td><td><strong>横屏操作</strong><br>直接点车厢开关设备，双指缩放车内或地图。底部仪表显示车速、货量、里程和电量。</td></tr>
</table>

> 首图为两段游戏录屏的横向取景。下方为完整运行截图，手机界面来自 Mac 上的 Godot 触控模拟。点击图片可看大图。

## <img src="docs/icons/fire.svg" width="28" alt=""> 这趟能赢朋友几秒？

<img src="docs/inertia.png" align="right" width="154" alt="全靠惯性，橘猫工程师表情包">

1. 独立驾驶跑完一局，在结算页点「分享挑战码」。
2. 发给朋友。对方复制后进入「开始驾驶 → 工具 → 离线挑战码」，读取剪贴板。
3. 线路上金色的点就是你的历史轨迹。看谁先把货送到。

结算前分享的码只有开局条件。轨迹竞速支持离线游玩，当前没有实时联机。

[领取「全靠惯性」表情包](docs/inertia.png) · [查看各模式玩法与按键](docs/history.md) · [反馈问题](https://github.com/lizhuofan-curry/Ashline/issues)

<br clear="all">

## <img src="docs/icons/settings.svg" width="28" alt=""> 本地运行

下载试玩包无需安装引擎。开发时用 **Godot 4.8** 导入根目录的 `game/project.godot`，等资源导入完成后按 F5。工程采用 GDScript 和 GL Compatibility 渲染器。

| 操作 | 电脑 | 安卓 |
| --- | --- | --- |
| 发车、暂停 | 空格 | 右下角开关 |
| 牵引、熔炉、水泵 | 1、2、3 或点车厢 | 点车厢或拨片 |
| 地图、车内缩放 | 滚轮 | 双指捏合 |
| 返回 | Esc / 手柄 B | 系统返回键 |
| 主菜单导航 | 方向键 / 手柄十字键 | 触控点按 |
| 减少动态效果 | 工具 → 系统设置 | 工具 → 系统设置 |

<details>
<summary>运行新手体验与触控回归</summary>

在已导入的项目根目录执行，确保 Godot 可执行文件在 PATH 中。

```sh
export ASHLINE_TEST_DIR="$(mktemp -d)"
godot --headless --path . --script res://tests/experience.gd
godot --headless --path . --script res://tests/phone.gd
```

[物理模拟](game/src/train/sim.gd) · [试驾与仪表](game/src/ui/deck.gd) · [像素字标](game/src/ui/nameplate.gd) · [触控转接](game/src/ui/phone.gd) · [测试脚本](game/tests)

移动端体验重构记录见 [`docs/mobile-ux-v0.22.3.md`](docs/mobile-ux-v0.22.3.md)。

</details>

## <img src="docs/icons/book.svg" width="28" alt=""> 许可与素材

本项目采用 [MIT + NO CLAUDE 许可（MITNC-1.0）](LICENSE)。许可允许未被排除的使用者修改、再分发和商用。Anthropic 及许可列明的相关主体与系统受排除条款约束。分发时请保留版权、许可与排除条款。以 [LICENSE](LICENSE) 英文全文为准。

第三方组件各自沿用原许可，包括 [Godot Engine](https://godotengine.org/license/) 和 [Noto Sans SC 字体](game/android_only/OFL.txt)。部分场景、列车图集和橘猫表情包使用生成式图像工具制作。表情包为发布配图。README 的六枚像素图标取自游戏的 [像素图案](game/src/ui/pixel.gd)。

本轮 UI 改动包含手柄菜单焦点、减少动态效果开关和 5% 安全区内的关键 HUD 文本。成就图标位于 [game/art/achievements](game/art/achievements)。
