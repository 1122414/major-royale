# 模因远征物资与装备生产源图

本目录保存物资、装备、宠物与契约徽章的生产原图。当前图片是用于造型放行的 RGB 源图，
尚未去背；Godot 不得直接引用本目录。

## 当前物资

| 文件 | 数据 ID | 功能 | 尺寸 | 状态 |
| --- | --- | --- | --- | --- |
| `mx_acceleration_ticket_source_v1.png` | `mx_acceleration_ticket` | 直线冲刺 | 1254×1254 RGB | 造型通过，待去背 |
| `mx_phase_key_source_v1.png` | `mx_phase_key` | 相位跳跃 | 1254×1254 RGB | 造型通过，待去背 |
| `mx_teleport_beacon_source_v1.png` | `mx_teleport_beacon` | 锚点传送 | 1254×1254 RGB | 造型通过，待去背 |
| `mx_route_scanner_source_v1.png` | `mx_route_scanner` | 揭示 2 层路线 | 1254×1254 RGB | 造型通过，待去背 |
| `mx_coffee_cell_source_v1.png` | `mx_coffee_cell` | 4 AP / 2 追猎 | 1254×1254 RGB | 造型通过，待去背 |
| `mx_emergency_beacon_source_v1.png` | `mx_emergency_beacon` | 提前撤离 / 5 追猎 | 1254×1254 RGB | 造型通过，待去背 |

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
- 待处理：当前背景是中性灰蓝展示底，不具备 Alpha；进入运行时前必须去背并检查玻璃反射边缘；
- 6 件物资 128px 同屏图：
  `/Users/geminchen/.codex/visualizations/2026/07/29/019fabdb-d913-7b12-8b03-0e341de65371/meme_extraction_all_six_items_128_contact_sheet.png`。

## 下一步

6 件物资造型已经齐备。下一批进入 12 件装备；物资透明边和尺寸处理与装备统一执行。
