# Project Echo 架构

## 仓库与 Godot 工程

仓库根目录放 Git 元数据和 `docs/`。每个练习和正式游戏各有一个 `project.godot`。在 Godot 项目管理器里导入相应子目录。每个工程独立拥有 `res://`、输入映射、主场景与缓存。

| 路径 | 用途 |
| --- | --- |
| `exercises/dodge_survival/` | 第一阶段 2D 躲避练习 |
| `exercises/platformer/` | 第二阶段横版平台练习 |
| `project_echo/` | 第三阶段创建的正式 Project Echo 工程 |

## 第一阶段当前场景

```text
DodgeSurvival (Node2D)
├── PlayerSpawn (Marker2D，坐标 320, 180)
└── Player (Area2D，实例化 player/player.tscn)
    ├── Hull (Polygon2D)
    └── CollisionShape2D (CircleShape2D，半径 12)
```

`project.godot` 的启动入口是 `dodge_survival.tscn`。根节点在 `_ready()` 将玩家放到 `PlayerSpawn`。`player.gd` 在物理步骤读取四个移动动作并约束玩家位置，直接用圆形碰撞资源的半径作为边距。当前场景没有相机，世界坐标与逻辑视口坐标一致。碰撞监听与层掩码在 1D 配置。

## 第一阶段目标场景

```text
DodgeSurvival (Node2D)
├── PlayerSpawn (Marker2D)
├── Player (Area2D 场景实例)
├── Enemies (Node2D)
├── SpawnTimer (Timer)
├── ScoreTimer (Timer)
└── HUD (CanvasLayer)
```

示意图为第一阶段结束时的目标。`DodgeSurvival` 管理本局状态并在生成时把敌人挂到 `Enemies`。`Player` 自己处理移动并通过信号报告碰撞，HUD 显示回合状态。第一阶段用 `Area2D` 做重叠检测，位移在 `_physics_process` 中更新，边界由玩家坐标约束。第二阶段用 `CharacterBody2D` 学习平台实体碰撞和滑动。

## 第三阶段工程边界

```text
project_echo/
├── project.godot
├── core/
├── game/
├── entities/
│   ├── player/
│   └── enemies/
├── components/
│   ├── health/
│   ├── hitbox/
│   ├── hurtbox/
│   └── state_machine/
├── weapons/
│   ├── bullets/
│   └── resources/
├── levels/
│   └── rooms/
├── ui/
├── assets/
└── tests/
```

- `HealthComponent` 管理生命值与死亡事件，`Hitbox` 表达伤害来源，`Hurtbox` 接收碰撞并将有效伤害交给生命组件。玩家与敌人复用该链路。
- `StateMachine` 负责状态切换。具体决策留给各敌人的状态实现，状态包含 Idle、Chase、Attack、Hurt、Dead。
- `WeaponComponent` 管理射击与冷却。武器属性放进 Resource，当前冷却、弹药等每实体状态保存在武器实例中。`ProjectileComponent` 管理弹体移动、碰撞后的生命周期。
- `game/` 负责单局流程，`levels/rooms/` 的每个房间可单独打开验证。`ui/` 通过信号订阅状态变化。按跨场景调用需求决定 `game_manager.gd`、`save_manager.gd`、`scene_manager.gd` 中哪些需要 Autoload。
- 第五阶段用 JSON 或 ConfigFile 将存档写到 `user://`。格式带版本字段，读取时验证版本并覆盖文件缺失、损坏和旧版升级用例。

公开函数和重要变量使用静态类型，类名和变量使用清晰英文，复杂机制可用中文注释。场景通过组合复用，物理更新放 `_physics_process`，按实际需要使用 `_process`，模块事件优先用信号传递。
