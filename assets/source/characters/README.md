# 角色生产源图

本目录只保留已经通过审查的紫发黑丝女主生产源图。早期连帽技术员方案，以及后续发生
幼脸、矮头身、服装简化与羽毛披风漂移的候选，均不得作为姿态、头像或地图小人的参考。

## 当前素材

## 已通过档案主立绘

`mimo_key_art_source_v3.png` 是 1024×1536 的网页版红键底生产原图，SHA-256
`a34ee0b512dd5fe0a4590f4a74111bf34e54de25ee62d189649193983dcc9541`。它以已通过的正脸撤离
姿态锁定成年紫瞳、闭口中性表情与五官中轴，再复现石墨黑交叉胸衣、完整黑丝、紫晶肩甲和
长直深海军蓝晶体披风。`mimo_key_art_cutout_source_v3.png` 是审核透明源，经过连通红键剔除、
左肩概率环校为香槟金、边缘去溢色与 Alpha 收口，SHA-256
`935a653e506df466f84be2e17ef4cc6dc365af3f9992f156c6f4be601bd7d313`。

`../../sprites/chars/mimo/key_art.png` 保留同尺寸透明运行时版，供后续角色档案与非战斗展示界面
按实际容器裁切；当前 `ArtCatalog` 未声明主立绘字段，因此不擅自改变 manifest 或 UI 引用。

## 已通过四表情头像

`mimo_expression_sheet_source_v2.png` 是 1254×1254 的网页版红键底四格生产板，SHA-256
`5ffdbda9bc35cb6fa652dfbfc86ec4cce6c41740049238d362fa90ebd376cd6a`。四格按左上、右上、左下、右下
依次对应 `neutral / alert / determined / relieved`。每格在保留原始肩部构图后独立去键、边缘去溢色，
放大为 1024×1024 审核透明源，并导出 512×512 运行时头像：

| 表情 | 透明审核源 SHA-256 | 运行时 |
| --- | --- | --- |
| `neutral` | `79e5562814c60b368b5ec627edec1d1c6e3e162be7c22f31b53d16a80d4fb2a0` | `../../sprites/chars/mimo/portrait_neutral.png` |
| `alert` | `22ee38c53122ebc8b1bf4818ccf8ccb261d288c1434a1665c8f87353f69c6b1e` | `../../sprites/chars/mimo/portrait_alert.png` |
| `determined` | `46ee2f1a58733dd5477d296bd00d462b532282cc31549765fd6e1b75f660d3fa` | `../../sprites/chars/mimo/portrait_determined.png` |
| `relieved` | `19de37dc8ecf9a7ab810f77e9aedc206bad7b8192554a5bc8efdf1d74bfa133d` | `../../sprites/chars/mimo/portrait_relieved.png` |

旧的连帽灰发头像只作为被替换运行时版本，不得再作为弥默身份、表情或地图小人的视觉参考。

## 已通过地图四方向

`mimo_map_directions_sheet_source_v2.png` 是 1254×1254 的网页版红键底转向生产板，SHA-256
`61b26480f77b41bd2b178ef3cf932e8ab53c526e1427305866f8578f4d848cd2`。为保持项目既有朝向语义，
其裁切映射固定为 `south=正面、west=左脸侧、north=背面、east=右脸侧`。四张 622×622 透明审核源
再导出为现有路径的 256×256 RGBA 运行时图，缩至 96×96 时仍能区分正面黑丝轮廓、两侧长披风与
背面紫晶肩甲：

| 朝向 | 透明审核源 SHA-256 | 运行时 |
| --- | --- | --- |
| `south` | `d8fe77856b23f47bfa3f44cf4acae493fa608e32acb4eb7ce6169832fd735c00` | `../../sprites/map/mimo/mimo_south.png` |
| `west` | `ce6cd9a2ac60894a3d7fceb6753d10da559f2f1ec37832184ad6ca995bb766b9` | `../../sprites/map/mimo/mimo_west.png` |
| `north` | `12d6d2ad05b5861d03c4090e3964530fa8d7d3b76f26285bc17859dfafd085cf` | `../../sprites/map/mimo/mimo_north.png` |
| `east` | `6bbdf1bac22a61f420b94f2934103c6077fd88d8287fc1755740b392609a3ca9` | `../../sprites/map/mimo/mimo_east.png` |

## 已通过三协议浮标

三张浮标均由网页版 ChatGPT 在同一弥默设定会话内生成，不含人物、文字、数字、Logo、UI 或场景。
网页版红色键底可见原图裁取为 867×867 RGB 生产源，再统一去键、去溢色并放大为 1024×1024 RGBA
透明审核源，最后导出 512×512 RGBA 运行时图。三者在 64×64 同屏时可分别识别为圆环、横条和
竖向趋势核，不会混成同一种通用二游徽章：

| 协议 | 识别轮廓 | 生产源 SHA-256 | 透明审核源 SHA-256 | 运行时 |
| --- | --- | --- | --- | --- |
| `pity` | 六枚香槟金刻度围住不闭合深蓝概率环，中心为小型紫晶核 | `cdf639be3e8c8b6bfe811d9ef8f2f872f07797f3f28b83da3e15f111067a2758` | `f31939c155b243720d8c2571e426d4a48a424fc35e8c0da9b333f52f8c5348a4` | `../../sprites/chars/mimo/protocol_pity.png` |
| `record` | 石墨长条记录框、灰玉绿波形、录制点与无字方括号 | `d1ba3150672e1d6474a6c935d01a8a9e6ec8c062780148f1e5e30f955005143d` | `7f1ee697354905d4faf40cf9db9bf6a8f7ab1687315d090d43422d76ab9291d7` | `../../sprites/chars/mimo/protocol_record.png` |
| `trending` | 不对称灰紫趋势核、洋红波形、上扬短线与紫晶尖角 | `db03a02de58e486fa2e0d4b1598d5c9ba06ae660e8cb911742d0ec92bdb5ef73` | `b019219270fce808cdd62f92a6f583b767020660ab21352814dc17c26cf6df84` | `../../sprites/chars/mimo/protocol_trending.png` |

透明审核源分别为 `mimo_protocol_pity_cutout_source_v1.png`、
`mimo_protocol_record_cutout_source_v1.png` 和 `mimo_protocol_trending_cutout_source_v1.png`；对应生产源
已登记在美术 manifest 的 `generated_sources`。三张运行时路径也登记为 `mimo.protocol_beacons`，便于后续
角色特效层按协议读取。当前地图页仍由 `protocol_badges` 程序绘制，遵守本阶段不修改 `src/**` 的边界，
不会声称这三张图已经替换现有 UI。

目前已有六张放行的单体角色生产源图，均由网页版 ChatGPT 在只上传角色设定板的独立会话中
生成，画面均保持成年冷峻面部、层次紫发、黑色交叉胸衣、完整黑丝、深海军蓝紫晶长披风及
三协议浮标：

| 姿态 | 网页原始图 | 透明审核源 | 运行时 |
| --- | --- | --- | --- |
| `ready` | `mimo_ready_source_v1.png`，1024×1024 原生 RGBA，SHA-256 `3644df47542b83249a7b5be01f3c8b23421138eb93bb8ee850c2aca0970c39d0` | 原生 Alpha 直接审核 | `../../sprites/chars/mimo/pose_ready.png` 与 `../../sprites/chars/player_mimo_extraction.png` |
| `cast` | `mimo_cast_keyed_source_v1.png`，1254×1254 的 #FF0000 键底原图，SHA-256 `1441daaae37baa2e80bb1daf8e057ea9261931f412d5d3a0957e81c2c8f7a461` | `mimo_cast_cutout_source_v1.png`，soft matte、红键剔除与边缘 RGB 回填后，SHA-256 `5216d2d772d1f7108f46a497c52befbba17256bfaafe1b5be81ca10326484f9f` | `../../sprites/chars/mimo/pose_cast.png` |
| `defend` | `mimo_defend_source_v1.png`，1024×1024 原生 RGBA，SHA-256 `459694623968807ef29abbbbdbbb1e64e4c0f694736ce73deeb92aba9260afce` | 原生 Alpha 直接审核 | `../../sprites/chars/mimo/pose_defend.png` |
| `walk` | `mimo_walk_source_v3.png`，1024×1024 网页导出 RGBA 原图；透明区带红键残色，SHA-256 `aeec9a9301018e110e8feaf631d9ccf53f1bb604662363dade608b67f1aedc9e` | `mimo_walk_cutout_source_v3.png`，强红键剔除、半透明边缘 RGB 回填后，SHA-256 `f7f5064c0aac0c9ef81f51c7b093cc098f6e2ee9eb33e82583b927e76d18a6b7` | `../../sprites/chars/mimo/pose_walk.png` |
| `recover` | `mimo_recover_source_v1.png`，1024×1536 网页导出 RGBA 原图，SHA-256 `e3dfede58d9b26d357b415766c2ea06b2b1294cb120cedf2d833753f2ae64d1e` | `mimo_recover_cutout_source_v1.png`，原生 Alpha 修边与透明区 RGB 回填后，SHA-256 `52b21874ce1d0bf2e67090ce4218291528fd4b4004bc239eba0e44c3dfa997ae` | `../../sprites/chars/mimo/pose_recover.png` |
| `extract` | `mimo_extract_source_v4.png`，1024×1536 网页导出 RGBA 红键底原图，SHA-256 `53b03114271bc25dd4efad94f60937da94765f62c88dd5100513e5b7b687f13d` | `mimo_extract_cutout_source_v4.png`，连通红键剔除、肩后概率环校正、边缘去溢色与 Alpha 收口后，SHA-256 `75dc0b82d7645972847b0d6250e98f29f73c84836fefc1f25509b879a6a8c7c8` | `../../sprites/chars/mimo/pose_extract.png` |

生成会话：<https://chatgpt.com/c/6a7001e1-7be0-83ea-b660-7a1f8158d3e3>；撤离姿态重做会话：<https://chatgpt.com/c/6a69a403-8e74-83ea-974a-f49024f34a95>

六张运行时文件均为 640×720 RGBA，采用项目既有的透明主体复帧，保留四周安全边距，
不裁切披风、手部、鞋跟或浮标。`player_mimo_extraction.png` 仍只作为战斗场景当前读取的
`mimo.battle`，不以 `cast` 覆盖默认待机。

早期连帽技术员版以及幼脸、矮头身、服装简化与羽毛披风漂移的候选，均不得作为姿态、头像
或地图小人的参考。

固定参考：

- `../style_bible/mimo_character_style_bible_source_v2.png`
- `../../design_refs/ui/ui_battle_decision_final.png`
- `../../design_refs/ui/ui_battle_targeting_final.png`

## 角色放行门槛

- 面部必须保持设定板的大头像比例：成年、冷峻、眼睛克制，不得幼化；
- 发型必须保持蓬松层次、尖锐发束和长刘海，不得变成圆润齐耳学生头；
- 高挑修长比例、交叉肩带胸衣、紫晶肩甲、腰胯几何结构与完整黑丝不得简化；
- 披风必须是长直垂落的深海军蓝紫晶披风，不得变成羽毛裙、碎叶斗篷或短外套；
- 三协议装置只承担功能识别，不能拿在手上变成卡通道具或巨大光环；
- 任何一个条件不满足，候选移入 `../rejected/characters/`，不进入运行时。

## 下一步

`ready / cast / defend / walk / extract / recover` 已作为高保真复刻通过并进入运行时。旧 `walk_v2` 因面部中轴
偏移、双眼高度不一致与歪笑，已整体移入 `../rejected/characters/`；正式 `walk_v3` 使用设定板
正脸裁图锁定五官后放行。`extract_v3` 虽去背正常，但嘴角与面部锁定不一致，也已移入
`../rejected/characters/`，不得作为后续参考。正式 `extract_v4` 的双眼、鼻梁、嘴角和下颌中轴已
单独近审，通过后才进入运行时；其红键底仅作为生产原图保存，透明审核源和运行时均无可见红键残留。
三枚协议浮标已完成去键、修边和缩放；A2 角色包现已齐备。后续若要在地图页替换当前程序徽章，
必须单独批准 UI 读取改造，不能在美术阶段暗改 `src/**`。
