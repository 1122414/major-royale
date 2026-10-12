# 未解决的已观察问题

## BASE01：旧美术资源门禁假定所有路径都是PNG

事实：`tests/test_data.py:test_meme_extraction_runtime_art_manifest`对清单每项检查PNG签名，但`assets/meme_extraction_art_manifest.json`已经包含Godot `.tres`纹理资源，读取到`[gd_reso`。2026-10-12在当前地图升级工作区与修改前1558a18临时基线均复现；相关清单和旧测试本轮没有修改。

下一步：核对清单中的AtlasTexture引用、依赖纹理与区域边界，按真实资源类型验证；不要只删掉签名断言。属于既有数据门禁问题，本轮未修复。

## BASE02：原版棋盘安全屋面板超过旧高度约束

事实：Godot4.4.1运行`tests/test_runner.gd:_test_extraction_map_scene`，`interaction_panel.size.y`为467，断言要求不超过450。临时1558a18基线在完整资源导入后复现同一结果。新流云遗城使用独立场景，不使用此面板。

下一步：检查原版安全屋三列按钮的最小高度、字体与容器边距，确认视觉溢出后调整布局；不要直接提高阈值掩盖问题。原因尚未定位到单个尺寸来源。本轮未修复。
