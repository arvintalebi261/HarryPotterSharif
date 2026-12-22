class_name CardStats
extends RefCounted

var max_hp: int = 100
var base_damage: int = 8
var defense: float = 1.0
var dodge_chance: float = 0.10
var cast_per_attack: int = 1
var heal_potency: float = 1.0

func _init(p_max_hp: int = 100, p_base_damage: int = 8, p_defense: float = 1.0, p_dodge_chance: float = 0.10, p_cast_per_attack: int = 1, p_heal_potency: float = 1.0) -> void:
	max_hp = p_max_hp
	base_damage = p_base_damage
	defense = p_defense
	dodge_chance = p_dodge_chance
	cast_per_attack = p_cast_per_attack
	heal_potency = p_heal_potency

func duplicate_stats() -> CardStats:
	return CardStats.new(max_hp, base_damage, defense, dodge_chance, cast_per_attack, heal_potency)
