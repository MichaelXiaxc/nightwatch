# 开发日志

## 2026-11-30 · 环境检查与阶段规划

- 工作区 `C:\Users\micha\deepseek_harness\godot_project` 初始为空，未发现 Godot 项目或上级 Git 仓库。已用 Git 2.50.1.windows.1 初始化本地 `main`。
- Windows 架构为 x64。PATH、常见安装位置和运行进程中未发现 Godot。已核对官方版本归档并选定标准版 4.7.2 stable。[官方版本归档](https://godotengine.org/download/archive/4.7.2-stable/)
- 建立五份工程文档和 Godot Git 忽略规则。采用独立子工程分别承载两个练习和正式游戏。

## 2026-11-30 · 1A 躲避练习工程和主场景

- 用官方发布资产的 SHA-256 校验 Windows x64 标准版，解压到 `%LOCALAPPDATA%\Godot\4.7.2-stable-win64`，沿用现有 PATH。`--version` 返回 `4.7.2.stable.official.ed1daf0bf`。
- 建立 `exercises/dodge_survival/project.godot` 和 `dodge_survival.tscn`。主场景包含 `Node2D` 根节点与中心定位标记 `PlayerSpawn`。采用 Compatibility、640 × 360 逻辑视口与 1280 × 720 初始窗口。
- `--headless --import`、`--headless --quit-after 120` 和普通窗口的 `--quit-after 120` 均以退出码 0 结束。窗口模式日志显示 OpenGL 3.3 Compatibility。
- 在编辑器启动调试，确认本地与远程树均有 `DodgeSurvival/PlayerSpawn`。远程检查器显示类型 `Marker2D`、坐标 `(320, 180)`，调试输出显示 0 错误和 0 警告。
- 1A 通过。下一小节进入 InputMap、带类型的玩家脚本和移动边界测试。

## 2026-11-30 · 1B 玩家移动

- 在 `feature/player` 添加四个 WASD 物理键位动作。主场景实例化独立玩家场景，并由 `dodge_survival.gd` 把玩家放到 `PlayerSpawn`。占位轮廓由 `Polygon2D` 绘制。
- `player.gd` 每个物理步读取移动向量，按默认 180 逻辑像素/秒更新位置。视口内边距取自碰撞圆的 12 像素半径。
- Godot 4.7.2 导入、三个 GDScript 的 `--check-only` 和无窗口主场景启动通过。13 项场景检查在 headless 和 Windows Compatibility 窗口模式均通过。可见窗口确认玩家轮廓出现在中心。实体键盘长按和手感仍待手动体验。
- 下一小节 1C 使用 Timer、PackedScene 和 Resource 生成敌人。
