extends RefCounted
## 符文圣殿（Sanctum of Runes）核心数据表 — 全简体中文暗黑神话风：
## 6 大元素符文与图腾、4 位可解锁英雄、8 主动神技 + 8 被动圣物 + 8 神话超武进化、
## 20 件规则遗物、3 章节敌人与多阶段 Boss、4 组神谕事件、10 项圣殿永久升级与 6 项里程碑。

const GAME_TITLE := "符文圣殿"
const GEM_COUNT := 6

enum Gem { CRIMSON = 0, AZURE = 1, JADE = 2, GOLD = 3, VIOLET = 4, PEARL = 5 }

const GEMS: Array[Dictionary] = [
	{
		"id": Gem.CRIMSON, "key": "crimson", "name": "赤焰红晶",
		"role": "斩击", "totem": "战神图腾", "totem_desc": "召唤陨石轰击全体敌人，并引爆棋盘上的赤焰宝石。",
		"color": Color("#e63946"), "glow": Color("#ff6b6b"), "ink": Color("#4a0e17"),
		"texture": "res://assets/sanctum/art/gems/gem_crimson.webp"
	},
	{
		"id": Gem.AZURE, "key": "azure", "name": "月华蓝晶",
		"role": "护盾", "totem": "月神图腾", "totem_desc": "获得高额护盾与反伤，并令全体敌人行动延后 1 步。",
		"color": Color("#38bdf8"), "glow": Color("#7dd3fc"), "ink": Color("#0b2c44"),
		"texture": "res://assets/sanctum/art/gems/gem_azure.webp"
	},
	{
		"id": Gem.JADE, "key": "jade", "name": "冥毒翠晶",
		"role": "剧毒", "totem": "冥巫图腾", "totem_desc": "引爆全体敌人身上的剧毒层数，造成连锁爆发伤害！",
		"color": Color("#2dd4bf"), "glow": Color("#5eead4"), "ink": Color("#0b3b34"),
		"texture": "res://assets/sanctum/art/gems/gem_jade.webp"
	},
	{
		"id": Gem.GOLD, "key": "gold", "name": "曜金日石",
		"role": "星金", "totem": "太阳图腾", "totem_desc": "倾泻大量经验与金币，并在棋盘锻造符文炸弹。",
		"color": Color("#f59e0b"), "glow": Color("#fcd34d"), "ink": Color("#4d2c05"),
		"texture": "res://assets/sanctum/art/gems/gem_gold.webp"
	},
	{
		"id": Gem.VIOLET, "key": "violet", "name": "虚空紫晶",
		"role": "秘雷", "totem": "夜神图腾", "totem_desc": "释放全屏连锁秘雷并施加易伤，同时大幅充能狂热槽。",
		"color": Color("#a855f7"), "glow": Color("#d8b4fe"), "ink": Color("#2e1055"),
		"texture": "res://assets/sanctum/art/gems/gem_violet.webp"
	},
	{
		"id": Gem.PEARL, "key": "pearl", "name": "圣杯绯珠",
		"role": "复苏", "totem": "生命图腾", "totem_desc": "回复生命并净化棋盘上所有的石锁与诅咒宝石。",
		"color": Color("#fb7185"), "glow": Color("#fecdd3"), "ink": Color("#4c1220"),
		"texture": "res://assets/sanctum/art/gems/gem_pearl.webp"
	},
]

const HEROES: Array[Dictionary] = [
	{
		"id": "nyx_ranger", "name": "维克斯 · 暗影游侠", "title": "双刃突袭与狂热连斩",
		"hp": 80, "starting_weapon": "crimson_daggers", "starting_relic": "blood_compass",
		"unlock_cost": 0, "unlock_hint": "初始解锁。",
		"accent": Color("#e63946"),
		"portrait": "res://assets/sanctum/art/portraits/hero_nyx_ranger.webp",
		"gem_weights": [1.22, 1.0, 1.0, 1.0, 1.0, 0.9]
	},
	{
		"id": "pyre_witch", "name": "莫拉 · 冥咒织巫", "title": "叠毒爆发与秘法过载",
		"hp": 72, "starting_weapon": "serpent_hex", "starting_relic": "witch_chalice",
		"unlock_cost": 60, "unlock_hint": "消耗 60 星辰碎片，或通关第一章解锁。",
		"accent": Color("#2dd4bf"),
		"portrait": "res://assets/sanctum/art/portraits/hero_pyre_witch.webp",
		"gem_weights": [0.95, 0.95, 1.32, 1.0, 1.15, 0.9]
	},
	{
		"id": "moon_warden", "name": "塞勒涅之盾 · 月卫", "title": "坚不可摧的护盾反伤流",
		"hp": 96, "starting_weapon": "lunar_aegis", "starting_relic": "mirror_bulwark",
		"unlock_cost": 120, "unlock_hint": "消耗 120 星辰碎片，或首次合成超武解锁。",
		"accent": Color("#38bdf8"),
		"portrait": "res://assets/sanctum/art/portraits/hero_moon_warden.webp",
		"gem_weights": [0.95, 1.35, 0.95, 1.0, 1.0, 1.05]
	},
	{
		"id": "solar_berserker", "name": "索拉里斯 · 破日狂战", "title": "高危高频狂热处决者",
		"hp": 88, "starting_weapon": "solar_cleaver", "starting_relic": "frenzy_core",
		"unlock_cost": 200, "unlock_hint": "消耗 200 星辰碎片，或通关第三章解锁。",
		"accent": Color("#f59e0b"),
		"portrait": "res://assets/sanctum/art/portraits/hero_solar_berserker.webp",
		"gem_weights": [1.28, 0.85, 0.95, 1.25, 1.05, 0.82]
	},
]

# 8 个吸血鬼幸存者式主动神技（Lv1..Lv5）+ Lv6 神话超武进化
const WEAPONS: Array[Dictionary] = [
	{
		"id": "crimson_daggers", "name": "赤焰飞刃", "trigger_gem": Gem.CRIMSON,
		"evo_passive": "prism_split", "evo_id": "evo_thousand_blades",
		"evo_name": "冥火千刃狱",
		"desc": "消除赤焰宝石时，向前排敌人投掷追踪黑曜飞刃。",
		"evo_desc": "每次赤焰消除化作覆盖全场的猩红剑雨，并额外引爆棋盘赤焰宝石！",
		"base_power": 11, "per_level": 6, "color": Color("#ff5964")
	},
	{
		"id": "lunar_aegis", "name": "新月神盾", "trigger_gem": Gem.AZURE,
		"evo_passive": "iron_thorns", "evo_id": "evo_eclipse_bastion",
		"evo_name": "月蚀天壁",
		"desc": "消除月华宝石时，叠加额外护盾并挥出月牙反击斩。",
		"evo_desc": "月华护盾翻倍，100% 反射格挡伤害，并冻结延缓全体敌人行动！",
		"base_power": 9, "per_level": 5, "color": Color("#38bdf8")
	},
	{
		"id": "serpent_hex", "name": "蝰蛇冥咒", "trigger_gem": Gem.JADE,
		"evo_passive": "blight_vial", "evo_id": "evo_hydra_plague",
		"evo_name": "九头蛇瘟疫",
		"desc": "消除冥毒宝石时，施加可无限叠加的致命剧毒，每次出手触发。",
		"evo_desc": "击杀敌人时剩余剧毒传染全场，每次冥毒消除直接双倍引爆！",
		"base_power": 6, "per_level": 4, "color": Color("#2dd4bf")
	},
	{
		"id": "void_lightning", "name": "星穹秘雷", "trigger_gem": Gem.VIOLET,
		"evo_passive": "storm_capacitor", "evo_id": "evo_tempest_wrath",
		"evo_name": "宙斯神罚风暴",
		"desc": "消除虚空宝石时，释放贯穿敌阵的连锁闪电并施加易伤。",
		"evo_desc": "全屏紫色神雷双重轰击所有敌人，并立刻充能 +25% 狂热槽！",
		"base_power": 10, "per_level": 6, "color": Color("#c084fc")
	},
	{
		"id": "solar_cleaver", "name": "破日重斩", "trigger_gem": Gem.GOLD,
		"evo_passive": "gilded_greed", "evo_id": "evo_midas_supernova",
		"evo_name": "迈达斯超新星",
		"desc": "消除曜金宝石时，挥出随当前金币数量成长的金色冲击波。",
		"evo_desc": "曜金消除化为毁灭性全屏暴击，并额外掉落经验与星辰碎片！",
		"base_power": 10, "per_level": 6, "color": Color("#fbbf24")
	},
	{
		"id": "blood_chalice", "name": "猩红圣环", "trigger_gem": Gem.PEARL,
		"evo_passive": "vital_heart", "evo_id": "evo_immortal_bloom",
		"evo_name": "不朽血莲绽放",
		"desc": "消除绯珠宝石时回复生命，并向敌人发射猩红光矢。",
		"evo_desc": "溢出治疗直接转化为护盾，并释放双倍范围的圣光爆破！",
		"base_power": 9, "per_level": 5, "color": Color("#fb7185")
	},
	{
		"id": "chain_meteor", "name": "连消陨星", "trigger_gem": -1,
		"evo_passive": "frenzy_furnace", "evo_id": "evo_apocalypse_rain",
		"evo_name": "天启星陨风暴",
		"desc": "触发 2 次以上连消时，向目标敌人砸下炽热陨石。",
		"evo_desc": "每次连消皆召唤覆盖全场的末日陨星雨，伤害暴涨！",
		"base_power": 14, "per_level": 8, "color": Color("#fb923c")
	},
	{
		"id": "rune_bomb_mortar", "name": "符文攻城炮", "trigger_gem": -2,
		"evo_passive": "crit_oculus", "evo_id": "evo_oblivion_cannon",
		"evo_name": "湮灭巨炮",
		"desc": "生成或引爆任意特殊符石（闪电/炸弹/棱镜）时发射爆破炮弹。",
		"evo_desc": "特殊符石造成毁灭性群体爆伤，并免费在棋盘生成闪电符石！",
		"base_power": 18, "per_level": 9, "color": Color("#f43f5e")
	},
]

# 8 个被动圣物（Lv1..Lv5），与 8 主动神技一一配对进化
const PASSIVES: Array[Dictionary] = [
	{"id": "prism_split", "name": "棱镜折光", "desc": "每级斩击伤害 +16%，并增加飞刃数量。", "stat": "strike_mult", "per_level": 0.16, "pairs_with": "crimson_daggers", "color": Color("#ff6b6b")},
	{"id": "iron_thorns", "name": "黑曜荆棘", "desc": "每级护盾获取 +20%，受击时反弹 +4 点伤害。", "stat": "ward_mult", "per_level": 0.20, "pairs_with": "lunar_aegis", "color": Color("#38bdf8")},
	{"id": "blight_vial", "name": "疫毒双耳瓶", "desc": "每级剧毒威力 +22%，并额外附加 +1 层剧毒。", "stat": "venom_mult", "per_level": 0.22, "pairs_with": "serpent_hex", "color": Color("#2dd4bf")},
	{"id": "storm_capacitor", "name": "以太雷圈", "desc": "每级秘法与六色图腾威力 +20%。", "stat": "totem_mult", "per_level": 0.20, "pairs_with": "void_lightning", "color": Color("#c084fc")},
	{"id": "gilded_greed", "name": "贪婪金印", "desc": "每级经验宝石与金币收益 +25%。", "stat": "xp_gold_mult", "per_level": 0.25, "pairs_with": "solar_cleaver", "color": Color("#fbbf24")},
	{"id": "vital_heart", "name": "神酒之心", "desc": "每级最大生命 +15，且治疗效果 +25%。", "stat": "max_hp_bonus", "per_level": 15.0, "pairs_with": "blood_chalice", "color": Color("#fb7185")},
	{"id": "frenzy_furnace", "name": "狂热熔炉", "desc": "每级狂热充能速度 +22%，狂热免费回合 +1（最多 +2）。", "stat": "frenzy_mult", "per_level": 0.22, "pairs_with": "chain_meteor", "color": Color("#fb923c")},
	{"id": "crit_oculus", "name": "命运魔瞳", "desc": "每级暴击率 +10%，暴击伤害 +18%。", "stat": "crit_chance", "per_level": 0.10, "pairs_with": "rune_bomb_mortar", "color": Color("#f43f5e")},
]

# 20 件杀戮尖塔 2 式规则改写遗物
const RELICS: Array[Dictionary] = [
	{"id": "blood_compass", "name": "血腥罗盘", "rarity": "starter", "unlocked_default": true, "desc": "每场战斗首次消除赤焰宝石时，额外触发 15 点伏击斩杀。"},
	{"id": "witch_chalice", "name": "冥巫圣杯", "rarity": "starter", "unlocked_default": true, "desc": "每场战斗开局即对所有敌人施加 4 层剧毒。"},
	{"id": "mirror_bulwark", "name": "镜面壁垒", "rarity": "starter", "unlocked_default": true, "desc": "每场战斗开局自带 14 点月光护盾。"},
	{"id": "frenzy_core", "name": "狂热核心", "rarity": "starter", "unlocked_default": true, "desc": "每场战斗开局即拥有 40% 狂热能量。"},
	{"id": "obsidian_fang", "name": "黑曜尖牙", "rarity": "common", "unlocked_default": true, "desc": "所有 4 消及以上的消除伤害提升 +30%。"},
	{"id": "lunar_hourglass", "name": "月光沙漏", "rarity": "common", "unlocked_default": true, "desc": "所有敌人开局首次意图倒计时延迟 +1 步。"},
	{"id": "golden_scarab", "name": "黄金圣甲虫", "rarity": "common", "unlocked_default": true, "desc": "每次战斗胜利额外获得 +20 金币。"},
	{"id": "soul_magnet", "name": "灵魂磁石", "rarity": "common", "unlocked_default": true, "desc": "局内升级所需经验值永久降低 15%。"},
	{"id": "venom_crown", "name": "蛇王之冠", "rarity": "uncommon", "unlocked_default": true, "desc": "Boss 身上的剧毒层数每回合不再衰减。"},
	{"id": "totem_resonator", "name": "图腾共鸣石", "rarity": "uncommon", "unlocked_default": true, "desc": "图腾威力提升 +35%，且每次触发额外充能 +15% 狂热。"},
	{"id": "vampiric_sigil", "name": "嗜血印记", "rarity": "uncommon", "unlocked_default": true, "desc": "每击杀一名敌人回复 5 点生命。"},
	{"id": "lightning_rod", "name": "引雷法杖", "rarity": "uncommon", "unlocked_default": true, "desc": "每进行 5 次有效消除，免费在棋盘锻造 1 颗闪电符石。"},
	{"id": "cracked_aegis", "name": "残破神盾", "rarity": "uncommon", "unlocked_default": false, "unlock_milestone": "act1_clear", "desc": "敌方攻击后保留 50% 未消耗完的护盾。"},
	{"id": "eclipse_lens", "name": "日蚀透镜", "rarity": "rare", "unlocked_default": true, "desc": "每次暴击附加 1 层易伤，并充能 +10% 狂热。"},
	{"id": "alchemist_prism", "name": "炼金棱镜", "rarity": "rare", "unlocked_default": false, "unlock_milestone": "combo_6", "desc": "直线五消时一次锻造两颗变色棱镜！"},
	{"id": "phoenix_ash", "name": "凤凰余烬", "rarity": "rare", "unlocked_default": false, "unlock_milestone": "first_evo", "desc": "每局一次：受到致命伤害时以 40% 血量复活并立刻进入狂热！"},
	{"id": "reaper_scythe", "name": "死神镰刀", "rarity": "rare", "unlocked_default": false, "unlock_milestone": "elites_3", "desc": "直接处决生命值低于 18% 的非 Boss 敌人。"},
	{"id": "chronos_dice", "name": "时间骰子", "rarity": "rare", "unlocked_default": true, "desc": "本局额外获得 +2 次升级重随次数。"},
	{"id": "midas_idol", "name": "迈达斯神像", "rarity": "boss", "unlocked_default": false, "unlock_milestone": "act2_clear", "desc": "每持有 10 金币，全体伤害永久提升 +1%。"},
	{"id": "void_heart", "name": "夜神之心", "rarity": "boss", "unlocked_default": false, "unlock_milestone": "act3_clear", "desc": "每场战斗开局随机预热一座元素图腾（再消一次即引爆）。"},
]

# 3 大神话章节
const ACTS: Array[Dictionary] = [
	{
		"index": 1, "id": "act1", "name": "第一章 · 幽冥裂隙",
		"backdrop": "res://assets/sanctum/art/backdrops/bg_ashen_threshold.webp",
		"accent": Color("#e63946"),
		"enemies": ["ash_shade", "ember_hound", "obsidian_acolyte"],
		"elites": ["iron_sentinel"],
		"boss": "boss_bone_warden"
	},
	{
		"index": 2, "id": "act2", "name": "第二章 · 星陨神庙",
		"backdrop": "res://assets/sanctum/art/backdrops/bg_sunken_ziggurat.webp",
		"accent": Color("#2dd4bf"),
		"enemies": ["venom_serpent", "obsidian_golem", "hex_cantor"],
		"elites": ["ziggurat_colossus"],
		"boss": "boss_eclipse_priest"
	},
	{
		"index": 3, "id": "act3", "name": "第三章 · 永夜王座",
		"backdrop": "res://assets/sanctum/art/backdrops/bg_obsidian_sanctum.webp",
		"accent": Color("#a855f7"),
		"enemies": ["void_reaper", "obsidian_golem", "venom_serpent"],
		"elites": ["abyssal_warden"],
		"boss": "boss_eclipse_archon"
	},
]

const ENEMIES: Dictionary = {
	"ash_shade": {
		"id": "ash_shade", "name": "灰烬幽魂", "hp": 112, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_ash_shade.webp",
		"xp": 24, "gold": 16,
		"pattern": [
			{"type": "attack", "value": 12, "steps": 2, "label": "斩击 12"},
			{"type": "curse_board", "value": 2, "steps": 2, "label": "厄运咒 2"},
			{"type": "attack", "value": 16, "steps": 2, "label": "收割 16"}
		]
	},
	"ember_hound": {
		"id": "ember_hound", "name": "余烬怨灵", "hp": 100, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_ash_shade.webp",
		"tint": Color("#ff9f68"),
		"xp": 22, "gold": 15,
		"pattern": [
			{"type": "multi_attack", "value": 7, "hits": 2, "steps": 2, "label": "撕咬 7×2"},
			{"type": "attack", "value": 16, "steps": 2, "label": "扑击 16"}
		]
	},
	"obsidian_acolyte": {
		"id": "obsidian_acolyte", "name": "符文侍僧", "hp": 132, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_obsidian_golem.webp",
		"tint": Color("#9ec5fe"),
		"xp": 26, "gold": 18,
		"pattern": [
			{"type": "ward_attack", "value": 12, "ward": 26, "steps": 2, "label": "盾击 12"},
			{"type": "lock_board", "value": 3, "steps": 2, "label": "石锁 3 块"},
			{"type": "attack", "value": 17, "steps": 2, "label": "黑曜重击 17"}
		]
	},
	"iron_sentinel": {
		"id": "iron_sentinel", "name": "青铜处刑官", "hp": 490, "start_ward": 54, "tier": "elite",
		"portrait": "res://assets/sanctum/art/enemies/enemy_obsidian_golem.webp",
		"tint": Color("#f5b971"),
		"xp": 74, "gold": 48,
		"pattern": [
			{"type": "charge_attack", "value": 40, "break_hp": 135, "steps": 3, "label": "蓄力断头 40"},
			{"type": "lock_board", "value": 3, "steps": 2, "label": "石锁 3 块"},
			{"type": "ward_attack", "value": 21, "ward": 52, "steps": 2, "label": "壁垒重击 21"}
		]
	},
	"boss_bone_warden": {
		"id": "boss_bone_warden", "name": "卡洛斯 · 骸骨守门人", "hp": 960, "start_ward": 75, "tier": "boss",
		"portrait": "res://assets/sanctum/art/enemies/boss_bone_warden.webp",
		"xp": 135, "gold": 95, "shards": 28,
		"pattern": [
			{"type": "attack", "value": 25, "steps": 2, "label": "战戟重劈 25"},
			{"type": "charge_attack", "value": 46, "break_hp": 185, "steps": 3, "label": "蓄力灭斩 46"},
			{"type": "curse_board", "value": 3, "steps": 2, "label": "厄运诅咒 3"},
			{"type": "multi_attack", "value": 16, "hits": 2, "steps": 2, "label": "魂火连斩 16×2"},
			{"type": "ward_attack", "value": 28, "ward": 78, "steps": 2, "label": "骸骨牢笼 28"}
		]
	},
	"venom_serpent": {
		"id": "venom_serpent", "name": "九头毒蛇", "hp": 300, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_venom_serpent.webp",
		"xp": 42, "gold": 25,
		"pattern": [
			{"type": "curse_board", "value": 2, "steps": 2, "label": "毒爆咒 2"},
			{"type": "multi_attack", "value": 15, "hits": 2, "steps": 2, "label": "毒牙 15×2"},
			{"type": "attack", "value": 28, "steps": 2, "label": "绞杀 28"}
		]
	},
	"obsidian_golem": {
		"id": "obsidian_golem", "name": "黑曜魔像", "hp": 365, "start_ward": 44, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_obsidian_golem.webp",
		"xp": 46, "gold": 28,
		"pattern": [
			{"type": "ward_attack", "value": 24, "ward": 65, "steps": 2, "label": "粉碎 24"},
			{"type": "lock_board", "value": 4, "steps": 2, "label": "石化 4 块"},
			{"type": "attack", "value": 31, "steps": 2, "label": "地裂 31"}
		]
	},
	"hex_cantor": {
		"id": "hex_cantor", "name": "日蚀吟咒师", "hp": 280, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_ash_shade.webp",
		"tint": Color("#c084fc"),
		"xp": 44, "gold": 26,
		"pattern": [
			{"type": "curse_board", "value": 3, "steps": 2, "label": "厄运印 3"},
			{"type": "attack", "value": 26, "steps": 2, "label": "咒矢 26"},
			{"type": "multi_attack", "value": 14, "hits": 2, "steps": 2, "label": "蚀魂 14×2"}
		]
	},
	"ziggurat_colossus": {
		"id": "ziggurat_colossus", "name": "神庙巨像", "hp": 1060, "start_ward": 105, "tier": "elite",
		"portrait": "res://assets/sanctum/art/enemies/enemy_obsidian_golem.webp",
		"tint": Color("#2dd4bf"),
		"xp": 105, "gold": 65,
		"pattern": [
			{"type": "charge_attack", "value": 58, "break_hp": 265, "steps": 3, "label": "蓄力震地 58"},
			{"type": "lock_board", "value": 4, "steps": 2, "label": "石碑封印 4"},
			{"type": "multi_attack", "value": 20, "hits": 2, "steps": 2, "label": "重拳 20×2"},
			{"type": "ward_attack", "value": 30, "ward": 90, "steps": 2, "label": "巨岩护壁 30"}
		]
	},
	"boss_eclipse_priest": {
		"id": "boss_eclipse_priest", "name": "索林 · 日蚀大祭司", "hp": 2050, "start_ward": 140, "tier": "boss",
		"portrait": "res://assets/sanctum/art/enemies/enemy_venom_serpent.webp",
		"tint": Color("#fcd34d"),
		"xp": 180, "gold": 125, "shards": 42,
		"pattern": [
			{"type": "curse_board", "value": 4, "steps": 2, "label": "日蚀厄运 4"},
			{"type": "charge_attack", "value": 66, "break_hp": 360, "steps": 3, "label": "蓄力日冕 66"},
			{"type": "multi_attack", "value": 22, "hits": 2, "steps": 2, "label": "烈阳鞭挞 22×2"},
			{"type": "ward_attack", "value": 35, "ward": 120, "steps": 2, "label": "圣盾打击 35"}
		]
	},
	"void_reaper": {
		"id": "void_reaper", "name": "虚空收割者", "hp": 720, "start_ward": 68, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_ash_shade.webp",
		"tint": Color("#d8b4fe"),
		"xp": 64, "gold": 36,
		"pattern": [
			{"type": "multi_attack", "value": 21, "hits": 2, "steps": 2, "label": "虚空镰 21×2"},
			{"type": "curse_board", "value": 3, "steps": 2, "label": "裂隙爆咒 3"},
			{"type": "attack", "value": 40, "steps": 2, "label": "斩首 40"}
		]
	},
	"abyssal_warden": {
		"id": "abyssal_warden", "name": "深渊裁决者", "hp": 1950, "start_ward": 165, "tier": "elite",
		"portrait": "res://assets/sanctum/art/enemies/boss_bone_warden.webp",
		"tint": Color("#c084fc"),
		"xp": 140, "gold": 85,
		"pattern": [
			{"type": "charge_attack", "value": 72, "break_hp": 460, "steps": 3, "label": "蓄力裁决 72"},
			{"type": "lock_board", "value": 5, "steps": 2, "label": "虚空锁 5"},
			{"type": "multi_attack", "value": 25, "hits": 2, "steps": 2, "label": "毁灭连斩 25×2"},
			{"type": "ward_attack", "value": 39, "ward": 135, "steps": 2, "label": "深渊壁垒 39"}
		]
	},
	"boss_eclipse_archon": {
		"id": "boss_eclipse_archon", "name": "尼克斯-索尔 · 日蚀执政官", "hp": 3750, "start_ward": 220, "tier": "boss",
		"portrait": "res://assets/sanctum/art/enemies/boss_eclipse_archon.webp",
		"tint": Color("#ffffff"),
		"xp": 260, "gold": 180, "shards": 75,
		"pattern": [
			{"type": "multi_attack", "value": 26, "hits": 2, "steps": 2, "label": "裂星双斩 26×2"},
			{"type": "charge_attack", "value": 84, "break_hp": 620, "steps": 3, "label": "蓄力新星 84"},
			{"type": "curse_board", "value": 4, "steps": 2, "label": "奇点厄运 4"},
			{"type": "ward_attack", "value": 44, "ward": 170, "steps": 2, "label": "日蚀天盾 44"}
		]
	},
}

# 暗黑神谕事件
const EVENTS: Array[Dictionary] = [
	{
		"id": "blood_altar", "title": "熔岩誓约祭坛",
		"text": "一只裂纹斑驳的黑曜石钵流淌着猩红星辉，古老铭文索要代价以赐予神力。",
		"choices": [
			{"label": "献祭 16 点生命 — 获得一件随机遗物", "action": "hp_for_relic", "cost": 16},
			{"label": "献上 45 金币 — 随机强化一项主动神技", "action": "gold_for_upgrade", "cost": 45},
			{"label": "转身离去，静养回复 +12 生命", "action": "heal", "value": 12}
		]
	},
	{
		"id": "whispering_ziggurat", "title": "低语阶梯神庙",
		"text": "迷雾中六座石雕图腾微光闪烁，你可在暗影合拢前唤醒其中一道赐福。",
		"choices": [
			{"label": "唤醒太阳神 — 获得 +75 金币与 +10 星辰碎片", "action": "grant_wealth", "gold": 75, "shards": 10},
			{"label": "唤醒夜神 — 立刻触发一次升级三选一！", "action": "free_draft"},
			{"label": "饮下月泉 — 回复 40% 最大生命", "action": "heal_pct", "value": 0.40}
		]
	},
	{
		"id": "forgotten_forge", "title": "赫菲斯托斯遗忘熔炉",
		"text": "刻满神话符文的铁砧下余烬犹存，锻锤正等待果敢的一击。",
		"choices": [
			{"label": "淬炼武器 — 随机一项主动神技 +1 级", "action": "upgrade_top_weapon"},
			{"label": "淬炼圣物 — 随机一项被动圣物 +1 级", "action": "upgrade_passive"},
			{"label": "搜刮神铁 — 获得 +55 金币与 +8 最大生命", "action": "salvage", "gold": 55, "hp": 8}
		]
	},
	{
		"id": "charon_gamble", "title": "冥河摆渡人的赌约",
		"text": "披袍身影在倒塌的方尖碑上摇晃骨骰：「凡人，赌上金币，还是领一点微薄怜悯？」",
		"choices": [
			{"label": "押注 40 金币 — 赢取遗物 + 25 星辰碎片", "action": "gold_for_relic_shards", "cost": 40, "shards": 25},
			{"label": "收下怜悯 — 回复 25 生命并获得 +25 金币", "action": "heal_and_gold", "heal": 25, "gold": 25}
		]
	}
]

# 蒙特祖马 4 式局外神庙建筑与六色图腾永久升级（消耗星辰碎片）
const SANCTUM_UPGRADES: Array[Dictionary] = [
	{"id": "totem_crimson", "category": "totem", "name": "战神赤焰图腾", "max_level": 5, "base_cost": 22, "desc": "每级赤焰图腾群伤 +18%，并额外引爆棋盘宝石。"},
	{"id": "totem_azure", "category": "totem", "name": "月神护盾图腾", "max_level": 5, "base_cost": 22, "desc": "每级月华图腾护盾 +18%，3 级以上额外延缓敌人。"},
	{"id": "totem_jade", "category": "totem", "name": "冥巫剧毒图腾", "max_level": 5, "base_cost": 22, "desc": "每级冥毒图腾引爆倍率 +25%。"},
	{"id": "totem_gold", "category": "totem", "name": "太阳财富图腾", "max_level": 5, "base_cost": 22, "desc": "每级金币与经验喷涌 +18%，3 级以上额外锻造符文炸弹。"},
	{"id": "totem_violet", "category": "totem", "name": "夜神秘雷图腾", "max_level": 5, "base_cost": 22, "desc": "每级雷霆伤害 +18%，并额外充能狂热。"},
	{"id": "totem_pearl", "category": "totem", "name": "生命复苏祭坛", "max_level": 5, "base_cost": 22, "desc": "每级生命图腾治疗 +3，净化障碍块时获得额外护盾。"},
	{"id": "hall_vitality", "category": "sanctum", "name": "生命神殿", "max_level": 5, "base_cost": 26, "desc": "所有英雄开局最大生命永久 +8 / 级。"},
	{"id": "frenzy_brazier", "category": "sanctum", "name": "狂热火盆", "max_level": 5, "base_cost": 28, "desc": "每级狂热充能 +12%，3 级与 5 级各增加 1 次免费狂热步数。"},
	{"id": "fate_astrolabe", "category": "sanctum", "name": "命运星盘", "max_level": 4, "base_cost": 26, "desc": "每级为每局增加 +1 次升级重随与 +1 次禁用次数。"},
	{"id": "runic_foundry", "category": "sanctum", "name": "符文锻造炉", "max_level": 5, "base_cost": 28, "desc": "每级特殊符石爆伤 +15%，且开局额外携带 +15 金币。"},
]

const MILESTONES: Array[Dictionary] = [
	{"id": "first_evo", "name": "神话觉醒", "desc": "首次将任意主动神技进化为 Lv6 神话超武。", "reward_shards": 35, "unlocks": "解锁「凤凰余烬」遗物与英雄「月卫」"},
	{"id": "combo_6", "name": "连消宗师", "desc": "单次交换触发 6 连消及以上。", "reward_shards": 25, "unlocks": "解锁「炼金棱镜」遗物"},
	{"id": "act1_clear", "name": "破门之锋", "desc": "击败第一章领主「卡洛斯 · 骸骨守门人」。", "reward_shards": 40, "unlocks": "解锁「残破神盾」遗物与英雄「莫拉」"},
	{"id": "elites_3", "name": "遗物猎手", "desc": "累计击败 3 名精英守卫。", "reward_shards": 30, "unlocks": "解锁「死神镰刀」遗物"},
	{"id": "act2_clear", "name": "神庙征服者", "desc": "击败第二章领主「索林 · 日蚀大祭司」。", "reward_shards": 55, "unlocks": "解锁「迈达斯神像」遗物"},
	{"id": "act3_clear", "name": "永夜主宰", "desc": "击败最终领主「尼克斯-索尔」，开启进阶契约！", "reward_shards": 100, "unlocks": "解锁「夜神之心」、英雄「破日狂战」与进阶难度"},
]


static func weapon_by_id(id: String) -> Dictionary:
	for item: Dictionary in WEAPONS:
		if item.id == id:
			return item
	return {}


static func passive_by_id(id: String) -> Dictionary:
	for item: Dictionary in PASSIVES:
		if item.id == id:
			return item
	return {}


static func relic_by_id(id: String) -> Dictionary:
	for item: Dictionary in RELICS:
		if item.id == id:
			return item
	return {}


static func hero_by_id(id: String) -> Dictionary:
	for item: Dictionary in HEROES:
		if item.id == id:
			return item
	return HEROES[0]


static func upgrade_by_id(id: String) -> Dictionary:
	for item: Dictionary in SANCTUM_UPGRADES:
		if item.id == id:
			return item
	return {}


static func upgrade_cost(id: String, current_level: int) -> int:
	var item: Dictionary = upgrade_by_id(id)
	if item.is_empty():
		return 9999
	return int(round(float(item.base_cost) * pow(1.55, float(current_level))))
