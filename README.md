<h1 align="center"><img src="docs/icons/train.svg" width="38" alt=""> 灰烬桥 · ASHLINE</h1>

<p align="center"><strong>风暴还有 70 秒。桥长 810 米。要交的 10 块钢板，一块都还没炼。</strong></p>

<p align="center"><img src="docs/ride.gif" width="100%" alt="灰烬桥游戏实录：雪山列车在行驶中炼钢，工程师进入蓄电厢灭火并焊修"></p>

<p align="center">
<a href="https://github.com/lizhuofan-curry/Ashline/releases/latest"><b>🚂 下载最新版</b></a>　│　
<a href="https://github.com/lizhuofan-curry/Ashline/releases"><b>📦 全部 Release</b></a>　│　
<a href="game/"><b>🛠️ Godot 工程</b></a>
</p>

<p align="center">单人离线 · 简体中文 · Godot 4.8 · Windows / macOS / Android</p>

## <img src="docs/icons/bolt.svg" width="28" alt=""> 刚好够电。前提是你舍得关炉。

你开着一列移动钢厂，赶在风暴前给北境送货。机车、熔炉和水泵共用一组电池。开炉太早，列车未必爬得上坡。关炉太晚，最后一段只能靠惯性滑过去。

![行驶中制板，熔炉占用 540 kW，牵引只剩 460 kW](docs/screens/forge.png)

**第一趟，试试保住尾厢。** 进入「新手试驾」发车，等金色角标亮起，点熔炉或按 2。做满 10 块再点一次。第二趟选「开始驾驶」，自己把握时机，保住尾厢并带 14 块到站就能拿金章。

## <img src="docs/icons/junction.svg" width="28" alt=""> 过桥之后，电台响了

<table>
<tr><td width="50%"><img src="docs/screens/radio.png" alt="沿线电台收到两封急电"></td><td width="50%"><img src="docs/screens/repair.png" alt="蓄电厢着火，乘员正在进行抢修"></td></tr>
<tr><td><strong>接听急电</strong><br>普通单局交货成功后，去扑救尾厢，或者拦截正在追击货运队的黑旗列车。</td><td><strong>走进车厢</strong><br>把机械师派到火场，先灭火，再修理。演练不消耗远征存档里的物资。</td></tr>
</table>

## <img src="docs/icons/fire.svg" width="28" alt=""> 这趟能赢朋友几秒？

<img src="docs/inertia.png" align="right" width="154" alt="全靠惯性，橘猫工程师表情包">

1. 独立驾驶跑完一局，在结算页点「分享挑战码」。
2. 发给朋友。对方进入「开始驾驶 → 工具 → 离线挑战码」读取剪贴板。
3. 线路上的金色点就是你的历史轨迹。当前支持离线轨迹竞速，没有实时联机。

[保存「全靠惯性」表情包](https://github.com/lizhuofan-curry/Ashline/releases/latest) · [运行截图](docs/screens/) · [完整玩法与按键](docs/history.md) · [反馈问题](https://github.com/lizhuofan-curry/Ashline/issues)

<br clear="all">

## <img src="docs/icons/settings.svg" width="28" alt=""> 项目结构

| 路径 | 内容 |
| --- | --- |
| game/project.godot | Godot 项目入口 |
| game/main.gd | 场景与运行入口 |
| game/sim.gd | 物理与列车模拟 |
| game/deck.gd | 首趟试驾、像素驾驶台和仪表 |
| game/tests/ | 回归测试 |
| docs/screens/ | 游戏运行截图 |
| docs/ride.gif | 雪山行车与车内抢修实录 |
| docs/icons/ | README 像素图标 |
| docs/inertia.png | 发布用表情包 |

## 本地运行

用 Godot 4.8 导入 game/project.godot，等资源导入完成后按 F5。

export ASHLINE_TEST_DIR="$(mktemp -d)"
godot --headless --path game --script res://tests/experience.gd
godot --headless --path game --script res://tests/phone.gd

电脑使用鼠标、方向键和回车。驾驶时可用 1、2、3 控制牵引、熔炉和水泵。安卓使用横屏触控。

## 许可与素材

本项目采用 [MIT + NO CLAUDE 许可（MITNC-1.0）](LICENSE)。许可允许未被排除的使用者修改、再分发和商用。Anthropic 及许可列明的相关主体与系统受排除条款约束。以 LICENSE 英文全文为准。

第三方组件各自沿用原许可，包括 [Godot Engine](https://godotengine.org/license/) 和 game/android_only/OFL.txt。部分场景、列车图集和橘猫表情包使用生成式图像工具制作。

## 当前版本

v0.21.0 已通过 30 组工程回归、17 项桌面体验检查和 37 项手机触控模拟检查。发行包与安装说明在 [GitHub Release](https://github.com/lizhuofan-curry/Ashline/releases/latest)。尚未在 Windows 或 Android 真机完成安装验证。
