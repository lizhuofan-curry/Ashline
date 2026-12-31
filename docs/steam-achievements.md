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

Steamworks 接入时只需要在成就记录层增加一个 provider，将 `unlock(id)` 映射为 Steam UserStats 的 `SetAchievement`、`StoreStats` 调用。游戏逻辑和离线存档格式保持不变。

上线前需要在 Steamworks 后台创建同名 API 名称，并分别配置中英文显示名、说明和图标。
