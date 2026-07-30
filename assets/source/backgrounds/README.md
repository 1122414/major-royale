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

生成日期：2026-07-30。因网页版频率限制，本批经用户明确授权使用 Codex 内置生图。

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

## 提示词版本

- `environment_map_atlas_v1`：近俯视连续大世界、九个自然区域、可承载 11×11 / 81 点网络；
  禁止烘焙节点、路径、文字与 UI，右侧详情区保持低对比但不能成为空白。
- `environment_battle_corridor_v1`：正面横向缓存浅滩，左右等尺度站位，底部 29% 卡牌安全区；
  最终定点压低纯白天空高光。
- `environment_battle_treasure_v1`：深青玻璃藏库与后景香槟金断环，不使用宝箱、金币、
  西式地牢或黄褐色。
- `environment_battle_extraction_v1`：版本潮汐与远景档案裂口，珊瑚追猎线限制在右侧地面，
  不使用军事撤离点、信标或爆炸。

固定参考：

- `../../design_refs/ui/ui_map_node_detail_archive_v8.png`
- `../../design_refs/ui/ui_battle_decision_final.png`
- `../style_bible/color_material_style_bible_source_v1.png`

战斗背景还互相引用已通过的地图或普通战源图，以锁定同一世界、镜头和材质语言。

## SHA-256

- `meme_extraction_map_source_v1.png`：
  `d0eed8714e5f8a8849e6ba3a47efdccfb301d49edb39df1c8ad5e2856d188ea1`
- `meme_extraction_battle_corridor_source_v1.png`：
  `9cf3f2ac6e5bfedda7796b7565707beb6355f241fcc86508eec1e37e040805b9`
- `meme_extraction_battle_treasure_source_v1.png`：
  `867b9f1eb56abe4a2137a67f352c22f3cf0adce5da43779decc6dd275d419bea`
- `meme_extraction_battle_extraction_source_v1.png`：
  `18286ffc530ea334f7fbdd8501ac864ee2801d2b9b45bebfba45f2ae8379795a`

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
- 通过：没有大面积纯白面板、人物、怪物、UI、伪文字、军事基地、黄褐废土或暗黑恐怖；
- 待运行时验证：与正式角色、怪物、卡框和意图栏合成检查，不以环境原图替代实机截图。

## 运行时处理

- 原始输出保持 1672×941，不拉伸冒充 2560×1440；
- 接入阶段统一超分到 2560×1440，再按安全区做轻度局部对比压缩；
- 地图底图不得写入节点或路径；节点、移动怪、玩家位置与可达性全部由程序层叠加；
- 战斗背景不得合并角色或 UI；角色、怪物、卡牌与特效保持独立层。
