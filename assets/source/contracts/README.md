# 契约徽章源图

本目录保留模因远征六种契约的原始 RGB 生产 PNG 与已审核 RGBA 透明源。运行时统一由
`ArtCatalog.contract_texture(contract_id)` 加载：

`res://assets/sprites/contracts/{contract_id}.png`

业务数据只保存契约 ID，不直接引用本目录，也不自行拼接图片路径。

## 文件与语义

| 契约 ID | 源图 | 主要识别语义 | 运行时目标 |
| --- | --- | --- | --- |
| `mx_contract_samples` | `mx_contract_samples_source_v1.png` | 三枚青绿档案样本舱 | `res://assets/sprites/contracts/mx_contract_samples.png` |
| `mx_contract_elite_core` | `mx_contract_elite_core_source_v1.png` | 单枚破裂精英核心 | `res://assets/sprites/contracts/mx_contract_elite_core.png` |
| `mx_contract_reveal` | `mx_contract_reveal_source_v1.png` | 2×5 格中七格点亮、三格熄灭 | `res://assets/sprites/contracts/mx_contract_reveal.png` |
| `mx_contract_treasure` | `mx_contract_treasure_source_v1.png` | 两个开启的秘藏回收舱 | `res://assets/sprites/contracts/mx_contract_treasure.png` |
| `mx_contract_core_event` | `mx_contract_core_event_source_v1.png` | 单枚三角核心与一道不完整维护环 | `res://assets/sprites/contracts/mx_contract_core_event.png` |
| `mx_contract_boss` | `mx_contract_boss_source_v1.png` | 单枚三角核心与三道不完整维护环 | `res://assets/sprites/contracts/mx_contract_boss.png` |

## 共用视觉规范

- 同一枚柔角八边形石墨底座、珍珠档案纤维背板、四枚香槟金夹扣和底部紫晶校验钉；
- 契约差异只由中央任务符号表达，不使用文字、数字、角色、怪物、徽记或军事勋章；
- 灰蓝摄影棚背景只服务源图审查，不是运行时底色；
- 64×64 必须先读出中央轮廓，128×128 才要求读出内部数量与材质细节；
- `core_event` 只保留一道维护环，`boss` 明确增加为三道宽环，避免两个高阶契约混淆。

## 生成来源与提示摘要

全部六张均由用户授权后的 Codex 内置生图生成，保留服务返回的 1254×1254 RGB PNG：

| 源图 | 生成器原图 | 提示摘要 |
| --- | --- | --- |
| `mx_contract_samples_source_v1.png` | `call_TJgfg9pxY3FIFGEbio9iM7bX.png` | 共用档案章底座，中央恰好三枚青绿样本舱 |
| `mx_contract_elite_core_source_v1.png` | `call_6y2vJBmt4IlUFhSHqWasCE8R.png` | 单枚青绿紫晶破裂核心、两支断裂夹爪 |
| `mx_contract_reveal_source_v1.png` | `call_cUJOF4sdZIXjeZqeey6iHwb0.png` | 2×5 十格阵列，七格青绿点亮、三格熄灭 |
| `mx_contract_treasure_source_v1.png` | `call_I0bQvLjkc9g1rIywDOl2NPxH.png` | 恰好两个开启的青绿档案舱与珍珠核心 |
| `mx_contract_core_event_source_v1.png` | `call_gFDxYhMk5864ZGEo7amWspBR.png` | 单三角核心、一道不完整珍珠环、珊瑚记录丝 |
| `mx_contract_boss_source_v1.png` | `call_mNtgWoFVPvrYM1rT0zgoaAsd.png` | 单三角核心、恰好三道错位维护环、克制相位裂纹 |

`mx_contract_reveal` 的前两次生成分别只有八格和九格，均因不满足玩法数字语义而否决，
没有复制到项目。本目录只保留最终十格版本。

## SHA-256

| 源图 | SHA-256 |
| --- | --- |
| `mx_contract_samples_source_v1.png` | `28a842b4361aab7aa524b1c97e81112986caca2c04c3d210490e5d5075b72b63` |
| `mx_contract_elite_core_source_v1.png` | `f02fdb28b1849584df2c77db5fb34ba5bef6e662521e6095a0fa5960cb51ca9f` |
| `mx_contract_reveal_source_v1.png` | `51971106ab6bfc192307cf003c64acd61c0e4df559c5d35d2fcdad43cbf31459` |
| `mx_contract_treasure_source_v1.png` | `959fb391e9feef463964d25dd2db34df269aa3e06267692ea3bcb1703502a9da` |
| `mx_contract_core_event_source_v1.png` | `c15e981390eef4afff093889082b37452cb0c2c956c0a99527208750106f8fb5` |
| `mx_contract_boss_source_v1.png` | `3699d2f7f2e50c22b7d192a4001afcf991c58122ddd9d41fe1921477a6b1336f` |

## 当前验收与透明运行时交付

- 六张原始 `*_source_v1.png` 均为 1254×1254、8-bit RGB、非隔行 PNG，并保持不改；
- 对应新增 `*_cutout_source_v1.png`，均为同画布 1254×1254 RGBA 审核源；既有
  `assets/sprites/contracts/{id}.png` 均更新为 256×256 RGBA，未改变 ID 或运行时路径；
- 透明处理只剔除与画布边缘连通的平滑灰蓝摄影棚区域，保留八边形石墨底座、珍珠背板、
  香槟金夹扣、紫晶校验钉和中央青绿玻璃；未使用近似色键批量删除珍珠或玻璃高光；
- 深色棋盘格、128×128 和 64×64 的 3×2 同屏复核通过：三样本、单核心、十格阵列、双藏箱、
  单环核心和三环 Boss 仍可区分，四角 Alpha 均为 0，未保留整块灰蓝展示底；
- 当前 `tools/standardize_meme_assets.py --current-catalog` 仍读取 RGB 原图，重跑会覆盖本批透明
  运行时图。本阶段未修改 `tools/**`，后续重导出前必须先让工具读取这些审核透明源。
