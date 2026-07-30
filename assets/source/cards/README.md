# 卡牌插画生产源图

正式卡图只生成插画内容，不生成卡框、费用、标题或说明文字。UI 框体由运行时统一叠加，
避免伪文字和批次间版式漂移。

## 当前素材

| 文件 | 数据 ID | 构图模板 | 尺寸 | 状态 |
| --- | --- | --- | --- | --- |
| `mx_emergency_ration_source_v1.png` | `mx_emergency_ration` | 物品特写型 | 1254×1254 RGB | 源图通过 |
| `mx_record_source_v1.png` | `mx_record` | 人物叙事型 | 1254×1254 RGB | 源图通过 |
| `mx_storm_rollback_source_v1.png` | `mx_storm_rollback` | 环境氛围型 | 1254×1254 RGB | 源图通过 |
| `mx_barrage_source_v1.png` | `mx_barrage` | 斜向攻击型 | 1254×1254 RGB | 源图通过 |
| `mx_defense_source_v1.png` | `mx_defense` | 防御结构型 | 1254×1254 RGB | 源图通过 |
| `mx_memo_source_v1.png` | `mx_memo` | 技能 / 档案组合型 | 1254×1254 RGB | 源图通过 |
| `mx_clear_cache_source_v1.png` | `mx_clear_cache` | 净化物件型 | 1254×1254 RGB | 源图通过 |
| `mx_temporary_overtime_source_v1.png` | `mx_temporary_overtime` | 斜向资源过载型 | 1254×1254 RGB | 源图通过 |

网页版生成会话：

- 应急口粮：<https://chatgpt.com/c/6a69872a-a994-83ea-b3d1-d0addb7b19db>
- 录制：<https://chatgpt.com/c/6a6b2775-00f4-83ea-b605-aec68639d9f6>
- 暴雨回档：<https://chatgpt.com/c/6a6b2ddd-8e28-83ea-97a4-558166c4140d>
- 弹幕：<https://chatgpt.com/c/6a6b314b-d138-83ea-af3d-56b7fce8ae01>
- 防守：<https://chatgpt.com/c/6a6b34a6-7510-83ea-89b3-2d8a4c3a1bd8>

Codex 内置生图（网页版触发频率限制后，经用户明确授权切换）：

- 备忘：`~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_jm06atbKm8f1SaX5RMi52SVG.png`
- 清缓存：`~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_6puFWP17PvhyO6x9BMfumVRn.png`
- 临时加班：`~/.codex/generated_images/019fabdb-d913-7b12-8b03-0e341de65371/call_fTzn0aDHQ8aUC9uYNJifrVju.png`

固定参考：

- `../style_bible/card_composition_triptych_source_v1.png`
- `../style_bible/color_material_style_bible_source_v1.png`
- `../../design_refs/ui/ui_battle_decision_final.png`

`mx_emergency_ration_source_v1.png` 的 SHA-256：
`538f76ce738f75a60ccb532b738c3832af553e2f38adcfff0dbcc150a9d58653`。

`mx_record_source_v1.png` 的 SHA-256：
`5d2cc011ebdfdcdc2ca4e7c24ecc431f5697b3c77f572572518aa598c552bd0a`。

`mx_storm_rollback_source_v1.png` 的 SHA-256：
`046cebd0d52ed0222ea4512c29bc72d8648b9a649db26035be65e36c382799ad`。

`mx_barrage_source_v1.png` 的 SHA-256：
`04660207c45b90d531b9a8bbf2f94fb5a5d6672bc7c43f44a7783efd623afb13`。

`mx_defense_source_v1.png` 的 SHA-256：
`58ed77c956da8faf0cdcea901ba9d30ea906f4396d0f657c655f8298cf5357b0`。

`mx_memo_source_v1.png` 的 SHA-256：
`b333ce02daa59659f7beb55237f7a7ce63a4dc86ae63a29dcc5475e24077e41f`。

`mx_clear_cache_source_v1.png` 的 SHA-256：
`1b845c38ac391a802ababfc76f549701efe418299d3bfcf60ca13df2bc90f7bf`。

`mx_temporary_overtime_source_v1.png` 的 SHA-256：
`fce69e4b54a8671d1047a7f0a2b974c8876a11e8ac53022c36cc7803f3799e55`。

## 放行结论

- 通过：补给罐是唯一中心主体，圆柱形、青绿玻璃仓和内部口粮在 128×128 仍清楚；
- 通过：背景继承记忆水庭与档案植物，但低于主体对比，不抢卡面阅读；
- 通过：没有文字、卡框、人物、军事物资箱或黄褐废土色；
- 运行时处理：中心裁切为 384×384，做一次轻度锐化，并与普通稀有度卡框叠加检查。

`mx_record`：

- 通过：人物面部、蓬松碎发、紫晶肩甲和交叉胸衣继承唯一有效角色设定板；
- 通过：指尖、灰玉绿波形与三片档案薄片形成清楚的“开始录制”动作；
- 通过：缩至 128×128 时人物、手势和青绿波形仍能分离；
- 通过：背景是低对比记忆水庭回廊，没有军事基地、黄褐废土或伪文字；
- 运行时处理：裁切为 384×384，并与进阶技能卡框叠加检查右侧波形安全区。

`mx_storm_rollback`：

- 通过：青绿水弧、逆时针档案刻盘与逐级回归的版本页共同表达“暴雨回档”；
- 通过：缩至 128×128 时仍能读出风暴、水弧回卷和时间倒退，不依赖文字说明；
- 通过：灰蓝回廊、紫晶植物与青绿记忆水保持统一世界观，没有人物、怪物、卡框或伪文字；
- 运行时处理：中心裁切为 384×384，轻度锐化，并检查史诗卡框不会遮挡底部刻盘。

`mx_barrage`：

- 通过：版本碎片从左下向右上形成单一强攻击方向，没有借用枪、炮、子弹或人物；
- 通过：三协议浮标、紫晶碎片扇形和右上珊瑚命中缝在 128×128 仍能分层识别；
- 通过：背景沿用记忆水庭石阶与档案植物，但对比低于攻击主体；
- 运行时处理：裁切为 384×384，轻度锐化，并检查普通攻击角标不会遮挡左下协议浮标。

`mx_defense`：

- 通过：五片深青档案护页咬合成圆形格挡结构，没有使用中世纪盾牌或蓝色魔法泡；
- 通过：右上来袭碎片被三条珍珠白轨迹偏转，在 128×128 仍能表达“攻击被弹开”；
- 通过：五片护页自然对应 5 点格挡，不依赖数字或文字；
- 运行时处理：裁切为 384×384，并检查防御角标不会遮挡底部协议锚点。

`mx_memo`：

- 通过：一张珍珠灰备忘页是唯一中心主体，三片青绿护页从档案盒展开，能同时表达抽牌与格挡；
- 通过：缩至 128×128 时仍能分辨一张牌、三片护页和底部档案盒，不依赖文字或数字；
- 运行时处理：裁切为 384×384，并检查技能角标不会遮挡底部档案盒。

`mx_clear_cache`：

- 通过：青绿缓存池、被水带提离的黑色污染结和释放出的单张档案页形成清楚的净化因果；
- 通过：缩至 128×128 时黑结、净水和卡页仍能分层识别，没有人物、军事设施或伪文字；
- 运行时处理：裁切为 384×384，并检查控制角标不会遮挡左下缓存池边缘。

`mx_temporary_overtime`：

- 通过：两张档案页沿对角线被压力卷轴强行抽出，珊瑚压力环与消散带表达一次性过载代价；
- 通过：缩至 128×128 时两张牌、压力卷轴和珊瑚环仍清楚，没有办公桌、时钟或写实加班俗套；
- 运行时处理：裁切为 384×384，并检查技能角标不会遮挡左下压力卷轴。

## 下一步

三类构图模板样例已经全部通过，当前共有 8 张新卡牌源图通过。首批基础卡扩展已完成弹幕、
防守、备忘、应急口粮、清缓存与临时加班，下一轮继续补齐咖啡续命、版本适配与补偿邮件。
