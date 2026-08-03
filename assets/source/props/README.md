# 模因远征物资与装备生产源图

本目录保存物资、装备、宠物与契约徽章的生产原图。当前图片是用于造型放行的 RGB 源图，
尚未去背；Godot 不得直接引用本目录。

## 当前物资

| 文件 | 数据 ID | 功能 | 尺寸 | 状态 |
| --- | --- | --- | --- | --- |
| `mx_acceleration_ticket_source_v1.png` | `mx_acceleration_ticket` | 直线冲刺 | 1254×1254 RGB | 造型与透明运行时通过 |
| `mx_phase_key_source_v1.png` | `mx_phase_key` | 相位跳跃 | 1254×1254 RGB | 造型与透明运行时通过 |
| `mx_teleport_beacon_source_v1.png` | `mx_teleport_beacon` | 锚点传送 | 1254×1254 RGB | 造型与透明运行时通过 |
| `mx_route_scanner_source_v1.png` | `mx_route_scanner` | 揭示 2 层路线 | 1254×1254 RGB | 造型与透明运行时通过 |
| `mx_coffee_cell_source_v1.png` | `mx_coffee_cell` | 4 AP / 2 追猎 | 1254×1254 RGB | 造型与透明运行时通过 |
| `mx_emergency_beacon_source_v1.png` | `mx_emergency_beacon` | 提前撤离 / 5 追猎 | 1254×1254 RGB | 造型与透明运行时通过 |

建议运行时目标：

- `res://assets/sprites/items/mx_acceleration_ticket.png`
- `res://assets/sprites/items/mx_phase_key.png`
- `res://assets/sprites/items/mx_teleport_beacon.png`
- `res://assets/sprites/items/mx_route_scanner.png`
- `res://assets/sprites/items/mx_coffee_cell.png`
- `res://assets/sprites/items/mx_emergency_beacon.png`

最终目录与加载方式由统一 `ArtCatalog` / 美术 manifest 确定，业务代码不得自行拼接路径。

## 生成来源

生成日期：2026-07-30。因网页版频率限制，本批经用户明确授权使用 Codex 内置生图。

- 加速券：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_D7ZdU3gS48OcCYn7UTPoZC0P.png`
- 相位钥匙：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_5xBiwMoX1NIunuYUryKjFGPl.png`
- 传送信标：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_ExiBZ1dIrguEpNkCFhxMYAEZ.png`
- 路线探针：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_lXP2JfkBYfEoQoSInsysO2UM.png`
- 咖啡电池：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_2JAPdhDl8LD16m0ti7XEfxV7.png`
- 应急撤离信标最终五刺修正版：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_uoxS0zamfJ2zQCJypgU9hDn6.png`

应急撤离信标首稿只有四枚可见珊瑚追猎刺，未进入项目；正式版保持主体不变，将追猎刺定点
重排为五枚，和 `global_hunt: 5` 对齐。

提示词版本：

- `item_acceleration_ticket_v1`：双层前冲档案叶、深青直线轨与三道青绿尾迹；
- `item_phase_key_v1`：不完整环柄、双相叉齿与紫晶相位缝；
- `item_teleport_beacon_v1`：三瓣折叠档案锚、紫晶锚核与悬浮定位晶体；
- `item_route_scanner_v1`：前端观测镜、两片珍珠档案翼与两层青绿扫描扇面；
- `item_coffee_cell_v1`：青绿输注仓、珍珠能量叶与两圈珊瑚压力带；
- `item_emergency_beacon_v1`：向上释放的档案裂缝、破裂紫晶封印与五枚珊瑚追猎刺。

固定参考：

- `../style_bible/color_material_style_bible_source_v1.png`
- 已通过的卡牌物件源图；
- 本批前一件已通过物资，用于锁定工业设计与中性展示背景。

## SHA-256

- `mx_acceleration_ticket_source_v1.png`：
  `d894757dd81f073844de0c00f31d16c69fbb9ff5defc565373348ee4326995d3`
- `mx_phase_key_source_v1.png`：
  `ae2f4cafc8c7e6d284402889fe3eb7b006feb358a8c96f66b1db1ea388dab79b`
- `mx_teleport_beacon_source_v1.png`：
  `de7135c68e121d554586c5aa295ee4d58236f92fe999bb2140d09f3068d70753`
- `mx_route_scanner_source_v1.png`：
  `08425e562c17d276c668ea024616debc210e709b125c115976b485fc1aea8bc4`
- `mx_coffee_cell_source_v1.png`：
  `9d9bc930c04ed12db0e9090024d210c1e98654b0da179632f6507bc148efd874`
- `mx_emergency_beacon_source_v1.png`：
  `90f49885a46d55a176968cfd436afef1ee1167dbcd4e4080ac69ba50a877b336`

## 放行结论

- 通过：六件在 128×128 下分别呈前冲楔形、环柄双叉、三瓣部署锚、长探针扫描扇、
  高压圆柱仓和五刺撤离裂缝，轮廓互不混淆；
- 通过：加速券不是纸票，相位钥匙不是中世纪钥匙或武器，传送信标不是军事天线或三脚架；
- 通过：路线探针不是雷达 UI，咖啡电池不是现实咖啡杯，应急撤离信标不是军事警报器；
- 通过：咖啡电池两圈珊瑚压力带对应 2 追猎；应急撤离信标五枚追猎刺对应 5 追猎；
- 通过：石墨、深青玻璃、紫晶协议件、珍珠轨迹与少量香槟金和现有环境、卡牌完全一致；
- 通过：没有人物、UI、文字、伪文字、Logo、黄褐色、纯蓝通铺或西式幻想符号；
- 已完成：原始 RGB 展示底保留不动；相邻的 `*_cutout_source_v1.png` 为 1254×1254 RGBA 审核源，
  运行时图均为 512×512 RGBA，并已检查玻璃反射边缘；
- 6 件物资 128px 同屏图：
  `/Users/geminchen/.codex/visualizations/2026/07/29/019fabdb-d913-7b12-8b03-0e341de65371/meme_extraction_all_six_items_128_contact_sheet.png`。

## 物资阶段结论

6 件物资造型已经齐备。下一批进入 12 件装备；物资透明边和尺寸处理与装备统一执行。

## 当前装备：战斗协议

| 文件 | 数据 ID | 稀有度 | 功能语义 | 尺寸 | 状态 |
| --- | --- | --- | --- | --- | --- |
| `mx_calibration_lens_source_v1.png` | `mx_calibration_lens` | 普通 | 偏差校准 | 1254×1254 RGB | 造型与透明运行时通过 |
| `mx_recording_core_source_v1.png` | `mx_recording_core` | 进阶 | 首录缓存 +1 | 1254×1254 RGB | 造型与透明运行时通过 |
| `mx_topic_amplifier_source_v1.png` | `mx_topic_amplifier` | 进阶 | 首技能热度 +1 | 1254×1254 RGB | 造型与透明运行时通过 |
| `mx_translation_bus_source_v1.png` | `mx_translation_bus` | 史诗 | 跨协议容量 +1 | 1254×1254 RGB | 造型与透明运行时通过 |

建议运行时目标为 `res://assets/sprites/equipment/{id}.png`。

生成来源：

- 概率校准镜：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_SiP7XEYLzSdcAfCW0UV7nZSQ.png`
- 录制缓存核：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_qigxdMQca1gVhi8vAVpy4MHH.png`
- 话题增幅器：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_hTMXp3kY7BdGMOXQT000ijrw.png`
- 协议转译总线最终方形版：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_eB4fOrgFEQ9PsZCRe4ELOKkJ.png`

协议转译总线首稿外轮廓接近武器或飞船，未进入项目；第二稿改成圆钝折叠桥后画布变为横向，
正式版只做方形重构图，完整保留三路输入、转译核和一路输出。

提示词版本：

- `equipment_calibration_lens_v1`：珊瑚偏差线经过双层青绿透镜后校正为稳定轨迹；
- `equipment_recording_core_v1`：单片档案晶片、闭合波形与紫晶缓存扣；
- `equipment_topic_amplifier_v1`：三层共振扇叶逐级放大，最外层出现珊瑚热边；
- `equipment_translation_bus_v1`：三枚钝口协议输入、珍珠转译核与统一编织输出。

SHA-256：

- `mx_calibration_lens_source_v1.png`：
  `8edc734268dbb90739e692f454e5e585918bcdfb25f3880c2da556a2a06ab609`
- `mx_recording_core_source_v1.png`：
  `c90d96ca0cf02f6b376382222fc07176965bb065f30706049fd0a75165a5a392`
- `mx_topic_amplifier_source_v1.png`：
  `aad67f62603e740abce1852518ec87d1e5e554f3f26d8d2f6a5b3596bd6ad674`
- `mx_translation_bus_source_v1.png`：
  `837bcba03306c9bdc2b3290792df969e9d8570fe05db8213855bd5e87dcb606b`

放行结论：

- 通过：128×128 下分别呈校准镜、厚缓存仓、三层共振扇与横向转译桥，轮廓互不混淆；
- 通过：普通装备材质克制，进阶装备提高玻璃层与香槟触点，史诗装备才出现三协议完整汇流；
- 通过：玩法语义来自轨迹、波形、热边和协议流，不依赖文字、数字或常见软件图标；
- 通过：转译总线已经移除武器、飞船、PCB 与网线联想；
- 已完成：四张的中性灰蓝 RGB 展示底仅保留在原始源图；对应透明审核源与运行时图均已导出；
- 128px 同屏图：
  `/Users/geminchen/.codex/visualizations/2026/07/29/019fabdb-d913-7b12-8b03-0e341de65371/meme_extraction_combat_protocol_equipment_128_contact_sheet.png`。

## 当前装备：防护模块

| 文件 | 数据 ID | 稀有度 | 功能语义 | 尺寸 | 状态 |
| --- | --- | --- | --- | --- | --- |
| `mx_buffer_vest_source_v1.png` | `mx_buffer_vest` | 普通 | 过载伤害 -1 | 1254×1254 RGB | 造型与透明运行时通过 |
| `mx_emergency_shell_source_v1.png` | `mx_emergency_shell` | 进阶 | 低生命护盾 5 | 1254×1254 RGB | 造型与透明运行时通过 |
| `mx_trace_dampener_source_v1.png` | `mx_trace_dampener` | 进阶 | 首次噪声 -1 | 1254×1254 RGB | 造型与透明运行时通过 |
| `mx_contest_plating_source_v1.png` | `mx_contest_plating` | 史诗 | 撤离争夺格挡 6 | 1254×1254 RGB | 造型与透明运行时通过 |

建议运行时目标为 `res://assets/sprites/equipment/{id}.png`。

生成来源：

- 缓冲护衣：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_lBkg13EPEUF4qCmWthShPV9N.png`
- 应急隔离壳：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_bOqbLVxrsfbZDOCVSjpgEsQD.png`
- 踪迹衰减层：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_wu574eUXLq2AeBkfI92cEBxf.png`
- 争夺战镀层：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_yhjbR6GlyD7mmM1BlcibZNmk.png`

提示词版本：

- `equipment_buffer_vest_v1`：无人穿着的高领石墨护衣，珊瑚过载冲击经过青绿层叠缓冲后衰减；
- `equipment_emergency_shell_v1`：五片青绿隔离壳叶围合生命核，紫晶锁扣承接低生命触发线；
- `equipment_trace_dampener_v1`：层叠弧形衰减膜将一束珊瑚踪迹转为紫色再消散为青绿微粒；
- `equipment_contest_plating_v1`：左右各三块互锁宽护板保护中央撤离锁，六路珊瑚争夺压力在外沿被偏转。

SHA-256：

- `mx_buffer_vest_source_v1.png`：
  `badc7cc238847f8c1bf612f252a19f147f9e594741ff3b2d026ebe0e27e954d6`
- `mx_emergency_shell_source_v1.png`：
  `cc7bf6299512dfb2e51fedbbd28a98b7141c076cb21799445d886ca74b88b2d9`
- `mx_trace_dampener_source_v1.png`：
  `5573246e7afe503798ff42a4afd1ee5ba79e76736869ad8c46b5bbd1bcc9383f`
- `mx_contest_plating_source_v1.png`：
  `87a41ca43c6ac6dc3e073765105c6f34b9d29acfcbf39e8db37a2b234af3014e`

放行结论：

- 通过：128×128 下分别呈无人体护衣、五瓣隔离壳、斜向衰减膜和六片横向镀层，轮廓互不混淆；
- 通过：`5` 点护盾由五片壳叶表达，`1` 次噪声衰减由单束信号转化表达，`6` 点争夺格挡由
  左右各三片护板表达，不依赖文字或数字；
- 通过：普通、进阶、史诗通过玻璃层数、紫晶结构和香槟金关节逐级提升，仍属于同一防护家族；
- 通过：没有人物穿戴、普通圆盾、军用防弹装备、车辆、武器、Logo 或伪文字；
- 已完成：四张的中性灰蓝 RGB 展示底保留为原始生产图；透明审核源和运行时图均已完成玻璃边缘验收；
- 128px 同屏图：
  `/Users/geminchen/.codex/visualizations/2026/07/29/019fabdb-d913-7b12-8b03-0e341de65371/meme_extraction_protection_equipment_128_contact_sheet.png`。

## 当前装备：探索工具

| 文件 | 数据 ID | 稀有度 | 功能语义 | 尺寸 | 状态 |
| --- | --- | --- | --- | --- | --- |
| `mx_scanner_array_source_v1.png` | `mx_scanner_array` | 普通 | 开局揭示半径 1 | 1254×1254 RGB | 造型与透明运行时通过 |
| `mx_route_compressor_source_v1.png` | `mx_route_compressor` | 进阶 | 首次直线冲刺不耗物资 | 1254×1254 RGB | 造型与透明运行时通过 |
| `mx_cargo_harness_source_v1.png` | `mx_cargo_harness` | 进阶 | 货物槽位 +1 | 1254×1254 RGB | 造型与透明运行时通过 |
| `mx_deployment_scrambler_source_v1.png` | `mx_deployment_scrambler` | 史诗 | 首次部署延迟 1 | 1254×1254 RGB | 造型与透明运行时通过 |

建议运行时目标为 `res://assets/sprites/equipment/{id}.png`。

生成来源：

- 扇区扫描阵列最终五单元版：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_4U2OU4kLFqwm469KONG2zDLR.png`
- 路线压缩器最终钝口版：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_BWapjN2K0UvG5YqK45idT0ZY.png`
- 货物扩展架：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_eIHPJwgXNP1NYIejVWw9XoFx.png`
- 部署扰频器最终单组捕获版：
  `~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_UmkfafejLsoVcVwHTVmfiXe3.png`

扇区扫描阵列首稿只有四个外置传感器，正式版改为五个可数镜头围住中央定位器；路线压缩器
首稿出口过尖，正式版改成三节点钝口档案轨；部署扰频器首稿同时出现进入前、捕获后两组三角
碎片，正式版只保留中央三片被延迟目标。上述首稿均未进入项目。

提示词版本：

- `equipment_scanner_array_v1`：五枚短距青绿传感器围住珍珠定位器，只投射一圈近域揭示光；
- `equipment_route_compressor_v1`：弯曲档案路线经两枚压缩滚轮变成钝口直轨，白色物资珠保持完整；
- `equipment_cargo_harness_v1`：两层克制暗仓之外，只在右侧展开一枚青绿附加货槽；
- `equipment_deployment_scrambler_v1`：S 形交织档案肋与双层紫晶膜捕获三片珊瑚部署碎片，
  下游珍珠槽保持一个节拍的空缺。

SHA-256：

- `mx_scanner_array_source_v1.png`：
  `98603282a122394e825cf468abc87ba601a6424845880eb1e5c3e1b7f185f353`
- `mx_route_compressor_source_v1.png`：
  `150d6aad34e814c5640fbf394005ea6ef68c6c0a9767fedc18d5e370996968a5`
- `mx_cargo_harness_source_v1.png`：
  `cb601c847ef521e6310bad61a3e1b5fea688cf9cb1889b006b2832420ab5a178`
- `mx_deployment_scrambler_source_v1.png`：
  `1648cd0255adab8bcaac8727b9eb1544b998002528e89d27ac0e14a2c99c9c66`

放行结论：

- 通过：128×128 下分别呈近域扫描盘、横向路线压缩器、带侧仓的扩展架与 S 形扰频器；
- 通过：扫描阵列只有一个近域揭示圈；压缩器保留一枚白色物资珠；扩展架只有一枚高亮附加槽；
  扰频器只保留一组三片被捕获部署信号和一个下游空槽；
- 通过：普通、进阶、史诗通过机构复杂度、紫晶膜面积和香槟金关节递进，仍保持探索家族一致；
- 通过：没有军事雷达、长柄扫描器、尖刃武器、背包人物、车辆、飞船、时间图标或伪文字；
- 已完成：四张的中性灰蓝 RGB 展示底保留为原始生产图；透明审核源和运行时图均已完成玻璃边缘验收；
- 128px 同屏图：
  `/Users/geminchen/.codex/visualizations/2026/07/29/019fabdb-d913-7b12-8b03-0e341de65371/meme_extraction_exploration_equipment_128_contact_sheet.png`。

## 装备阶段结论

12 件装备造型与透明运行时图已经齐备：战斗协议、防护模块、探索工具各四件。三组分别依靠
协议流、防护层和地图操作结构建立功能识别，共用石墨、青绿玻璃、紫晶协议件、珍珠节点和
克制香槟金。下一批进入三组宠物。

## 透明运行时交付（2026-08-03）

- 6 件物资与 12 件装备的原始 `*_source_v1.png` 均保持不改；每件新增同画布
  `*_cutout_source_v1.png`，均为 1254×1254 RGBA 审核源；
- `assets/sprites/items/` 与 `assets/sprites/equipment/` 的既有路径均改为 512×512 RGBA，
  没有改变 ID、文件名或运行时加载路径；
- 常规件只剔除与画布边缘连通的平滑灰蓝摄影棚区域，保留青绿玻璃、珊瑚轨迹、紫晶与香槟金；
  `mx_buffer_vest`、`mx_emergency_shell`、`mx_contest_plating` 使用单独的紧轮廓蒙版，避免
  石墨和珍珠材质被误判成背景；
- 18 件在深色棋盘格及 128px 同屏复核中均不再带整块摄影棚底，角落 Alpha 均为 0，主体边界
  和功能性光迹保留；
- 当前 `tools/standardize_meme_assets.py --current-catalog` 仍读取 RGB 原图，若重跑会覆盖本批
  透明运行时图。本阶段遵守边界未修改该工具，后续重导出前必须先让工具改为读取这些审核透明源。
