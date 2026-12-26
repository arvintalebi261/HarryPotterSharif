class_name BattleEngine
extends RefCounted

signal log_emitted(message: String)
signal state_changed()
signal game_over(winner_index: int)
signal attack_executed(attacker: CardInstance, defender: CardInstance, result: Dictionary)
signal spell_executed(caster: CardInstance, spell_type: int, target: CardInstance, result: Dictionary)
signal round_spell_executed(caster: CardInstance, spell_type: int, target: CardInstance, result: Dictionary)
signal heal_executed(target: CardInstance, result: Dictionary)
signal synergy_triggered(house: int, trigger_card: CardInstance)
signal card_defeated_by_dot(card: CardInstance)

var player1: PlayerState
var player2: PlayerState

var current_round: int = 1
var active_player_index: int = 0
var _starting_player_index: int = 0
var is_game_over: bool = false
var winner_player_index: int = -1

func _init(player2_is_ai: bool = true) -> void:
	player1 = PlayerState.new(0, "Player 1", false)
	player2 = PlayerState.new(1, "AI Wizard" if player2_is_ai else "Player 2", player2_is_ai)

func active_player() -> PlayerState:
	return player1 if active_player_index == 0 else player2

func opponent_player() -> PlayerState:
	return player2 if active_player_index == 0 else player1

func _new_result() -> Dictionary:
	return {
		"outcome": GameEnums.ActionOutcome.SUCCESS,
		"message": "",
		"damage_dealt": 0,
		"healing_done": 0,
		"target_defeated": false
	}

func start_new_match(starting_player_index: int = 0) -> void:
	current_round = 1
	_starting_player_index = 1 if starting_player_index == 1 else 0
	active_player_index = _starting_player_index
	is_game_over = false
	winner_player_index = -1

	player1.cards = CardCatalog.draw_hand(0)
	player2.cards = CardCatalog.draw_hand(1)

	_log("🏁 A new duel has begun! Both players drew 5 random wizards.")
	_start_round()

func _start_round() -> void:
	_log("\n🔔 --- Round %d Commenced --- 🔔" % current_round)

	player1.reset_heals()
	player2.reset_heals()

	active_player().on_turn_start()

	var p1_spell = SpellCatalog.get_random_round_spell()
	var p2_spell = SpellCatalog.get_random_round_spell()
	player1.assign_round_spell(p1_spell)
	player2.assign_round_spell(p2_spell)

	var p1_def = SpellCatalog.get_round_spell(p1_spell)
	var p2_def = SpellCatalog.get_round_spell(p2_spell)
	_log("📜 Round Spells dealt: %s [%s %s] | %s [%s %s]" % [player1.name, p1_def["icon"], p1_def["name"], player2.name, p2_def["icon"], p2_def["name"]])
	_log("💖 Heals ready: Player 1 (%d cards) | Player 2 (%d cards)" % [player1.generic_health_points, player2.generic_health_points])

	_tick_damage_over_time(player1)
	_tick_damage_over_time(player2)

	_check_game_over_condition()
	state_changed.emit()

func _tick_damage_over_time(player: PlayerState) -> void:
	for card in player.cards:
		if not card.is_alive():
			continue

		if card.is_crucio_cursed:
			const CURSE_DMG := 8
			card.take_damage(CURSE_DMG, true)
			_log("🩸 Crucio curse burned %s: -%d HP (%d/%d)" % [card.name, CURSE_DMG, card.current_hp, card.stats.max_hp])
			if not card.is_alive():
				_log("💀 %s was destroyed by the Crucio curse!" % card.name)
				card_defeated_by_dot.emit(card)
				continue

		if card.burn_duration > 0 and card.is_alive():
			const BURN_DMG := 5
			card.take_damage(BURN_DMG)
			card.burn_duration -= 1
			_log("🔥 Incendio burn seared %s: -%d HP (%d/%d)" % [card.name, BURN_DMG, card.current_hp, card.stats.max_hp])
			if not card.is_alive():
				_log("💀 %s succumbed to Incendio flames!" % card.name)
				card_defeated_by_dot.emit(card)
				continue

		if card.bleed_duration > 0 and card.is_alive():
			const BLEED_DMG := 6
			card.take_damage(BLEED_DMG)
			card.bleed_duration -= 1
			_log("🩸 Sectumsempra wounds bled %s: -%d HP (%d/%d)" % [card.name, BLEED_DMG, card.current_hp, card.stats.max_hp])
			if not card.is_alive():
				_log("💀 %s fell from Sectumsempra wounds!" % card.name)
				card_defeated_by_dot.emit(card)

func execute_attack(attacker: CardInstance, defender: CardInstance) -> Dictionary:
	var result = _new_result()

	if is_game_over:
		result["outcome"] = GameEnums.ActionOutcome.INVALID_TARGET
		return result

	if not attacker.is_alive() or not defender.is_alive():
		result["outcome"] = GameEnums.ActionOutcome.TARGET_DEAD
		result["message"] = "Selected card is no longer alive!"
		return result

	if attacker.is_disarmed or attacker.is_stunned:
		result["outcome"] = GameEnums.ActionOutcome.DISARMED_OR_ALREADY_ACTED
		result["message"] = "%s is incapacitated and cannot attack!" % attacker.name
		return result

	if attacker.has_acted_this_turn:
		result["outcome"] = GameEnums.ActionOutcome.DISARMED_OR_ALREADY_ACTED
		result["message"] = "%s has already acted this round!" % attacker.name
		return result

	var dodge_chance = calculate_dodge_chance(defender, opponent_player())
	var dodged = randf() < dodge_chance

	if dodged:
		result["outcome"] = GameEnums.ActionOutcome.DODGED
		result["message"] = "💨 %s dodged %s's strike! (%d%% dodge chance)" % [defender.name, attacker.name, int(round(dodge_chance * 100.0))]
		_log(result["message"])
	else:
		var base_damage: int = attacker.stats.base_damage
		var slytherin_mult: float = 1.0
		if attacker.house == GameEnums.House.SLYTHERIN:
			var house_counts = HouseSynergyCalculator.count_houses(active_player().cards)
			slytherin_mult = HouseSynergyCalculator.get_slytherin_damage_multiplier(house_counts[GameEnums.House.SLYTHERIN])

		var incoming_mult = defender.get_incoming_damage_multiplier()
		var final_damage: int = maxi(1, int(round(float(base_damage) * slytherin_mult * incoming_mult)))
		defender.take_damage(final_damage)

		result["outcome"] = GameEnums.ActionOutcome.SUCCESS
		result["damage_dealt"] = final_damage
		result["target_defeated"] = not defender.is_alive()
		result["message"] = "⚔️ %s attacked %s: dealt %d damage! (HP: %d/%d)" % [attacker.name, defender.name, final_damage, defender.current_hp, defender.stats.max_hp]
		if slytherin_mult > 1.0:
			result["message"] += " [Slytherin Bonus: %.1fx]" % slytherin_mult
		_log(result["message"])

		if defender.flame_wall_duration > 0 and attacker.is_alive():
			const REFLECT_DMG := 5
			attacker.take_damage(REFLECT_DMG)
			_log("🌋 Partis Temporus flames scorched %s for -%d HP! (%d/%d)" % [attacker.name, REFLECT_DMG, attacker.current_hp, attacker.stats.max_hp])

		if result["target_defeated"]:
			_log("💀 Enemy wizard %s was defeated!" % defender.name)

	var cast_gain: int = attacker.stats.cast_per_attack
	attacker.add_cast_potential(cast_gain)
	_log("✨ %s gained +%d Cast Potential (Total: %d)" % [attacker.name, cast_gain, attacker.cast_potential])

	if attacker.house == GameEnums.House.RAVENCLAW:
		var hc = HouseSynergyCalculator.count_houses(active_player().cards)
		if HouseSynergyCalculator.has_ravenclaw_shared_cast(hc[GameEnums.House.RAVENCLAW]):
			synergy_triggered.emit(GameEnums.House.RAVENCLAW, attacker)
			for ally in active_player().cards:
				if ally.is_alive() and ally.house == GameEnums.House.RAVENCLAW and ally != attacker:
					ally.add_cast_potential(cast_gain)
					_log("🦅 Ravenclaw Synergy: %s also gained +%d Cast Potential (Total: %d)" % [ally.name, cast_gain, ally.cast_potential])

	if attacker.house == GameEnums.House.SLYTHERIN:
		var hc_s = HouseSynergyCalculator.count_houses(active_player().cards)
		if hc_s[GameEnums.House.SLYTHERIN] >= 2:
			synergy_triggered.emit(GameEnums.House.SLYTHERIN, attacker)

	if defender.house == GameEnums.House.GRYFFINDOR and result["outcome"] == GameEnums.ActionOutcome.DODGED:
		synergy_triggered.emit(GameEnums.House.GRYFFINDOR, defender)

	attacker.has_acted_this_turn = true
	attack_executed.emit(attacker, defender, result)
	_check_game_over_condition()
	state_changed.emit()
	return result

func execute_spell(caster: CardInstance, spell_type: int, target: CardInstance) -> Dictionary:
	var result = _new_result()
	var def = SpellCatalog.get_main_spell(spell_type)

	if is_game_over:
		result["outcome"] = GameEnums.ActionOutcome.INVALID_TARGET
		return result

	if not caster.is_alive():
		result["outcome"] = GameEnums.ActionOutcome.TARGET_DEAD
		return result

	if caster.is_disarmed or caster.is_stunned or caster.has_acted_this_turn:
		result["outcome"] = GameEnums.ActionOutcome.DISARMED_OR_ALREADY_ACTED
		result["message"] = "%s cannot cast spells (Disarmed, Stunned, or already acted)." % caster.name
		return result

	if caster.cast_potential < def["required_potential"]:
		result["outcome"] = GameEnums.ActionOutcome.NOT_ENOUGH_RESOURCES
		result["message"] = "Insufficient Cast Potential! Requires %d (Current: %d)." % [def["required_potential"], caster.cast_potential]
		return result

	if def["is_offensive"]:
		if not target.is_alive():
			result["outcome"] = GameEnums.ActionOutcome.TARGET_DEAD
			result["message"] = "Target is already dead!"
			return result

		if target.has_protego_shield:
			caster.spend_cast_potential(def["cost"])
			caster.has_acted_this_turn = true
			result["outcome"] = GameEnums.ActionOutcome.BLOCKED_BY_PROTEGO
			result["message"] = "🛡️ Spell %s was completely absorbed by %s's Protego Shield!" % [def["name"], target.name]
			_log(result["message"])
			spell_executed.emit(caster, spell_type, target, result)
			state_changed.emit()
			return result

		var dodge_chance = calculate_dodge_chance(target, opponent_player())
		if randf() < dodge_chance:
			caster.spend_cast_potential(def["cost"])
			caster.has_acted_this_turn = true
			result["outcome"] = GameEnums.ActionOutcome.DODGED
			result["message"] = "💨 %s dodged the spell %s! (%d%% dodge chance)" % [target.name, def["name"], int(round(dodge_chance * 100.0))]
			_log(result["message"])
			spell_executed.emit(caster, spell_type, target, result)
			state_changed.emit()
			return result

	caster.spend_cast_potential(def["cost"])
	caster.has_acted_this_turn = true
	result["outcome"] = GameEnums.ActionOutcome.SUCCESS

	match spell_type:
		GameEnums.SpellType.PROTEGO:
			target.apply_protego(1)
			result["message"] = "🛡️ %s cast Protego on %s! Immune to all enemy spells for 1 round." % [caster.name, target.name]
		GameEnums.SpellType.EXPELLIARMUS:
			target.apply_disarm(1)
			result["message"] = "⚡ %s cast Expelliarmus! %s is disarmed for 1 round." % [caster.name, target.name]
		GameEnums.SpellType.CRUCIO:
			target.apply_crucio()
			result["message"] = "🔥 %s cast Crucio on %s! 8 permanent damage every round." % [caster.name, target.name]
		GameEnums.SpellType.AVADA_KEDAVRA:
			target.shield_armor = 0
			target.take_damage(target.current_hp, true)
			result["target_defeated"] = true
			result["message"] = "💀⚡ %s cast Avada Kedavra! %s was instantly killed!" % [caster.name, target.name]

	_log(result["message"])
	spell_executed.emit(caster, spell_type, target, result)
	_check_game_over_condition()
	state_changed.emit()
	return result

func execute_round_spell(caster: CardInstance, target: CardInstance = null) -> Dictionary:
	var result = _new_result()

	if is_game_over:
		result["outcome"] = GameEnums.ActionOutcome.INVALID_TARGET
		return result

	if not caster.is_alive():
		result["outcome"] = GameEnums.ActionOutcome.TARGET_DEAD
		result["message"] = "Selected caster is no longer alive!"
		return result

	if caster.owner_player_index != active_player_index:
		result["outcome"] = GameEnums.ActionOutcome.INVALID_TARGET
		result["message"] = "Cannot cast with an opponent's wizard!"
		return result

	if not caster.can_act():
		result["outcome"] = GameEnums.ActionOutcome.DISARMED_OR_ALREADY_ACTED
		result["message"] = "%s cannot cast the Round Spell right now." % caster.name
		return result

	if not active_player().can_use_round_spell():
		result["outcome"] = GameEnums.ActionOutcome.ROUND_SPELL_ALREADY_USED
		result["message"] = "Round Spell has already been used this round!"
		return result

	var spell_type: int = active_player().current_round_spell
	var def = SpellCatalog.get_round_spell(spell_type)
	var target_type: int = def["target_type"]

	if target_type == GameEnums.RoundSpellTargetType.SINGLE_ENEMY:
		if target == null or not target.is_alive() or target.owner_player_index == active_player_index:
			result["outcome"] = GameEnums.ActionOutcome.INVALID_TARGET
			result["message"] = "Please select a living enemy wizard as target!"
			return result

		if target.has_protego_shield:
			active_player().has_used_round_spell_this_round = true
			caster.has_acted_this_turn = true
			result["outcome"] = GameEnums.ActionOutcome.BLOCKED_BY_PROTEGO
			result["message"] = "🛡️ %s was completely absorbed by %s's Protego Shield!" % [def["name"], target.name]
			_log(result["message"])
			round_spell_executed.emit(caster, spell_type, target, result)
			state_changed.emit()
			return result

		if def["can_be_dodged"]:
			var dodge_chance = calculate_dodge_chance(target, opponent_player())
			if randf() < dodge_chance:
				active_player().has_used_round_spell_this_round = true
				caster.has_acted_this_turn = true
				result["outcome"] = GameEnums.ActionOutcome.DODGED
				result["message"] = "💨 %s dodged %s! (%d%% dodge chance)" % [target.name, def["name"], int(round(dodge_chance * 100.0))]
				_log(result["message"])
				round_spell_executed.emit(caster, spell_type, target, result)
				state_changed.emit()
				return result
	elif target_type == GameEnums.RoundSpellTargetType.SINGLE_ALLY:
		if target == null or not target.is_alive() or target.owner_player_index != active_player_index:
			result["outcome"] = GameEnums.ActionOutcome.INVALID_TARGET
			result["message"] = "Please select a living friendly wizard as target!"
			return result

	active_player().has_used_round_spell_this_round = true
	caster.has_acted_this_turn = true
	result["outcome"] = GameEnums.ActionOutcome.SUCCESS

	match spell_type:
		GameEnums.RoundSpellType.IMPERIO:
			var other_enemies: Array = []
			for c in opponent_player().cards:
				if c.is_alive() and c != target:
					other_enemies.append(c)
			var victim: CardInstance = other_enemies[randi() % other_enemies.size()] if other_enemies.size() > 0 else target
			var dmg: int = maxi(1, int(round(float(target.stats.base_damage) * victim.get_incoming_damage_multiplier())))
			victim.take_damage(dmg)
			result["damage_dealt"] = dmg
			result["target_defeated"] = not victim.is_alive()
			if victim == target:
				result["message"] = "🌀 %s cast Imperio! %s struck itself for %d damage!" % [caster.name, target.name, dmg]
			else:
				result["message"] = "🌀 %s cast Imperio on %s, forcing it to attack %s for %d damage!" % [caster.name, target.name, victim.name, dmg]

		GameEnums.RoundSpellType.STUPEFY:
			var dmg: int = maxi(1, int(round(10.0 * target.get_incoming_damage_multiplier())))
			target.take_damage(dmg)
			target.apply_stun(1)
			result["damage_dealt"] = dmg
			result["target_defeated"] = not target.is_alive()
			result["message"] = "💫 %s cast Stupefy on %s: dealt %d damage and stunned them for 1 round!" % [caster.name, target.name, dmg]

		GameEnums.RoundSpellType.LOCOMOTOR_MORTIS:
			target.apply_stun(1)
			target.apply_leg_lock(1)
			result["message"] = "🧊 %s cast Locomotor Mortis! %s is frozen for 1 round and their dodge is halved!" % [caster.name, target.name]

		GameEnums.RoundSpellType.PETRIFICUS_TOTALUS:
			var dmg: int = maxi(1, int(round(8.0 * target.get_incoming_damage_multiplier())))
			target.take_damage(dmg)
			target.apply_rooted(2)
			result["damage_dealt"] = dmg
			result["target_defeated"] = not target.is_alive()
			result["message"] = "⛓️ %s cast Petrificus Totalus on %s: dealt %d damage and chained their legs (0%% dodge for 2 rounds)!" % [caster.name, target.name, dmg]

		GameEnums.RoundSpellType.INCENDIO:
			var dmg: int = maxi(1, int(round(12.0 * target.get_incoming_damage_multiplier())))
			target.take_damage(dmg)
			target.apply_burn(2)
			result["damage_dealt"] = dmg
			result["target_defeated"] = not target.is_alive()
			result["message"] = "🔥 %s cast Incendio on %s: dealt %d damage + Burn (5 dmg/round for 2 rounds)!" % [caster.name, target.name, dmg]

		GameEnums.RoundSpellType.PARTIS_TEMPORUS:
			target.apply_flame_wall(2)
			result["message"] = "🌋 %s conjured Partis Temporus around %s! -40%% incoming damage & 5 burn reflect for 2 rounds." % [caster.name, target.name]

		GameEnums.RoundSpellType.LEGILIMENS:
			target.apply_mind_exposed(2)
			caster.add_cast_potential(2)
			result["message"] = "🧠 %s cast Legilimens on %s! Target takes +30%% damage for 2 rounds & %s gained +2 Cast Potential!" % [caster.name, target.name, caster.name]

		GameEnums.RoundSpellType.PROTEGO_MAXIMA:
			var cnt: int = 0
			for ally in active_player().cards:
				if ally.is_alive():
					ally.add_shield_armor(14)
					cnt += 1
			result["message"] = "🏰 %s raised Protego Maxima! All %d living allies gained +14 Protective Shield Armor." % [caster.name, cnt]

		GameEnums.RoundSpellType.SALVIO_HEXIA:
			var cnt: int = 0
			for ally in active_player().cards:
				if ally.is_alive():
					ally.apply_salvio_hexia(2)
					cnt += 1
			result["message"] = "🌿 %s cast Salvio Hexia! All %d living allies gained +15%% Dodge Chance for 2 rounds." % [caster.name, cnt]

		GameEnums.RoundSpellType.AGUAMENTI:
			target.cleanse_by_water()
			var healed = target.heal(active_player().heal_amount(target))
			result["healing_done"] = healed
			result["message"] = "💧 %s cast Aguamenti on %s: extinguished debuffs and restored +%d HP!" % [caster.name, target.name, healed]

		GameEnums.RoundSpellType.ACCIO:
			var stolen: int = mini(2, target.cast_potential)
			if stolen > 0:
				target.spend_cast_potential(stolen)
				caster.add_cast_potential(stolen)
			result["message"] = "🧲 %s cast Accio on %s: stole %d Cast Potential!" % [caster.name, target.name, stolen]

		GameEnums.RoundSpellType.MORSMORDRE:
			var affected: int = 0
			for enemy in opponent_player().cards:
				if enemy.is_alive() and not enemy.has_protego_shield:
					enemy.apply_dark_mark(2)
					affected += 1
			result["message"] = "☠️ %s conjured Morsmordre! The Dark Mark curses %d enemies (+25%% damage taken for 2 rounds)." % [caster.name, affected]

		GameEnums.RoundSpellType.SECTUMSEMPRA:
			var dmg: int = maxi(1, int(round(14.0 * target.get_incoming_damage_multiplier())))
			target.take_damage(dmg)
			target.apply_bleed(2)
			result["damage_dealt"] = dmg
			result["target_defeated"] = not target.is_alive()
			result["message"] = "🩸 %s cast Sectumsempra on %s: dealt %d damage + deep Bleed (6 dmg/round for 2 rounds)!" % [caster.name, target.name, dmg]

		GameEnums.RoundSpellType.PIERTOTUM_LOCOMOTOR:
			target.add_shield_armor(25)
			result["message"] = "🪨 %s cast Piertotum Locomotor! Hogwarts Stone Knights guard %s (+25 Stone Armor)." % [caster.name, target.name]

		GameEnums.RoundSpellType.LUMOS:
			target.apply_lumos(2)
			result["message"] = "💡 %s shone Lumos on %s! Cancelled Nox and reduced dodge by 25%% for 2 rounds." % [caster.name, target.name]

		GameEnums.RoundSpellType.LUMOS_MAXIMA:
			var total_dmg: int = 0
			var affected: int = 0
			for enemy in opponent_player().cards:
				if enemy.is_alive() and not enemy.has_protego_shield:
					enemy.apply_lumos(1)
					var dmg: int = maxi(1, int(round(6.0 * enemy.get_incoming_damage_multiplier())))
					enemy.take_damage(dmg)
					total_dmg += dmg
					affected += 1
			result["damage_dealt"] = total_dmg
			result["message"] = "☀️ %s unleashed Lumos Maxima! Blinded %d enemies (-25%% dodge, 6 light damage each)." % [caster.name, affected]

		GameEnums.RoundSpellType.NOX:
			target.apply_nox(2)
			result["message"] = "🌑 %s cast Nox on %s! Cancelled Lumos and cloaked them in shadow (+30%% dodge for 2 rounds)." % [caster.name, target.name]

	_log(result["message"])
	round_spell_executed.emit(caster, spell_type, target, result)
	_check_game_over_condition()
	state_changed.emit()
	return result

func execute_generic_heal(target: CardInstance) -> Dictionary:
	var result = _new_result()

	if is_game_over:
		result["outcome"] = GameEnums.ActionOutcome.INVALID_TARGET
		return result

	if not target.is_alive():
		result["outcome"] = GameEnums.ActionOutcome.TARGET_DEAD
		result["message"] = "Cannot heal a defeated wizard!"
		return result

	if target.owner_player_index != active_player_index:
		result["outcome"] = GameEnums.ActionOutcome.INVALID_TARGET
		result["message"] = "You can only heal your own wizards!"
		return result

	if not target.can_receive_heal():
		result["outcome"] = GameEnums.ActionOutcome.DISARMED_OR_ALREADY_ACTED
		result["message"] = "%s was already healed or has full HP!" % target.name
		return result

	var healed = target.heal(active_player().heal_amount(target))
	target.was_healed = true
	result["outcome"] = GameEnums.ActionOutcome.SUCCESS
	result["healing_done"] = healed
	result["message"] = "💚 Generic Heal applied to %s: +%d HP (%d/%d)" % [target.name, healed, target.current_hp, target.stats.max_hp]
	_log(result["message"])

	if target.house == GameEnums.House.HUFFLEPUFF:
		var hc = HouseSynergyCalculator.count_houses(active_player().cards)
		if HouseSynergyCalculator.has_hufflepuff_shared_heal(hc[GameEnums.House.HUFFLEPUFF]):
			synergy_triggered.emit(GameEnums.House.HUFFLEPUFF, target)
			for ally in active_player().cards:
				if ally.house == GameEnums.House.HUFFLEPUFF and ally != target and ally.can_receive_heal():
					var ally_healed = ally.heal(active_player().heal_amount(ally))
					ally.was_healed = true
					_log("🦡 Hufflepuff Synergy: Fellow %s was also healed for +%d HP! (%d/%d)" % [ally.name, ally_healed, ally.current_hp, ally.stats.max_hp])

	heal_executed.emit(target, result)
	state_changed.emit()
	return result

func calculate_dodge_chance(defender: CardInstance, defender_player: PlayerState) -> float:
	if defender.rooted_duration > 0:
		return 0.0

	var dodge: float = defender.stats.dodge_chance
	if defender.house == GameEnums.House.GRYFFINDOR:
		var counts = HouseSynergyCalculator.count_houses(defender_player.cards)
		dodge += HouseSynergyCalculator.get_gryffindor_dodge_chance(counts[GameEnums.House.GRYFFINDOR])

	if defender.nox_duration > 0:
		dodge += 0.30
	if defender.salvio_hexia_duration > 0:
		dodge += 0.15
	if defender.lumos_duration > 0:
		dodge -= 0.25
	if defender.leg_locked_duration > 0:
		dodge *= 0.5

	var min_clamp: float = 0.0 if (defender.lumos_duration > 0 or defender.leg_locked_duration > 0) else 0.05
	return clampf(dodge, min_clamp, 0.85)

func end_turn() -> void:
	if is_game_over:
		return

	active_player().on_turn_end()

	active_player_index = 1 - active_player_index
	if active_player_index == _starting_player_index:
		current_round += 1
		_start_round()
		_log("👉 Turn passed to %s." % active_player().name)
	else:
		active_player().on_turn_start()
		_log("👉 Turn passed to %s." % active_player().name)

	state_changed.emit()

func _check_game_over_condition() -> void:
	if not player1.has_living_cards() and not player2.has_living_cards():
		is_game_over = true
		winner_player_index = -1
		_log("⚖️ The duel ended in a Draw! All wizards have fallen.")
		game_over.emit(winner_player_index)
	elif not player1.has_living_cards():
		is_game_over = true
		winner_player_index = 1
		_log("🏆 %s has won the duel! All enemy wizards eliminated." % player2.name)
		game_over.emit(winner_player_index)
	elif not player2.has_living_cards():
		is_game_over = true
		winner_player_index = 0
		_log("🏆 %s has won the duel! All enemy wizards eliminated." % player1.name)
		game_over.emit(winner_player_index)

func _log(message: String) -> void:
	log_emitted.emit(message)