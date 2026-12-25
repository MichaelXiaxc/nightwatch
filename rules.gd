extends RefCounted

const CELL := 42
const MAP := Vector2i(59, 43)
const CAMP := Vector2i(29, 21)
const TERMINAL := Vector2i(29, 22)
const NIGHT := 480.0
const BUILD_REACH := 345.0

const RARITIES := ["寻常", "精制", "稀有", "史诗", "传说"]
const RARITY_COLORS := [Color("#d6cfb7"), Color("#9dd68b"), Color("#87c9ef"), Color("#d5a4f3"), Color("#ffc477")]
const STRENGTH := [1.0, 1.35, 1.75, 2.25, 3.0]

const HEROES := [
	{"name":"石斧手","style":"近战 · 环扫","weapon":"崩石斧","damage":39.0,"period":0.90,"reach":123.0,"pace":217.0,"hp":140.0,"armor":32.0,"recover":1.1,"color":Color("#f4ac68"),"desc":"重甲迎敌，挥斧横扫半圈。近身击杀恢复生命。",
		"branches":[["裂地","每第三斧激起岩震，打击更远的兽群。"],["回风","第一斧后补一记身后回斩，适合在兽群之间穿行。"]]},
	{"name":"骨枪卫","style":"近战 · 贯刺","weapon":"白骨长枪","damage":31.0,"period":0.61,"reach":172.0,"pace":224.0,"hp":128.0,"armor":23.0,"recover":0.85,"color":Color("#e4d6a1"),"desc":"长枪直刺整列猎物。身披轻甲，近身击杀恢复生命。",
		"branches":[["双锋","主枪两侧各加一道斜刺，扫开侧翼。"],["穿阵","每贯穿一名敌人，后续枪伤提高并将猎物推开。"]]},
	{"name":"苇林猎手","style":"远程 · 穿透","weapon":"苇骨长弓","damage":22.0,"period":0.62,"reach":397.0,"pace":218.0,"hp":102.0,"color":Color("#b8d891"),"desc":"自动瞄准最近的猎物，骨箭可连续贯穿两个目标。",
		"branches":[["齐发","向两翼各追加一支穿透箭。"],["透甲","增加穿透次数，对岩背兽和角王增伤。"]]},
	{"name":"火陶祭司","style":"远程 · 爆裂","weapon":"火陶罐","damage":40.0,"period":1.29,"reach":306.0,"pace":207.0,"hp":110.0,"color":Color("#f4a58d"),"desc":"把火陶罐掷过栅墙，落地后烧穿聚在一起的兽群。",
		"branches":[["余烬","爆裂后留下火池，持续灼烧聚集的兽群。"],["碎陶","每罐再碎裂成两枚陶片，在两翼引发小型爆裂。"]]},
	{"name":"苔铃巫","style":"远程 · 跳链","weapon":"青铜苔铃","damage":25.0,"period":0.87,"reach":325.0,"pace":214.0,"hp":106.0,"color":Color("#9fdbce"),"desc":"共鸣在近邻之间跳跃，顺着兽群一路传递。",
		"branches":[["回响","增加共鸣可跳跃的目标数，减少每跳衰减。"],["缚灵","铃音重击第一只猎物，并短暂定身命中的兽群。"]]}
]

# 技能独立于普攻。时间是冷却秒数，伤害使用面板攻击力。
const SKILLS := [
	["撼地", 10.0, "震开周围兽群，眩晕 1.1 秒。", "向四周震击，造成 240% 伤害并击退。"],
	["列阵", 9.0, "向前刺出五道重枪，短暂免伤。", "瞄准最近的猎物，五道贯刺各造成 88% 伤害。"],
	["落羽", 11.0, "向兽群射出九支穿透箭，命中定身。", "九箭呈扇形齐射，各贯穿五只猎物，定身 1 秒。"],
	["火雨", 13.0, "朝目标和周围投下六罐燃烧弹。", "火罐可越墙，每罐造成 125% 伤害并留下火池。"],
	["止息", 12.0, "敲响苔铃，定住群兽并消除毒弹。", "净化周围投射物，震伤并定住猎物 2 秒。"]
]

const MASTERY := [
	["每两斧震地一次，震波击晕猎物。", "回斩扩为完整一圈，斩杀时回复生命。"],
	["斜刺增加至四道，向两翼展开。", "每道贯刺在最远目标处引发骨刺爆裂。"],
	["齐射增加至五箭。", "透甲箭沿原路返回，再次贯穿。"],
	["余烬燃烧时间延长，火池扩大。", "碎陶向四个方向飞散。"],
	["最后一次共鸣折回首个目标。", "被缚灵命中的猎物会震伤周围同伴。"]
]

const DIRECTIONS := ["北", "东北", "东", "东南", "南", "西南", "西", "西北"]
const WAVE_PERIOD := 60.0
const ENEMIES := [
	{"name":"苔鼠","hp":21.0,"speed":81.0,"damage":8.0,"xp":6,"radius":13.0,"color":Color("#b59166")},
	{"name":"刺獾","hp":20.0,"speed":154.0,"damage":9.0,"xp":8,"radius":12.0,"color":Color("#c37b57")},
	{"name":"岩背兽","hp":114.0,"speed":58.0,"damage":16.0,"xp":19,"radius":22.0,"color":Color("#899988")},
	{"name":"唾棘怪","hp":32.0,"speed":66.0,"damage":10.0,"xp":12,"radius":14.0,"color":Color("#b7bd70")},
	{"name":"赤鬃獠","hp":30.0,"speed":123.0,"damage":17.0,"xp":15,"radius":16.0,"color":Color("#df8062")},
	{"name":"暮山角王","hp":2850.0,"speed":97.0,"damage":25.0,"xp":110,"radius":33.0,"color":Color("#d5ad77")}
]

const BUILDS := [
	{"name":"木栅墙","short":"木栅","xp":18,"coin":2,"load":1,"hp":130.0,"radius":0.0,"period":0.0,"power":0.0,"color":Color("#c89e6f"),"desc":"占一格。围出窄口，封死道路后野兽会拆墙。"},
	{"name":"绊火地雷","short":"地雷","xp":27,"coin":3,"load":1,"hp":0.0,"radius":112.0,"period":5.0,"power":160.0,"color":Color("#dd9666"),"desc":"5 秒布防。触发后在 112 范围造成 160 伤害。"},
	{"name":"猎弩炮台","short":"猎弩","xp":55,"coin":6,"load":3,"hp":100.0,"radius":272.0,"period":0.72,"power":20.0,"color":Color("#dfc49b"),"desc":"射程 272，每 0.72 秒射击一只怪物，基础伤害 20。"},
	{"name":"火陶炮台","short":"陶炮","xp":78,"coin":8,"load":4,"hp":100.0,"radius":252.0,"period":2.3,"power":38.0,"color":Color("#e49773"),"desc":"射程 252，每 2.3 秒爆裂一次，基础伤害 38，溅射 88。"},
	{"name":"捕网发射器","short":"捕网","xp":43,"coin":5,"load":2,"hp":85.0,"radius":240.0,"period":3.2,"power":0.8,"color":Color("#b6cfa4"),"desc":"射程 240，每 3.2 秒投网，定住聚集的怪物 0.8 秒。"},
	{"name":"推击器","short":"推击","xp":43,"coin":5,"load":2,"hp":105.0,"radius":151.0,"period":2.7,"power":88.0,"color":Color("#e1be82"),"desc":"每 2.7 秒将半径 151 内的怪物推开 88 距离。"},
	{"name":"水稻田","short":"稻田","xp":36,"coin":4,"load":2,"hp":80.0,"radius":0.0,"period":11.0,"power":27.0,"color":Color("#b8ce75"),"desc":"每 11 秒生长一份稻米。拾取恢复 27 生命。"},
	{"name":"香柏火堆","short":"火堆","xp":42,"coin":5,"load":2,"hp":82.0,"radius":102.0,"period":0.0,"power":0.0,"color":Color("#ffa064"),"desc":"驱散附近普通追击者。蓄力后的冲撞与岩背兽可突破。"}
]

const STATS := [
	["attack","磨锋","攻击力",0.13,"%",1.60],
	["defense","硬革","防御",1.0,"",12.0],
	["hp","兽骨护符","生命上限",14.0,"",180.0],
	["crit","猎手直觉","暴击率",0.045,"%",0.65],
	["crit_damage","碎骨","暴击伤害",0.18,"%",2.60],
	["reach","长柄","攻击范围",0.11,"%",0.80],
	["pickup","苔光","拾取范围",0.20,"%",2.0],
	["regen","草药绷带","每秒生命恢复",0.35,"",6.0],
	["leech","血契","生命窃取",0.016,"%",0.14],
	["armor","叠甲","护甲",5.0,"",70.0],
	["resist","山灵庇护","最终免伤",0.04,"%",0.38],
	["amp","狩猎印记","最终增伤",0.075,"%",0.95],
	["haste","快手","攻击速度",0.11,"%",1.30],
	["speed","鹿步","移动速度",0.06,"%",0.45]
]

const TRAITS := [
	["bounce","回牙","主武器命中时，向附近另一名敌人弹射。"],
	["burst","菌爆","击杀后引爆尸体，爆炸可波及一群敌人。"],
	["thorn","刺种","定期发射一枚可贯穿猎物的毒刺。"],
	["trail","灰足","翻滚时在原地留下一片灼热的余烬。"],
	["harvest","引萤","累计击杀后，自动吸取远处散落的经验。"],
	["relay","引雷桩","施放绝技时，附近炮台立即装填并震击周围。"]
]

const PHASE_NAMES := ["暮色入林", "山群出穴", "长夜围猎", "角王来袭"]
const CRAFT_STEPS := [10, 24, 42]
const BRANCH_MAX := 5
const CRAFT_BONUS := 0.11
const SKILL_REFUND := 0.32

static func xp_required(level: int) -> int:
	return roundi(36.0 * pow(1.164, level - 1) + 10.0 * (level - 1))

static func rarity_weights(level: int) -> PackedFloat32Array:
	var progress := clampf((level - 1) / 23.0, 0.0, 1.0)
	return PackedFloat32Array([lerpf(60.0, 13.0, progress), lerpf(26.0, 27.0, progress),
		lerpf(10.0, 29.0, progress), lerpf(3.5, 22.0, progress), lerpf(0.5, 9.0, progress)])

static func rarity(level: int, rng: RandomNumberGenerator) -> int:
	var ticket := rng.randf_range(0.0, 100.0)
	var weights := rarity_weights(level)
	for i in weights.size():
		ticket -= weights[i]
		if ticket <= 0.0:
			return i
	return 4

static func phase(time: float) -> int:
	if time >= NIGHT:
		return 3
	if time >= 300.0:
		return 2
	return int(time >= 115.0)

static func enemy_kind(time: float, rng: RandomNumberGenerator) -> int:
	var roll := rng.randf()
	var weights := [
		0.28 * smoothstep(22.0, 73.0, time),
		0.20 * smoothstep(52.0, 119.0, time),
		0.17 * smoothstep(91.0, 156.0, time),
		0.15 * smoothstep(141.0, 217.0, time)]
	for i in range(weights.size() - 1, -1, -1):
		roll -= weights[i]
		if roll < 0.0:
			return i + 1
	return 0

static func enemy_growth(time: float) -> float:
	return 1.0 + 0.55 * (time / NIGHT) + 0.65 * pow(time / NIGHT, 2.0)

static func spawn_period(time: float) -> float:
	return lerpf(1.77, 0.58, pow(minf(time / NIGHT, 1.0), 0.78))

static func trade_price(kind: int, level: int) -> int:
	# 前六级保持起步价，随后仅经验标价增长，代币购买力保持不变。
	var scale := 1.0 + 0.1 * clampi(level - 6, 0, 18)
	return roundi(BUILDS[kind].xp * scale)


static func craft_rank(investment: int) -> int:
	var rank := 0
	for threshold in CRAFT_STEPS:
		rank += int(investment >= threshold)
	return rank


static func harvest_goal(value: float) -> int:
	return maxi(9, 27 - roundi(4.0 * value))


# 面板和实际伤害共用相同的成长公式。顺序与每位猎人的两条路线一致。
static func branch_ratio(role: int, path: int, rank: float) -> float:
	var index := role * 2 + path
	const START := [0.52, 0.43, 0.30, 0.12, 0.38, 0.26, 0.11, 0.31, 0.74, 1.12]
	const GAIN := [0.16, 0.14, 0.12, 0.065, 0.12, 0.16, 0.033, 0.09, 0.028, 0.115]
	var value: float = START[index] + GAIN[index] * rank
	return minf(.95, value) if index == 8 else value


static func branch_effect(role: int, path: int, rank: float) -> String:
	const EXPLAIN := ["震波伤害", "回斩伤害", "斜刺伤害", "每贯穿一只增伤", "侧箭伤害",
		"对重型猎物增伤", "每次灼烧伤害", "碎陶伤害", "每跳保留伤害", "首击伤害"]
	var label: String = EXPLAIN[role * 2 + path]
	return "%s %.0f%%" % [label, branch_ratio(role, path, rank) * 100.0]
