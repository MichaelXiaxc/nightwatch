# 从一局守夜读懂代码

从 [nightwatch.tscn](../../nightwatch.tscn) 进入。主场景只有一个挂载 [game.gd](../../game.gd) 的 Node2D。怪物、弹道、部署物、掉落物和特效是 [actors.gd](../../actors.gd) 中的轻量数据对象。画面集中绘制，测试也能在无窗口环境推进战斗。

## 1. 一帧里做什么

[_ready()](../../game.gd#L87) 创建战场、声音和界面。[reset_run()](../../game.gd#L119) 清空上局状态，用同一个地图种子派生出刷怪、掉落、升级与波次随机数。重掷卡片只改变后续抽卡序列，不会改变下一波进攻方向。

[_physics_process()](../../game.gd#L239) 读取移动输入，选中设施时只推进四成时间。[advance()](../../game.gd#L248) 统一处理移动、回复、刷怪、寻路、敌人、武器、部署物、拾取、死亡与升级。模式切换到交易、暂停或选卡后就停止战斗推进。


```gdscript
tick_spawns(dt)
terrain.prepare_path(player)
tick_beasts(dt)
if mode != "play":
	return
combat.tick(self, dt)
if mode != "play":
	return
tick_devices(dt)
tick_loot(dt)
for i in range(beasts.size() - 1, -1, -1):
	if beasts[i].hp <= 0.0:
		beasts.remove_at(i)
```

要添加第三种近战武器，可以在 [rules.gd](../../rules.gd) 增加基础表、绝技和两条专精，再在 [attack()](../../combat.gd#L51) 与 [cast()](../../combat.gd#L349) 里添加招式。选角界面和图集按当前五位猎人排版，也要一起调整。

## 2. 命中和成长

[nearest()](../../combat.gd#L35) 先按距离过滤，再检查视线。斧头用距离和点积判定扇面，骨枪通过投影和横向距离判定贯穿，骨箭用线段到目标的最近点防止高速穿过，陶罐计算落点，苔铃保存已经命中的目标。

[hit()](../../combat.gd#L179) 统一结算暴击、吸血、击杀与特性。吸血以真实扣除的生命为准，超额伤害不会产生额外回复。反弹和尸爆派生的二次伤害传入 `allows_traits = false`，避免递归引爆。个人伤害击杀才缩短绝技冷却。

[hurt_player()](../../game.gd#L417) 先减固定防御，再应用护甲和最终免伤。受到伤害后有 0.62 秒保护时间，避免同一帧被大量接触伤害击倒。


```gdscript
var armor := bonus("armor") + float(Rules.HEROES[hero].get("armor", 0.0))
var reduction := 100.0 / (100.0 + armor)
var taken := maxf(1.0, damage - bonus("defense")) * reduction * (1.0 - bonus("resist"))
hp = maxf(0.0, hp - taken)
invulnerable = 0.62
flash = 0.34
```

[on_kill()](../../game.gd#L648) 把经验留在击杀地点。[tick_loot()](../../game.gd#L682) 在进入拾取圈后锁定目标，即使玩家继续移动，经验也会追上来。


```gdscript
if distance < 76.0 * mult("pickup"):
	drop.latch = true
if drop.latch:
	drop.p = drop.p.move_toward(player, (270.0 + minf(distance, 240.0) * 2.2) * dt)
if drop.p.distance_squared_to(player) < 232.0:
	xp += drop.xp
	total_xp += drop.xp
	coins += drop.coins
```

[xp_required()](../../rules.gd#L98) 控制等级曲线。[open_level()](../../game.gd#L918) 只扣除当前门槛，多余经验保留。[draw()](../../offerings.gd#L60) 负责三选一。点击重掷只调用发牌函数，避免重复升级回血。[pick_bonus()](../../game.gd#L938) 在选择后检查是否还够再升一级。


```gdscript
static func xp_required(level: int) -> int:
	return roundi(36.0 * pow(1.164, level - 1) + 10.0 * (level - 1))
```

[branch_ratio()](../../rules.gd#L159) 是专精数值的唯一来源，卡片和战斗都读它。例如石斧裂地的初始倍率为 52%，每点专精强度再加 16 个百分点。普通卡提供 0.72 点，第一阶震波因此为 63.52% 面板伤害。第五阶把每三击一次改为每两击一次，并附带眩晕。

## 3. 为什么留缺口有效

[generate()](../../terrain.gd#L18) 在 59 × 43 个格子上生成障碍物，单格边长 42。营地由 23 段可破坏的木栅组成，内部留空，开口朝南。寻路先缓存天然障碍之外的邻格，再单独标记可变化的墙体。

[prepare_path()](../../terrain.gd#L122) 在玩家换格或木栅增减时，才从玩家所在格反向广度优先搜索。[next_cell()](../../terrain.gd#L136) 默认使用不可穿墙的距离表。找不到通路时，按需生成允许经过栅墙的第二张表，天然障碍仍不可走。


```gdscript
func next_cell(cell: Vector2i) -> Vector2i:
	if not inside(cell):
		return cell
	if distance[index(cell)] != UNREACHABLE:
		return lower_neighbor(cell, distance)
	if breach_distance.is_empty():
		breach_distance = flood(true)
	return lower_neighbor(cell, breach_distance)
```

第二张表只用于寻找破口，物理碰撞仍生效。[tick_beasts()](../../game.gd#L510) 发现下一个格子是木栅便停下啃咬，[remove_device()](../../game.gd#L812) 负责释放地块并标记距离表需要刷新。[line_blocker()](../../terrain.gd#L100) 沿射线逐格检查遮挡，同时供箭、毒刺、炮台和爆炸使用。

## 4. 交易和建造

[buy()](../../game.gd#L716) 只接受交易状态。选择一种支付渠道后，余额足够才扣款并放进背囊。[trade_price()](../../rules.gd#L141) 与商店按钮显示共用经验定价。已进入等级的经验不能被回退。


```gdscript
if pay_with_xp:
	var price := Rules.trade_price(kind, level)
	if xp < price:
		return false
	xp -= price
	xp_spent += price
else:
	if coins < data.coin:
		return false
	coins -= data.coin
	coins_spent += data.coin
loadout[kind] += 1
```

[build_error()](../../game.gd#L748) 在放置前检查库存、越界、障碍、终端、距离、承载和墙体碰撞。[place_device()](../../game.gd#L767) 通过检查后才扣库存并累计工艺。[tick_devices()](../../game.gd#L867) 使用独立计时器处理布雷、炮击、定身、击退和稻米成熟。火堆在 [fire_direction()](../../game.gd#L596) 中直接改变敌人移动方向。

[enhance()](../../game.gd#L823) 给同一格设施提升两次的空间。有限的承载约束铺设数量，代币既能扩建也能强化。经验抢建延迟个人专精，炮台击杀又不能缩短角色绝技冷却，这让不同选择之间有实际代价。

## 5. 预警、首领和画面

[tick()](../../hunt.gd#L30) 维护独立的波次计时器。[approach()](../../hunt.gd#L70) 从预报方向的扇区选取可站立位置。[tick_charge()](../../game.gd#L615) 先保存冲锋方向，蓄力期间不再更新。[draw_alert()](../../field_view.gd#L266) 用同一方向绘制路径、终点圆与倒计时弧。[stomp()](../../hunt.gd#L81) 用独立计时器控制角王踏地和狂怒，预警半径与结算共用 [stomp_radius()](../../hunt.gd#L116)。

### 战场与界面如何保持清晰

[_ready()](../../game.gd#L87) 把战场放进一个 640 × 360 的 `SubViewport`。它先把世界坐标缩小一半，因此边长 42 的营地格子占 21 个像素。随后用最近邻采样将纹理放大两倍，回到 1280 × 720。这样可以保留圆形预警、树叶和武器边缘的阶梯形轮廓。

```gdscript
field_pixels.canvas_transform = Transform2D.IDENTITY.scaled(Vector2(.5, .5))
field = FieldView.new()
field.world = self
field_pixels.add_child(field)
field_screen.centered = false
field_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
field_screen.scale = Vector2(2, 2)
field_screen.texture = field_pixels.get_texture()
add_child(field_screen)
```

[frame_field()](../../game.gd#L228) 将相机偏移对齐到两个逻辑像素，人物移动与命中计算仍保留小数。[pointer_cell()](../../game.gd#L224) 从根视口的鼠标位置减去相机偏移，得到与部署预览、拆除、强化共用的地图格。[draw_hud()](../../interface.gd#L272) 在放大后的战场上绘制角色头顶文字和数值，[writing()](../../ink.gd#L67) 使用 16 像素的整数倍字号。标题单独用 [wordmark()](../../interface.gd#L92) 绘制。

[forest.gdshader](../../art/forest.gdshader) 使用世界位置对林地纹理取样，加上营地、道路、夜色和局部光照。[field_view.gd](../../field_view.gd) 按脚底纵坐标排列场景物体，被树冠遮住时降低透明度。特效按剩余寿命控制透明度，既能显示冲击和方向，又不改变命中判定。

[ink.gd](../../ink.gd) 定义字体、描边、纹饰及按钮热区。[interface.gd](../../interface.gd) 把标题、背囊、商店、暂停和结算都绑定到同一份世界状态。[soundbook.gd](../../soundbook.gd) 只在图形模式下建立播放器，短音效复用七个声道。

## 6. 怎么验证

[规则回归测试](../../tests/nightwatch_smoke.gd) 会实际触发角色攻击、十条五阶专精、五个绝技、重掷、墙体寻路、八种设施、支付与强化、精英掉落、角王阶段、死亡和胜利。`--balance` 在同一个场景上按决策规则操作，`--seed` 指定地图。每条策略的时间上限为 555 秒。详见 [逐局结果](balance.csv)。

[图形交互测试](../../tests/visual_smoke.gd) 向 Godot 注入鼠标点击和键盘事件，验证战场分辨率、最近邻放大、选人、交易、购买、暂停、升级和返回标题。选址时还会对比预览格和炮台实际落点。后半段固定布置怪物与设施，专门检查遮挡和预警。截图保存至本地 `.godot/dusk-*.png`。
