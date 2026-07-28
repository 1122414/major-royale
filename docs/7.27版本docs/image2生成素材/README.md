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

## 角色与敌人参考

- `mimo_character_bible_v1.png`：弥默正式角色设定；
- `mimo_portrait_v1.png`：弥默正式半身主视觉；
- `mimo_protocol_beacons_v1.png`：三协议装置参考；
- `enemy_family_silhouettes_v1.png`：敌人家族轮廓参考；
- `enemy_cache_hound_v1.png`：仓检犬正式参考。

这些文件用于锁定后续资产的角色身份、服装、材质和轮廓，不是已经拆分完成的运行时精灵。

`generated_phase7/` 保存阶段 7 补齐的三张生产源图：

- `mimo_expressions_source_v1.png`：弥默 4 表情；
- `mimo_key_poses_source_v1.png`：弥默 6 个关键姿势；
- `enemy_battle_atlas_source_v1.png`：按内容清单固定顺序排列的 9 类敌人。

运行时文件由 `.venv/bin/python tools/standardize_meme_assets.py` 重建，
全局索引登记在 `assets/art_manifest.json`，新模式的详细清单登记在
`assets/meme_extraction_art_manifest.json`。脚本只写入运行时目录，不覆盖或删除本目录源图。

## 首批卡牌插画

`cards/` 中已保存 12 张经视觉审查通过的无文字纯插画：

- 共通：`card_emergency_ration_v1.png`、`card_version_adaptation_v1.png`、`card_compensation_mail_v1.png`；
- 命运：`card_ten_pull_v1.png`、`card_reverse_track_v1.png`、`card_soul_hit_v1.png`；
- 脚本：`card_record_v1.png`、`card_storm_rollback_v1.png`、`card_one_click_clear_v1.png`；
- 热榜：`card_en_ne_v1.png`、`card_flame_marketing_v1.png`、`card_global_comeback_v1.png`。

卡牌原图均为 Image 2 返回的 `1254×1254` RGB PNG。接入游戏前统一缩放到目标尺寸，并由卡牌组件叠加名称、费用、规则文本、协议色和稀有度；不要把文字重新烘焙进插画。
