extends RefCounted
## Pure data catalog for Sanctum of Runes:
## 6 elemental gems + totems, 4 unlockable heroes, 8 weapons + 8 passives + 8 Survivor evolutions,
## 20 StS2-style rule relics, 3 Acts of enemies & multi-phase Bosses, 12 dark-mythic Events,
## and 6 Montezuma-style Sanctum meta-buildings + 10 Ascension tiers.

const GAME_TITLE := "Sanctum of Runes"
const GEM_COUNT := 6

enum Gem { CRIMSON = 0, AZURE = 1, JADE = 2, GOLD = 3, VIOLET = 4, PEARL = 5 }

const GEMS: Array[Dictionary] = [
	{
		"id": Gem.CRIMSON, "key": "crimson", "name": "Pyre Ruby",
		"role": "Strike", "totem": "Ares Totem", "totem_desc": "Meteor volley hits all foes & detonates Crimson gems.",
		"color": Color("#e63946"), "glow": Color("#ff6b6b"), "ink": Color("#4a0e17"),
		"texture": "res://assets/sanctum/art/gems/gem_crimson.webp"
	},
	{
		"id": Gem.AZURE, "key": "azure", "name": "Moon Sapphire",
		"role": "Ward", "totem": "Selene Totem", "totem_desc": "Massive Ward + Thorns, delays all enemy intents +1 step.",
		"color": Color("#38bdf8"), "glow": Color("#7dd3fc"), "ink": Color("#0b2c44"),
		"texture": "res://assets/sanctum/art/gems/gem_azure.webp"
	},
	{
		"id": Gem.JADE, "key": "jade", "name": "Hex Emerald",
		"role": "Venom", "totem": "Hecate Totem", "totem_desc": "Detonates all Venom/Hex stacks across every enemy!",
		"color": Color("#2dd4bf"), "glow": Color("#5eead4"), "ink": Color("#0b3b34"),
		"texture": "res://assets/sanctum/art/gems/gem_jade.webp"
	},
	{
		"id": Gem.GOLD, "key": "gold", "name": "Solar Sunstone",
		"role": "Wealth & XP", "totem": "Helios Totem", "totem_desc": "Showers XP & Gold and forges 2 Rune Bombs on board.",
		"color": Color("#f59e0b"), "glow": Color("#fcd34d"), "ink": Color("#4d2c05"),
		"texture": "res://assets/sanctum/art/gems/gem_gold.webp"
	},
	{
		"id": Gem.VIOLET, "key": "violet", "name": "Void Amethyst",
		"role": "Arcane", "totem": "Nyx Totem", "totem_desc": "Cross-lightning blasts board + Vulnerable & shock damage.",
		"color": Color("#a855f7"), "glow": Color("#d8b4fe"), "ink": Color("#2e1055"),
		"texture": "res://assets/sanctum/art/gems/gem_violet.webp"
	},
	{
		"id": Gem.PEARL, "key": "pearl", "name": "Chalice Pearl",
		"role": "Vitality", "totem": "Persephone Totem", "totem_desc": "Heals Hero and purifies all Stone Locks & Cursed gems.",
		"color": Color("#fb7185"), "glow": Color("#fecdd3"), "ink": Color("#4c1220"),
		"texture": "res://assets/sanctum/art/gems/gem_pearl.webp"
	},
]

const HEROES: Array[Dictionary] = [
	{
		"id": "nyx_ranger", "name": "Vex, Shadow Stalker", "title": "Balanced Blade & Frenzy",
		"hp": 80, "starting_weapon": "crimson_daggers", "starting_relic": "blood_compass",
		"unlock_cost": 0, "unlock_hint": "Unlocked from the start.",
		"accent": Color("#e63946"),
		"portrait": "res://assets/sanctum/art/portraits/hero_nyx_ranger.webp",
		"gem_weights": [1.22, 1.0, 1.0, 1.0, 1.0, 0.9]
	},
	{
		"id": "pyre_witch", "name": "Mora, Hex Weaver", "title": "Venom & Arcane Overload",
		"hp": 72, "starting_weapon": "serpent_hex", "starting_relic": "witch_chalice",
		"unlock_cost": 60, "unlock_hint": "Unlock with 60 Star Shards or clear Act 1.",
		"accent": Color("#2dd4bf"),
		"portrait": "res://assets/sanctum/art/portraits/hero_pyre_witch.webp",
		"gem_weights": [0.95, 0.95, 1.32, 1.0, 1.15, 0.9]
	},
	{
		"id": "moon_warden", "name": "Selene's Aegis", "title": "Impenetrable Ward & Thorns",
		"hp": 96, "starting_weapon": "lunar_aegis", "starting_relic": "mirror_bulwark",
		"unlock_cost": 120, "unlock_hint": "Unlock with 120 Star Shards or forge 1 Evolution.",
		"accent": Color("#38bdf8"),
		"portrait": "res://assets/sanctum/art/portraits/hero_moon_warden.webp",
		"gem_weights": [0.95, 1.35, 0.95, 1.0, 1.0, 1.05]
	},
	{
		"id": "solar_berserker", "name": "Solarius, Sunbreaker", "title": "High-Risk Frenzy Executioner",
		"hp": 88, "starting_weapon": "solar_cleaver", "starting_relic": "frenzy_core",
		"unlock_cost": 200, "unlock_hint": "Unlock with 200 Star Shards or clear Act 3.",
		"accent": Color("#f59e0b"),
		"portrait": "res://assets/sanctum/art/portraits/hero_solar_berserker.webp",
		"gem_weights": [1.28, 0.85, 0.95, 1.25, 1.05, 0.82]
	},
]

# 8 Vampire-Survivors-style Active Weapons (Lv1..Lv5) + Evolution into Lv6 Mythic Super-Weapon
const WEAPONS: Array[Dictionary] = [
	{
		"id": "crimson_daggers", "name": "Pyre Daggers", "trigger_gem": Gem.CRIMSON,
		"evo_passive": "prism_split", "evo_id": "evo_thousand_blades",
		"evo_name": "HELLFIRE THOUSAND BLADES",
		"desc": "Crimson matches hurl tracking obsidian daggers at the front foe.",
		"evo_desc": "Every Crimson match rains homing blades across ALL enemies and ignites bonus board bursts!",
		"base_power": 11, "per_level": 6, "color": Color("#ff5964")
	},
	{
		"id": "lunar_aegis", "name": "Crescent Aegis", "trigger_gem": Gem.AZURE,
		"evo_passive": "iron_thorns", "evo_id": "evo_eclipse_bastion",
		"evo_name": "ECLIPSE BASTION",
		"desc": "Azure matches grant bonus Ward and fire a counter-slash.",
		"evo_desc": "Azure matches double Ward, reflect 100% blocked damage, and freeze enemy timers!",
		"base_power": 9, "per_level": 5, "color": Color("#38bdf8")
	},
	{
		"id": "serpent_hex", "name": "Viper Hex", "trigger_gem": Gem.JADE,
		"evo_passive": "blight_vial", "evo_id": "evo_hydra_plague",
		"evo_name": "HYDRA PLAGUE",
		"desc": "Jade matches inflict lethal stacking Venom that triggers every action.",
		"evo_desc": "Venom spreads to all enemies on kill and erupts for 2x damage on every Jade chain!",
		"base_power": 6, "per_level": 4, "color": Color("#2dd4bf")
	},
	{
		"id": "void_lightning", "name": "Astral Arc", "trigger_gem": Gem.VIOLET,
		"evo_passive": "storm_capacitor", "evo_id": "evo_tempest_wrath",
		"evo_name": "ZEUS TEMPEST WRATH",
		"desc": "Violet matches chain lightning between up to 3 enemies & apply Vulnerable.",
		"evo_desc": "Full-screen purple lightning strikes all foes twice and charges Frenzy +25%!",
		"base_power": 10, "per_level": 6, "color": Color("#c084fc")
	},
	{
		"id": "solar_cleaver", "name": "Sunbreaker Cleave", "trigger_gem": Gem.GOLD,
		"evo_passive": "gilded_greed", "evo_id": "evo_midas_supernova",
		"evo_name": "MIDAS SUPERNOVA",
		"desc": "Gold matches unleash a golden shockwave scaling with your Gold.",
		"evo_desc": "Turns Gold matches into massive AoE crits that shower extra XP Gems and Star Shards!",
		"base_power": 10, "per_level": 6, "color": Color("#fbbf24")
	},
	{
		"id": "blood_chalice", "name": "Sanguine Nova", "trigger_gem": Gem.PEARL,
		"evo_passive": "vital_heart", "evo_id": "evo_immortal_bloom",
		"evo_name": "IMMORTAL BLOOD BLOOM",
		"desc": "Pearl matches heal you and blast enemies with crimson vitality bolts.",
		"evo_desc": "Over-healing converts directly into Ward + massive radiant AoE blasts!",
		"base_power": 9, "per_level": 5, "color": Color("#fb7185")
	},
	{
		"id": "chain_meteor", "name": "Cascade Meteor", "trigger_gem": -1,
		"evo_passive": "frenzy_furnace", "evo_id": "evo_apocalypse_rain",
		"evo_name": "APOCALYPSE STARFALL",
		"desc": "Any 2+ cascade combo drops a molten meteor on the strongest foe.",
		"evo_desc": "Every cascade triggers apocalyptic meteor storms hitting all foes with guaranteed crit!",
		"base_power": 14, "per_level": 8, "color": Color("#fb923c")
	},
	{
		"id": "rune_bomb_mortar", "name": "Runic Mortar", "trigger_gem": -2,
		"evo_passive": "crit_oculus", "evo_id": "evo_oblivion_cannon",
		"evo_name": "OBLIVION SIEGE CANNON",
		"desc": "Creating or detonating any Special Rune Gem fires an explosive shell.",
		"evo_desc": "Special gems deal triple AoE devastation and spawn a free Lightning Rune!",
		"base_power": 18, "per_level": 9, "color": Color("#f43f5e")
	},
]

# 8 Vampire-Survivors-style Passive Items (Lv1..Lv5) pairing 1-to-1 with Weapons for Evolution
const PASSIVES: Array[Dictionary] = [
	{"id": "prism_split", "name": "Prism Mirror", "desc": "+18% strike damage & +1 extra projectile per level.", "stat": "strike_mult", "per_level": 0.18, "pairs_with": "crimson_daggers", "color": Color("#ff6b6b")},
	{"id": "iron_thorns", "name": "Obsidian Thorns", "desc": "+20% Ward gained & reflect +4 dmg when hit per level.", "stat": "ward_mult", "per_level": 0.20, "pairs_with": "lunar_aegis", "color": Color("#38bdf8")},
	{"id": "blight_vial", "name": "Blight Amphora", "desc": "+25% Venom potency & +1 extra Hex stack per level.", "stat": "venom_mult", "per_level": 0.25, "pairs_with": "serpent_hex", "color": Color("#2dd4bf")},
	{"id": "storm_capacitor", "name": "Aether Coil", "desc": "+22% Arcane & Totem power per level.", "stat": "totem_mult", "per_level": 0.22, "pairs_with": "void_lightning", "color": Color("#c084fc")},
	{"id": "gilded_greed", "name": "Gilded Signet", "desc": "+25% XP Gem & Gold gain per level.", "stat": "xp_gold_mult", "per_level": 0.25, "pairs_with": "solar_cleaver", "color": Color("#fbbf24")},
	{"id": "vital_heart", "name": "Heart of Ambrosia", "desc": "+15 Max HP & +25% healing power per level.", "stat": "max_hp_bonus", "per_level": 15.0, "pairs_with": "blood_chalice", "color": Color("#fb7185")},
	{"id": "frenzy_furnace", "name": "Frenzy Furnace", "desc": "+25% Frenzy charge speed & +1 free Frenzy turn per level.", "stat": "frenzy_mult", "per_level": 0.25, "pairs_with": "chain_meteor", "color": Color("#fb923c")},
	{"id": "crit_oculus", "name": "Oculus of Fate", "desc": "+10% Crit chance & +20% Crit damage per level.", "stat": "crit_chance", "per_level": 0.10, "pairs_with": "rune_bomb_mortar", "color": Color("#f43f5e")},
]

# 20 Slay-the-Spire-2 style Rule-Altering Relics (initial + unlockable codex)
const RELICS: Array[Dictionary] = [
	{"id": "blood_compass", "name": "Blood Compass", "rarity": "starter", "unlocked_default": true, "desc": "First Crimson match each battle fires a free 15-dmg Ambush Slash."},
	{"id": "witch_chalice", "name": "Witch Chalice", "rarity": "starter", "unlocked_default": true, "desc": "Start every battle inflicting 4 Venom on all enemies."},
	{"id": "mirror_bulwark", "name": "Mirror Bulwark", "rarity": "starter", "unlocked_default": true, "desc": "Start every battle with 14 Ward."},
	{"id": "frenzy_core", "name": "Frenzy Core", "rarity": "starter", "unlocked_default": true, "desc": "Start every battle at 40% Frenzy gauge."},
	{"id": "obsidian_fang", "name": "Obsidian Fang", "rarity": "common", "unlocked_default": true, "desc": "All 4+ gem matches deal +30% bonus damage."},
	{"id": "lunar_hourglass", "name": "Lunar Hourglass", "rarity": "common", "unlocked_default": true, "desc": "All enemies start combat with +1 step delay on their first intent."},
	{"id": "golden_scarab", "name": "Golden Scarab", "rarity": "common", "unlocked_default": true, "desc": "Earn +20 Gold after every combat victory."},
	{"id": "soul_magnet", "name": "Soul Magnet", "rarity": "common", "unlocked_default": true, "desc": "XP needed for Level Up reduced by 15%."},
	{"id": "venom_crown", "name": "Serpent Crown", "rarity": "uncommon", "unlocked_default": true, "desc": "Venom ticks do not decay on Bosses."},
	{"id": "totem_resonator", "name": "Totem Resonator", "rarity": "uncommon", "unlocked_default": true, "desc": "Totems trigger +35% stronger and grant +15% Frenzy."},
	{"id": "vampiric_sigil", "name": "Sanguine Sigil", "rarity": "uncommon", "unlocked_default": true, "desc": "Heal 5 HP whenever you slay an enemy."},
	{"id": "lightning_rod", "name": "Storm Rod", "rarity": "uncommon", "unlocked_default": true, "desc": "Every 5th match spawns a free Lightning Rune on the board."},
	{"id": "cracked_aegis", "name": "Cracked Aegis", "rarity": "uncommon", "unlocked_default": false, "unlock_milestone": "act1_clear", "desc": "Retain 50% of unused Ward when an enemy attacks."},
	{"id": "eclipse_lens", "name": "Eclipse Lens", "rarity": "rare", "unlocked_default": true, "desc": "Critical hits also apply 1 Vulnerable and grant +10% Frenzy."},
	{"id": "alchemist_prism", "name": "Alchemist Prism", "rarity": "rare", "unlocked_default": false, "unlock_milestone": "combo_6", "desc": "5-in-a-row creates TWO Prisms instead of one."},
	{"id": "phoenix_ash", "name": "Phoenix Ash", "rarity": "rare", "unlocked_default": false, "unlock_milestone": "first_evo", "desc": "Once per run, survive lethal damage with 40% HP and enter Frenzy!"},
	{"id": "reaper_scythe", "name": "Reaper Scythe", "rarity": "rare", "unlocked_default": false, "unlock_milestone": "elites_3", "desc": "Instantly execute non-Boss enemies below 18% HP."},
	{"id": "chronos_dice", "name": "Chronos Dice", "rarity": "rare", "unlocked_default": true, "desc": "Gain +2 extra Draft Rerolls per run."},
	{"id": "midas_idol", "name": "Midas Idol", "rarity": "boss", "unlocked_default": false, "unlock_milestone": "act2_clear", "desc": "+1% all damage per 10 Gold you hold."},
	{"id": "void_heart", "name": "Heart of Nyx", "rarity": "boss", "unlocked_default": false, "unlock_milestone": "act3_clear", "desc": "Start every battle with a random Totem already primed at 50%."},
]

# 3 Mythic Acts (StS2 progression) with backdrops, enemy pools, Elites, and Bosses
const ACTS: Array[Dictionary] = [
	{
		"index": 1, "id": "act1", "name": "Act I · Ashen Threshold",
		"backdrop": "res://assets/sanctum/art/backdrops/bg_ashen_threshold.webp",
		"accent": Color("#e63946"),
		"enemies": ["ash_shade", "ember_hound", "obsidian_acolyte"],
		"elites": ["iron_sentinel"],
		"boss": "boss_bone_warden"
	},
	{
		"index": 2, "id": "act2", "name": "Act II · Sunken Ziggurat",
		"backdrop": "res://assets/sanctum/art/backdrops/bg_sunken_ziggurat.webp",
		"accent": Color("#2dd4bf"),
		"enemies": ["venom_serpent", "obsidian_golem", "hex_cantor"],
		"elites": ["ziggurat_colossus"],
		"boss": "boss_eclipse_priest"
	},
	{
		"index": 3, "id": "act3", "name": "Act III · Obsidian Sanctum",
		"backdrop": "res://assets/sanctum/art/backdrops/bg_obsidian_sanctum.webp",
		"accent": Color("#a855f7"),
		"enemies": ["void_reaper", "obsidian_golem", "venom_serpent"],
		"elites": ["abyssal_warden"],
		"boss": "boss_eclipse_archon"
	},
]

const ENEMIES: Dictionary = {
	"ash_shade": {
		"id": "ash_shade", "name": "Ash Shade", "hp": 44, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_ash_shade.webp",
		"xp": 28, "gold": 18,
		"pattern": [
			{"type": "attack", "value": 9, "steps": 3, "label": "Slash 9"},
			{"type": "curse_board", "value": 2, "steps": 3, "label": "Curse 2 Gems"},
			{"type": "attack", "value": 12, "steps": 3, "label": "Reap 12"}
		]
	},
	"ember_hound": {
		"id": "ember_hound", "name": "Cinder Wraith", "hp": 38, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_ash_shade.webp",
		"tint": Color("#ff9f68"),
		"xp": 26, "gold": 16,
		"pattern": [
			{"type": "multi_attack", "value": 5, "hits": 2, "steps": 2, "label": "Bite 5×2"},
			{"type": "attack", "value": 11, "steps": 3, "label": "Lunge 11"}
		]
	},
	"obsidian_acolyte": {
		"id": "obsidian_acolyte", "name": "Rune Acolyte", "hp": 52, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_obsidian_golem.webp",
		"tint": Color("#9ec5fe"),
		"xp": 30, "gold": 20,
		"pattern": [
			{"type": "ward_attack", "value": 8, "ward": 10, "steps": 3, "label": "Ward+Hit 8"},
			{"type": "lock_board", "value": 2, "steps": 3, "label": "Stone Lock 2"}
		]
	},
	"iron_sentinel": {
		"id": "iron_sentinel", "name": "Bronze Executioner", "hp": 96, "tier": "elite",
		"portrait": "res://assets/sanctum/art/enemies/enemy_obsidian_golem.webp",
		"tint": Color("#f5b971"),
		"xp": 65, "gold": 48,
		"pattern": [
			{"type": "lock_board", "value": 3, "steps": 3, "label": "Stone Lock 3"},
			{"type": "attack", "value": 18, "steps": 3, "label": "Guillotine 18"},
			{"type": "ward_attack", "value": 12, "ward": 16, "steps": 3, "label": "Bulwark 12"}
		]
	},
	"boss_bone_warden": {
		"id": "boss_bone_warden", "name": "Kharos, Bone Warden", "hp": 175, "tier": "boss",
		"portrait": "res://assets/sanctum/art/enemies/boss_bone_warden.webp",
		"xp": 110, "gold": 95, "shards": 28,
		"pattern": [
			{"type": "attack", "value": 15, "steps": 3, "label": "Halberd 15"},
			{"type": "lock_board", "value": 4, "steps": 3, "label": "Crypt Seal 4"},
			{"type": "multi_attack", "value": 9, "hits": 2, "steps": 3, "label": "Soul Flurry 9×2"},
			{"type": "ward_attack", "value": 16, "ward": 22, "steps": 4, "label": "Bone Cage 16"}
		]
	},
	"venom_serpent": {
		"id": "venom_serpent", "name": "Hydra Stalker", "hp": 74, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_venom_serpent.webp",
		"xp": 42, "gold": 26,
		"pattern": [
			{"type": "curse_board", "value": 3, "steps": 3, "label": "Venom Hex 3"},
			{"type": "multi_attack", "value": 7, "hits": 2, "steps": 3, "label": "Fang 7×2"}
		]
	},
	"obsidian_golem": {
		"id": "obsidian_golem", "name": "Obsidian Golem", "hp": 92, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_obsidian_golem.webp",
		"xp": 45, "gold": 28,
		"pattern": [
			{"type": "ward_attack", "value": 14, "ward": 18, "steps": 4, "label": "Crush 14"},
			{"type": "lock_board", "value": 3, "steps": 3, "label": "Petrify 3"}
		]
	},
	"hex_cantor": {
		"id": "hex_cantor", "name": "Eclipse Cantor", "hp": 68, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_ash_shade.webp",
		"tint": Color("#c084fc"),
		"xp": 44, "gold": 28,
		"pattern": [
			{"type": "attack", "value": 15, "steps": 3, "label": "Hex Bolt 15"},
			{"type": "curse_board", "value": 3, "steps": 2, "label": "Blight 3"}
		]
	},
	"ziggurat_colossus": {
		"id": "ziggurat_colossus", "name": "Ziggurat Colossus", "hp": 148, "tier": "elite",
		"portrait": "res://assets/sanctum/art/enemies/enemy_obsidian_golem.webp",
		"tint": Color("#2dd4bf"),
		"xp": 88, "gold": 62,
		"pattern": [
			{"type": "lock_board", "value": 4, "steps": 3, "label": "Obelisk Seal 4"},
			{"type": "attack", "value": 24, "steps": 4, "label": "Quake 24"},
			{"type": "multi_attack", "value": 10, "hits": 2, "steps": 3, "label": "Slam 10×2"}
		]
	},
	"boss_eclipse_priest": {
		"id": "boss_eclipse_priest", "name": "Solin, Eclipse Hierophant", "hp": 260, "tier": "boss",
		"portrait": "res://assets/sanctum/art/enemies/enemy_venom_serpent.webp",
		"tint": Color("#fcd34d"),
		"xp": 145, "gold": 120, "shards": 42,
		"pattern": [
			{"type": "curse_board", "value": 4, "steps": 3, "label": "Eclipse Hex 4"},
			{"type": "multi_attack", "value": 11, "hits": 2, "steps": 3, "label": "Solar Lash 11×2"},
			{"type": "ward_attack", "value": 18, "ward": 30, "steps": 3, "label": "Sun Ward 18"},
			{"type": "attack", "value": 26, "steps": 4, "label": "Corona Ray 26"}
		]
	},
	"void_reaper": {
		"id": "void_reaper", "name": "Void Reaper", "hp": 110, "tier": "normal",
		"portrait": "res://assets/sanctum/art/enemies/enemy_ash_shade.webp",
		"tint": Color("#d8b4fe"),
		"xp": 58, "gold": 36,
		"pattern": [
			{"type": "multi_attack", "value": 9, "hits": 2, "steps": 3, "label": "Void Scythe 9×2"},
			{"type": "curse_board", "value": 3, "steps": 3, "label": "Rift Hex 3"}
		]
	},
	"abyssal_warden": {
		"id": "abyssal_warden", "name": "Abyssal Executioner", "hp": 198, "tier": "elite",
		"portrait": "res://assets/sanctum/art/enemies/boss_bone_warden.webp",
		"tint": Color("#c084fc"),
		"xp": 115, "gold": 80,
		"pattern": [
			{"type": "attack", "value": 28, "steps": 3, "label": "Cleaver 28"},
			{"type": "lock_board", "value": 4, "steps": 3, "label": "Void Lock 4"},
			{"type": "multi_attack", "value": 12, "hits": 2, "steps": 3, "label": "Ruin 12×2"}
		]
	},
	"boss_eclipse_archon": {
		"id": "boss_eclipse_archon", "name": "Nyx-Sol, Eclipse Archon", "hp": 380, "tier": "boss",
		"portrait": "res://assets/sanctum/art/enemies/boss_eclipse_archon.webp",
		"xp": 200, "gold": 180, "shards": 75,
		"pattern": [
			{"type": "multi_attack", "value": 13, "hits": 2, "steps": 3, "label": "Star Rend 13×2"},
			{"type": "lock_board", "value": 4, "steps": 3, "label": "Singularity 4"},
			{"type": "ward_attack", "value": 22, "ward": 38, "steps": 3, "label": "Eclipse Aegis 22"},
			{"type": "attack", "value": 34, "steps": 4, "label": "VOID NOVA 34"}
		]
	},
}

# Dark-Mythic Map Events (?)
const EVENTS: Array[Dictionary] = [
	{
		"id": "blood_altar", "title": "Altar of Molten Oath",
		"text": "A cracked obsidian bowl hums with crimson starlight. An ancient inscription demands tribute for power.",
		"choices": [
			{"label": "Offer 16 HP → Gain a Rare Relic", "action": "hp_for_relic", "cost": 16},
			{"label": "Offer 45 Gold → Upgrade a random Weapon", "action": "gold_for_upgrade", "cost": 45},
			{"label": "Walk away & recover +12 HP", "action": "heal", "value": 12}
		]
	},
	{
		"id": "whispering_ziggurat", "title": "Whispering Ziggurat",
		"text": "Six carved stone totems flicker in the mist. You may awaken one blessing before the shadows close in.",
		"choices": [
			{"label": "Awaken Helios → Gain +75 Gold & +10 Star Shards", "action": "grant_wealth", "gold": 75, "shards": 10},
			{"label": "Awaken Nyx → Trigger immediate Level-Up Draft!", "action": "free_draft"},
			{"label": "Drink Moonwater → Restore 40% Max HP", "action": "heal_pct", "value": 0.40}
		]
	},
	{
		"id": "forgotten_forge", "title": "Forgotten Forge of Hephaestus",
		"text": "Embers still breathe beneath an anvil etched with mythic sigils. The hammer awaits a bold strike.",
		"choices": [
			{"label": "Temper Weapon → +1 Level to your highest Weapon", "action": "upgrade_top_weapon"},
			{"label": "Temper Passive → +1 Level to a Passive (or gain one)", "action": "upgrade_passive"},
			{"label": "Salvage Ingots → +55 Gold & +8 Max HP", "action": "salvage", "gold": 55, "hp": 8}
		]
	},
	{
		"id": "charon_gamble", "title": "Ferryman's Wager",
		"text": "A hooded figure rattles bone dice atop an overturned obelisk. 'Risk coin, mortal, or claim modest mercy.'",
		"choices": [
			{"label": "Bet 40 Gold → Win a Relic + 25 Star Shards", "action": "gold_for_relic_shards", "cost": 40, "shards": 25},
			{"label": "Claim Mercy → Heal 25 HP & +25 Gold", "action": "heal_and_gold", "heal": 25, "gold": 25}
		]
	}
]

# Montezuma-4-style Sanctum Buildings & Permanent Upgrades (spent with Star Shards)
const SANCTUM_UPGRADES: Array[Dictionary] = [
	{"id": "totem_crimson", "category": "totem", "name": "Ares Pyre Totem", "max_level": 5, "base_cost": 18, "desc": "Pyre Totem AoE damage +25% & extra board detonation per rank."},
	{"id": "totem_azure", "category": "totem", "name": "Selene Moon Totem", "max_level": 5, "base_cost": 18, "desc": "Moon Totem Ward +25% & +1 enemy step delay at rank 3+."},
	{"id": "totem_jade", "category": "totem", "name": "Hecate Hex Totem", "max_level": 5, "base_cost": 18, "desc": "Hex Totem Venom burst multiplier +30% per rank."},
	{"id": "totem_gold", "category": "totem", "name": "Helios Sun Totem", "max_level": 5, "base_cost": 18, "desc": "Sun Totem Gold/XP shower +30% & extra Rune Bomb at rank 3+."},
	{"id": "totem_violet", "category": "totem", "name": "Nyx Storm Totem", "max_level": 5, "base_cost": 18, "desc": "Storm Totem lightning damage +25% & Frenzy gain +10% per rank."},
	{"id": "totem_pearl", "category": "totem", "name": "Persephone Shrine", "max_level": 5, "base_cost": 18, "desc": "Life Totem healing +4 & shields purified gems per rank."},
	{"id": "hall_vitality", "category": "sanctum", "name": "Hall of Vitality", "max_level": 5, "base_cost": 22, "desc": "+10 starting Max HP per rank across all heroes."},
	{"id": "frenzy_brazier", "category": "sanctum", "name": "Frenzy Brazier", "max_level": 5, "base_cost": 25, "desc": "+15% Frenzy charge speed & +1 free Frenzy turn at rank 3/5."},
	{"id": "fate_astrolabe", "category": "sanctum", "name": "Fate Astrolabe", "max_level": 4, "base_cost": 24, "desc": "+1 Draft Reroll & +1 Banish charge per run."},
	{"id": "runic_foundry", "category": "sanctum", "name": "Runic Foundry", "max_level": 5, "base_cost": 26, "desc": "+15% Special Gem blast damage & +20 starting Gold per rank."},
]

const MILESTONES: Array[Dictionary] = [
	{"id": "first_evo", "name": "Mythic Awakening", "desc": "Evolve any Weapon into a Lv6 Super-Weapon.", "reward_shards": 35, "unlocks": "Phoenix Ash Relic"},
	{"id": "combo_6", "name": "Frenzy Virtuoso", "desc": "Reach a 6+ cascade combo in a single swap.", "reward_shards": 25, "unlocks": "Alchemist Prism Relic"},
	{"id": "act1_clear", "name": "Gatebreaker", "desc": "Defeat Kharos, the Act I Bone Warden.", "reward_shards": 40, "unlocks": "Cracked Aegis Relic"},
	{"id": "elites_3", "name": "Relic Hunter", "desc": "Slay 3 Elite guardians across your runs.", "reward_shards": 30, "unlocks": "Reaper Scythe Relic"},
	{"id": "act2_clear", "name": "Ziggurat Conqueror", "desc": "Defeat Solin, the Act II Eclipse Hierophant.", "reward_shards": 55, "unlocks": "Midas Idol Relic"},
	{"id": "act3_clear", "name": "Eclipse Sovereign", "desc": "Defeat Nyx-Sol and unlock Ascension Covenants!", "reward_shards": 100, "unlocks": "Heart of Nyx + Ascension"},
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
