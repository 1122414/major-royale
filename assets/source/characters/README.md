# 角色生产源图

本目录只保留已经沿用最终战斗 UI 身份的紫发黑丝女主。早期连帽技术员方案已否决，
不得作为后续姿态、头像或地图小人的参考。

## 当前素材

| 文件 | 提示版本 | 尺寸 | 状态 | 说明 |
| --- | --- | --- | --- | --- |
| `mimo_key_art_source_v1.png` | `mimo-key-art-v1` | 1024×1536 RGBA | 源图通过，待去背 | 正式三分之四站姿；短紫发、黑色贴身战斗服、半透明黑丝、高跟战斗靴、紫晶披风与三协议装置均已锁定 |

生成会话：<https://chatgpt.com/c/6a69a403-8e74-83ea-974a-f49024f34a95>

固定参考：

- `../style_bible/mimo_character_style_bible_source_v2.png`
- `../../design_refs/ui/ui_battle_decision_final.png`
- `../../design_refs/ui/ui_battle_targeting_final.png`

`mimo_key_art_source_v1.png` 的 SHA-256：
`83a95895239a908550c2ea5598ca8eae11d91d83d3aa2f7a55d6fbecf3fbde15`。

## 放行结论

- 通过：人物身份、成年面部、紫发、黑丝、紫晶披风和三协议装置与最终战斗 UI 一致；
- 通过：头、手、腿和鞋完整，竖版构图可用于档案页与角色详情；
- 通过：黑色区域保留层次，青绿、洋红、香槟金只出现在协议装置；
- 待处理：PNG 含 Alpha 通道，但当前画面仍带灰色底与接地阴影，不能直接作为运行时透明精灵；
- 后续姿态不得改为连帽衫、宽松工装、长裤遮挡黑丝、运动鞋或军事重甲。

## 下一步

以本图和角色风格圣经共同生成 `ready / cast / defend / walk / extract / recover`
六个战斗姿态，再统一去背、修边和缩放。
