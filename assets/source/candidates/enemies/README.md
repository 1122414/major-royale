# Boss 网页候选源图

本目录保存网页版 ChatGPT 生成、尚未替换正式 Boss 本体的候选源图。候选图不进入
`assets/sprites/`，也不改变现有零号维护者的运行时路径；只有完成尺寸、锚点、透明边缘和
阶段层叠放复核后，才可以转入正式生产目录。

| 文件 | 来源 | 尺寸 / 模式 | 当前判断 |
| --- | --- | --- | --- |
| `mx_zero_maintainer_web_candidate_v2.png` | 网页版 ChatGPT 会话 `6a69a403-8e74-83ea-974a-f49024f34a95`，2026-08-03 | 1254×1254 RGB，纯红键底 | 结构与材质通过初审；尚未入库 |
| `mx_zero_maintainer_web_candidate_v3.png` | 网页版 ChatGPT 会话 `6a69a403-8e74-83ea-974a-f49024f34a95`，2026-08-04 | 1254×1254 RGB，红键底 | 结构复审通过；尺寸与键底待处理；尚未入库 |
| `mx_zero_maintainer_web_candidate_v5.png` | 网页版 ChatGPT 会话 `6a69a403-8e74-83ea-974a-f49024f34a95`，2026-08-04 | 1254×1254 RGB，红键底 | 形体复审通过；尺寸与键底待处理；尚未入库 |
| `assets/source/enemies/mx_zero_maintainer_source_hd_v2.png` | 现有正式本体的 AI 超分生产源 | 2048×2048 RGBA，透明 | 高清本体已入正式源图；网页版 v5 仍保留为候选 |

初审结论：三层维护环、中央深青版本核、宽基座和两侧归档臂清楚，整体色板与当前地图 / 战斗
UI 统一；背景以红键为主，但角点存在轻微色差，后续需要 soft matte / despill 后再去背。当前仍有两个阻断项：网页版原图低于 Boss 要求的
`≥1536×1536`，且新轮廓尚未与现有四张阶段叠层及旧本体做同锚点叠放。因此本图只能作为
用户审查候选，不得覆盖 `assets/source/enemies/mx_zero_maintainer_source_v1.png`。

v3 复审结论：主体中轴、三层同心维护环、中央深青版本核、超宽低重心基座与两侧归档臂均比
v2 稳定，机械比例和石墨 / 深青玻璃 / 灰玉绿 / 紫晶色板与现有 UI 统一；但原图仍为
`1254×1254 RGB`，四角并非完全同值的 `#FF0000`（实测约为 `(238,8,4)`、`(231,19,3)` 等），
且尚未完成透明边缘、Boss 本体锚点与阶段层叠放复核。v3 只能作为当前最高优先级候选，不得
直接进入正式源图或运行时目录。

v5 复审结论：短提示重生成后仍保持同一稳定轮廓，中心深青版本核、三层维护环、宽基座和归档臂
均与 v3 一致；网页版仍输出 `1254×1254 RGB`，角点约为 `(237,6,2)`、`(229,19,3)` 等，
没有获得原生 ≥1536×1536 或完全同值红键。v5 作为候选保留，不能替换正式本体。

2026-08-04 高清交付结论：网页版候选轮廓未直接替换现有 Boss，因为它与既有阶段层锚点不一致；
正式本体沿用已通过的透明源 `mx_zero_maintainer_source_v1.png`，经轻量 Swin2SR 分块超分后
生成 `assets/source/enemies/mx_zero_maintainer_source_hd_v2.png`，尺寸 `2048×2048 RGBA`，
四角 Alpha 为 0，并派生运行时 `assets/sprites/chars/enemies/mx_zero_maintainer_hd_v2.png`。
三张阶段层同步以同一 2048×2048 锚点接入 `*_hd_v2.png`，旧 v1/v4 运行时文件保留作回滚。

高清本体 SHA-256：

- `mx_zero_maintainer_source_hd_v2.png`：`140e9645df6cfe83b8d0b885ce42311220f4e12a73e44c0dbcf4620e9d2089da`
