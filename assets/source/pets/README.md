# 模因远征元精生产源图

本目录保存元精主图与图标构图源。当前三张主图是 1254×1254 RGB 造型源，三张 256×256
图标由对应主图等比缩放派生，确保身份不漂移；中性灰蓝展示背景尚未去除，Godot 不得直接引用。

## 当前元精

| 数据 ID | 名称 | 主图 | 图标 | 地图主动 | 战斗被动 | 状态 |
| --- | --- | --- | --- | --- | --- | --- |
| `mx_pet_path_moth` | 寻径蛾 | `mx_pet_path_moth_main_source_v1.png` | `mx_pet_path_moth_icon_source_v1.png` | 揭示半径 2 | 开场格挡 3 | 构图通过，待去背 |
| `mx_pet_cache_fox` | 缓存狐 | `mx_pet_cache_fox_main_source_v1.png` | `mx_pet_cache_fox_icon_source_v1.png` | 延迟最近敌人 1 Tick | 首次生成牌费用 -1 | 构图通过，待去背 |
| `mx_pet_echo_jelly` | 回声水母 | `mx_pet_echo_jelly_main_source_v1.png` | `mx_pet_echo_jelly_icon_source_v1.png` | 回溯到最近安全点 | 首次跨协议格挡 2 | 构图通过，待去背 |

建议运行时目标：

- `res://assets/sprites/pets/{id}_main.png`
- `res://assets/sprites/pets/{id}_icon.png`

最终路径由统一 `ArtCatalog` / 美术 manifest 确定，业务代码只保存元精 ID 与 `main` / `icon`
变体，不自行拼接源图路径。

## 生成来源

生成日期：2026-07-30。因网页版频率限制，本批经用户明确授权使用 Codex 内置生图。

- 寻径蛾最终柔和脸版：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_6Xs5iDXnuIhy7WPXwArqDcR5.png`
- 缓存狐：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_4j7I7Hc5W5r5IWvBgXUAQhTI.png`
- 回声水母：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_Sc5qC7bzloWuoOXkbeF5mIo6.png`

寻径蛾首稿眼型过尖，接近敌对侦察器；正式版只软化双眼并增加两根短叶尖触须，四翼、两圈
揭示光和三枚防护鳞保持不变。首稿未进入项目。

提示词版本：

- `pet_path_moth_main_v1`：四片青绿路线叶翼、两圈近域揭示光、三枚珍珠防护鳞与柔和紫眼；
- `pet_cache_fox_main_v1`：石墨狐身、单一 C 形三层缓存尾、一个被紫晶锁延迟的珊瑚信号，
  胸前保留一枚珍珠缓存珠；
- `pet_echo_jelly_main_v1`：紫晶档案钟罩、青绿与紫色双回溯带、一个珍珠安全节点和两道交叉
  回声防护带。

固定参考：

- `../style_bible/color_material_style_bible_source_v1.png`
- `../../design_refs/ui/ui_map_node_detail_dossier_v7.png`
- 前一只已通过元精主图，用于锁定脸部、材质、比例与中性展示背景。

## SHA-256

- `mx_pet_path_moth_main_source_v1.png`：
  `941759bde2d10f4fd4168342b87e10e9eb996cee6da17a9136d70c2efda2bdc2`
- `mx_pet_path_moth_icon_source_v1.png`：
  `d273f4396624e615b2123c6fe085189add5450dc3448a36e7667ec5a2fe5fa5e`
- `mx_pet_cache_fox_main_source_v1.png`：
  `1b98739de565cd98983da2254e113fa7017949d3e6f7291ba91f7e4f90b4d7dd`
- `mx_pet_cache_fox_icon_source_v1.png`：
  `f77e0d937ce1f15dbb9028840107d47dd7df8d9e26866798a529cf0434f94eae`
- `mx_pet_echo_jelly_main_source_v1.png`：
  `0130168b73459e6761e27bac5e7475b76bff8d8a1f029a0d944cc068e6bcc5de`
- `mx_pet_echo_jelly_icon_source_v1.png`：
  `306d15ef93f5943b4380b30a913df149865dd04f7ed6ca3b870d9504c721b6fd`

## 放行结论

- 通过：三只采用相同的珍珠面核、柔和紫眼、石墨骨架、档案玻璃和香槟关节，属于同一元精家族；
- 通过：寻径蛾、缓存狐、回声水母分别以四翼菱形、狐身缓存环、紫晶钟罩和双回溯带建立主轮廓；
- 通过：地图主动和战斗被动通过可数结构与路径关系表达，不依赖文字、数字或通用软件图标；
- 通过：64×64 同屏仍能快速区分，表情有生命感但没有幼儿比例、夸张嘴型或现成表情包脸；
- 通过：没有复用现有游戏宠物外形，没有九尾狐、普通水母、无人机或军事装备联想；
- 待处理：主图和图标仍为 RGB 展示底；元精包含透明玻璃、细触须和柔性带，最终 Alpha 需要
  专门边缘验证，不能用粗糙阈值直接抠图；
- 256px 同屏图：
  `/Users/geminchen/.codex/visualizations/2026/07/29/019fabdb-d913-7b12-8b03-0e341de65371/meme_extraction_pet_all_three_256_contact_sheet.png`；
- 64px 同屏图：
  `/Users/geminchen/.codex/visualizations/2026/07/29/019fabdb-d913-7b12-8b03-0e341de65371/meme_extraction_pet_all_three_64_contact_sheet.png`。
