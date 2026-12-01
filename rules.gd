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
	{"name":"石斧手","style":"近战 · 环扫","weapon":"崩石斧","damage":39.0,"period":0.90,"reach":123.0,"pace":217.0,"hp":140.0,"armor":32.0,"recover":1.1,"color":Color("#f4ac68"),"desc":"挥斧横扫前方半圈。重护甲扛住近身压力，亲手击杀可回复生命。",
		"branches":[["裂地","每第三斧激起岩震，打击更远的兽群。"],["回风","第一斧后补一记身后回斩，适合在兽群之间穿行。"]]},
	{"name":"骨枪卫","style":"近战 · 贯刺","weapon":"白骨长枪","damage":31.0,"period":0.61,"reach":172.0,"pace":224.0,"hp":128.0,"armor":23.0,"recover":0.85,"color":Color("#e4d6a1"),"desc":"沿直线刺穿兽群，猎物排成一列时更有效。带轻护甲，亲手击杀可回命。",
		"branches":[["双锋","主枪两侧各加一道斜刺，扫开侧翼。"],["穿阵","每贯穿一名敌人，后续枪伤提高并将猎物推开。"]]},
	{"name":"苇林猎手","style":"远程 · 穿透","weapon":"苇骨长弓","damage":22.0,"period":0.62,"reach":397.0,"pace":218.0,"hp":102.0,"color":Color("#b8d891"),"desc":"瞄准最近的猎物，射出可穿透两只怪物的骨箭。",
		"branches":[["齐发","向两翼追加骨箭，拦下分散接近的猎物。"],["透甲","主箭增加穿透次数，对厚甲与巨兽造成额外伤害。"]]},
	{"name":"火陶祭司","style":"远程 · 爆裂","weapon":"火陶罐","damage":40.0,"period":1.29,"reach":306.0,"pace":207.0,"hp":110.0,"color":Color("#f4a58d"),"desc":"把火陶罐掷过栅墙，落地后烧穿聚在一起的兽群。",
		"branches":[["余烬","爆裂后留下火池，持续灼烧聚集的兽群。"],["碎陶","每罐再碎裂成两枚陶片，在两翼引发小型爆裂。"]]},
	{"name":"苔铃巫","style":"远程 · 跳链","weapon":"青铜苔铃","damage":25.0,"period":0.87,"reach":325.0,"pace":214.0,"hp":106.0,"color":Color("#9fdbce"),"desc":"共鸣在近邻之间跳跃，顺着兽群一路传递。",
		"branches":[["回响","增加共鸣可跳跃的目标数，减少每跳衰减。"],["缚灵","铃音重击第一只猎物，并短暂定身命中的兽群。"]]}
]

const ENEMIES := [
	{"name":"苔鼠","hp":21.0,"speed":81.0,"damage":8.0,"xp":6,"radius":13.0,"color":Color("#b59166")},
	{"name":"刺獾","hp":20.0,"speed":154.0,"damage":9.0,"xp":8,"radius":12.0,"color":Color("#c37b57")},
	{"name":"岩背兽","hp":114.0,"speed":58.0,"damage":16.0,"xp":19,"radius":22.0,"color":Color("#899988")},
	{"name":"唾棘怪","hp":32.0,"speed":66.0,"damage":10.0,"xp":12,"radius":14.0,"color":Color("#b7bd70")},
	{"name":"赤鬃獠","hp":30.0,"speed":123.0,"damage":17.0,"xp":15,"radius":16.0,"color":Color("#df8062")},
	{"name":"暮山角王","hp":2110.0,"speed":97.0,"damage":25.0,"xp":110,"radius":33.0,"color":Color("#d5ad77")}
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
	["thorn","刺种","每隔数秒自动对附近敌人发射一枚刺种。"]
]

const PHASE_NAMES := ["暮色入林", "山群出穴", "长夜围猎", "角王来袭"]
const CRAFT_STEPS := [10, 24, 42]
const BRANCH_MAX := 5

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
	return 1.0 + 0.48 * (time / NIGHT) + 0.48 * pow(time / NIGHT, 2.0)

static func spawn_period(time: float) -> float:
	return maxf(0.68, 2.65 - 1.95 * pow(minf(time / NIGHT, 1.0), 0.69))

static func craft_rank(investment: int) -> int:
	var rank := 0
	for threshold in CRAFT_STEPS:
		rank += int(investment >= threshold)
	return rank
