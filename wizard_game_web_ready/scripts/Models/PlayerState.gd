class_name PlayerState
extends RefCounted

var index: int = 0
var name: String = ""
var is_ai: bool = false
var cards: Array = []
var generic_health_points: int = 0

var has_round_spell: bool = false
var current_round_spell: int = GameEnums.RoundSpellType.IMPERIO
var has_used_round_spell_this_round: bool = false

func _init(p_index: int = 0, p_name: String = "", p_is_ai: bool = false) -> void:
	index = p_index
	name = p_name
	is_ai = p_is_ai
	cards = []
	generic_health_points = 0

func can_use_round_spell() -> bool:
	return has_round_spell and not has_used_round_spell_this_round

func alive_count() -> int:
	var c: int = 0
	for card in cards:
		if card.is_alive():
			c += 1
	return c

func has_living_cards() -> bool:
	return alive_count() > 0

func assign_round_spell(spell: int) -> void:
	has_round_spell = true
	current_round_spell = spell
	has_used_round_spell_this_round = false

func replenish_generic_health() -> void:
	generic_health_points += alive_count()

func on_turn_start() -> void:
	for card in cards:
		if card.is_alive():
			card.on_turn_start()

func on_turn_end() -> void:
	for card in cards:
		if card.is_alive():
			card.on_turn_end()

func spend_generic_health(amount: int) -> bool:
	if generic_health_points >= amount:
		generic_health_points -= amount
		return true
	return false

func get_synergies() -> Array:
	return HouseSynergyCalculator.get_active_synergies(cards)
