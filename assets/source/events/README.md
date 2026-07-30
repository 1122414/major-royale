# 模因远征事件档案影像

本目录保存 10 个探索事件的回收档案影像源图。事件图用于地图右侧纸质档案夹与放大查看，
统一为 16:9 RGB 环境叙事图：无人、无怪、无 UI、无文字，以一个异常物件直接说明事件。

## 生产状态

| 数据 ID | 名称 | 文件 | 尺寸 | 状态 |
| --- | --- | --- | --- | --- |
| `mx_event_broken_index` | 损坏索引 | `mx_event_broken_index_source_v1.png` | 1671×941 RGB | 通过 |
| `mx_event_gray_site` | 打灰工地 | `mx_event_gray_site_source_v1.png` | 1672×941 RGB | 通过 |
| `mx_event_trend_sink` | 热点沉降 | `mx_event_trend_sink_source_v1.png` | 1672×941 RGB | 通过 |
| `mx_event_bug_bounty` | 漏洞赏金 | — | — | 待生成 |
| `mx_event_abandoned_cache` | 废弃缓存 | — | — | 待生成 |
| `mx_event_false_extraction` | 假撤离信号 | — | — | 待生成 |
| `mx_event_protocol_fork` | 协议分叉 | — | — | 待生成 |
| `mx_event_ownerless_vault` | 无主仓库 | — | — | 待生成 |
| `mx_event_maintenance_broadcast` | 维护广播 | — | — | 待生成 |
| `mx_event_core_echo` | 核心回声 | — | — | 待生成 |

建议运行时目标为 `res://assets/sprites/events/{id}.png`，最终由统一 `ArtCatalog` / 美术
manifest 确定；业务代码只保存事件 ID。

## 生成来源

生成日期：2026-07-30。因网页版频率限制，本批经用户明确授权使用 Codex 内置生图。

- 损坏索引：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_fxpC7cpJPTiCv94rSF6ARIY0.png`
- 打灰工地：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_epB0lMtL2s9BIYfnHkzb89Zu.png`
- 热点沉降：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_2Gk6Xvcl37HMNd8I6Odl0jX6.png`

提示词版本：

- `event_broken_index_v1`：破损珍珠索引棱柱持续将青绿路线指向一个已经空掉的缓存凹槽；
- `event_gray_site_v1`：档案花园中的半成品弧形路线桥、折叠脚手架、路线探针与五枚待校准部署珠；
- `event_trend_sink_v1`：紫晶过期话题穿过多层青绿沉积层下沉，单一珊瑚脉冲提供重新推高的危险路线。

固定参考：

- `../style_bible/color_material_style_bible_source_v1.png`
- `../backgrounds/meme_extraction_map_source_v1.png`
- `../backgrounds/meme_extraction_archive_hall_source_v1.png`
- 前一张已通过事件图，用于锁定回收影像颗粒、相机高度、对比度和色彩纪律。

## SHA-256

- `mx_event_broken_index_source_v1.png`：
  `b67c7d9b3dbed2f15ceef2cf20b5fed3310d544408301f7bdc3dde6aa0daa4ac`
- `mx_event_gray_site_source_v1.png`：
  `cfdcb0c7d0b65cc4c5fb721c06d98afd12c250a455f3496f834b9efe71e5d772`
- `mx_event_trend_sink_source_v1.png`：
  `c26e7dd99380212972d207ce82016a0660e4e95efda57b23e069487e5cc28f64`

## 首批放行结论

- 通过：三张共享回收档案影像的综合色板、纸纤维地形、档案玻璃、克制颗粒与中等饱和度；
- 通过：竖向破损索引、横向弧桥、圆形沉降盆地构图不同，缩略图不依赖颜色也能区分；
- 通过：安全与风险选择分别通过稳定青绿结构和少量珊瑚异常路径暗示，不在画面内写选项；
- 通过：没有人物、怪物、战斗、军事基地、普通电脑机房、现实工地机械或通用社交媒体图标；
- 通过：无文字、伪文字、Logo、水印和内嵌照片框，可直接由纸质档案 UI 裁切；
- 首批三张同屏图：
  `/Users/geminchen/.codex/visualizations/2026/07/29/019fabdb-d913-7b12-8b03-0e341de65371/meme_extraction_event_first_three_contact_sheet.png`。

下一批切换到网络裂口、缓存室和伪出口三类空间，避免十张都复用档案花园盆地。
