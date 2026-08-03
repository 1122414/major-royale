# 怪物生产源图

怪物沿用“版本花园 / 记忆水庭 / 档案植物”语言，避免传统西方魔兽、军事机械和纯暗黑腐化。

## 当前素材

| 文件 | 数据 ID | 提示版本 | 尺寸 | 状态 |
| --- | --- | --- | --- | --- |
| `mx_cache_hound_source_v1.png` | `mx_cache_hound` | `enemy-cache-hound-v1` | 1024×1024 RGBA | 透明运行时三件套通过 |
| `mx_vault_guardian_source_v2.png` | `mx_vault_guardian` | `enemy-vault-guardian-v2` | 1024×1024 RGBA | 透明运行时三件套通过 |
| `mx_jump_hunter_source_v2.png` | `mx_jump_hunter` | `enemy-jump-hunter-v2` | 1024×1024 RGBA | 透明运行时三件套通过 |
| `mx_patrol_orbit_source_v1.png` | `mx_patrol_orbit` | `enemy-patrol-orbit-v1` | 1024×1024 RGB | 透明运行时三件套通过 |
| `mx_ambush_barrage_source_v1.png` | `mx_ambush_barrage` | `enemy-ambush-barrage-v1` | 1024×1024 RGB | 透明运行时三件套通过 |
| `mx_resource_scavenger_source_v1.png` | `mx_resource_scavenger` | `enemy-resource-scavenger-v1` | 1024×1024 RGBA | 透明运行时三件套通过 |
| `mx_nest_master_source_v1.png` | `mx_nest_master` | `enemy-nest-master-v1` | 1024×1024 RGBA | 透明运行时三件套通过 |
| `mx_red_executor_source_v1.png` | `mx_red_executor` | `enemy-red-executor-v1` | 1024×1024 RGBA | 透明运行时三件套通过 |
| `mx_zero_maintainer_source_v1.png` | `mx_zero_maintainer` | `enemy-zero-maintainer-v1` | 1024×1024 RGBA | 透明运行时三件套通过；Boss 高清源待超分 |

生成会话：

- 仓检犬：<https://chatgpt.com/c/6a69780b-b8ec-83ea-82ec-adbea3f364bc>
- 守藏者：<https://chatgpt.com/c/6a6b2774-76e0-83ea-be58-1876e5031621>
- 跃迁猎手：<https://chatgpt.com/c/6a6b2774-d300-83ea-b564-14127fbe23b1>
- 巡游体：<https://chatgpt.com/c/6a6b2ddd-1cb0-83ea-b4ac-e7c6e933c1f4>
- 潜伏弹幕：<https://chatgpt.com/c/6a6b2ddd-508c-83ea-b871-0315187749eb>
- 资源扫荡机：<https://chatgpt.com/c/6a6b314b-bea0-83ea-8605-d14f05c522bb>
- 巢主：<https://chatgpt.com/c/6a6b314b-d9c4-83ea-9dd9-6f2d643e827b>
- 红名执行官：<https://chatgpt.com/c/6a6b34a6-49d0-83ea-802d-aad3f75b907e>
- 零号维护者：<https://chatgpt.com/c/6a6b34a6-5bb0-83ea-a84a-75f735596a01>

固定参考：

- `../style_bible/enemy_family_style_bible_source_v1.png`
- `../style_bible/color_material_style_bible_source_v1.png`
- `../../design_refs/ui/ui_battle_decision_final.png`

`mx_cache_hound_source_v1.png` 的 SHA-256：
`f4286e92c7f2c0cd447d8a5afa01168ed8685a06402f04bf5b6d6623b8f57888`。

`mx_vault_guardian_source_v2.png` 的 SHA-256：
`0ccc7da232d250a7dcba48d6b0d59b7435ff89bd59186ef33d8a69c2bd68725d`。

`mx_jump_hunter_source_v2.png` 的 SHA-256：
`4f86dfb17b4270a9c191978eae586b445c9157921acf18bb2048c63df69daa77`。

`mx_patrol_orbit_source_v1.png` 的 SHA-256：
`ff95d97d1f4468602b7412940a794b3e04a5ecc5528a97cecaf8fea74e3914d0`。

`mx_ambush_barrage_source_v1.png` 的 SHA-256：
`2a466ed5b798b9d41aa2864707b3f632cde6c17cdfb6221c80b755ab1608a085`。

`mx_resource_scavenger_source_v1.png` 的 SHA-256：
`722c8889fce8bb0d0b077e8254811cf2b87d058d9c35220938a9e976d6d626df`。

`mx_nest_master_source_v1.png` 的 SHA-256：
`fe08c904de57953cef924e6adad60b26e76590406325e2aa773b4d4acde8d33d`。

`mx_red_executor_source_v1.png` 的 SHA-256：
`e2110debf68effb9649a9775830d31f352953f46ca75aa54c6ed85471f2d425c`。

`mx_zero_maintainer_source_v1.png` 的 SHA-256：
`c82ae8b62ce0002158e5cc47782d889d28a9ab0f54a1d7819088e6b7dc10d4cb`。

## 放行结论

- 通过：低伏四足轮廓明确，与后续人形、飞行和 Boss 体型有足够差异；
- 通过：石墨晶片、灰玉绿记忆流体、灰紫档案植物和极少珊瑚眼光符合综合色板；
- 通过：缩至 64×64 时仍可辨认头部、背刺、四足和前冲方向；
- 已处理：1254×1254 Alpha 主图、1024×1024 战斗图、128×128 地图移动图标与
  1024×1024 受击遮罩已经通过；
- 已完成：九只怪物的运行时三件套；
- 已处理：巢主召唤层与零号维护者三阶段层已经接入；四张阶段层已补为原生 2048×2048
  RGBA 透明高分源图，运行时仍由既有 1024×1024 路径读取。零号维护者本体的
  ≥1536×1536 生产母版仍单独待补。

`mx_vault_guardian`：

- 通过：宽厚低伏的金库甲壳、粗短四足和静止守门姿态与仓检犬明显区分；
- 通过：灰玉绿流体、灰紫植物和少量香槟金锁扣继承怪物家族材质；
- 通过：缩至 64×64 时仍能读出“重、宽、守门”的轮廓；
- 已纠正：网页版首稿出现黄绿背景，`v2` 已改为统一冷灰背景；
- 已处理：甲壳、花叶、流体与足端 Alpha 通过黑底检查，地图图标和遮罩已导出。

`mx_jump_hunter`：

- 通过：高挑反关节长腿、窄小核心和大面积负空间形成独立跃迁轮廓；
- 通过：三枚小型珊瑚感知点、紫青相位叶和石墨甲片延续同一家族；
- 通过：缩至 64×64 时仍能读出“细、长、蓄力跳跃”的轮廓；
- 已纠正：网页版首稿出现黄褐背景，`v2` 已改为统一冷灰背景；
- 已处理：长腿末端、前臂探针与植物尖端 Alpha 通过黑底检查，地图图标和遮罩已导出。

`mx_patrol_orbit`：

- 通过：空心断环、中央晶核和下垂档案触须构成独立悬浮轮廓；
- 通过：缩至 64×64 时仍能读出“圆环、空心、下垂触须”，不与四足或人形怪混淆；
- 通过：石墨环体、灰紫晶核、灰玉绿流体与极少珊瑚感知点延续同一家族；
- 已处理：中央负空间、断环内沿、细长触须和侧枝 Alpha 已通过黑底检查。

`mx_ambush_barrage`：

- 通过：极扁、极宽、贴地的晶片叠层形成独立潜伏轮廓；
- 通过：缩至 64×64 时仍能读出“两翼、低伏、横向展开”，与仓检犬和守藏者区分明确；
- 通过：灰紫晶片、深青玻璃与中央珊瑚感知点保持怪物家族材质；
- 已处理：左右尖端保留安全边距，底部摄影棚阴影已经移除。

`mx_resource_scavenger`：

- 通过：高背透明货仓、六足搬运体和前倾逃跑姿态直接表达“抢夺物资后撤离”；
- 通过：货仓内三枚青、白、紫晶块在 64×64 仍形成醒目的携货标记；
- 通过：轮廓比守藏者更高、更窄，背部矩形货仓与现有六只怪均不重合；
- 已处理：六足、货仓植物、红眼、金扣与透明货仓均通过实际战斗背景叠放检查。

`mx_nest_master`：

- 通过：中央竖直孵化柱、宽大巢冠和放射根足形成精英级体量；
- 通过：缩至 64×64 时仍能读出“高柱、巢冠、扎根”，不依赖内部小碎片；
- 通过：细节密度高于普通怪，但沿用同一石墨、深青玻璃、灰紫植物和珊瑚警戒缝；
- 已处理：巢冠、孵化柱、根足和悬垂流体的 Alpha 已通过黑底与战斗背景检查。

`mx_red_executor`：

- 通过：无面楔形头、交叉刃臂、极长双腿和两片版本披片形成高追猎封锁者轮廓；
- 通过：缩至 64×64 时能读出“竖直、双披片、交叉封锁”，与前倾野兽型跃迁猎手区分；
- 通过：珊瑚危险脉冲控制在头胸小面积，没有变成全身红或人类角色；
- 已处理：交叉刃臂、双披片和足端均保留安全边距；黄色键色残留在 1024 与 64 像素
  实际显示检查中不可见。

`mx_zero_maintainer`：

- 通过：超宽低伏基座、中央三棱版本核和三层同心维护环形成唯一 Boss 大形；
- 通过：缩至 64×64 时仍能读出“大基座、核心、巨环”，不会与巡游体的单环悬浮轮廓混淆；
- 通过：三阶段通过不同环层表达，没有使用文字、魔法阵、军事炮台或恶魔器官；
- 待处理：网页版原图为 1024×1024，低于 Boss 1536×1536 的生产目标，后期必须用超分流程处理，不能拉伸冒充高清；
- 已处理：三层环组内外负空间、流体滴落和根足透明边均已清理；当前 1024×1024
  战斗运行时图可以接入，1536×1536 以上生产母版仍需真正超分。

## 首批透明运行时层

守藏者、仓检犬和跃迁猎手已经完成第一批运行时三件套：

- 生成器键底原图：`keyed/{id}_keyed_source_v{n}.png`；
- 审核后的透明主图：`cutouts/{id}_cutout_source_v1.png`，1254×1254 RGBA；
- 战斗图：`res://assets/sprites/chars/enemies/{id}_hd_v1.png`，1024×1024 RGBA；
- 地图图标源：`map_icons/{id}_map_source_v1.png`，256×256 RGBA；
- 地图移动图标：`res://assets/sprites/map/enemies/{id}_hd_v1.png`，128×128 RGBA；
- 命中遮罩：`res://assets/sprites/masks/enemies/{id}_hit_v1.png`，1024×1024 灰度。

地图图标只代表在大地图上移动的怪物实体，不烘焙进 81 个地点节点，也不提前展示关卡详情。
三张图标缩到 64×64 后仍能分别读出宽甲壳、低伏长背刺与高挑反关节长腿。

透明处理使用 Codex 内置生图的背景编辑模式，仅把原摄影棚底改成纯色键底，再由
`imagegen/scripts/remove_chroma_key.py` 执行 soft matte 与 despill：

| 数据 ID | 内置生图原始文件 | 键底 | Alpha 结论 |
| --- | --- | --- | --- |
| `mx_vault_guardian` | `call_dMnlWk7i1gxDI6DG5IrqwLFv.png` | 纯绿 | 金属、金扣与青绿流体均完整 |
| `mx_cache_hound` | `call_1xfcaXpNTC7sp0BvRXDrNjad.png` | 纯黄 | 青绿流体不再出现透明针孔 |
| `mx_jump_hunter` | `call_i5ahB6MGeEfB0I7VjFGU1Hqh.png` | 纯黄 | 长腿、探针和叶尖完整 |

仓检犬的首轮纯绿键底会误伤青绿流体，已经否决并移出工作区；正式版本改用纯黄键底。
三次正式提示都锁定原图为身份锚，只允许替换背景，禁止改变姿态、比例、材质、朝向和部件。

透明主图 SHA-256：

- `mx_vault_guardian_cutout_source_v1.png`：
  `ea92e0be806c21ccc2e315af417525e30e1a001d9ba8e74d94255298dd39945e`；
- `mx_cache_hound_cutout_source_v1.png`：
  `d989c9ec4ed0d57007115d5bcf4b5cb208b685f5cf1984da08aad3c2f99115e8`；
- `mx_jump_hunter_cutout_source_v1.png`：
  `696b9ecb6bdaed0c7bb886ce03cf5c38262a2640a1d3ca986638bcd65d16867c`。

## 第二批透明运行时层

巡游体、潜伏弹幕和资源扫荡机也已经完成运行时三件套，目录与首批完全一致。

| 数据 ID | 内置生图原始文件 | 键底 | Alpha 结论 |
| --- | --- | --- | --- |
| `mx_patrol_orbit` | `call_GNJjixpCcU1j1axWlkfa5xp6.png` | 纯黄 | 中央空环和细触须完整 |
| `mx_ambush_barrage` | `call_MLYyA9IYvfHPGw5QHSOki9ns.png` | 纯黄 | 左右尖端完整并保留安全边距 |
| `mx_resource_scavenger` | `call_EdgPy2XStd9OgcB7l3iXLghE.png` | `#7fff00` | 边缘颜色回填后红眼、金扣、玻璃和紫晶完整 |

潜伏弹幕的首轮键底图贴到左右边缘，因尖端裁切风险否决；正式版把主体控制在画布宽度约
82%。资源扫荡机先后测试纯黄和纯品红：纯黄的全图去色会误伤金扣，纯品红会破坏紫晶和
档案叶，两版都已移出工作区；最终使用 `#7fff00`，去背采用透明阈值 12、不透明阈值 50，
关闭全图去色，再用 `tools/clean_alpha_fringe.py` 以邻近不透明像素回填半透明边缘的 RGB，
全程不改变 Alpha。实际战斗背景叠放检查中没有可见键色边，透明货仓内青、白、紫三枚晶体
仍然完整。

透明主图 SHA-256：

- `mx_patrol_orbit_cutout_source_v1.png`：
  `a4bc39c6a5897c64843993ce657cb1432df3e4f23dd7920825cfba3443a3726b`；
- `mx_ambush_barrage_cutout_source_v1.png`：
  `617996ea12be1d4f8589feb8029b298e7a300cff925fa03f3f102b4356918f8e`；
- `mx_resource_scavenger_cutout_source_v3.png`：
  `6cdb88615970a0da2d3b73f678af6bfce2fc6559eb08b91566e8606f5dcb8a8a`。

## 第三批透明运行时层

巢主、红名执行官和零号维护者已经完成第三批运行时三件套，九只怪物的
`battle`、`map` 与 `hit_mask` 路径均已写入 manifest。

| 数据 ID | 内置生图原始文件 | 键底 | Alpha 结论 |
| --- | --- | --- | --- |
| `mx_nest_master` | `call_DNPWbO0Y8uVTxHs8L9fjntUt.png` | 纯黄 | 巢冠、透明孵化柱和放射根足完整 |
| `mx_red_executor` | `call_bF5TljGrmOmZo11ikFH1s48N.png` | 纯黄 | 交叉长刃、双晶羽披片和长腿完整 |
| `mx_zero_maintainer` | `call_zxYyTJbF0dt8eXzv7ZEVfb8T.png` | 纯黄 | 三层维护环、三角版本核与宽基座完整 |

三张都以现有怪物源图作为身份锚，只替换摄影棚背景并增加安全边距。巢主采用一次
`edge-contract 1` 收边；红名执行官正式透明主图为
`mx_red_executor_cutout_source_v6.png`，采用透明阈值 12、不透明阈值 50，并用
`tools/clean_alpha_fringe.py` 回填半透明边缘 RGB，不改变 Alpha；零号维护者的环内负空间和
流体滴落通过黑底检查。被否决的绿键、错误键色与过度收边候选已移至
`/private/tmp/major_royale_rejected_enemy_cutouts/`，不会进入项目或 manifest。

透明主图 SHA-256：

- `mx_nest_master_cutout_source_v2.png`：
  `651ed6250ff0ff12b205d133aa9e6a1b1e71ee33dd9655e04c9138e45304e5e5`；
- `mx_red_executor_cutout_source_v6.png`：
  `39ecc3a630cafcd0bd5989cd50784bef24065cc4f40f7d938aa2e4b47f092fa5`；
- `mx_zero_maintainer_cutout_source_v1.png`：
  `ff6b8ae7a03818744e7deabea5a9e52e324f5d6be29c0ba6c6db27351e8fe842`。

## 精英 / Boss 阶段变化层

四张阶段变化层采用“独立透明叠层”而不是重新绘制整只怪物，确保战斗本体、锚点和命中遮罩
不会随阶段漂移：

| Manifest phase ID | 语义 | 内置生图原始文件 | 正式运行时 |
| --- | --- | --- | --- |
| `mx_nest_master / summon` | 放射根系激活与三枚召唤芽 | `call_DJeCqdLl2IlqJbhAIE30TR9i.png` | `mx_nest_master_summon_overlay_hd_v1.png` |
| `mx_zero_maintainer / repair` | 冷白青色修复环、补丁与扫描线 | `call_dhHkNt9VRqKDIyKPZDvIOARA.png` | `mx_zero_maintainer_phase1_repair_overlay_hd_v4.png` |
| `mx_zero_maintainer / inflation` | 珊瑚红紫膨胀环与过载版本块 | `call_MM8XgxWSUHC0RXpUhLI2lxZ6.png` | `mx_zero_maintainer_phase2_inflation_overlay_hd_v1.png` |
| `mx_zero_maintainer / rollback` | 紫青反向残影环与回滚碎片 | `call_AByqLKOcH3lvQmpDaKO0IgNj.png` | `mx_zero_maintainer_phase3_rollback_overlay_hd_v1.png` |

四张高分审核透明源保存在 `phase_layers/cutouts/*_source_hd_v1.png`，均为 2048×2048 RGBA；
对应运行时保存在 `res://assets/sprites/effects/enemies/`，均为 1024×1024 RGBA。业务代码只通过
`ArtCatalog.enemy_phase_texture(enemy_id, phase_id)` 读取，不自行拼接路径。

修复阶段的首版纯黄键底让珍珠面板出现暖黄污染，第二版纯品红又污染中央扫描线，均已否决。
正式版使用纯红键底并执行 soft matte、despill 与边缘 RGB 回填，最终只保留珍珠白、银蓝和
青色。四张与对应怪物叠放到真实战斗背景后通过：召唤层没有遮住孵化柱，三张 Boss 层都集中
在环组区域，底部卡牌和状态 UI 安全区不受影响。

透明源 SHA-256：

- `mx_nest_master_summon_overlay_source_v1.png`：
  `641b3eaea27be61d6c40a2b8ed63587ba99816cfaf742ebc2a33076c23e2370a`；
- `mx_zero_maintainer_phase1_repair_overlay_source_v4.png`：
  `51543799ff01eb2bdb55332a4467d8e845b10489949e040a597408f110b26351`；
- `mx_zero_maintainer_phase2_inflation_overlay_source_v1.png`：
  `0132189470cb4154fb39a4c488db3b01ee02018e67db78305382baa0f6629b28`；
- `mx_zero_maintainer_phase3_rollback_overlay_source_v1.png`：
  `5ee848d62969f312656a8b083b4c12bc0db80ad5b4c11642cadc466546f99260`。

本批原生高分透明源 SHA-256：

- `mx_nest_master_summon_overlay_source_hd_v1.png`：`0819a52133b86c1a1de2719c0857ebe55e2022a157cc8cf52b93d58b4b142280`；
- `mx_zero_maintainer_phase1_repair_overlay_source_hd_v1.png`：`9111f8354406388869a6d82fedb9c95fec6d1558adc8ecc8053c2400f6655159`；
- `mx_zero_maintainer_phase2_inflation_overlay_source_hd_v1.png`：`239cab8e23a3d2822d98a6d4c8c7ef3bf21ec66ee5c3906b25f22f04e9432772`；
- `mx_zero_maintainer_phase3_rollback_overlay_source_hd_v1.png`：`048ca4afe114b0ef4233e95fe2f4b8f85ba19a6224a647ea996d9954f528b79c`。

## 下一步

九只怪物战斗构图、透明运行时三件套与四张阶段叠层已经齐备。四张阶段叠层现在以原生
2048×2048 透明源图作为高分母版，统一派生 1024×1024 运行时；零号维护者本体仍保留
≥1536×1536 母版缺口，后续不得用普通放大冒充高清。
