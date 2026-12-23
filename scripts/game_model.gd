extends RefCounted

signal changed

const Context = preload("res://scripts/learning_context.gd")
const THEMES: Array[String] = ["spring", "summer", "autumn", "winter", "ocean", "space", "jungle", "candy"]

var cards: Array[Dictionary] = []
var lesson_words: Array = []
var matched_ids: Array[String] = []
var feedback_ids: Array[String] = []
var hint_ids: Array[String] = []
var hints_used: int = 0
var selected_id: String = ""
var mistakes: int = 0
var phase: String = "waiting"
var theme_id: String = "spring"
var adventure_id: String = ""
var adventure_name: String = "Word explorers"
var age_band_id: String = "3"
var chest_state: String = "closed"
var chest_earned: bool = false
var chest_reward_pair: int = 0
var reward_theme: String = ""
var reward_id: String = ""
var error: String = ""
var last_correct: bool = false
var learning_context: Dictionary = {}


func prepare_activity(mode: String, requested_age_band_id: String, seed_value: int = -1,
	repeat_theme: bool = false, requested_context: Dictionary = {}) -> bool:
	var next_context: Dictionary = requested_context if not requested_context.is_empty() else Context.growth(int(requested_age_band_id), mode)
	if mode != "word_jelly" or not Context.validate(next_context).is_empty() \
		or next_context.mode != mode:
		error = "Choose an available game and learning age."
		return false
	var rng := RandomNumberGenerator.new()
	if seed_value < 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	if not repeat_theme:
		theme_id = THEMES[rng.randi_range(0, THEMES.size() - 1)]
	cards.clear()
	lesson_words.clear()
	matched_ids.clear()
	feedback_ids.clear()
	hint_ids.clear()
	selected_id = ""
	hints_used = 0
	mistakes = 0
	phase = "waiting"
	age_band_id = requested_age_band_id
	adventure_id = ""
	adventure_name = "Your learning path"
	chest_state = "closed"
	chest_earned = false
	chest_reward_pair = 0
	reward_theme = ""
	reward_id = ""
	error = ""
	last_correct = false
	learning_context = Context.freeze(next_context)
	changed.emit()
	return true


func set_theme(id: String) -> bool:
	if not THEMES.has(id) or chest_state == "opening":
		return false
	if theme_id != id:
		theme_id = id
		changed.emit()
	return true
