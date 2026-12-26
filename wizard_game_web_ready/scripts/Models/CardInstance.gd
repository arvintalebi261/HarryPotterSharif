class_name CardInstance
extends RefCounted

static var _next_id: int = 1

var id: String = ""
var name: String = ""
var title: String = ""
var house: int = GameEnums.House.GRYFFINDOR
var type: int = GameEnums.CardType.DUELIST
var stats: CardStats = CardStats.new()
var image_path: String = ""

var current_hp: int = 100
var cast_potential: int = 0
var owner_player_index: int = 0

# Main Spell Status Effects
var has_protego_shield: bool = false
var protego_duration: int = 0

var is_disarmed: bool = false
var disarmed_duration: int = 0

var is_crucio_cursed: bool = false
var has_acted_this_turn: bool = false
var was_healed: bool = false

# Round Spell Status Effects
var is_stunned: bool = false
var stun_duration: int = 0

var burn_duration: int = 0
var bleed_duration: int = 0
var rooted_duration: int = 0
var leg_locked_duration: int = 0
var flame_wall_duration: int = 0
var mind_exposed_duration: int = 0
var dark_mark_duration: int = 0
var shield_armor: int = 0
var lumos_duration: int = 0
var nox_duration: int = 0
var salvio_hexia_duration: int = 0

func _init(p_name: String = "", p_title: String = "", p_house: int = GameEnums.House.GRYFFINDOR, p_type: int = GameEnums.CardType.DUELIST, p_stats: CardStats = null, p_image_path: String = "", p_owner_index: int = 0) -> void:
	id = "card_%d" % _next_id
	_next_id += 1
	name = p_name
	title = p_title
	house = p_house
	type = p_type
	stats = p_stats if p_stats != null else CardStats.new()
	image_path = p_image_path
	current_hp = stats.max_hp
	cast_potential = 0
	owner_player_index = p_owner_index

func is_alive() -> bool:
	return current_hp > 0

func can_act() -> bool:
	return is_alive() and not is_disarmed and not is_stunned and not has_acted_this_turn

func take_damage(amount: int, bypass_armor: bool = false) -> void:
	if amount <= 0:
		return
	var remaining: int = amount
	if not bypass_armor and shield_armor > 0:
		var absorbed: int = mini(shield_armor, remaining)
		shield_armor -= absorbed
		remaining -= absorbed
	if remaining > 0:
		current_hp = maxi(0, current_hp - remaining)

func get_incoming_damage_multiplier() -> float:
	var mult: float = 1.0
	if mind_exposed_duration > 0:
		mult += 0.30
	if dark_mark_duration > 0:
		mult += 0.25
	if flame_wall_duration > 0:
		mult *= 0.60
	return mult

func can_receive_heal() -> bool:
	return is_alive() and not was_healed and current_hp < stats.max_hp

func heal(amount: int) -> int:
	if not is_alive():
		return 0
	var old_hp: int = current_hp
	current_hp = mini(stats.max_hp, current_hp + amount)
	return current_hp - old_hp

func add_cast_potential(amount: int) -> void:
	cast_potential = maxi(0, cast_potential + amount)

func spend_cast_potential(amount: int) -> bool:
	if cast_potential >= amount:
		cast_potential -= amount
		return true
	return false

func apply_protego(duration: int = 1) -> void:
	has_protego_shield = true
	protego_duration = duration

func apply_disarm(duration: int = 1) -> void:
	is_disarmed = true
	disarmed_duration = duration

func apply_crucio() -> void:
	is_crucio_cursed = true

func apply_stun(duration: int = 1) -> void:
	is_stunned = true
	stun_duration = maxi(stun_duration, duration)

func apply_burn(duration: int = 2) -> void:
	burn_duration = maxi(burn_duration, duration)

func apply_bleed(duration: int = 2) -> void:
	bleed_duration = maxi(bleed_duration, duration)

func apply_rooted(duration: int = 2) -> void:
	rooted_duration = maxi(rooted_duration, duration)

func apply_leg_lock(duration: int = 1) -> void:
	leg_locked_duration = maxi(leg_locked_duration, duration)

func apply_flame_wall(duration: int = 2) -> void:
	flame_wall_duration = maxi(flame_wall_duration, duration)

func apply_mind_exposed(duration: int = 2) -> void:
	mind_exposed_duration = maxi(mind_exposed_duration, duration)

func apply_dark_mark(duration: int = 2) -> void:
	dark_mark_duration = maxi(dark_mark_duration, duration)

func add_shield_armor(amount: int) -> void:
	if amount > 0:
		shield_armor += amount

func apply_lumos(duration: int = 2) -> void:
	nox_duration = 0
	lumos_duration = maxi(lumos_duration, duration)

func apply_nox(duration: int = 2) -> void:
	lumos_duration = 0
	nox_duration = maxi(nox_duration, duration)

func apply_salvio_hexia(duration: int = 2) -> void:
	salvio_hexia_duration = maxi(salvio_hexia_duration, duration)

func cleanse_by_water() -> void:
	burn_duration = 0
	dark_mark_duration = 0
	lumos_duration = 0

func on_turn_start() -> void:
	has_acted_this_turn = false

	if has_protego_shield:
		protego_duration -= 1
		if protego_duration <= 0:
			has_protego_shield = false

	if flame_wall_duration > 0:
		flame_wall_duration -= 1
	if nox_duration > 0:
		nox_duration -= 1
	if salvio_hexia_duration > 0:
		salvio_hexia_duration -= 1

func on_turn_end() -> void:
	if is_disarmed:
		disarmed_duration -= 1
		if disarmed_duration <= 0:
			is_disarmed = false

	if is_stunned:
		stun_duration -= 1
		if stun_duration <= 0:
			is_stunned = false

	if rooted_duration > 0:
		rooted_duration -= 1
	if leg_locked_duration > 0:
		leg_locked_duration -= 1
	if mind_exposed_duration > 0:
		mind_exposed_duration -= 1
	if dark_mark_duration > 0:
		dark_mark_duration -= 1
	if lumos_duration > 0:
		lumos_duration -= 1

func clone_for_owner(new_owner: int) -> CardInstance:
	var c = CardInstance.new(name, title, house, type, stats.duplicate_stats(), image_path, new_owner)
	c.current_hp = stats.max_hp
	c.cast_potential = 0
	return c