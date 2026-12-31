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

## 图标资源

已生成 256×256 PNG 图标，彩色版本位于 `art/achievements/unlocked/`，灰度版本位于 `art/achievements/locked/`。图标素材采用统一的深蓝、黄铜、冰青像素风格，上传 Steamworks 时按每个 API Name 配置 Achieved Icon 和 Unachieved Icon。

## 结果分享

结算页的“复制行车记录”会生成一段不超过 Steam Rich Presence 单值长度的摘要。检测到 Steamworks singleton 时，适配层还会写入 `ashline_result` Rich Presence key，便于 Overlay 或好友列表显示当前结果。未连接 Steam 时仍保留剪贴板分享。
