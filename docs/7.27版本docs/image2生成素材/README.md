# Image 2 生成素材

> 状态：已通过视觉审查的生成源图
> 用途：后续去背、修边、切图、压缩和运行时适配的上游素材
> 注意：未处理源图不得直接覆盖 `assets/sprites/` 中的正式运行素材

## 背景资产

- `map_extraction_base_v1.png`：探索地图无 UI 底图；
- `battle_bg_data_corridor_v1.png`：普通数据走廊战斗背景；
- `battle_bg_treasure_vault_v1.png`：宝藏守卫室战斗背景；
- `battle_bg_extraction_platform_v1.png`：撤离争夺平台战斗背景。

以上背景均已检查：

- Image 2 原始输出尺寸为 `1672×941`，运行时接入前统一放大并裁切到 `2560×1440`；
- 画面不包含角色、怪物或烘焙 UI；
- 左右战斗站位保持开阔；
- 底部手牌 UI 区域为低亮、低对比、低细节；
- 顶部生命与意图 UI 区域没有关键构图；
- 下载文件为 ChatGPT Image 2 原始 PNG，不含网页按钮或截图边框。
