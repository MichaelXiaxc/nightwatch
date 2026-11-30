# 学习笔记

## 第一阶段 · 2D 躲避生存

### 1A · 从编辑器到 SceneTree

- 在 **Scene** 面板看父子关系，在 **Inspector** 修改当前节点，在 **FileSystem** 查看 `res://` 下的工程文件。F5 运行 `project.godot` 设定的主场景，F6 运行正在编辑的场景。运行后，**Remote** 场景树反映游戏进程中的节点，可用于观察动态生成的敌人。[Godot 节点与场景](https://docs.godotengine.org/en/stable/getting_started/step_by_step/nodes_and_scenes.html)
- `Node` 是运行时对象，`Scene` 可以把一棵有根的节点子树保存为 `.tscn`。同一份场景实例化两次，就会得到两棵独立的节点子树。可以借用 C++ 的类型与实例概念理解复用，实际参与游戏循环的是进入 `SceneTree` 的节点。[Godot 节点与场景](https://docs.godotengine.org/en/stable/getting_started/step_by_step/nodes_and_scenes.html)
- `_enter_tree()` 按父到子调用，`_ready()` 首次加入树时按子到父调用，因此父节点在 `_ready()` 可以读取已就绪的子节点。`_exit_tree()` 是离树时的回调。[Node API](https://docs.godotengine.org/en/stable/classes/class_node.html)
- 在 Godot 项目管理器导入 `exercises/dodge_survival/project.godot`，打开 `dodge_survival.tscn`。在 **Scene** 面板选择 `PlayerSpawn`，在 **Inspector** 检查 `Transform` 中的 `(320, 180)`。按 F5，切换到 **Remote** 场景树，找到 `DodgeSurvival/PlayerSpawn`。`Marker2D` 只在编辑器中显示定位标记，运行窗口此时显示深蓝背景。
- 自测：如果给 `DodgeSurvival` 和 `PlayerSpawn` 都加 `_ready()` 日志，哪一条先出现？如果在运行时实例化敌人但还没调用 `add_child()`，它会出现在 Remote 场景树中吗？

### 1B 至 1E · 从移动到完整回合

| 知识 | 练习落点 |
| --- | --- |
| 静态类型、类与继承 | 识读 `extends Area2D`、`var speed: float`、`func _physics_process(delta: float) -> void`，观察编辑器如何提示类型错误 |
| InputMap 与物理循环 | 配置 `move_left` 等语义动作。用 `Input.get_vector()` 读取方向，斜向键盘输入的向量长度限制为 1。速度以像素每秒计，乘 `delta` 得到本次物理步位移 |
| Resource 与 PackedScene | 用配置资源保存生成参数。每次 `instantiate()` 产生独立敌人节点，挂到场景树后才参与运行，实例的可变状态放在节点上 |
| Signal 与枚举 | Timer 的 `timeout` 驱动生成与计分，Area2D 的重叠信号报告碰撞，用枚举表达回合状态并约束结束、重开的转换 |
| `_process` 与 `_physics_process` | 前者按渲染帧更新，后者按固定物理节拍。输入驱动的移动放在物理回调，计分和刷新 HUD 由事件触发 |

参考：[GDScript 静态类型](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html)、[Input API](https://docs.godotengine.org/en/stable/classes/class_input.html)、[Node API](https://docs.godotengine.org/en/stable/classes/class_node.html)。

## 后续阶段

各阶段以实作补充笔记。第二阶段对照区域重叠检测与平台实体碰撞。第三阶段记录组合、信号、资源和 FSM 的职责。第四阶段记录子弹、AI 和地牢生成的验证方式。第五阶段记录 UI 数据流与存档格式。第六阶段记录断点、Profiler、Monitors 与导出实测结果。
