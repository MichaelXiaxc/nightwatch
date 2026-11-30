# 测试与验收计划

## 每次修改后的检查

PowerShell 将 `$godot` 设为 Godot Windows 版 `*_console.exe` 的完整路径，将 `$project` 设为**目标 Godot 工程**目录。导入后执行启动冒烟测试。有专门用例后再运行测试脚本。检查每条命令的退出码和日志中的 `ERROR`、`SCRIPT ERROR`。

```powershell
$godot = Join-Path $env:LOCALAPPDATA 'Godot\4.7.2-stable-win64\Godot_v4.7.2-stable_win64_console.exe'
$project = (Resolve-Path '.\exercises\dodge_survival').Path
& $godot --version
& $godot --headless --path $project --import
& $godot --headless --path $project --quit-after 120
& $godot --headless --path $project --fixed-fps 60 --script res://tests/test_player_movement.gd
```

导入检查资源与脚本解析，启动检查主场景的节点路径、信号连接与初始化错误。核心交互由场景测试驱动并检查状态转移，键盘手感、像素缩放、画面和音频通过可见窗口验证。每次记录实际环境、命令、结果和仍待验证的项目。[Godot 命令行指南](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html)

## 第一阶段验收

| 编号 | 操作 | 预期 | 状态 |
| --- | --- | --- | --- |
| 1A | 导入并启动主场景，在编辑器切换本地与 Remote 场景树 | 主场景成功启动，运行时能找到根节点和中心标记 | 2026-11-30 在 Windows 实测通过 |
| 1B | 按 WASD 单向和斜向移动，按住方向顶到四边 | 方向正确，斜向速度与直向一致，玩家完整留在画面内 | 13 项场景检查通过，实体键盘手感待体验 |
| 1C | 保持存活至多个生成周期，观察离开场地的敌人 | 连续生成多个独立敌人，越界实体释放 | 待实现 |
| 1D | 让一个或多个敌人接触玩家 | 回合只结算一次，生成和计分停止 | 待实现 |
| 1E | 生存后撞敌，连续重开三次 | 存活时分数增加，结束后冻结，每次重开分数归零且无残留敌人 | 待实现 |

1B 测试启动 `project.godot` 中配置的主场景，向引擎注入物理键位事件，覆盖出生点、四向移动、斜向限速、松开、相反方向抵消、四边和右上角。通过时打印 `PASS: 13 player movement checks.`。测试固定模拟帧率以快速运行，用 `physics_frame` 计算经过的物理步数。去掉 `--headless` 可在窗口模式运行同组测试。

手动复查时按 F5，在独立游戏窗口中确认玩家出现在中央。依次按 WASD，松开后观察玩家是否停止，再按住 W+D，检查玩家能抵到右上角且轮廓完整。后续继续覆盖实际物理重叠、结束幂等性和多次重开。

## 后续阶段验收

- 第二阶段验证两关均可通关、移动跳跃重力、地面与平台碰撞、敌人接触、道具拾取、动画和相机跟随。
- 第三阶段对健康值边界、伤害信号、状态切换、射击冷却和弹体生命周期编写核心测试，用场景测试确认玩家和敌人都能使用公共组件。
- 第四阶段验证三种武器资源和三种敌人、五个房间模板、相同随机种子的房间组合、Boss 阶段及胜利与失败路径。
- 第五阶段从主菜单完成一局并重开，检查 HUD、暂停、设置、音频和结算。跨进程验证 `user://` 中的设置与最高分，覆盖缺失、损坏、旧版本和未知版本存档。
- 第六阶段用 Debugger、Profiler 和 Monitors 记录平台、硬件、分辨率、构建类型、帧时间、内存和错误。检查 100 敌人、500 子弹和组合负载，连续运行 30 分钟并记录预热后内存趋势。目标为 60 FPS、帧预算约 16.67 ms、无持续内存增长及未处理脚本错误。先采样定位瓶颈，再优化和复测。
- 发布前分别验证 Windows、Linux 与 Web 的实际导出物，检查启动、输入、音频、房间切换和持久化。Web 在 HTTP 环境测试浏览器中的运行与存档，并记录浏览器版本。[Godot Web 导出指南](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)
