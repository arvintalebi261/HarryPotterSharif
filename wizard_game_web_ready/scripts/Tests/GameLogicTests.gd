class_name GameLogicTests
extends RefCounted

static func run_all_tests() -> void:
	print("=======================================")
	print("🧪 RUNNING WIZARD GAME SYSTEM TESTS...")
	print("=======================================")
	_test_deck_generation()
	_test_synergies()
	_test_player2_protego_persists()
	_test_round_spell_mechanism()
	print("✅ ALL GDSCRIPT LOGIC TESTS PASSED!")

static func _assert_ok(cond: bool, msg: String) -> void:
	assert(cond, "TEST FAILED: " + msg)
	print("✔️ PASSED: " + msg)

static func _test_deck_generation() -> void:
	var hand = CardCatalog.draw_hand(0)
	_assert_ok(hand.size() == 5, "Hand size must be 5")
	for c in hand:
		_assert_ok(c.is_alive(), "Drawn card must start alive")

static func _test_synergies() -> void:
	_assert_ok(absf(HouseSynergyCalculator.get_gryffindor_dodge_chance(2) - 0.20) < 0.001, "2 Gryffindor = 20% dodge")
	_assert_ok(absf(HouseSynergyCalculator.get_slytherin_damage_multiplier(3) - 2.0) < 0.001, "3 Slytherin = 2.0x damage")

static func _test_player2_protego_persists() -> void:
	var engine = BattleEngine.new(false)
	engine.start_new_match(0)
	engine.end_turn()
	var p2_ally: CardInstance = engine.player2.cards[0]
	var p2_caster: CardInstance = engine.player2.cards[1]
	p2_caster.cast_potential = 5
	engine.execute_spell(p2_caster, GameEnums.SpellType.PROTEGO, p2_ally)
	_assert_ok(p2_ally.has_protego_shield, "P2 ally has Protego")
	engine.end_turn()
	_assert_ok(p2_ally.has_protego_shield, "P2 Protego persists into P1 turn")
	var p1_caster: CardInstance = engine.player1.cards[0]
	p1_caster.cast_potential = 10
	var res = engine.execute_spell(p1_caster, GameEnums.SpellType.AVADA_KEDAVRA, p2_ally)
	_assert_ok(res["outcome"] == GameEnums.ActionOutcome.BLOCKED_BY_PROTEGO, "P2 Protego blocks P1 Avada Kedavra")

static func _test_round_spell_mechanism() -> void:
	var engine = BattleEngine.new(false)
	engine.start_new_match(0)
	engine.player1.assign_round_spell(GameEnums.RoundSpellType.PROTEGO_MAXIMA)
	var res = engine.execute_round_spell(engine.player1.cards[0], null)
	_assert_ok(res["outcome"] == GameEnums.ActionOutcome.SUCCESS, "Protego Maxima succeeds")
	_assert_ok(not engine.player1.can_use_round_spell(), "Round spell marked used")
