# 卡牌插画生产源图

正式卡图只生成插画内容，不生成卡框、费用、标题或说明文字。UI 框体由运行时统一叠加，
避免伪文字和批次间版式漂移。

## 当前素材

| 文件 | 数据 ID | 构图模板 | 尺寸 | 状态 |
| --- | --- | --- | --- | --- |
| `mx_emergency_ration_source_v1.png` | `mx_emergency_ration` | 物品特写型 | 1254×1254 RGB | 源图通过 |

生成会话：<https://chatgpt.com/c/6a69872a-a994-83ea-b3d1-d0addb7b19db>

固定参考：

- `../style_bible/card_composition_triptych_source_v1.png`
- `../style_bible/color_material_style_bible_source_v1.png`
- `../../design_refs/ui/ui_battle_decision_final.png`

`mx_emergency_ration_source_v1.png` 的 SHA-256：
`538f76ce738f75a60ccb532b738c3832af553e2f38adcfff0dbcc150a9d58653`。

## 放行结论

- 通过：补给罐是唯一中心主体，圆柱形、青绿玻璃仓和内部口粮在 128×128 仍清楚；
- 通过：背景继承记忆水庭与档案植物，但低于主体对比，不抢卡面阅读；
- 通过：没有文字、卡框、人物、军事物资箱或黄褐废土色；
- 运行时处理：中心裁切为 384×384，做一次轻度锐化，并与普通稀有度卡框叠加检查。

## 下一步

分别生成一张人物叙事型和一张环境氛围型样例；三类模板同时通过后，再按每批 9 张扩展。
