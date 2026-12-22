class_name HouseSynergyCalculator
extends RefCounted

static func count_houses(cards: Array, alive_only: bool = true) -> Dictionary:
	var counts: Dictionary = {
		GameEnums.House.GRYFFINDOR: 0,
		GameEnums.House.SLYTHERIN: 0,
		GameEnums.House.RAVENCLAW: 0,
		GameEnums.House.HUFFLEPUFF: 0
	}
	for card in cards:
		if not alive_only or card.is_alive():
			counts[card.house] += 1
	return counts

static func get_gryffindor_dodge_chance(gryffindor_count: int) -> float:
	return float(gryffindor_count) * 0.10

static func get_slytherin_damage_multiplier(slytherin_count: int) -> float:
	if slytherin_count <= 1:
		return 1.0
	return 1.0 + float(slytherin_count - 1) * 0.5

static func has_ravenclaw_shared_cast(ravenclaw_count: int) -> bool:
	return ravenclaw_count >= 2

static func has_hufflepuff_shared_heal(hufflepuff_count: int) -> bool:
	return hufflepuff_count >= 2

static func get_active_synergies(cards: Array) -> Array:
	var counts = count_houses(cards)
	var result: Array = []

	var g_count: int = counts[GameEnums.House.GRYFFINDOR]
	if g_count > 0:
		var dodge = get_gryffindor_dodge_chance(g_count)
		result.append({
			"house": GameEnums.House.GRYFFINDOR,
			"count": g_count,
			"description": "Gryffindor (%dx): +%d%% Dodge Chance" % [g_count, int(round(dodge * 100.0))]
		})

	var s_count: int = counts[GameEnums.House.SLYTHERIN]
	if s_count > 0:
		var mult = get_slytherin_damage_multiplier(s_count)
		result.append({
			"house": GameEnums.House.SLYTHERIN,
			"count": s_count,
			"description": "Slytherin (%dx): %.1fx Damage Multiplier" % [s_count, mult]
		})

	var r_count: int = counts[GameEnums.House.RAVENCLAW]
	if r_count > 0:
		var shared = has_ravenclaw_shared_cast(r_count)
		result.append({
			"house": GameEnums.House.RAVENCLAW,
			"count": r_count,
			"description": ("Ravenclaw (%dx): Shared Cast Charging Active" % r_count) if shared else ("Ravenclaw (%dx): Needs 2+ for shared cast" % r_count)
		})

	var h_count: int = counts[GameEnums.House.HUFFLEPUFF]
	if h_count > 0:
		var shared_h = has_hufflepuff_shared_heal(h_count)
		result.append({
			"house": GameEnums.House.HUFFLEPUFF,
			"count": h_count,
			"description": ("Hufflepuff (%dx): Shared Heal Active" % h_count) if shared_h else ("Hufflepuff (%dx): Needs 2+ for shared heal" % h_count)
		})

	return result
