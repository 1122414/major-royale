# 模因远征环境生产源图

本目录保存无角色、无怪物、无 UI 的环境原始 PNG。Godot 不得直接引用本目录文件；
运行时版本统一进入 `assets/sprites/bg/`。

## 当前素材

| 文件 | 环境主题 | 运行时目标 | 尺寸 | 状态 |
| --- | --- | --- | --- | --- |
| `meme_extraction_map_source_v1.png` | 版本档案图谱 / 81 点地图底图 | `res://assets/sprites/bg/meme_extraction_map.png` | 1672×941 RGB | 源图通过 |
| `meme_extraction_battle_corridor_source_v1.png` | 缓存浅滩 / 普通战 | `res://assets/sprites/bg/meme_extraction_battle_corridor.png` | 1672×941 RGB | 源图通过 |
| `meme_extraction_battle_treasure_source_v1.png` | 失落秘藏 / 宝藏守卫战 | `res://assets/sprites/bg/meme_extraction_battle_treasure.png` | 1672×941 RGB | 源图通过 |
| `meme_extraction_battle_extraction_source_v1.png` | 模因潮庭 / 撤离战 | `res://assets/sprites/bg/meme_extraction_battle_extraction.png` | 1672×941 RGB | 源图通过 |
| `meme_extraction_battle_version_garden_source_v1.png` | 版本花园 / 普通与精英战 | `res://assets/sprites/bg/meme_extraction_battle_version_garden.png` | 1672×941 RGB | 源图通过 |
| `meme_extraction_battle_nest_courtyard_source_v1.png` | 巢主庭院 / 精英战 | `res://assets/sprites/bg/meme_extraction_battle_nest_courtyard.png` | 1672×941 RGB | 源图通过 |
| `meme_extraction_battle_zero_maintenance_source_v1.png` | 零号维护庭 / Boss 战 | `res://assets/sprites/bg/meme_extraction_battle_zero_maintenance.png` | 1672×941 RGB | 源图通过 |
| `meme_extraction_archive_hall_source_v1.png` | 归档大厅 / 主菜单与局外养成 | `res://assets/sprites/bg/meme_extraction_archive_hall.png` | 1672×941 RGB | 源图通过 |

## 2026-08-04 网页版 source_v2

本轮网页版候选已完成无角色 / 无怪物 / 无 UI 的视觉复核，并保留 v1 作为可回滚版本；以下 v2
已同步到同名运行时背景路径，manifest 路径不变：

| 文件 | 主题 | 尺寸 | 状态 |
| --- | --- | --- | --- |
| `meme_extraction_map_source_v2.png` | 版本档案图谱 / 81 点地图底图 | 1672×941 RGB | 网页版候选已接入运行时 |
| `meme_extraction_battle_corridor_source_v2.png` | 缓存浅滩 / 普通战 | 1672×941 RGB | 网页版候选已接入运行时 |
| `meme_extraction_battle_treasure_source_v2.png` | 失落秘藏 / 宝藏守卫战 | 1672×941 RGB | 网页版候选已接入运行时 |
| `meme_extraction_battle_extraction_source_v2.png` | 模因潮庭 / 撤离战 | 1672×941 RGB | 网页版候选已接入运行时 |
| `meme_extraction_battle_version_garden_source_v2.png` | 版本花园 / 普通与精英战 | 1672×941 RGB | 网页版候选已接入运行时 |
| `meme_extraction_battle_nest_courtyard_source_v2.png` | 巢主庭院 / 精英战 | 1672×941 RGB | 网页版候选已接入运行时 |
| `meme_extraction_battle_zero_maintenance_source_v2.png` | 零号维护庭 / Boss 战 | 1672×941 RGB | 网页版候选已接入运行时 |
| `meme_extraction_archive_hall_source_v2.png` | 归档大厅 / 主菜单与局外养成 | 1672×941 RGB | 网页版候选已接入运行时 |

v2 统一通过视觉初审，但原生仍低于 2560×1440 环境母版目标；不得普通缩放后伪称高清，接入阶段
仍需真正超分与 30% / 45% / 75% / 120% 实机叠放复核。

## 2026-08-04 高清母版 v2

网页版 source_v2 已通过轻量 Swin2SR 分块超分与 Lanczos 精确复帧，正式生产源图统一为
`2560×1440 RGB`，并同步覆盖同名运行时背景路径。该批不是普通拉伸：超分阶段使用 192px
分块、32px 重叠与羽化合成，再按目标画布精确复帧；旧 source_v1 与网页版原生 source_v2
仍保留，可作为回滚与对照。

| 高清源图 | 运行时路径 | 尺寸 / 模式 | 状态 |
| --- | --- | --- | --- |
| `meme_extraction_map_source_hd_v2.png` | `sprites/bg/meme_extraction_map.png` | 2560×1440 RGB | 高清源已接入 |
| `meme_extraction_battle_corridor_source_hd_v2.png` | `sprites/bg/meme_extraction_battle_corridor.png` | 2560×1440 RGB | 高清源已接入 |
| `meme_extraction_battle_treasure_source_hd_v2.png` | `sprites/bg/meme_extraction_battle_treasure.png` | 2560×1440 RGB | 高清源已接入 |
| `meme_extraction_battle_extraction_source_hd_v2.png` | `sprites/bg/meme_extraction_battle_extraction.png` | 2560×1440 RGB | 高清源已接入 |
| `meme_extraction_battle_version_garden_source_hd_v2.png` | `sprites/bg/meme_extraction_battle_version_garden.png` | 2560×1440 RGB | 高清源已接入 |
| `meme_extraction_battle_nest_courtyard_source_hd_v2.png` | `sprites/bg/meme_extraction_battle_nest_courtyard.png` | 2560×1440 RGB | 高清源已接入 |
| `meme_extraction_battle_zero_maintenance_source_hd_v2.png` | `sprites/bg/meme_extraction_battle_zero_maintenance.png` | 2560×1440 RGB | 高清源已接入 |
| `meme_extraction_archive_hall_source_hd_v2.png` | `sprites/bg/meme_extraction_archive_hall.png` | 2560×1440 RGB | 高清源已接入 |

高清源已登记到 manifest 的 `generated_sources`；本批仅替换背景源与运行时文件，不把节点、路线、
角色、怪物或 UI 烘焙进地图底图。真实 81 点地图四档缩放仍需实现阶段进行 UI 叠放验收。

`source_v1` 生成日期：2026-07-30。该历史批次因网页版频率限制，经用户明确授权使用 Codex
内置生图；本页上方的 `source_v2` 为 2026-08-04 网页版 ChatGPT 生成并经视觉初审的候选。

## 生成来源

- 地图最终调色版：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_vL0T0lxQehtDj8UibqeSATn7.png`
- 地图结构首稿：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_BOg7nIQ3I6tAGqxUgoiY9iq1.png`
- 地图去节点化结构修正版：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_qG9qFoOX0xvixaJlq9gIdJDk.png`
- 普通战最终光照版：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_vdJvWFI7T98ALStM1TOEEsaR.png`
- 宝藏战：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_wunOziULcyVapQbwT1cIm0Sn.png`
- 撤离战：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_Wqg4X2oJQLjsnIxCH9NIF71Q.png`
- 版本花园：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_mD5p6w2UUlIoj7zItUVDQqID.png`
- 巢主庭院：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_9PwInjQG1vAHcaXalPZzeM7w.png`
- 零号维护庭：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_T4HSkg3lam731aybO0MyGqeW.png`
- 归档大厅：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_xv5Uo9Nf3WlGyENEf2fPFXcb.png`

## 提示词版本

- `environment_map_atlas_v1`：近俯视连续大世界、九个自然区域、可承载 11×11 / 81 点网络；
  禁止烘焙节点、路径、文字与 UI，右侧详情区保持低对比但不能成为空白。
- `environment_battle_corridor_v1`：正面横向缓存浅滩，左右等尺度站位，底部 29% 卡牌安全区；
  最终定点压低纯白天空高光。
- `environment_battle_treasure_v1`：深青玻璃藏库与后景香槟金断环，不使用宝箱、金币、
  西式地牢或黄褐色。
- `environment_battle_extraction_v1`：版本潮汐与远景档案裂口，珊瑚追猎线限制在右侧地面，
  不使用军事撤离点、信标或爆炸。
- `environment_battle_version_garden_v1`：左右非对称档案树冠与紫晶植物庭，中央保持开阔；
  普通战和精英战可通过运行时灯光与珊瑚压力层区分。
- `environment_battle_nest_courtyard_v1`：两侧硬质放射根冠与悬浮缓存种晶，不出现血肉、卵、
  眼睛或怪物本体。
- `environment_battle_zero_maintenance_v1`：后景三层不完整维护环、右侧超宽 Boss 站位，
  保持庄严但不做工厂、机房、教堂或传送门 UI。
- `environment_archive_hall_v1`：左侧菜单区、中左主角立绘区、右侧档案瀑布地标；
  表达长期大厅而非战斗场景。

固定参考：

- `../../design_refs/ui/ui_map_node_detail_archive_v8.png`
- `../../design_refs/ui/ui_battle_decision_final.png`
- `../style_bible/color_material_style_bible_source_v1.png`

战斗背景还互相引用已通过的地图或普通战源图，以锁定同一世界、镜头和材质语言。
巢主庭院与零号维护庭分别引用对应怪物主图，只继承生态材质和轮廓语言，不把怪物烘焙进背景。

## SHA-256

- `meme_extraction_map_source_v1.png`：
  `d0eed8714e5f8a8849e6ba3a47efdccfb301d49edb39df1c8ad5e2856d188ea1`
- `meme_extraction_battle_corridor_source_v1.png`：
  `9cf3f2ac6e5bfedda7796b7565707beb6355f241fcc86508eec1e37e040805b9`
- `meme_extraction_battle_treasure_source_v1.png`：
  `867b9f1eb56abe4a2137a67f352c22f3cf0adce5da43779decc6dd275d419bea`
- `meme_extraction_battle_extraction_source_v1.png`：
  `18286ffc530ea334f7fbdd8501ac864ee2801d2b9b45bebfba45f2ae8379795a`
- `meme_extraction_battle_version_garden_source_v1.png`：
  `6f6d8b5528a7b337fb0837774082117c676a04e0b0a64d410580d10dc955e833`
- `meme_extraction_battle_nest_courtyard_source_v1.png`：
  `3647a74be8f14c5cf8fa87dda810c2d441905e138778ca1af17031eea409e354`
- `meme_extraction_battle_zero_maintenance_source_v1.png`：
  `627ae6605c0f1aa0100976e82bd33a43f2ef687bc8e43ffdb3d42023e5cdf8e4`
- `meme_extraction_archive_hall_source_v1.png`：
  `2e577aabd226a98f26430e692078762b2463082c40b4f28e40faf53634744594`

## 放行结论

地图：

- 通过：是一张可平移缩放的连续地貌，不是大型区域选择页，也没有烘焙节点、怪物或路线；
- 通过：青绿水域、灰玉绿花园、珍珠紫档案层、珊瑚污染区与香槟金地标形成区域识别；
- 通过：右侧详情层覆盖区域仍有地貌，但对比低于左侧和中央，顶部与底部 HUD 区保持安静；
- 待运行时验证：叠加真实 81 点，在 30%、45%、75%、120% 四档检查图标与路径辨识度。

战斗背景：

- 通过：三张都使用正面略俯视横向舞台，没有旧稿的 45 度斜视角；
- 通过：约 24% 与 73% 位置可承载主角和敌人，底部低细节区可承载更小的卡牌手牌；
- 通过：普通战、宝藏战和撤离战分别以缓存水庭、藏库断环、版本潮汐建立功能差异；
- 通过：版本花园以双树冠、巢主庭院以放射根冠、零号维护庭以三层维护环建立独立轮廓；
- 通过：没有大面积纯白面板、人物、怪物、UI、伪文字、军事基地、黄褐废土或暗黑恐怖；
- 待运行时验证：与正式角色、怪物、卡框和意图栏合成检查，不以环境原图替代实机截图。

归档大厅：

- 通过：左侧菜单区保持低对比，中左亮背景可衬托紫发黑衣主角，右侧档案瀑布形成长期地标；
- 通过：没有战斗态势、服务器机房、普通图书馆、西式宫殿或大面积纯白背景；
- 待运行时验证：分别合成无角色主菜单、角色主菜单和局外养成三种布局。

## 运行时处理

- 原始输出保持 1672×941，不拉伸冒充 2560×1440；
- 接入阶段统一超分到 2560×1440，再按安全区做轻度局部对比压缩；
- 地图底图不得写入节点或路径；节点、移动怪、玩家位置与可达性全部由程序层叠加；
- 战斗背景不得合并角色或 UI；角色、怪物、卡牌与特效保持独立层。
- 八张环境同屏审查图：
  `/Users/geminchen/.codex/visualizations/2026/07/29/019fabdb-d913-7b12-8b03-0e341de65371/meme_extraction_environment_all_eight_contact_sheet.png`。
