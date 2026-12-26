# 地图四档缩放静态验收板

`meme_extraction_map_zoom_validation_20260804.png` 是资产侧的静态 QA 叠放板，不是运行时贴图。
它把已入库的 `meme_extraction_map_source_hd_v2.png` 放入现有地图界面截图的真实棋盘区，叠加
81 个仅显示类别颜色的节点、3 个移动怪菱标和 1 个选中反馈，右侧详情栏与底部 HUD 保持原截图
遮挡关系。该板用于检查底图在 30%、45%、75%、120% 四档下的对比度、节点间距与边缘裁切。

| 档位 | 静态结论 | 说明 |
| --- | --- | --- |
| 30% | 通过 | 81 个颜色点仍能分组辨识；不显示文字或内部符号，符合缩略档要求 |
| 45% | 通过 | 节点类别颜色和选中反馈清楚，右侧详情栏不遮挡棋盘区 |
| 75% | 通过 | 节点间距、移动怪菱标和选中环清楚，可承载路径线 |
| 120% | 有条件通过 | 中央与大多数节点清楚；边缘点会裁切，必须由运行时平移补偿 |

## 真实界面叠放验收

2026-08-04 使用 Godot 4.7.1 加载真实 `src/ui/screens/extraction_map.tscn`，保留真实顶部栏、
右侧详情栏、移动协议按钮和底部 HUD，只把棋盘 `BoardView` 替换为资产侧 81 点测试层。测试层
使用正式 `assets/sprites/bg/meme_extraction_map.png`，不写入正式地图数据，也不修改 `src/**`。

| 档位 | 截图 | 结论 |
| --- | --- | --- |
| 30% | `map_zoom_runtime_30.png` | 通过，81 个类别点仍可分组，详情栏不遮挡 |
| 45% | `map_zoom_runtime_45.png` | 通过，类别颜色和选中反馈清楚 |
| 75% | `map_zoom_runtime_75.png` | 通过，节点间距可承载路径线和移动怪标记 |
| 120% | `map_zoom_runtime_120.png` | 有条件通过，中央与大多数节点清楚，边缘点需平移补偿 |

四张截图和 2×2 合成板 `map_zoom_runtime_contact_sheet_20260804.png` 均为真实界面渲染输出。
`map_zoom_validation_runner.gd` 与 `map_zoom_validation_overlay.gd` 是资产 QA 入口，不属于游戏
逻辑。当前正式 `src/ui/widgets/extraction_board_view.gd` 仍按 24—32 个活跃格投影，未实现滚轮
缩放和平移；因此本批已完成“资产 + 真实 UI 叠放”验收，但不宣称游戏逻辑已经变成 81 点可交互地图。
