class_name SpellCatalog
extends RefCounted

static func get_main_spell(spell_type: int) -> Dictionary:
	match spell_type:
		GameEnums.SpellType.PROTEGO:
			return {
				"type": GameEnums.SpellType.PROTEGO,
				"name": "Protego",
				"required_potential": 2,
				"cost": 2,
				"is_offensive": false,
				"description": "Shield Charm: Protects ally card from all enemy spells for 1 round"
			}
		GameEnums.SpellType.EXPELLIARMUS:
			return {
				"type": GameEnums.SpellType.EXPELLIARMUS,
				"name": "Expelliarmus",
				"required_potential": 4,
				"cost": 3,
				"is_offensive": true,
				"description": "Disarms enemy card for 1 round (cannot attack or cast)"
			}
		GameEnums.SpellType.CRUCIO:
			return {
				"type": GameEnums.SpellType.CRUCIO,
				"name": "Crucio",
				"required_potential": 6,
				"cost": 3,
				"is_offensive": true,
				"description": "Permanent dark curse dealing 8 damage every round until defeated"
			}
		GameEnums.SpellType.AVADA_KEDAVRA:
			return {
				"type": GameEnums.SpellType.AVADA_KEDAVRA,
				"name": "Avada Kedavra",
				"required_potential": 8,
				"cost": 3,
				"is_offensive": true,
				"description": "Instantly eliminates the target enemy card!"
			}
		_:
			return {}

static func get_all_round_spells() -> Array:
	return [
		{
			"type": GameEnums.RoundSpellType.IMPERIO,
			"name": "Imperio",
			"icon": "🌀",
			"target_type": GameEnums.RoundSpellTargetType.SINGLE_ENEMY,
			"can_be_dodged": true,
			"is_offensive": true,
			"description": "Mind Control: Forces target enemy to strike one of its own allies (or itself if alone)"
		},
		{
			"type": GameEnums.RoundSpellType.STUPEFY,
			"name": "Stupefy",
			"icon": "💫",
			"target_type": GameEnums.RoundSpellTargetType.SINGLE_ENEMY,
			"can_be_dodged": true,
			"is_offensive": true,
			"description": "Stunning Spell: Deals 10 damage and stuns the enemy for 1 round"
		},
		{
			"type": GameEnums.RoundSpellType.LOCOMOTOR_MORTIS,
			"name": "Locomotor Mortis",
			"icon": "🧊",
			"target_type": GameEnums.RoundSpellTargetType.SINGLE_ENEMY,
			"can_be_dodged": true,
			"is_offensive": true,
			"description": "Leg-Locker Curse: Freezes target for 1 round (cannot act) and halves their dodge chance"
		},
		{
			"type": GameEnums.RoundSpellType.PETRIFICUS_TOTALUS,
			"name": "Petrificus Totalus",
			"icon": "⛓️",
			"target_type": GameEnums.RoundSpellTargetType.SINGLE_ENEMY,
			"can_be_dodged": true,
			"is_offensive": true,
			"description": "Full Body-Bind: Chains target's legs (0% dodge for 2 rounds) and deals 8 damage"
		},
		{
			"type": GameEnums.RoundSpellType.INCENDIO,
			"name": "Incendio",
			"icon": "🔥",
			"target_type": GameEnums.RoundSpellTargetType.SINGLE_ENEMY,
			"can_be_dodged": true,
			"is_offensive": true,
			"description": "Fire-Making Spell: Deals 12 damage + Burns target for 5 damage/round (2 rounds)"
		},
		{
			"type": GameEnums.RoundSpellType.PARTIS_TEMPORUS,
			"name": "Partis Temporus",
			"icon": "🌋",
			"target_type": GameEnums.RoundSpellTargetType.SINGLE_ALLY,
			"can_be_dodged": false,
			"is_offensive": false,
			"description": "Blazing Barrier: Surrounds an ally in protective flames (-40% incoming damage & 5 burn reflect for 2 rounds)"
		},
		{
			"type": GameEnums.RoundSpellType.LEGILIMENS,
			"name": "Legilimens",
			"icon": "🧠",
			"target_type": GameEnums.RoundSpellTargetType.SINGLE_ENEMY,
			"can_be_dodged": false,
			"is_offensive": true,
			"description": "Mind Probe: Exposes enemy weakness (+30% incoming damage for 2 rounds) and grants caster +2 Cast Potential"
		},
		{
			"type": GameEnums.RoundSpellType.PROTEGO_MAXIMA,
			"name": "Protego Maxima",
			"icon": "🏰",
			"target_type": GameEnums.RoundSpellTargetType.ALL_ALLIES,
			"can_be_dodged": false,
			"is_offensive": false,
			"description": "Area Protection Ward (Protego Maxima / Totalum / Fianto Duri): Grants +14 Shield Armor to all living allies"
		},
		{
			"type": GameEnums.RoundSpellType.SALVIO_HEXIA,
			"name": "Salvio Hexia",
			"icon": "🌿",
			"target_type": GameEnums.RoundSpellTargetType.ALL_ALLIES,
			"can_be_dodged": false,
			"is_offensive": false,
			"description": "Concealment Ward: Protects the team with +15% Dodge Chance for 2 rounds"
		},
		{
			"type": GameEnums.RoundSpellType.AGUAMENTI,
			"name": "Aguamenti",
			"icon": "💧",
			"target_type": GameEnums.RoundSpellTargetType.SINGLE_ALLY,
			"can_be_dodged": false,
			"is_offensive": false,
			"description": "Water-Making Spell: Extinguishes Burn/Dark Mark/Lumos on an ally and restores +18 HP"
		},
		{
			"type": GameEnums.RoundSpellType.ACCIO,
			"name": "Accio",
			"icon": "🧲",
			"target_type": GameEnums.RoundSpellTargetType.SINGLE_ENEMY,
			"can_be_dodged": true,
			"is_offensive": true,
			"description": "Summoning Charm: Steals up to 2 Cast Potential from target enemy and grants +1 Generic Health Point"
		},
		{
			"type": GameEnums.RoundSpellType.MORSMORDRE,
			"name": "Morsmordre",
			"icon": "☠️",
			"target_type": GameEnums.RoundSpellTargetType.ALL_ENEMIES,
			"can_be_dodged": false,
			"is_offensive": true,
			"description": "Conjures the Dark Mark: All living enemies take +25% extra damage for 2 rounds"
		},
		{
			"type": GameEnums.RoundSpellType.SECTUMSEMPRA,
			"name": "Sectumsempra",
			"icon": "🩸",
			"target_type": GameEnums.RoundSpellTargetType.SINGLE_ENEMY,
			"can_be_dodged": true,
			"is_offensive": true,
			"description": "Deep Slash: Deals 14 immediate damage + causes Bleeding (6 damage/round for 2 rounds)"
		},
		{
			"type": GameEnums.RoundSpellType.PIERTOTUM_LOCOMOTOR,
			"name": "Piertotum Locomotor",
			"icon": "🪨",
			"target_type": GameEnums.RoundSpellTargetType.SINGLE_ALLY,
			"can_be_dodged": false,
			"is_offensive": false,
			"description": "Summons Hogwarts Stone Knights: Grants +25 Stone Armor to an ally to absorb incoming damage"
		},
		{
			"type": GameEnums.RoundSpellType.LUMOS,
			"name": "Lumos",
			"icon": "💡",
			"target_type": GameEnums.RoundSpellTargetType.SINGLE_ENEMY,
			"can_be_dodged": false,
			"is_offensive": true,
			"description": "Wand-Lighting Charm: Illuminates enemy (undodgeable), cancels Nox and reduces their dodge by 25% for 2 rounds"
		},
		{
			"type": GameEnums.RoundSpellType.LUMOS_MAXIMA,
			"name": "Lumos Maxima",
			"icon": "☀️",
			"target_type": GameEnums.RoundSpellTargetType.ALL_ENEMIES,
			"can_be_dodged": false,
			"is_offensive": true,
			"description": "Blinding Flash: Cancels Nox on all enemies, deals 6 damage to each and lowers their dodge by 25% for 1 round"
		},
		{
			"type": GameEnums.RoundSpellType.NOX,
			"name": "Nox",
			"icon": "🌑",
			"target_type": GameEnums.RoundSpellTargetType.SINGLE_ALLY,
			"can_be_dodged": false,
			"is_offensive": false,
			"description": "Wand-Extinguishing Charm: Cancels Lumos on an ally and cloaks them in shadow (+30% dodge for 2 rounds)"
		}
	]

static func get_round_spell(spell_type: int) -> Dictionary:
	for d in get_all_round_spells():
		if d["type"] == spell_type:
			return d
	return {}

static func get_random_round_spell() -> int:
	var all = get_all_round_spells()
	return all[randi() % all.size()]["type"]
