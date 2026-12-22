class_name AiController
extends RefCounted

var _engine: BattleEngine

func _init(engine: BattleEngine) -> void:
	_engine = engine

func execute_ai_turn() -> bool:
	if _engine.is_game_over or _engine.active_player_index != 1 or not _engine.player2.is_ai:
		return false

	var ai = _engine.player2
	var opponent = _engine.player1

	# 1. Generic Heal check
	if ai.generic_health_points > 0:
		var damaged: Array = []
		for c in ai.cards:
			if c.is_alive() and c.current_hp < c.stats.max_hp:
				damaged.append(c)
		if damaged.size() > 0:
			damaged.sort_custom(func(a, b): return (float(a.current_hp) / a.stats.max_hp) < (float(b.current_hp) / b.stats.max_hp))
			var most_damaged: CardInstance = damaged[0]
			if float(most_damaged.current_hp) / most_damaged.stats.max_hp < 0.75:
				_engine.execute_generic_heal(most_damaged)
				return true

	# 2. Card actions
	var ready_card: CardInstance = null
	for c in ai.cards:
		if c.can_act():
			ready_card = c
			break

	if ready_card != null:
		var alive_opponents: Array = []
		for c in opponent.cards:
			if c.is_alive():
				alive_opponents.append(c)
		if alive_opponents.size() == 0:
			return false

		# Priority 1: Avada Kedavra
		var avada_def = SpellCatalog.get_main_spell(GameEnums.SpellType.AVADA_KEDAVRA)
		if ready_card.cast_potential >= avada_def["required_potential"]:
			var unshielded = alive_opponents.filter(func(c): return not c.has_protego_shield)
			var pool: Array = unshielded if unshielded.size() > 0 else alive_opponents
			pool.sort_custom(func(a, b): return a.current_hp > b.current_hp)
			_engine.execute_spell(ready_card, GameEnums.SpellType.AVADA_KEDAVRA, pool[0])
			return true

		# Priority 2: Crucio
		var crucio_def = SpellCatalog.get_main_spell(GameEnums.SpellType.CRUCIO)
		if ready_card.cast_potential >= crucio_def["required_potential"]:
			var uncursed = alive_opponents.filter(func(c): return not c.is_crucio_cursed and not c.has_protego_shield)
			if uncursed.size() > 0:
				uncursed.sort_custom(func(a, b): return a.current_hp > b.current_hp)
				_engine.execute_spell(ready_card, GameEnums.SpellType.CRUCIO, uncursed[0])
				return true

		# Priority 3: Round Spell
		if ai.can_use_round_spell():
			var round_spell = ai.current_round_spell
			var def = SpellCatalog.get_round_spell(round_spell)
			var tt: int = def["target_type"]
			if tt == GameEnums.RoundSpellTargetType.ALL_ENEMIES or tt == GameEnums.RoundSpellTargetType.ALL_ALLIES:
				_engine.execute_round_spell(ready_card, null)
				return true
			elif tt == GameEnums.RoundSpellTargetType.SINGLE_ALLY:
				var alive_allies = ai.cards.filter(func(c): return c.is_alive())
				if alive_allies.size() > 0:
					if round_spell == GameEnums.RoundSpellType.AGUAMENTI:
						alive_allies.sort_custom(func(a, b):
							var ab = 1 if a.burn_duration > 0 else 0
							var bb = 1 if b.burn_duration > 0 else 0
							if ab != bb:
								return ab > bb
							return (float(a.current_hp) / a.stats.max_hp) < (float(b.current_hp) / b.stats.max_hp)
						)
					else:
						alive_allies.sort_custom(func(a, b): return a.current_hp < b.current_hp)
					_engine.execute_round_spell(ready_card, alive_allies[0])
					return true
			elif tt == GameEnums.RoundSpellTargetType.SINGLE_ENEMY:
				var unshielded = alive_opponents.filter(func(c): return not c.has_protego_shield)
				var pool: Array = unshielded if unshielded.size() > 0 else alive_opponents
				match round_spell:
					GameEnums.RoundSpellType.IMPERIO, GameEnums.RoundSpellType.STUPEFY, GameEnums.RoundSpellType.LOCOMOTOR_MORTIS:
						pool.sort_custom(func(a, b): return a.stats.base_damage > b.stats.base_damage)
					GameEnums.RoundSpellType.ACCIO:
						pool.sort_custom(func(a, b): return a.cast_potential > b.cast_potential)
					GameEnums.RoundSpellType.LUMOS, GameEnums.RoundSpellType.PETRIFICUS_TOTALUS:
						pool.sort_custom(func(a, b): return a.stats.dodge_chance > b.stats.dodge_chance)
					_:
						pool.sort_custom(func(a, b): return a.current_hp < b.current_hp)
				_engine.execute_round_spell(ready_card, pool[0])
				return true

		# Priority 4: Expelliarmus
		var exp_def = SpellCatalog.get_main_spell(GameEnums.SpellType.EXPELLIARMUS)
		if ready_card.cast_potential >= exp_def["required_potential"]:
			var threats = alive_opponents.filter(func(c): return not c.is_disarmed and not c.has_protego_shield and not c.has_acted_this_turn)
			if threats.size() > 0:
				threats.sort_custom(func(a, b): return a.stats.base_damage > b.stats.base_damage)
				_engine.execute_spell(ready_card, GameEnums.SpellType.EXPELLIARMUS, threats[0])
				return true

		# Priority 5: Protego
		var prot_def = SpellCatalog.get_main_spell(GameEnums.SpellType.PROTEGO)
		if ready_card.cast_potential >= prot_def["required_potential"] and randf() < 0.35:
			var unshielded_allies = ai.cards.filter(func(c): return c.is_alive() and not c.has_protego_shield)
			if unshielded_allies.size() > 0:
				unshielded_allies.sort_custom(func(a, b): return a.current_hp < b.current_hp)
				_engine.execute_spell(ready_card, GameEnums.SpellType.PROTEGO, unshielded_allies[0])
				return true

		# Default: Attack lowest HP enemy
		alive_opponents.sort_custom(func(a, b): return a.current_hp < b.current_hp)
		_engine.execute_attack(ready_card, alive_opponents[0])
		return true

	_engine.end_turn()
	return false
