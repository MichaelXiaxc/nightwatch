extends RefCounted

const Rules = preload("res://rules.gd")

# 每次只生成三个选项，重掷不会扣除第二次经验或重复升级回血。
static func available_stats(w) -> Array:
	var pool := []
	for entry in Rules.STATS:
		if w.bonus(entry[0]) < entry[5] - 0.001:
			pool.append(entry)
	return pool


static func stat_choice(w, entry: Array) -> Dictionary:
	var grade := Rules.rarity(w.level, w.upgrade_rolls)
	var value := minf(entry[3] * Rules.STRENGTH[grade], entry[5] - w.bonus(entry[0]))
	var amount := ("%.1f%%" % (value * 100.0)) if entry[4] == "%" else ("%.2f" % value).rstrip("0").rstrip(".")
	return {"type":"stat","key":entry[0],"name":entry[1],"desc":"%s +%s" % [entry[2], amount],"value":value,"grade":grade}


static func perk_choice(w, entry: Array) -> Dictionary:
	var grade := Rules.rarity(w.level, w.upgrade_rolls)
	var existing: float = w.perks.get(entry[0], 0.0)
	var value := minf(Rules.STRENGTH[grade], 4.5 - existing)
	var annotation: String
	match String(entry[0]):
		"bounce":
			annotation = "\n弹射威力 %.0f%% → %.0f%%" % [0.0 if existing <= 0.0 else (0.16 + 0.13 * existing) * 100, (0.16 + 0.13 * (existing + value)) * 100]
		"burst":
			annotation = "\n尸爆威力 %.0f%% → %.0f%%" % [0.0 if existing <= 0.0 else (0.17 + 0.12 * existing) * 100, (0.17 + 0.12 * (existing + value)) * 100]
		"trail":
			annotation = "\n每次灼烧造成 %.0f%% 伤害" % ((0.16 + 0.04 * (existing + value)) * 100)
		"harvest":
			annotation = "\n每击杀 %d 只猎物触发" % Rules.harvest_goal(existing + value)
		"relay":
			annotation = "\n每座炮台造成 %.0f%% 伤害" % ((0.45 + 0.18 * (existing + value)) * 100)
		_:
			annotation = "\n每 %.1f 秒发射" % (5.3 / (1.0 + 0.28 * (existing + value)))
	return {"type":"trait","key":entry[0],"name":entry[1],"desc":entry[2] + annotation,"value":value,"grade":grade}


static func branch_choice(w, path: int) -> Dictionary:
	var grade := Rules.rarity(w.level, w.upgrade_rolls)
	var entry: Array = Rules.HEROES[w.hero].branches[path]
	var value: float = Rules.STRENGTH[grade] * 0.72
	var description: String = entry[1]
	if w.branch_steps + 1 >= Rules.BRANCH_MAX:
		description = Rules.MASTERY[w.hero][path]
	description += "\n" + Rules.branch_effect(w.hero, path, w.branch_power + value)
	return {"type":"branch","key":path,"name":entry[0] + "  " + ["I", "II", "III", "IV", "V"][w.branch_steps],"desc":description,"value":value,"grade":grade}


static func has_tower(w) -> bool:
	for device in w.devices.values():
		if device.kind in [2, 3, 4, 5]:
			return true
	return false


static func draw(w) -> void:
	w.choices.clear()
	var stats_pool := available_stats(w)
	var traits_pool := []
	for entry in Rules.TRAITS:
		if entry[0] == "relay" and not has_tower(w):
			continue
		if w.perks.get(entry[0], 0.0) < 4.499:
			traits_pool.append(entry)
	if w.level >= 3 and w.branch < 0:
		w.choices.append(branch_choice(w, 0))
		w.choices.append(branch_choice(w, 1))
		if not stats_pool.is_empty():
			w.choices.append(stat_choice(w, stats_pool.pop_at(w.upgrade_rolls.randi_range(0, stats_pool.size() - 1))))
	elif w.branch >= 0 and w.branch_steps < Rules.BRANCH_MAX:
		w.choices.append(branch_choice(w, w.branch))
	if not stats_pool.is_empty() and w.choices.size() < 3:
		var useful: Array = stats_pool.filter(func(entry: Array) -> bool:
			return entry[0] in ["attack", "crit", "amp", "haste", "reach"] if w.level == 2 else true)
		var entry: Array = useful[w.upgrade_rolls.randi_range(0, useful.size() - 1)]
		w.choices.append(stat_choice(w, entry))
		stats_pool.erase(entry)
	if not traits_pool.is_empty() and w.choices.size() < 3:
		w.choices.append(perk_choice(w, traits_pool.pop_at(w.upgrade_rolls.randi_range(0, traits_pool.size() - 1))))
	while w.choices.size() < 3 and not stats_pool.is_empty():
		w.choices.append(stat_choice(w, stats_pool.pop_at(w.upgrade_rolls.randi_range(0, stats_pool.size() - 1))))
	while w.choices.size() < 3 and not traits_pool.is_empty():
		w.choices.append(perk_choice(w, traits_pool.pop_at(w.upgrade_rolls.randi_range(0, traits_pool.size() - 1))))
	var remedies := [
		{"type":"restore","key":"heal","name":"回气","desc":"回复 50% 最大生命。","value":0.5,"grade":0},
		{"type":"restore","key":"coins","name":"营火馈赠","desc":"获得 4 枚基建代币。","value":4,"grade":0},
		{"type":"restore","key":"mine","name":"随身绊火","desc":"背囊获得 1 枚地雷。","value":1,"grade":0}]
	while w.choices.size() < 3:
		w.choices.append(remedies.pop_front())
