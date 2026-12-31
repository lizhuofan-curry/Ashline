# Ashline 工程目录

这里是可直接用 Godot 4.8 打开的游戏工程，入口文件为 `project.godot`。

| 目录 | 内容 |
| --- | --- |
| `src/core` | 游戏入口与全局流程 |
| `src/train` | 机车、编组、速度、货运与物理模拟 |
| `src/world` | 路线、事件、风暴、生存与动态世界 |
| `src/crew` | 乘员、车厢内部与值班系统 |
| `src/combat` | 黑旗追击、炮术、伤害与研究 |
| `src/ui` | HUD、驾驶台、地图、手机与像素界面 |
| `src/audio` | 机械声场与环境音 |
| `tests` | 可重复运行的功能回归脚本 |
| `art` | 像素美术、成就图标与导入资源 |
| `android_only` | Android 字体与授权文件 |

运行示例：

```bash
godot --editor --path game
godot --headless --path game --script res://tests/experience.gd
```

Godot 的 `.gd.uid` 与 `.import` 文件随源码保留，用于稳定资源引用和跨机器导入。

## UI 验收重点

- 电脑端菜单支持方向键和手柄十字键移动焦点，A 确认，B 返回。
- 系统设置中的“减少动态效果”会冻结标题漂移、天气粒子和部分镜头效果。
- 关键 HUD 文本保持在安全区域内，并使用像素描边增强动态背景上的可读性。
