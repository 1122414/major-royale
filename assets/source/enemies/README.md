# 怪物生产源图

怪物沿用“版本花园 / 记忆水庭 / 档案植物”语言，避免传统西方魔兽、军事机械和纯暗黑腐化。

## 当前素材

| 文件 | 数据 ID | 提示版本 | 尺寸 | 状态 |
| --- | --- | --- | --- | --- |
| `mx_cache_hound_source_v1.png` | `mx_cache_hound` | `enemy-cache-hound-v1` | 1024×1024 RGBA | 源图通过，待去背 |
| `mx_vault_guardian_source_v2.png` | `mx_vault_guardian` | `enemy-vault-guardian-v2` | 1024×1024 RGBA | 冷灰背景修正版通过，待去背 |
| `mx_jump_hunter_source_v2.png` | `mx_jump_hunter` | `enemy-jump-hunter-v2` | 1024×1024 RGBA | 冷灰背景修正版通过，待去背 |
| `mx_patrol_orbit_source_v1.png` | `mx_patrol_orbit` | `enemy-patrol-orbit-v1` | 1024×1024 RGB | 源图通过，待去背 |
| `mx_ambush_barrage_source_v1.png` | `mx_ambush_barrage` | `enemy-ambush-barrage-v1` | 1024×1024 RGB | 源图通过，待去背 |
| `mx_resource_scavenger_source_v1.png` | `mx_resource_scavenger` | `enemy-resource-scavenger-v1` | 1024×1024 RGBA | 源图通过，待清理透明边 |
| `mx_nest_master_source_v1.png` | `mx_nest_master` | `enemy-nest-master-v1` | 1024×1024 RGBA | 精英源图通过，待清理透明边 |

生成会话：

- 仓检犬：<https://chatgpt.com/c/6a69780b-b8ec-83ea-82ec-adbea3f364bc>
- 守藏者：<https://chatgpt.com/c/6a6b2774-76e0-83ea-be58-1876e5031621>
- 跃迁猎手：<https://chatgpt.com/c/6a6b2774-d300-83ea-b564-14127fbe23b1>
- 巡游体：<https://chatgpt.com/c/6a6b2ddd-1cb0-83ea-b4ac-e7c6e933c1f4>
- 潜伏弹幕：<https://chatgpt.com/c/6a6b2ddd-508c-83ea-b871-0315187749eb>
- 资源扫荡机：<https://chatgpt.com/c/6a6b314b-bea0-83ea-8605-d14f05c522bb>
- 巢主：<https://chatgpt.com/c/6a6b314b-d9c4-83ea-9dd9-6f2d643e827b>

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

## 放行结论

- 通过：低伏四足轮廓明确，与后续人形、飞行和 Boss 体型有足够差异；
- 通过：石墨晶片、灰玉绿记忆流体、灰紫档案植物和极少珊瑚眼光符合综合色板；
- 通过：缩至 64×64 时仍可辨认头部、背刺、四足和前冲方向；
- 待处理：当前灰色摄影棚底为不透明背景，进入 `assets/sprites/` 前必须抠图并修透明边；
- 待制作：地图移动图标、受击遮罩和精英变化层。

`mx_vault_guardian`：

- 通过：宽厚低伏的金库甲壳、粗短四足和静止守门姿态与仓检犬明显区分；
- 通过：灰玉绿流体、灰紫植物和少量香槟金锁扣继承怪物家族材质；
- 通过：缩至 64×64 时仍能读出“重、宽、守门”的轮廓；
- 已纠正：网页版首稿出现黄绿背景，`v2` 已改为统一冷灰背景；
- 待处理：进入运行时前仍需去背和检查甲壳、花叶与流体边缘。

`mx_jump_hunter`：

- 通过：高挑反关节长腿、窄小核心和大面积负空间形成独立跃迁轮廓；
- 通过：三枚小型珊瑚感知点、紫青相位叶和石墨甲片延续同一家族；
- 通过：缩至 64×64 时仍能读出“细、长、蓄力跳跃”的轮廓；
- 已纠正：网页版首稿出现黄褐背景，`v2` 已改为统一冷灰背景；
- 待处理：进入运行时前仍需去背和检查长腿末端、前臂探针与植物尖端。

`mx_patrol_orbit`：

- 通过：空心断环、中央晶核和下垂档案触须构成独立悬浮轮廓；
- 通过：缩至 64×64 时仍能读出“圆环、空心、下垂触须”，不与四足或人形怪混淆；
- 通过：石墨环体、灰紫晶核、灰玉绿流体与极少珊瑚感知点延续同一家族；
- 待处理：进入运行时前需去背，并保留中央负空间与细长触须的透明边。

`mx_ambush_barrage`：

- 通过：极扁、极宽、贴地的晶片叠层形成独立潜伏轮廓；
- 通过：缩至 64×64 时仍能读出“两翼、低伏、横向展开”，与仓检犬和守藏者区分明确；
- 通过：灰紫晶片、深青玻璃与中央珊瑚感知点保持怪物家族材质；
- 待处理：进入运行时前需去背，并检查左右尖端和底部阴影的透明边。

`mx_resource_scavenger`：

- 通过：高背透明货仓、六足搬运体和前倾逃跑姿态直接表达“抢夺物资后撤离”；
- 通过：货仓内三枚青、白、紫晶块在 64×64 仍形成醒目的携货标记；
- 通过：轮廓比守藏者更高、更窄，背部矩形货仓与现有六只怪均不重合；
- 待处理：源图包含半透明摄影棚底，运行时抠图需要重建足端与货仓植物的透明边。

`mx_nest_master`：

- 通过：中央竖直孵化柱、宽大巢冠和放射根足形成精英级体量；
- 通过：缩至 64×64 时仍能读出“高柱、巢冠、扎根”，不依赖内部小碎片；
- 通过：细节密度高于普通怪，但沿用同一石墨、深青玻璃、灰紫植物和珊瑚警戒缝；
- 待处理：源图透明度包含灰黑摄影棚渐变，进入运行时前必须清理而不是直接导入。
