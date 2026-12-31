# Steam 成就接入说明

当前版本使用 `game/src/core/achievements.gd` 作为成就权威记录层。每个成就有稳定 ID，离线运行时写入 `user://records.ini.achievements`，没有 Steam 客户端也可以完整测试解锁条件和结果分享。

| ID | Steam API 名称 | 解锁条件 |
| --- | --- | --- |
| `first_dispatch` | `ASHLINE_FIRST_DISPATCH` | 完成第一次行车记录 |
| `gold_delivery` | `ASHLINE_GOLD_DELIVERY` | 取得金章 |
| `physics_aware` | `ASHLINE_PHYSICS_AWARE` | 峰温低于 90°C 完成交付 |
| `clean_run` | `ASHLINE_CLEAN_RUN` | 完成交付且没有跳闸 |
| `storm_runner` | `ASHLINE_STORM_RUNNER` | 完成一段灾难调度 |
| `share_run` | `ASHLINE_SHARE_RUN` | 复制一条行车记录 |

## 运行边界

如果运行时提供兼容的 `Steam` 单例，适配层会尝试调用 `setAchievement`、`storeStats` 和 `setRichPresence`。本次发布使用标准 Godot 模板，没有捆绑 Steam 插件或 App ID。尚未验证 Steam 客户端同步、后台配置、离线补发及 Overlay 展示。以上 ID 是项目内约定。

## 图标与分享

游戏内的成就手册通过 `gallery_icon()` 从两张 3 × 2 图集中读取对应区域。原始素材目录中的 `locked/clean_run.png`、`unlocked/clean_run.png` 包含整张图集。若要发布到 Steamworks，需要另行检查并导出对应的独立图标。

结算时展示本局解锁提示。复制行车记录时，剪贴板包含成绩、简短复盘及完整离线挑战码，Steam 适配层只接收第一行作为状态摘要。读取记录时会验证末行的挑战码，并重放指令生成轨迹。
