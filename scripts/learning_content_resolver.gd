extends RefCounted
## Eligibility is resolved before a game is constructed; drafts never enter play.

const Context = preload("res://scripts/learning_context.gd")
const Data = preload("res://scripts/game_data.gd")
const GrowthMorphology = preload("res://scripts/growth_morphology.gd")
const MODE_SKILLS: Dictionary = {"word_jelly": "spelling"}


static func resolve_growth(context: Dictionary, words: Array, cross_age_jelly: bool = false) -> Dictionary:
	var problem: String = Context.validate(context)
	if not problem.is_empty() or context.get("track") != "growth":
		return _failure(problem if not problem.is_empty() else "Growth needs a Growth context.")
	var age: int = int(context.module_id)
	var mode: String = context.mode
	var eligible: Array[Dictionary] = []
	for candidate in words:
		if not candidate is Dictionary or candidate.get("track", "growth") != "growth":
			continue
		if Data.word_age(candidate) != age and not (mode == "word_jelly" and cross_age_jelly):
			continue
		var word: Dictionary = GrowthMorphology.decorate(candidate) if mode == "word_jelly" else candidate
		if _growth_supports(word, mode):
			eligible.append(word.duplicate(true))
	return _result(context, eligible, [], "growth_garden")


static func _result(context: Dictionary, words: Array[Dictionary], expressions: Array,
		theme_id: String) -> Dictionary:
	var mode: String = context.mode
	if words.is_empty():
		return _failure("This module does not have enough eligible content for this game.", "mode_unavailable")
	return {"ok": true, "error": "", "context": Context.freeze(context), "words": words,
		"expressions": expressions, "theme_id": theme_id, "skill": MODE_SKILLS[mode]}


static func _growth_supports(word: Dictionary, mode: String) -> bool:
	if not word.get("id") is String or not word.get("text") is String:
		return false
	if mode == "word_jelly":
		return word.get("morphology_status") == "reviewed" and word.get("morphology") is Dictionary \
			and not str(word.get("audio", "")).is_empty()
	return false


static func _failure(message: String, code: String = "invalid_content") -> Dictionary:
	return {"ok": false, "error": message, "code": code, "words": [], "expressions": []}
