# Godot 用例通过后仍需查渲染和退出日志

适用信号为进程返回成功、断言全部通过，控制台却有 `Invalid polygon data`、`ObjectDB instances leaked` 或 `resources still in use`。先按错误分别定位，不能将它们一概归入同一原因。

## 已复核的两处触发条件

- 驮夜行在连续攻击后的数帧偶尔出现多边形三角化错误。画面阶段记录将其缩小到命中特效消失时段。[ink.gd](../../../tuoye/ui/ink.gd) 跳过半径小于半像素或已透明的菱形后未再复现。未逐顶点记录失败瞬间，退化几何仍是推断。
- 1280×720 安静退出后，1440×900 的同一套输入仍报 5 个资源占用。`--verbose` 指向两条音乐及最近播放的 `AudioStreamWAV`。固定延迟有时来不及等到主线程完成释放。[sound.gd](../../../tuoye/ui/sound.gd) 停止播放、解除引用，按帧检查弱引用并限定最长等待。22 帧限制和三种窗口回归均无同类错误。参见 [Godot 4.4 的音频更新与清理](https://github.com/godotengine/godot/blob/4.4/servers/audio_server.cpp)。

## 检查方法与边界

[统一检查脚本](../../../tools/test_tuoye.sh) 同时核对进程状态、每种用例的结束标记和完整日志。加 `--visual` 以实际窗口覆盖绘制和关窗。测试用了静音驱动，不能替代音箱试听或覆盖所有机器。当前结论在本机 Godot 4.4.1 多次通过，不推断其他引擎版本。
