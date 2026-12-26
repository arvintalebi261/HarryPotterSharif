class_name PlayerState
extends RefCounted

# Healing balance: change these to tune the game
# Each card can be healed once; the amount is multiplied by that card's heal_potency
const HEALS_REFRESH_EVERY_ROUND := true  # false = once per match
const HEAL_WITHOUT_HEALER := 6
const HEAL_WITH_HEALER := 12

var index: int = 0
var name: String = ""
var is_ai: bool = false
var cards: Array = []
# Number of living cards that have not been healed yet
var generic_health_points: int:
	get:
		var c: int = 0
		for card in cards:
			if card.is_alive() and not card.was_healed:
				c += 1
		return c

var has_round_spell: bool = false
var current_round_spell: int = GameEnums.RoundSpellType.IMPERIO
var has_used_round_spell_this_round: bool = false

func _init(p_index: int = 0, p_name: String = "", p_is_ai: bool = false) -> void:
	index = p_index
	name = p_name
	is_ai = p_is_ai
	cards = []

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

func reset_heals() -> void:
	if HEALS_REFRESH_EVERY_ROUND:
		for card in cards:
			card.was_healed = false

func has_living_healer() -> bool:
	for card in cards:
		if card.is_alive() and card.type == GameEnums.CardType.HEALER:
			return true
	return false

func heal_amount(target: CardInstance) -> int:
	var base: int = HEAL_WITH_HEALER if has_living_healer() else HEAL_WITHOUT_HEALER
	return int(round(base * target.stats.heal_potency))

func on_turn_start() -> void:
	for card in cards:
		if card.is_alive():
			card.on_turn_start()

func on_turn_end() -> void:
	for card in cards:
		if card.is_alive():
			card.on_turn_end()

func get_synergies() -> Array:
	return HouseSynergyCalculator.get_active_synergies(cards)