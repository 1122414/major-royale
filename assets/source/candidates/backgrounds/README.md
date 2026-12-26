# 网页版环境候选源图

本目录保存 2026-08-04 通过网页版 ChatGPT 同一会话生成的环境候选。候选保持无角色、无怪物、无
UI 的整张环境图。视觉初审后，八张图已复制为 `assets/source/backgrounds/*_source_v2.png` 并
同步同名运行时路径，作为可回滚的运行时候选；既有 `*_source_v1.png` 未覆盖。只有完成
2560×1440 母版处理、叠加安全区与实机缩放复核后，才可晋级正式高清源图。

| 文件 | 主题 | 尺寸 / 模式 | 当前判断 |
| --- | --- | --- | --- |
| `meme_extraction_map_web_candidate_v1.png` | 版本档案图谱 / 81 点地图 | 1672×941 RGB | 初审通过；已复制为 source_v2 运行时候选 |
| `meme_extraction_battle_corridor_web_candidate_v1.png` | 缓存浅滩 / 普通战 | 1672×941 RGB | 初审通过；已复制为 source_v2 运行时候选 |
| `meme_extraction_battle_treasure_web_candidate_v1.png` | 失落秘藏 / 宝藏守卫战 | 1672×941 RGB | 初审通过；已复制为 source_v2 运行时候选 |
| `meme_extraction_battle_extraction_web_candidate_v1.png` | 模因潮庭 / 撤离战 | 1672×941 RGB | 初审通过；已复制为 source_v2 运行时候选 |
| `meme_extraction_battle_version_garden_web_candidate_v1.png` | 版本花园 / 普通与精英战 | 1672×941 RGB | 初审通过；已复制为 source_v2 运行时候选 |
| `meme_extraction_battle_nest_courtyard_web_candidate_v1.png` | 巢主庭院 / 精英战 | 1672×941 RGB | 初审通过；已复制为 source_v2 运行时候选 |
| `meme_extraction_battle_zero_maintenance_web_candidate_v1.png` | 零号维护庭 / Boss 战 | 1672×941 RGB | 初审通过；已复制为 source_v2 运行时候选 |
| `meme_extraction_archive_hall_web_candidate_v1.png` | 归档大厅 / 主菜单与局外养成 | 1672×941 RGB | 初审通过；已复制为 source_v2 运行时候选 |

统一复核结论：八张图均无角色、怪物、节点、路线、可读文字或 UI；色板统一为深青、灰玉绿、
烟紫、紫晶、珍珠灰与少量珊瑚红。网页版原生输出为 1672×941，仍低于清单的 2560×1440 环境
母版门槛；不得普通缩放后伪称高清。`source_v2` 已登记在 manifest 的 `generated_sources`，
运行时保留同名路径，正式 `source_v1` 仍可回滚。

2026-08-04 已从上述原生候选生成正式 `*_source_hd_v2.png`：8 张均为 2560×1440 RGB，采用
分块 AI 超分后精确复帧，并同步到 `assets/sprites/bg/`。候选文件仍只作网页版原始留档，高清
交付以 `assets/source/backgrounds/` 下的 `source_hd_v2` 为准。
