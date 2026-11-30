# 学习笔记

## 第一阶段 · 2D 躲避生存

### 1A · 从编辑器到 SceneTree

- 在 **Scene** 面板看父子关系，在 **Inspector** 修改当前节点，在 **FileSystem** 查看 `res://` 下的工程文件。F5 运行 `project.godot` 设定的主场景，F6 运行正在编辑的场景。运行后，**Remote** 场景树反映游戏进程中的节点，可用于观察动态生成的敌人。[Godot 节点与场景](https://docs.godotengine.org/en/stable/getting_started/step_by_step/nodes_and_scenes.html)
- `Node` 是运行时对象，`Scene` 可以把一棵有根的节点子树保存为 `.tscn`。同一份场景实例化两次，就会得到两棵独立的节点子树。可以借用 C++ 的类型与实例概念理解复用，实际参与游戏循环的是进入 `SceneTree` 的节点。[Godot 节点与场景](https://docs.godotengine.org/en/stable/getting_started/step_by_step/nodes_and_scenes.html)
- `_enter_tree()` 按父到子调用，`_ready()` 首次加入树时按子到父调用，因此父节点在 `_ready()` 可以读取已就绪的子节点。`_exit_tree()` 是离树时的回调。[Node API](https://docs.godotengine.org/en/stable/classes/class_node.html)
- 在 Godot 项目管理器导入 `exercises/dodge_survival/project.godot`，打开 `dodge_survival.tscn`。在 **Scene** 面板选择 `PlayerSpawn`，在 **Inspector** 检查 `Transform` 中的 `(320, 180)`。按 F5，切换到 **Remote** 场景树，找到 `DodgeSurvival/PlayerSpawn`。`Marker2D` 只在编辑器中显示定位标记，现在可以用游戏里的玩家图形确认起点。
- 自测：如果给 `DodgeSurvival` 和 `PlayerSpawn` 都加 `_ready()` 日志，哪一条先出现？如果在运行时实例化敌人但还没调用 `add_child()`，它会出现在 Remote 场景树中吗？

### 1B · InputMap、静态类型与物理步进

- 在 **项目 → 项目设置 → 输入映射** 查看四个移动动作。它们绑定 WASD 对应的物理键位，脚本使用 `move_left` 等动作名。物理键位按 QWERTY 的按键位置定义，换键盘布局时保留这组位置。[InputEventKey](https://docs.godotengine.org/en/stable/classes/class_inputeventkey.html)
- `extends Area2D` 让脚本继承节点已有的功能，可以类比 C++ 的基类。`@onready` 推迟节点引用的初始化，`speed: float` 和 `delta: float` 说明变量与参数类型，`-> void` 说明函数无返回值。使用 `@export_range` 可在 Inspector 修改默认速度。[GDScript 静态类型](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html)
- `Input.get_vector()` 按负 X、正 X、负 Y、正 Y 的顺序接收动作。2D 中向下是正 Y。W+D 的输入方向长度为 1，与单按 D 一样。每个 60 Hz 物理步，速度 180 像素/秒对应约 3 个逻辑像素的位移。`_process` 随渲染帧调用，移动使用固定节拍的 `_physics_process`。[Input API](https://docs.godotengine.org/en/stable/classes/class_input.html) · [Node API](https://docs.godotengine.org/en/stable/classes/class_node.html)
- `Rect2.grow(-radius)` 把视口四边向内移一个半径。`clamp` 约束中心坐标。自测时先算出半径 12 的玩家在右下角能到达的最大坐标，再运行场景并按住 S+D 查看结果。

### 1C 至 1E · 从生成到完整回合

| 知识 | 练习落点 |
| --- | --- |
| Resource 与 PackedScene | 用配置资源保存生成参数。每次 `instantiate()` 产生独立敌人节点，挂到场景树后才参与运行，实例的可变状态放在节点上 |
| Signal 与枚举 | Timer 的 `timeout` 驱动生成与计分，Area2D 的重叠信号报告碰撞，用枚举表达回合状态并约束结束、重开的转换 |

## 后续阶段

各阶段以实作补充笔记。第二阶段对照区域重叠检测与平台实体碰撞。第三阶段记录组合、信号、资源和 FSM 的职责。第四阶段记录子弹、AI 和地牢生成的验证方式。第五阶段记录 UI 数据流与存档格式。第六阶段记录断点、Profiler、Monitors 与导出实测结果。
