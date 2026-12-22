class_name CardCatalog
extends RefCounted

static func get_all_card_templates() -> Array:
	return [
		CardInstance.new("Arbab Fahim", "Fahim (Supreme Wizard)", GameEnums.House.GRYFFINDOR, GameEnums.CardType.SUPREME_WIZARD, CardStats.new(110, 10, 1.15, 0.25, 1, 1.0), "res://assets/cards/Arbab-Fahim-gryffindor.jpeg"),
		CardInstance.new("Abol Shomali", "Abol Shomali (Duelist)", GameEnums.House.GRYFFINDOR, GameEnums.CardType.DUELIST, CardStats.new(100, 8, 0.95, 0.22, 1, 1.0), "res://assets/cards/Abol-Shomali-gryffindor.jpeg"),
		CardInstance.new("Matin Nameni", "Matin Nameni (Duelist)", GameEnums.House.GRYFFINDOR, GameEnums.CardType.DUELIST, CardStats.new(95, 9, 0.90, 0.20, 1, 0.95), "res://assets/cards/Matin-Nameni-gryffindor.jpeg"),
		CardInstance.new("Rayan Asadi", "Rayan Asadi (Duelist)", GameEnums.House.GRYFFINDOR, GameEnums.CardType.DUELIST, CardStats.new(102, 8, 1.00, 0.21, 1, 1.0), "res://assets/cards/Rayan-Asadi-gryffindor.jpeg"),
		CardInstance.new("Amirali Keshavarz", "Amirali Keshavarz (Damage Dealer)", GameEnums.House.GRYFFINDOR, GameEnums.CardType.DAMAGE_DEALER, CardStats.new(88, 11, 0.85, 0.12, 1, 0.85), "res://assets/cards/Amirali-Keshavarz-gryffindor.jpeg"),
		CardInstance.new("Hossein Dolat", "Hossein Dolat (Damage Dealer)", GameEnums.House.GRYFFINDOR, GameEnums.CardType.DAMAGE_DEALER, CardStats.new(90, 11, 0.88, 0.11, 1, 0.80), "res://assets/cards/Hossein-Dolat-gryffindor.jpeg"),
		CardInstance.new("Parsa Karaji", "Parsa Karaji (Damage Dealer)", GameEnums.House.GRYFFINDOR, GameEnums.CardType.DAMAGE_DEALER, CardStats.new(92, 10, 0.90, 0.13, 1, 0.85), "res://assets/cards/Parsa-Karaji-gryffindor.jpeg"),
		CardInstance.new("Erfan Salehi", "Erfan Salehi (Healer)", GameEnums.House.GRYFFINDOR, GameEnums.CardType.HEALER, CardStats.new(105, 6, 1.30, 0.12, 1, 1.35), "res://assets/cards/Erfan-Salehi-gryffindor.jpeg"),
		CardInstance.new("Mehdi Mirzai", "Mehdi Mirzai (Healer)", GameEnums.House.GRYFFINDOR, GameEnums.CardType.HEALER, CardStats.new(110, 6, 1.35, 0.10, 1, 1.40), "res://assets/cards/Mehdi-Mirzai-gryffindor.jpeg"),
		CardInstance.new("Shayan Salehe", "Shayan Salehe (Healer)", GameEnums.House.GRYFFINDOR, GameEnums.CardType.HEALER, CardStats.new(108, 5, 1.28, 0.14, 1, 1.30), "res://assets/cards/Shayan-Salehe-gryffindor.jpeg"),
		CardInstance.new("Danial J", "Danial J (Supreme Wizard)", GameEnums.House.SLYTHERIN, GameEnums.CardType.SUPREME_WIZARD, CardStats.new(105, 12, 0.95, 0.15, 1, 0.9), "res://assets/cards/Danial-J-slytherin.jpeg"),
		CardInstance.new("Arvin Talebi", "Arvin Talebi (Duelist)", GameEnums.House.SLYTHERIN, GameEnums.CardType.DUELIST, CardStats.new(98, 9, 0.95, 0.19, 1, 0.95), "res://assets/cards/Arvin-Talebi-slytherin.jpeg"),
		CardInstance.new("Aray Saffar", "Aray Saffar (Duelist)", GameEnums.House.SLYTHERIN, GameEnums.CardType.DUELIST, CardStats.new(96, 9, 0.92, 0.20, 1, 0.90), "res://assets/cards/Aray-Saffar-slyrtherin.jpeg"),
		CardInstance.new("Parsa Momeni", "Parsa Momeni (Duelist)", GameEnums.House.SLYTHERIN, GameEnums.CardType.DUELIST, CardStats.new(100, 8, 1.00, 0.18, 1, 1.00), "res://assets/cards/Parsa-Momeni-slytherin.jpeg"),
		CardInstance.new("Abol Sadeghi", "Abol Sadeghi (Damage Dealer)", GameEnums.House.SLYTHERIN, GameEnums.CardType.DAMAGE_DEALER, CardStats.new(85, 11, 0.85, 0.10, 1, 0.80), "res://assets/cards/Abol-Sadeghi-slytherin.jpeg"),
		CardInstance.new("Benyamin Arab", "Benyamin Arab (Damage Dealer)", GameEnums.House.SLYTHERIN, GameEnums.CardType.DAMAGE_DEALER, CardStats.new(86, 11, 0.88, 0.11, 1, 0.85), "res://assets/cards/Benyamin-Arab-slytherin.jpeg"),
		CardInstance.new("mmdz Ashour", "mmdz Ashour (Damage Dealer)", GameEnums.House.SLYTHERIN, GameEnums.CardType.DAMAGE_DEALER, CardStats.new(84, 12, 0.82, 0.10, 1, 0.75), "res://assets/cards/mmdz-Ashour-slytherin.jpeg"),
		CardInstance.new("Amirhossein Ebi", "Amirhossein Ebi (Healer)", GameEnums.House.SLYTHERIN, GameEnums.CardType.HEALER, CardStats.new(104, 6, 1.25, 0.11, 1, 1.30), "res://assets/cards/Amirhossein-Ebi-slytherin.jpeg"),
		CardInstance.new("Mmd Raja", "Mmd Raja (Healer)", GameEnums.House.SLYTHERIN, GameEnums.CardType.HEALER, CardStats.new(106, 7, 1.30, 0.10, 1, 1.35), "res://assets/cards/Mmd-Raja-slytherin.jpeg"),
		CardInstance.new("Soheil Soliemani", "Soheil Soliemani (Healer)", GameEnums.House.SLYTHERIN, GameEnums.CardType.HEALER, CardStats.new(102, 6, 1.28, 0.12, 1, 1.30), "res://assets/cards/Soheil-Soliemani-slytherin.jpeg"),
		CardInstance.new("Arya Ghahramani", "Arya (Supreme Wizard)", GameEnums.House.RAVENCLAW, GameEnums.CardType.SUPREME_WIZARD, CardStats.new(105, 9, 1.15, 0.15, 2, 1.1), "res://assets/cards/Arya-Ghahramani-ravenclaw.jpeg"),
		CardInstance.new("Ali Asadi", "Ali Asadi (Duelist)", GameEnums.House.RAVENCLAW, GameEnums.CardType.DUELIST, CardStats.new(96, 8, 0.95, 0.18, 1, 1.0), "res://assets/cards/Ali-Asadi-ravenclaw.jpeg"),
		CardInstance.new("Ehsan Alaai", "Ehsan Alaai (Duelist)", GameEnums.House.RAVENCLAW, GameEnums.CardType.DUELIST, CardStats.new(98, 8, 0.96, 0.19, 1, 1.0), "res://assets/cards/Ehsan-Alaai-ravenclaw.jpeg"),
		CardInstance.new("Matin Khorasani", "Matin Khorasani (Duelist)", GameEnums.House.RAVENCLAW, GameEnums.CardType.DUELIST, CardStats.new(95, 9, 0.94, 0.20, 1, 0.95), "res://assets/cards/Matin-Khorasani-ravenclaw.jpeg"),
		CardInstance.new("Ali Sh", "Ali Sh (Damage Dealer)", GameEnums.House.RAVENCLAW, GameEnums.CardType.DAMAGE_DEALER, CardStats.new(88, 11, 0.88, 0.11, 1, 0.85), "res://assets/cards/Ali-Sh-ravenclaw.jpeg"),
		CardInstance.new("Elyas HajiNezhad", "Elyas HajiNezhad (Damage Dealer)", GameEnums.House.RAVENCLAW, GameEnums.CardType.DAMAGE_DEALER, CardStats.new(90, 10, 0.90, 0.12, 1, 0.90), "res://assets/cards/Elyas-HajiNezhad-ravenclaw.jpeg"),
		CardInstance.new("Saleh Nazari", "Saleh Nazari (Damage Dealer)", GameEnums.House.RAVENCLAW, GameEnums.CardType.DAMAGE_DEALER, CardStats.new(86, 11, 0.86, 0.12, 1, 0.80), "res://assets/cards/Saleh-Nazari-ravenclaw.jpeg"),
		CardInstance.new("Amirhossein Qare", "Amirhossein Qare (Healer)", GameEnums.House.RAVENCLAW, GameEnums.CardType.HEALER, CardStats.new(106, 6, 1.30, 0.11, 1, 1.35), "res://assets/cards/Amirhossein-Qare-ravenclaw.jpeg"),
		CardInstance.new("Hossein Moradi", "Hossein Moradi (Healer)", GameEnums.House.RAVENCLAW, GameEnums.CardType.HEALER, CardStats.new(108, 6, 1.32, 0.12, 1, 1.35), "res://assets/cards/Hossein-Moradi-ravenclaw.jpeg"),
		CardInstance.new("Shayan Rashidian", "Shayan Rashidian (Healer)", GameEnums.House.RAVENCLAW, GameEnums.CardType.HEALER, CardStats.new(105, 5, 1.35, 0.13, 1, 1.40), "res://assets/cards/Shayan-Rashidian-ravenclaw.jpg"),
		CardInstance.new("Mehrshad Amani", "Mehrshad (Supreme Wizard)", GameEnums.House.HUFFLEPUFF, GameEnums.CardType.SUPREME_WIZARD, CardStats.new(125, 8, 1.40, 0.12, 1, 1.4), "res://assets/cards/Mehrshad-Amani-hufflepuff.jpeg"),
		CardInstance.new("Ali Babakhani", "Ali Babakhani (Duelist)", GameEnums.House.HUFFLEPUFF, GameEnums.CardType.DUELIST, CardStats.new(110, 7, 1.20, 0.14, 1, 1.1), "res://assets/cards/Ali-Babakhani-hufflepuff.jpeg"),
		CardInstance.new("Asghar Tayeri", "Asghar Tayeri (Duelist)", GameEnums.House.HUFFLEPUFF, GameEnums.CardType.DUELIST, CardStats.new(108, 8, 1.15, 0.15, 1, 1.05), "res://assets/cards/Asghar-Tayeri-hufflepuff.jpeg"),
		CardInstance.new("Parsa Ayati", "Parsa Ayati (Duelist)", GameEnums.House.HUFFLEPUFF, GameEnums.CardType.DUELIST, CardStats.new(105, 8, 1.18, 0.16, 1, 1.1), "res://assets/cards/Parsa-Ayati-hufflepuff.jpeg"),
		CardInstance.new("Alierza Sadeghi", "Alierza Sadeghi (Damage Dealer)", GameEnums.House.HUFFLEPUFF, GameEnums.CardType.DAMAGE_DEALER, CardStats.new(94, 10, 1.00, 0.10, 1, 0.90), "res://assets/cards/Alierza-Sadeghi-hufflepuff.jpeg"),
		CardInstance.new("Danial Rood", "Danial Rood (Damage Dealer)", GameEnums.House.HUFFLEPUFF, GameEnums.CardType.DAMAGE_DEALER, CardStats.new(92, 11, 0.95, 0.10, 1, 0.85), "res://assets/cards/Danial-Rood-hufflepuff.jpeg"),
		CardInstance.new("Reza Hazrati", "Reza Hazrati (Damage Dealer)", GameEnums.House.HUFFLEPUFF, GameEnums.CardType.DAMAGE_DEALER, CardStats.new(95, 10, 0.98, 0.10, 1, 0.90), "res://assets/cards/Reza-Hazrati-hufflepuff.jpeg"),
		CardInstance.new("Amin Sheikh", "Amin Sheikh (Healer)", GameEnums.House.HUFFLEPUFF, GameEnums.CardType.HEALER, CardStats.new(115, 5, 1.40, 0.10, 1, 1.45), "res://assets/cards/Amin-Sheikh-hufflepuff.jpeg"),
		CardInstance.new("Darth Noorsana", "Darth Noorsana (Healer)", GameEnums.House.HUFFLEPUFF, GameEnums.CardType.HEALER, CardStats.new(118, 5, 1.42, 0.10, 1, 1.50), "res://assets/cards/Darth-Noorsana-hufflepuff.jpeg"),
		CardInstance.new("Sepehr Gholami", "Sepehr Gholami (Healer)", GameEnums.House.HUFFLEPUFF, GameEnums.CardType.HEALER, CardStats.new(114, 6, 1.38, 0.11, 1, 1.40), "res://assets/cards/Sepehr-Gholami-hufflepuff.jpeg"),
	]

static func draw_hand(owner_player_index: int) -> Array:
	var all = get_all_card_templates()
	all.shuffle()
	var hand: Array = []
	for i in range(5):
		hand.append(all[i].clone_for_owner(owner_player_index))
	return hand
