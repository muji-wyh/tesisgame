extends RefCounted
## 符文圣殿（Sanctum of Runes）核心数据表 — 《杀戮尖塔2》暗黑手绘三消肉鸽重塑版：
## - 5 色极端职责分明的宝石（红=纯斩击、蓝=纯护盾、绿=剧毒叠层、紫=法力秘雷、金=星金复苏），大幅提高可控 4/5 消与连锁率！
## - 12 张可主动释放的「圣痕符文技能牌」（消除充能 -> 关键回合主动按出控盘/破招/绝杀！）
## - 4 位玩法各异的暗黑英雄（不同起始主动技能 + 棋盘被动特性）
## - 8 主动神技 + 8 机制改写圣物 + 8 神话超武进化
## - 20 件真正改写棋盘/战斗规则的圣殿遗物（染血炼金、荆棘祭坛、诅咒反噬、重力逆转等）
## - 11 种独立外观与专属机制的敌人/领主（熔炉甲虫、双生幽影、吞石巨蜥、裂隙织巫等）
## - 12 组暗黑神谕事件 + 圣殿永久升级 + 里程碑。

const GAME_TITLE := "符文圣殿"
const GEM_COUNT := 5

enum Gem { CRIMSON = 0, AZURE = 1, JADE = 2, GOLD = 3, VIOLET = 4 }

const GEMS: Array[Dictionary] = [
	{
		"id": Gem.CRIMSON, "key": "crimson", "name": "赤焰红晶",
		"role": "斩击", "short_tip": "纯物理斩击 + 充能赤焰技能牌",
		"totem": "战神图腾", "totem_desc": "连续两次消除红晶觉醒：召唤陨石轰击全体敌人，并引爆棋盘赤焰红晶！",
		"color": Color("#d9382e"), "glow": Color("#ff6b5c"), "ink": Color("#4a100c"),
		"texture": "res://assets/sanctum/art/gems/gem_crimson.webp"
	},
	{
		"id": Gem.AZURE, "key": "azure", "name": "月华蓝晶",
		"role": "护盾", "short_tip": "纯护盾格挡 + 充能防御技能牌",
		"totem": "月神图腾", "totem_desc": "连续两次消除蓝晶觉醒：展开高额护盾并令全体敌人行动延后 1 步！",
		"color": Color("#3b8fc2"), "glow": Color("#7dd3fc"), "ink": Color("#0f2c3f"),
		"texture": "res://assets/sanctum/art/gems/gem_azure.webp"
	},
	{
		"id": Gem.JADE, "key": "jade", "name": "冥毒翠晶",
		"role": "剧毒", "short_tip": "施加无视护盾的剧毒层数 + 充能剧毒技能牌",
		"totem": "冥巫图腾", "totem_desc": "连续两次消除翠晶觉醒：立刻以双倍威力引爆全体敌人身上的剧毒！",
		"color": Color("#359e6d"), "glow": Color("#5eead4"), "ink": Color("#0f3626"),
		"texture": "res://assets/sanctum/art/gems/gem_jade.webp"
	},
	{
		"id": Gem.GOLD, "key": "gold", "name": "曜金日石",
		"role": "星金", "short_tip": "获取经验/金币 + 微量复苏生命与净化诅咒",
		"totem": "太阳图腾", "totem_desc": "连续两次消除金石觉醒：倾泻大量经验与金币、回复生命，并锻造符文炸弹！",
		"color": Color("#e0a434"), "glow": Color("#fcd34d"), "ink": Color("#4a2d08"),
		"texture": "res://assets/sanctum/art/gems/gem_gold.webp"
	},
	{
		"id": Gem.VIOLET, "key": "violet", "name": "虚空紫晶",
		"role": "法力", "short_tip": "双倍充能所有技能牌 + 狂热能量 + 施加易伤",
		"totem": "夜神图腾", "totem_desc": "连续两次消除紫晶觉醒：释放连锁秘雷施加易伤，并为所有技能牌注入 +3 法力！",
		"color": Color("#935ec4"), "glow": Color("#d8b4fe"), "ink": Color("#2a1242"),
		"texture": "res://assets/sanctum/art/gems/gem_violet.webp"
	},
]

# 12 张可主动点击释放的「圣痕符文技能牌」（消除同色宝石或紫晶充能，零消耗步数释放！）
const RUNE_SKILLS: Array[Dictionary] = [
	{
		"id": "blood_cleave", "name": "血刃顺劈", "cost_gem": Gem.CRIMSON, "cost": 6,
		"icon": "res://assets/sanctum/art/icons/icon_sword.webp", "color": Color("#d9382e"),
		"desc": "不耗步数：对目标造成 42 点破招重击，并将棋盘 4 颗随机宝石染成赤焰红晶！"
	},
	{
		"id": "crimson_cross", "name": "绯红十字斩", "cost_gem": Gem.CRIMSON, "cost": 8,
		"icon": "res://assets/sanctum/art/icons/icon_flame.webp", "color": Color("#e64a38"),
		"desc": "不耗步数：轰碎棋盘中心十字（15 格）并向全体敌人造成 32 点火焰斩击！"
	},
	{
		"id": "frost_bastion", "name": "霜月结界", "cost_gem": Gem.AZURE, "cost": 6,
		"icon": "res://assets/sanctum/art/icons/icon_shield.webp", "color": Color("#4fa2c9"),
		"desc": "不耗步数：立刻获得 26 点护盾、延缓目标行动 1 步，并锻造 1 颗闪电符石！"
	},
	{
		"id": "shield_slam", "name": "壁垒震荡", "cost_gem": Gem.AZURE, "cost": 7,
		"icon": "res://assets/sanctum/art/icons/icon_shield.webp", "color": Color("#66b8e0"),
		"desc": "不耗步数：获得 14 点护盾，然后对目标造成等同于你当前护盾 1.6× 的重击！"
	},
	{
		"id": "venom_catalyst", "name": "剧毒催化", "cost_gem": Gem.JADE, "cost": 6,
		"icon": "res://assets/sanctum/art/icons/icon_skull.webp", "color": Color("#3ea97f"),
		"desc": "不耗步数：使目标身上的剧毒层数翻倍（至少 +6），并立刻引爆一次全额毒伤！"
	},
	{
		"id": "blight_purge", "name": "冥巫瘟疫", "cost_gem": Gem.JADE, "cost": 7,
		"icon": "res://assets/sanctum/art/icons/icon_skull.webp", "color": Color("#52c994"),
		"desc": "不耗步数：对全体敌人施加 6 层剧毒与 1 层易伤，并净化棋盘全部诅咒与石锁！"
	},
	{
		"id": "solar_transmute", "name": "曜金炼成", "cost_gem": Gem.GOLD, "cost": 6,
		"icon": "res://assets/sanctum/art/icons/icon_gold.webp", "color": Color("#e5b14c"),
		"desc": "不耗步数：回复 14 点生命、获得 +20 金币，并在棋盘上锻造 2 颗符文炸弹！"
	},
	{
		"id": "void_overdrive", "name": "虚空过载", "cost_gem": Gem.VIOLET, "cost": 6,
		"icon": "res://assets/sanctum/art/icons/icon_bolt.webp", "color": Color("#9d6bc9"),
		"desc": "不耗步数：召唤全屏秘雷造成 26 点群伤 + 2 层易伤，并立刻在棋盘生成 1 颗变色棱镜！"
	},
	{
		"id": "arcane_rewind", "name": "星穹重塑", "cost_gem": Gem.VIOLET, "cost": 5,
		"icon": "res://assets/sanctum/art/icons/icon_oracle.webp", "color": Color("#b485de"),
		"desc": "不耗步数：净化棋盘、重排宝石，并将棋盘 5 颗宝石染成你当前最稀缺的技能色！"
	},
	{
		"id": "berserk_blood", "name": "破日狂怒", "cost_gem": Gem.CRIMSON, "cost": 5,
		"icon": "res://assets/sanctum/art/icons/icon_flame.webp", "color": Color("#d96528"),
		"desc": "不耗步数：自损 8 点生命，换取 +45% 狂热能量、热度 +2 与 36 点暴击重斩！"
	},
]

const HEROES: Array[Dictionary] = [
	{
		"id": "nyx_ranger", "name": "维克斯 · 暗影游侠", "title": "双刃暴袭与四消连斩",
		"hp": 84, "starting_weapon": "crimson_daggers", "starting_relic": "blood_alchemy",
		"starting_skills": ["blood_cleave", "frost_bastion", "void_overdrive"],
		"unlock_cost": 0, "unlock_hint": "初始解锁。",
		"accent": Color("#cc372e"),
		"portrait": "res://assets/sanctum/art/portraits/hero_nyx_ranger.webp",
		"gem_weights": [1.22, 1.0, 1.0, 0.85, 1.05]
	},
	{
		"id": "pyre_witch", "name": "莫拉 · 冥咒织巫", "title": "叠毒翻倍与诅咒反噬",
		"hp": 76, "starting_weapon": "serpent_hex", "starting_relic": "curse_eater",
		"starting_skills": ["venom_catalyst", "blight_purge", "arcane_rewind"],
		"unlock_cost": 60, "unlock_hint": "消耗 60 星辰碎片，或通关第一章解锁。",
		"accent": Color("#3ea97f"),
		"portrait": "res://assets/sanctum/art/portraits/hero_pyre_witch.webp",
		"gem_weights": [0.95, 0.95, 1.32, 0.85, 1.15]
	},
	{
		"id": "moon_warden", "name": "塞勒涅 · 霜月盾卫", "title": "反伤壁垒与盾击核爆",
		"hp": 98, "starting_weapon": "lunar_aegis", "starting_relic": "mirror_bulwark",
		"starting_skills": ["frost_bastion", "shield_slam", "solar_transmute"],
		"unlock_cost": 120, "unlock_hint": "消耗 120 星辰碎片，或首次合成超武解锁。",
		"accent": Color("#4fa2c9"),
		"portrait": "res://assets/sanctum/art/portraits/hero_moon_warden.webp",
		"gem_weights": [0.95, 1.35, 0.95, 0.92, 1.05]
	},
	{
		"id": "solar_berserker", "name": "索拉里斯 · 破日狂战", "title": "卖血狂热与十字爆破",
		"hp": 92, "starting_weapon": "solar_cleaver", "starting_relic": "gravity_breaker",
		"starting_skills": ["berserk_blood", "crimson_cross", "solar_transmute"],
		"unlock_cost": 200, "unlock_hint": "消耗 200 星辰碎片，或通关第三章解锁。",
		"accent": Color("#e5b14c"),
		"portrait": "res://assets/sanctum/art/portraits/hero_solar_berserker.webp",
		"gem_weights": [1.28, 0.85, 0.90, 1.15, 1.05]
	},
]

# 8 个主动神技（Lv1..Lv5）+ Lv6 神话超武进化（强调机制差异，而非纯数字加法）
const WEAPONS: Array[Dictionary] = [
	{
		"id": "crimson_daggers", "name": "赤焰飞刃", "trigger_gem": Gem.CRIMSON,
		"evo_passive": "prism_split", "evo_id": "evo_thousand_blades",
		"evo_name": "冥火千刃狱",
		"desc": "消除红晶时投掷追踪黑曜飞刃；4 消红晶额外追加 1 段破甲飞刃齐射！",
		"evo_desc": "每次红晶消除化作覆盖全场的猩红剑雨，并额外引爆棋盘红晶！",
		"base_power": 11, "per_level": 6, "color": Color("#d9483b")
	},
	{
		"id": "lunar_aegis", "name": "新月神盾", "trigger_gem": Gem.AZURE,
		"evo_passive": "iron_thorns", "evo_id": "evo_eclipse_bastion",
		"evo_name": "月蚀天壁",
		"desc": "消除蓝晶时叠加额外护盾，并以护盾的 35% 挥出月牙反击斩。",
		"evo_desc": "月华护盾翻倍，100% 反射格挡伤害，并冻结延缓全体敌人行动！",
		"base_power": 9, "per_level": 5, "color": Color("#4fa2c9")
	},
	{
		"id": "serpent_hex", "name": "蝰蛇冥咒", "trigger_gem": Gem.JADE,
		"evo_passive": "blight_vial", "evo_id": "evo_hydra_plague",
		"evo_name": "九头蛇瘟疫",
		"desc": "消除翠晶时施加可无限叠加且无视护盾的剧毒，对破甲怪极强。",
		"evo_desc": "击杀敌人时剩余剧毒传染全场，每次翠晶消除直接双倍引爆！",
		"base_power": 6, "per_level": 4, "color": Color("#3ea97f")
	},
	{
		"id": "void_lightning", "name": "星穹秘雷", "trigger_gem": Gem.VIOLET,
		"evo_passive": "storm_capacitor", "evo_id": "evo_tempest_wrath",
		"evo_name": "宙斯神罚风暴",
		"desc": "消除紫晶时释放连锁闪电并施加易伤，同时为所有技能牌额外 +1 充能。",
		"evo_desc": "全屏紫色神雷双重轰击所有敌人，并立刻充能 +25% 狂热槽！",
		"base_power": 10, "per_level": 6, "color": Color("#9d6bc9")
	},
	{
		"id": "solar_cleaver", "name": "破日重斩", "trigger_gem": Gem.GOLD,
		"evo_passive": "gilded_greed", "evo_id": "evo_midas_supernova",
		"evo_name": "迈达斯超新星",
		"desc": "消除金石时挥出随当前金币数量成长的金色冲击波，并微幅回血。",
		"evo_desc": "金石消除化为毁灭性全屏暴击，并额外掉落经验与星辰碎片！",
		"base_power": 10, "per_level": 6, "color": Color("#e5b14c")
	},
	{
		"id": "blood_chalice", "name": "猩红圣杯", "trigger_gem": Gem.GOLD,
		"evo_passive": "vital_heart", "evo_id": "evo_immortal_bloom",
		"evo_name": "不朽血莲绽放",
		"desc": "消除金石或触发技能牌时回复生命，并释放猩红光矢净化 1 块障碍。",
		"evo_desc": "溢出治疗直接转化为护盾，并释放双倍范围的圣光爆破！",
		"base_power": 9, "per_level": 5, "color": Color("#d95b70")
	},
	{
		"id": "chain_meteor", "name": "连消陨星", "trigger_gem": -1,
		"evo_passive": "frenzy_furnace", "evo_id": "evo_apocalypse_rain",
		"evo_name": "天启星陨风暴",
		"desc": "触发 2 次以上瀑布连消时，砸下炽热陨石并免费生成 1 颗随机炸弹。",
		"evo_desc": "每次连消皆召唤覆盖全场的末日陨星雨，伤害暴涨！",
		"base_power": 14, "per_level": 8, "color": Color("#e07b39")
	},
	{
		"id": "rune_bomb_mortar", "name": "符文攻城炮", "trigger_gem": -2,
		"evo_passive": "crit_oculus", "evo_id": "evo_oblivion_cannon",
		"evo_name": "湮灭巨炮",
		"desc": "生成或引爆任意特殊符石（闪电/炸弹/棱镜）时，发射穿甲爆破炮弹！",
		"evo_desc": "特殊符石造成毁灭性群体爆伤，并免费在棋盘生成闪电符石！",
		"base_power": 18, "per_level": 9, "color": Color("#cc372e")
	},
]

# 8 个机制改写型圣物（不再只是干瘪的 +16%，每一件都附带棋盘或技能联动！）
const PASSIVES: Array[Dictionary] = [
	{"id": "prism_split", "name": "棱镜折光", "desc": "斩击 +16%/级；每级增加飞刃段数，4 消红晶额外触发高额暴击追击。", "stat": "strike_mult", "per_level": 0.16, "pairs_with": "crimson_daggers", "color": Color("#d9483b")},
	{"id": "iron_thorns", "name": "黑曜荆棘", "desc": "护盾 +20%/级；受击反弹 +5 伤/级，且开局多获 6 点护盾。", "stat": "ward_mult", "per_level": 0.20, "pairs_with": "lunar_aegis", "color": Color("#4fa2c9")},
	{"id": "blight_vial", "name": "疫毒双耳瓶", "desc": "剧毒 +22%/级；每次翠晶消除额外 +1 毒，敌人死亡时向邻敌传染 3 层毒。", "stat": "venom_mult", "per_level": 0.22, "pairs_with": "serpent_hex", "color": Color("#3ea97f")},
	{"id": "storm_capacitor", "name": "以太雷圈", "desc": "图腾与技能牌威力 +22%/级；释放技能牌时额外 +10% 狂热。", "stat": "totem_mult", "per_level": 0.22, "pairs_with": "void_lightning", "color": Color("#9d6bc9")},
	{"id": "gilded_greed", "name": "贪婪金印", "desc": "经验与金币 +25%/级；每场战斗首次消除金石锻造 1 颗符文炸弹。", "stat": "xp_gold_mult", "per_level": 0.25, "pairs_with": "solar_cleaver", "color": Color("#e5b14c")},
	{"id": "vital_heart", "name": "神酒之心", "desc": "最大生命 +15/级，治疗 +25%/级；每次释放技能牌额外回复 3 生命。", "stat": "max_hp_bonus", "per_level": 15.0, "pairs_with": "blood_chalice", "color": Color("#d95b70")},
	{"id": "frenzy_furnace", "name": "狂热熔炉", "desc": "狂热充能 +22%/级，免费狂热步数 +1；进入狂热时所有技能牌满充能！", "stat": "frenzy_mult", "per_level": 0.22, "pairs_with": "chain_meteor", "color": Color("#e07b39")},
	{"id": "crit_oculus", "name": "命运魔瞳", "desc": "暴击率 +10%/级，暴伤 +18%/级；暴击时为技能牌随机充能 +2。", "stat": "crit_chance", "per_level": 0.10, "pairs_with": "rune_bomb_mortar", "color": Color("#cc372e")},
]

# 20 件真正改写棋盘与战斗规则的《杀戮尖塔2》遗物！
const RELICS: Array[Dictionary] = [
	{"id": "blood_alchemy", "name": "染血炼金石", "rarity": "starter", "unlocked_default": true, "desc": "每次 4 消及以上时，额外触发 18 点破甲炼金伏击并获得 +10% 狂热能量！"},
	{"id": "curse_eater", "name": "诅咒吞噬者", "rarity": "starter", "unlocked_default": true, "desc": "【改写棋盘】开局给全体敌人挂 4 层剧毒；每次拆除厄运炸弹反噬全体敌人 38 点爆伤！"},
	{"id": "mirror_bulwark", "name": "镜面壁垒", "rarity": "starter", "unlocked_default": true, "desc": "每场战斗开局自带 16 点护盾，且每次触发月华蓝晶 4 消时额外获得 +10 护盾。"},
	{"id": "gravity_breaker", "name": "重力逆转仪", "rarity": "starter", "unlocked_default": true, "desc": "【改写棋盘】触发 3 连消及以上时，自动引爆棋盘最底下一整行并转化为护盾！"},
	{"id": "altar_sigil", "name": "荆棘祭坛印", "rarity": "common", "unlocked_default": true, "desc": "【改写棋盘】棋盘额外开启 2 处金色「圣坛格」，在圣坛格内消除威力翻倍且 +2 技能充能！"},
	{"id": "obsidian_fang", "name": "黑曜尖牙", "rarity": "common", "unlocked_default": true, "desc": "所有 4 消及以上的消除伤害提升 +35%，并额外减少敌方 20 点破招阈值。"},
	{"id": "lunar_hourglass", "name": "月光沙漏", "rarity": "common", "unlocked_default": true, "desc": "所有敌人开局首次意图延迟 +1 步，且每次释放防御技能牌额外延缓目标 1 步。"},
	{"id": "golden_scarab", "name": "黄金圣甲虫", "rarity": "common", "unlocked_default": true, "desc": "每次战斗胜利额外获得 +22 金币，商店价格永久享 85 折。"},
	{"id": "soul_magnet", "name": "灵魂磁石", "rarity": "common", "unlocked_default": true, "desc": "局内升级所需经验值永久降低 15%，且所有技能牌所需法力减少 1 点（最低 4）。"},
	{"id": "venom_crown", "name": "蛇王之冠", "rarity": "uncommon", "unlocked_default": true, "desc": "所有敌人身上的剧毒层数不再自然衰减，且毒伤可触发破招削减。"},
	{"id": "totem_resonator", "name": "图腾共鸣石", "rarity": "uncommon", "unlocked_default": true, "desc": "图腾威力提升 +35%，每次图腾觉醒立刻为所有技能牌注入 +2 法力与 +15% 狂热。"},
	{"id": "vampiric_sigil", "name": "嗜血印记", "rarity": "uncommon", "unlocked_default": true, "desc": "每击杀一名敌人回复 6 点生命，并为全部技能牌注入 +1 法力与 +10% 狂热！"},
	{"id": "lightning_rod", "name": "引雷法杖", "rarity": "uncommon", "unlocked_default": true, "desc": "【改写棋盘】每进行 4 次有效交换，免费在棋盘锻造 1 颗闪电符石！"},
	{"id": "cracked_aegis", "name": "残破神盾", "rarity": "uncommon", "unlocked_default": false, "unlock_milestone": "act1_clear", "desc": "敌方攻击后保留 50% 未消耗完的护盾，护盾不再白白浪费。"},
	{"id": "eclipse_lens", "name": "日蚀透镜", "rarity": "rare", "unlocked_default": true, "desc": "每次暴击附加 1 层易伤、+10% 狂热，并有 35% 概率在棋盘生成 1 颗符文炸弹！"},
	{"id": "alchemist_prism", "name": "炼金棱镜", "rarity": "rare", "unlocked_default": false, "unlock_milestone": "combo_6", "desc": "【改写棋盘】直线五消时一次锻造两颗变色棱镜！"},
	{"id": "phoenix_ash", "name": "凤凰余烬", "rarity": "rare", "unlocked_default": false, "unlock_milestone": "first_evo", "desc": "每局一次：受到致命伤害时以 40% 血量复活、立刻进入狂热并充满全部技能牌！"},
	{"id": "reaper_scythe", "name": "死神镰刀", "rarity": "rare", "unlocked_default": false, "unlock_milestone": "elites_3", "desc": "直接处决生命值低于 20% 的非领主敌人，处决时返还全部技能牌 +2 充能。"},
	{"id": "chronos_dice", "name": "时间骰子", "rarity": "rare", "unlocked_default": true, "desc": "本局额外获得 +2 次升级重随次数，且每场战斗首回合随机 1 张技能牌直接满充能！"},
	{"id": "void_heart", "name": "夜神之心", "rarity": "boss", "unlocked_default": false, "unlock_milestone": "act3_clear", "desc": "每场战斗开局随机预热一座元素图腾，且在圣坛格内消除必触发暴击！"},
	{"id": "blood_compass", "name": "血腥罗盘", "rarity": "common", "unlocked_default": true, "desc": "每场战斗首次消除赤焰红晶时，额外触发 18 点伏击斩杀。"},
	{"id": "witch_chalice", "name": "冥巫圣杯", "rarity": "common", "unlocked_default": true, "desc": "每场战斗开局即对所有敌人施加 4 层剧毒。"},
	{"id": "frenzy_core", "name": "狂热核心", "rarity": "common", "unlocked_default": true, "desc": "每场战斗开局即拥有 40% 狂热能量。"},
	{"id": "midas_idol", "name": "迈达斯神像", "rarity": "boss", "unlocked_default": false, "unlock_milestone": "act2_clear", "desc": "每持有 10 金币，全体伤害永久提升 +1.5%。"},
]

# 3 大神话章节
const ACTS: Array[Dictionary] = [
	{
		"index": 1, "id": "act1", "name": "第一章 · 幽冥裂隙",
		"backdrop": "res://assets/sanctum/art/backdrops/bg_ashen_threshold.webp",
		"accent": Color("#cc372e"),
		"enemies": ["ash_shade", "ember_hound", "obsidian_acolyte"],
		"elites": ["iron_sentinel"],
		"boss": "boss_bone_warden"
	},
	{
		"index": 2, "id": "act2", "name": "第二章 · 星陨神庙",
		"backdrop": "res://assets/sanctum/art/backdrops/bg_sunken_ziggurat.webp",
		"accent": Color("#3ea97f"),
		"enemies": ["venom_serpent", "obsidian_golem", "hex_cantor"],
		"elites": ["ziggurat_colossus"],
		"boss": "boss_eclipse_priest"
	},
	{
		"index": 3, "id": "act3", "name": "第三章 · 永夜王座",
		"backdrop": "res://assets/sanctum/art/backdrops/bg_obsidian_sanctum.webp",
		"accent": Color("#9d6bc9"),
		"enemies": ["void_reaper", "obsidian_golem", "venom_serpent"],
		"elites": ["abyssal_warden"],
		"boss": "boss_eclipse_archon"
	},
]

# 11 种独立外观与「专属机制谜题」的敌人/精英/领主（零换色贴图复用！）
const ENEMIES: Dictionary = {
	"ash_shade": {
		"id": "ash_shade", "name": "灰烬幽魂", "hp": 110, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_ash_shade.webp",
		"trait": "shadow_step", "trait_name": "幽影反噬", "trait_desc": "擅长在棋盘种下定时厄运符石，需优先匹配拆弹。",
		"xp": 24, "gold": 16,
		"pattern": [
			{"type": "attack", "value": 12, "steps": 2, "label": "幽镰 12"},
			{"type": "curse_board", "value": 2, "steps": 2, "label": "厄运咒 2"},
			{"type": "attack", "value": 16, "steps": 2, "label": "收割 16"}
		]
	},
	"ember_hound": {
		"id": "ember_hound", "name": "吞石火蜥", "hp": 106, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_ember_hound.webp",
		"trait": "gem_devourer", "trait_name": "吞石回血", "trait_desc": "释放「吞石」时会吃掉棋盘数量最多的同色宝石并回复生命——先消光它想吃的颜色！",
		"xp": 24, "gold": 16,
		"pattern": [
			{"type": "devour_gem", "value": 14, "steps": 2, "label": "吞石回血"},
			{"type": "multi_attack", "value": 7, "hits": 2, "steps": 2, "label": "烈牙 7×2"},
			{"type": "attack", "value": 16, "steps": 2, "label": "扑击 16"}
		]
	},
	"obsidian_acolyte": {
		"id": "obsidian_acolyte", "name": "熔炉铁甲虫", "hp": 128, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_obsidian_acolyte.webp",
		"trait": "iron_shell", "trait_name": "重甲硬壳", "trait_desc": "普通三消物理伤害减免 40%；用【技能牌 / 剧毒 / 特殊符石】可全额穿甲！",
		"xp": 28, "gold": 19,
		"pattern": [
			{"type": "ward_attack", "value": 12, "ward": 26, "steps": 2, "label": "铁壳冲撞 12"},
			{"type": "lock_board", "value": 3, "steps": 2, "label": "石锁 3 块"},
			{"type": "attack", "value": 17, "steps": 2, "label": "熔炉重击 17"}
		]
	},
	"iron_sentinel": {
		"id": "iron_sentinel", "name": "青铜处刑官", "hp": 470, "start_ward": 52, "tier": "elite",
		"portrait": "res://assets/sanctum/art/enemies/enemy_iron_sentinel.webp",
		"trait": "crimson_thorns", "trait_name": "棘甲架势", "trait_desc": "蓄力期间必须用高伤或破招技能牌打断，否则将劈下毁灭断头斩！",
		"xp": 74, "gold": 48,
		"pattern": [
			{"type": "charge_attack", "value": 40, "break_hp": 135, "steps": 3, "label": "蓄力断头 40"},
			{"type": "lock_board", "value": 3, "steps": 2, "label": "铁枷封印 3"},
			{"type": "ward_attack", "value": 21, "ward": 52, "steps": 2, "label": "壁垒重击 21"}
		]
	},
	"boss_bone_warden": {
		"id": "boss_bone_warden", "name": "卡洛斯 · 骸骨守门人", "hp": 940, "start_ward": 75, "tier": "boss",
		"portrait": "res://assets/sanctum/art/enemies/boss_bone_warden.webp",
		"trait": "soul_reaper", "trait_name": "骸骨王权", "trait_desc": "半血觉醒展开高额护盾并召唤援军；蓄力灭斩可被爆发伤害打断眩晕！",
		"xp": 135, "gold": 95, "shards": 28,
		"pattern": [
			{"type": "attack", "value": 24, "steps": 2, "label": "战戟重劈 24"},
			{"type": "charge_attack", "value": 46, "break_hp": 185, "steps": 3, "label": "蓄力灭斩 46"},
			{"type": "curse_board", "value": 3, "steps": 2, "label": "厄运诅咒 3"},
			{"type": "multi_attack", "value": 16, "hits": 2, "steps": 2, "label": "魂火连斩 16×2"},
			{"type": "ward_attack", "value": 28, "ward": 78, "steps": 2, "label": "骸骨牢笼 28"}
		]
	},
	"venom_serpent": {
		"id": "venom_serpent", "name": "九头毒蛇", "hp": 295, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_venom_serpent.webp",
		"trait": "toxic_fangs", "trait_name": "腐毒之牙", "trait_desc": "频繁在棋盘种下厄运毒爆珠，搭配高频连咬压制血线。",
		"xp": 42, "gold": 25,
		"pattern": [
			{"type": "curse_board", "value": 2, "steps": 2, "label": "毒爆咒 2"},
			{"type": "multi_attack", "value": 15, "hits": 2, "steps": 2, "label": "毒牙 15×2"},
			{"type": "attack", "value": 27, "steps": 2, "label": "绞杀 27"}
		]
	},
	"obsidian_golem": {
		"id": "obsidian_golem", "name": "黑曜魔像", "hp": 360, "start_ward": 44, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_obsidian_golem.webp",
		"trait": "iron_shell", "trait_name": "玄武岩甲", "trait_desc": "普通三消物理伤害减免 35%；用技能牌、剧毒或符石爆破可全额击穿！",
		"xp": 46, "gold": 28,
		"pattern": [
			{"type": "ward_attack", "value": 23, "ward": 65, "steps": 2, "label": "粉碎 23"},
			{"type": "lock_board", "value": 4, "steps": 2, "label": "石化 4 块"},
			{"type": "attack", "value": 30, "steps": 2, "label": "地裂 30"}
		]
	},
	"hex_cantor": {
		"id": "hex_cantor", "name": "裂隙织巫", "hp": 275, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_hex_cantor.webp",
		"trait": "row_beam", "trait_name": "裂隙射线", "trait_desc": "锁定棋盘一整行引爆诅咒射线，破坏你铺好的连消格局！",
		"xp": 44, "gold": 26,
		"pattern": [
			{"type": "beam_row", "value": 22, "steps": 2, "label": "裂隙射线 22"},
			{"type": "curse_board", "value": 3, "steps": 2, "label": "厄运印 3"},
			{"type": "multi_attack", "value": 14, "hits": 2, "steps": 2, "label": "蚀魂 14×2"}
		]
	},
	"ziggurat_colossus": {
		"id": "ziggurat_colossus", "name": "神庙巨像", "hp": 1020, "start_ward": 105, "tier": "elite",
		"portrait": "res://assets/sanctum/art/enemies/enemy_ziggurat_colossus.webp",
		"trait": "iron_shell", "trait_name": "翡翠磐石", "trait_desc": "重甲减免普攻 35%，蓄力震地需用技能牌与特殊符石联手击破！",
		"xp": 105, "gold": 65,
		"pattern": [
			{"type": "charge_attack", "value": 56, "break_hp": 260, "steps": 3, "label": "蓄力震地 56"},
			{"type": "lock_board", "value": 4, "steps": 2, "label": "石碑封印 4"},
			{"type": "multi_attack", "value": 20, "hits": 2, "steps": 2, "label": "重拳 20×2"},
			{"type": "ward_attack", "value": 30, "ward": 90, "steps": 2, "label": "巨岩护壁 30"}
		]
	},
	"boss_eclipse_priest": {
		"id": "boss_eclipse_priest", "name": "索林 · 日蚀大祭司", "hp": 1980, "start_ward": 140, "tier": "boss",
		"portrait": "res://assets/sanctum/art/enemies/boss_eclipse_priest.webp",
		"trait": "row_beam", "trait_name": "日冕神罚", "trait_desc": "交替施展厄运诅咒、棋盘整行日冕射线与蓄力天罚，半血展开圣盾召唤援军！",
		"xp": 180, "gold": 125, "shards": 42,
		"pattern": [
			{"type": "curse_board", "value": 4, "steps": 2, "label": "日蚀厄运 4"},
			{"type": "charge_attack", "value": 64, "break_hp": 350, "steps": 3, "label": "蓄力日冕 64"},
			{"type": "beam_row", "value": 32, "steps": 2, "label": "烈阳射线 32"},
			{"type": "ward_attack", "value": 34, "ward": 120, "steps": 2, "label": "圣盾打击 34"}
		]
	},
	"void_reaper": {
		"id": "void_reaper", "name": "虚空收割者", "hp": 700, "start_ward": 68, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_void_reaper.webp",
		"trait": "soul_link", "trait_name": "双生噬魂", "trait_desc": "每次噬魂吞噬棋盘高频宝石回血并高额斩首，务必速战速决。",
		"xp": 64, "gold": 36,
		"pattern": [
			{"type": "multi_attack", "value": 21, "hits": 2, "steps": 2, "label": "虚空镰 21×2"},
			{"type": "devour_gem", "value": 28, "steps": 2, "label": "噬晶回血"},
			{"type": "attack", "value": 38, "steps": 2, "label": "斩首 38"}
		]
	},
	"abyssal_warden": {
		"id": "abyssal_warden", "name": "深渊裁决者", "hp": 1880, "start_ward": 165, "tier": "elite",
		"portrait": "res://assets/sanctum/art/enemies/enemy_abyssal_warden.webp",
		"trait": "crimson_thorns", "trait_name": "深渊反制", "trait_desc": "重盾高爆精英，蓄力裁决伤害致命，保留技能牌精准破招。",
		"xp": 140, "gold": 85,
		"pattern": [
			{"type": "charge_attack", "value": 70, "break_hp": 440, "steps": 3, "label": "蓄力裁决 70"},
			{"type": "lock_board", "value": 5, "steps": 2, "label": "虚空锁 5"},
			{"type": "multi_attack", "value": 24, "hits": 2, "steps": 2, "label": "毁灭连斩 24×2"},
			{"type": "ward_attack", "value": 38, "ward": 135, "steps": 2, "label": "深渊壁垒 38"}
		]
	},
	"boss_eclipse_archon": {
		"id": "boss_eclipse_archon", "name": "尼克斯-索尔 · 日蚀执政官", "hp": 3600, "start_ward": 220, "tier": "boss",
		"portrait": "res://assets/sanctum/art/enemies/boss_eclipse_archon.webp",
		"trait": "row_beam", "trait_name": "永夜奇点", "trait_desc": "终章执政官：同时操控整行奇点射线、厄运炸弹与致命蓄力新星！",
		"xp": 260, "gold": 180, "shards": 75,
		"pattern": [
			{"type": "multi_attack", "value": 26, "hits": 2, "steps": 2, "label": "裂星双斩 26×2"},
			{"type": "charge_attack", "value": 82, "break_hp": 600, "steps": 3, "label": "蓄力新星 82"},
			{"type": "beam_row", "value": 38, "steps": 2, "label": "奇点射线 38"},
			{"type": "curse_board", "value": 4, "steps": 2, "label": "奇点厄运 4"},
			{"type": "ward_attack", "value": 42, "ward": 170, "steps": 2, "label": "日蚀天盾 42"}
		]
	},
	"trial_dummy": {
		"id": "trial_dummy", "name": "圣殿试炼魔像", "hp": 999999, "start_ward": 0, "tier": "trial",
		"immortal": true,
		"portrait": "res://assets/sanctum/art/enemies/enemy_ziggurat_colossus.webp",
		"trait": "trial_immortal", "trait_name": "不朽试炼体",
		"trait_desc": "无视死亡的试炼魔像：不会反击也不会倒下，实时记录单次攻击与累计总伤害。",
		"xp": 0, "gold": 0, "shards": 0,
		"pattern": [
			{"type": "idle", "value": 0, "steps": 99, "label": "承受试炼"}
		]
	},
}

# 12 组暗黑神谕事件（丰富风险博弈，彻底消除反复撞见同一事件的单调感！）
const EVENTS: Array[Dictionary] = [
	{
		"id": "blood_altar", "title": "熔岩誓约祭坛",
		"text": "一只裂纹斑驳的黑曜石钵流淌着猩红星辉，古老铭文索要代价以赐予神力。",
		"choices": [
			{"label": "献祭 16 点生命 — 获得一件随机遗物", "action": "hp_for_relic", "cost": 16},
			{"label": "献上 45 金币 — 随机强化一项主动神技", "action": "gold_for_upgrade", "cost": 45},
			{"label": "转身离去，静养回复 +14 生命", "action": "heal", "value": 14}
		]
	},
	{
		"id": "whispering_ziggurat", "title": "低语阶梯神庙",
		"text": "迷雾中五座石雕图腾微光闪烁，你可在暗影合拢前唤醒其中一道赐福。",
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
	},
	{
		"id": "obsidian_grimoire", "title": "黑曜禁书阁",
		"text": "残破羊皮卷在黑曜祭台上自行翻页，里面封存着失传的圣痕符文技能牌。",
		"choices": [
			{"label": "以 12 点生命为墨 — 领悟一张全新强力符文技能牌！", "action": "hp_for_skill", "cost": 12},
			{"label": "撕下金箔书页 — 获得 +65 金币与 +1 次重随", "action": "gold_and_reroll", "gold": 65},
			{"label": "合上禁书离去 — 回复 +12 生命", "action": "heal", "value": 12}
		]
	},
	{
		"id": "cursed_reliquary", "title": "哭泣的圣骸匣",
		"text": "一具缠满锁链的青铜圣骸匣正在渗出金雾，强行撬开必将惊动匣中余怨。",
		"choices": [
			{"label": "强行撬开（损失 20 生命）— 赢得 1 件遗物 + 1 次升级三选一！", "action": "blood_jackpot", "cost": 20},
			{"label": "礼拜超度 — 回复 35% 生命并获得 +15 星辰碎片", "action": "heal_and_shards", "pct": 0.35, "shards": 15}
		]
	},
	{
		"id": "mirror_fountain", "title": "月蚀倒影泉",
		"text": "静止的黑色泉水中映出另一个手持闪耀兵刃的自己，它向你伸出手来。",
		"choices": [
			{"label": "投入 50 金币 — 强化最强主动神技并回复 20 生命", "action": "fountain_bless", "cost": 50},
			{"label": "汲取寒泉 — 最大生命永久 +12 并回满新增血量", "action": "max_hp_boost", "hp": 12},
			{"label": "铭刻星辉 — 立刻领悟一张新符文技能牌（消耗 35 金）", "action": "gold_for_skill", "cost": 35}
		]
	},
	{
		"id": "fallen_knight", "title": "陨落守卫的遗铠",
		"text": "半跪在石柱旁的古老盾卫紧握着残破战戟，胸甲上仍留有微弱的圣坛护纹。",
		"choices": [
			{"label": "继承遗志 — 获得一件随机遗物", "action": "free_relic"},
			{"label": "熔炼铠甲 — 随机被动圣物 +1 级并获得 +35 金币", "action": "passive_and_gold", "gold": 35}
		]
	},
	{
		"id": "alchemist_kiln", "title": "疯癫炼金窑",
		"text": "沸腾的翡翠坩埚旁摆着三瓶来历不明的符文魔药，空气中弥漫着硫磺与松香。",
		"choices": [
			{"label": "饮下血红药剂 — 最大生命 +16，但当前生命 -8", "action": "risk_vitality", "max_add": 16, "cost": 8},
			{"label": "换取炼金金砖 — 获得 +95 金币", "action": "grant_wealth", "gold": 95, "shards": 0},
			{"label": "收集余烬 — 获得 +22 星辰碎片与 +1 次禁用", "action": "shards_and_banish", "shards": 22}
		]
	},
	{
		"id": "astral_obelisk", "title": "星陨方尖碑",
		"text": "悬浮在裂缝之上的方尖碑刻满五色星象，触碰它能让棋盘法则向你倾斜。",
		"choices": [
			{"label": "铭刻星盘 — 立刻触发一次升级三选一并获得 +1 重随", "action": "draft_and_reroll"},
			{"label": "拆取星核 — 获得 +30 星辰碎片", "action": "grant_wealth", "gold": 0, "shards": 30}
		]
	},
]

# 局外圣殿永久升级（5 色元素图腾 + 4 座圣殿大厅）
const SANCTUM_UPGRADES: Array[Dictionary] = [
	{"id": "totem_crimson", "category": "totem", "name": "战神赤焰图腾", "max_level": 5, "base_cost": 22, "desc": "每级赤焰图腾群伤 +18%，并额外引爆棋盘红晶。"},
	{"id": "totem_azure", "category": "totem", "name": "月神护盾图腾", "max_level": 5, "base_cost": 22, "desc": "每级月华图腾护盾 +18%，3 级以上额外延缓敌人。"},
	{"id": "totem_jade", "category": "totem", "name": "冥巫剧毒图腾", "max_level": 5, "base_cost": 22, "desc": "每级冥毒图腾引爆倍率 +25%。"},
	{"id": "totem_gold", "category": "totem", "name": "太阳财富图腾", "max_level": 5, "base_cost": 22, "desc": "每级金币/经验与复苏回复 +18%，3 级以上额外锻造符文炸弹。"},
	{"id": "totem_violet", "category": "totem", "name": "夜神秘雷图腾", "max_level": 5, "base_cost": 22, "desc": "每级雷霆伤害 +18%，并额外为所有技能牌充能与加速狂热。"},
	{"id": "hall_vitality", "category": "sanctum", "name": "生命神殿", "max_level": 5, "base_cost": 26, "desc": "所有英雄开局最大生命永久 +8 / 级。"},
	{"id": "frenzy_brazier", "category": "sanctum", "name": "狂热火盆", "max_level": 5, "base_cost": 28, "desc": "每级狂热充能 +12%，3 级与 5 级各增加 1 次免费狂热步数。"},
	{"id": "fate_astrolabe", "category": "sanctum", "name": "命运星盘", "max_level": 4, "base_cost": 26, "desc": "每级为每局增加 +1 次升级重随与 +1 次禁用次数。"},
	{"id": "runic_foundry", "category": "sanctum", "name": "符文锻造炉", "max_level": 5, "base_cost": 28, "desc": "每级特殊符石与技能牌爆伤 +15%，且开局额外携带 +15 金币。"},
]

const MILESTONES: Array[Dictionary] = [
	{"id": "first_evo", "name": "神话觉醒", "desc": "首次将任意主动神技进化为 Lv6 神话超武。", "reward_shards": 35, "unlocks": "解锁「凤凰余烬」遗物与英雄「霜月盾卫」"},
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


static func skill_by_id(id: String) -> Dictionary:
	for item: Dictionary in RUNE_SKILLS:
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
