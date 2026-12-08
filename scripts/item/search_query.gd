class_name ItemSearchQuery

enum QuickFilter {TYPE, WEAPON, ARMOR, MISC, WEAPON_SIZE, WEAPON_TYPE, CLASS, RARITY, TIER, PROPERTY, SOCKET, ETHEREAL, CORRUPT, RUNEWORD}

# Quick filter query
var _quickfilter_query := CompiledQuickFilterQuery.new()
# Quick numeric queries
var _numeric_queries: Dictionary[String, NumericExpression]
# Searchbar query
var _string_query := CompiledStringQuery.new()
# Incremental build
var _previous_string_query: CompiledStringQuery
var _incremental_invalidated := false


func set_quick_filter(quick_filter: QuickFilter, values: Array[int]) -> void:
	_quickfilter_query.compile(quick_filter, values)
	_incremental_invalidated = true


func set_numeric_filter(keyword: String, min_valid: bool, max_valid: bool, min_value: int, max_value: int) -> void:
	if not min_valid and not max_valid:
		_numeric_queries.erase(keyword)
		_incremental_invalidated = true
		return
	var input := keyword
	if min_valid and max_valid:
		input += "~%d-%d" % [min_value, max_value]
	elif min_valid:
		input += ">=%d" % min_value
	elif max_valid:
		input += "<=%d" % max_value
	var expression := NumericExpression.parse(input)
	_numeric_queries[keyword] = expression
	_incremental_invalidated = true


func reset_quick_filters() -> void:
	_quickfilter_query = CompiledQuickFilterQuery.new()
	_numeric_queries.clear()
	_incremental_invalidated = true


func set_string_query(string_query: String) -> void:
	_string_query = CompiledStringQuery.new(string_query)


func matches(item: D2Item) -> bool:
	if not _quickfilter_query.matches(item):
		return false
		
	if not _string_query.matches(item):
		return false
	for expression: NumericExpression in _numeric_queries.values():
		if not CompiledStringQuery.matches_numeric_filter(item, expression):
			return false
		
	return true


func can_filter_incrementally() -> bool:
	if _incremental_invalidated:
		return false
	if _previous_string_query:
		if not _string_query.continues(_previous_string_query):
			return false
	return true


func mark_applied() -> void:
	_previous_string_query = _string_query
	_incremental_invalidated = false


class CompiledQuickFilterQuery:
	enum WeaponFilter {AXE, CLUB, MACE, HAMMER, SWORD, DAGGER, THROWING_AXE, THROWING_KNIFE, JAVELIN, AMAZON_JAVELIN, SPEAR, AMAZON_SPEAR, POLEARM, BOW, AMAZON_BOW, CROSSBOW, STAFF, WAND, SCEPTER, CLAW, ORB}
	enum ArmorFilter {HELM, CIRCLET, CHEST, SHIELD, GLOVES, BOOTS, BELT, DRUID_HELM, BARBARIAN_HELM, PALADIN_SHIELD, NECROMANCER_SHIELD}
	enum MiscFilter {RING, AMULET, JEWEL, ARROWS, BOLTS, MAP, SMALL_CHARM, LARGE_CHARM, GRAND_CHARM}
	enum WeaponSizeFilter {ONE_HANDED, TWO_HANDED}
	enum WeaponTypeFilter {MELEE, MISSILE, THROWING}
	enum RarityFilter {NORMAL, MAGIC, RARE, CRAFTED, UNIQUE, SET}
	enum TierFilter {NORMAL, EXCEPTIONAL, ELITE}
	enum ClassFilter {NON_CLASS, AMAZON, ASSASSIN, BARBARIAN, DRUID, PALADIN, SORCERESS, NECROMANCER}
	enum PropertyFilter {ETHEREAL, CORRUPTED}
	enum SocketFilter {NONE, ONE, TWO, THREE, FOUR, FIVE, SIX}
	enum EtherealFilter {YES, NO}
	enum CorruptedFilter {YES, NO}
	enum RunewordFilter {YES, NO}
	
	var _active_filters: Dictionary[QuickFilter, Array] # Array[int]


	func compile(quick_filter: QuickFilter, values: Array[int]) -> void:
		_active_filters[quick_filter] = values


	func matches(item: D2Item) -> bool:
		for filter: QuickFilter in _active_filters:
			var values: Array[int] = _active_filters[filter]
			if values.is_empty(): # Return true by default if no filters are selected
				continue
			var match_function := _get_match_function(filter)
			var filter_matched: bool
			for value: int in values:
				if match_function.call(item, value):
					filter_matched = true
					break
			if not filter_matched: # Match filters by logical AND
				return false
		return true


	func _get_match_function(filter: QuickFilter) -> Callable:
		match filter:
			QuickFilter.WEAPON:
				return _item_matches_weapon
			QuickFilter.ARMOR:
				return _item_matches_armor
			QuickFilter.MISC:
				return _item_matches_misc
			QuickFilter.RARITY:
				return _item_matches_rarity
			QuickFilter.TIER:
				return _item_matches_tier
			QuickFilter.PROPERTY:
				return _item_matches_property
			QuickFilter.WEAPON_TYPE:
				return _item_matches_weapon_type
			QuickFilter.WEAPON_SIZE:
				return _item_matches_weapon_size
			QuickFilter.CLASS:
				return _item_matches_class
			QuickFilter.SOCKET:
				return _item_matches_socket
			QuickFilter.ETHEREAL:
				return _item_matches_ethereal
			QuickFilter.CORRUPT:
				return _item_matches_corrupted
			QuickFilter.RUNEWORD:
				return _item_matches_runeword
		return func() -> void: pass


	func _item_matches_weapon(item: D2Item, type: WeaponFilter) -> bool:
		match type:
			# Weapon
			WeaponFilter.AXE: return item.item_type == "Axe"
			WeaponFilter.CLUB: return item.item_type == "Club"
			WeaponFilter.MACE: return item.item_type == "Mace"
			WeaponFilter.HAMMER: return item.item_type == "Hammer"
			WeaponFilter.SWORD: return item.item_type == "Sword"
			WeaponFilter.DAGGER: return item.item_type == "Dagger"
			WeaponFilter.THROWING_AXE: return item.item_type == "Throwing Axe"
			WeaponFilter.THROWING_KNIFE: return item.item_type == "Throwing Knife"
			WeaponFilter.JAVELIN: return item.item_type == "Javelin"
			WeaponFilter.SPEAR: return item.item_type == "Spear"
			WeaponFilter.POLEARM: return item.item_type == "Polearm"
			WeaponFilter.BOW: return item.item_type == "Bow"
			WeaponFilter.CROSSBOW: return item.item_type == "Crossbow"
			WeaponFilter.STAFF: return item.item_type == "Staff"
			WeaponFilter.WAND: return item.item_type == "Wand"
			WeaponFilter.SCEPTER: return item.item_type == "Scepter"
			WeaponFilter.CLAW: return item.item_type == "Claw"
			WeaponFilter.ORB: return item.item_type == "Orb"
			WeaponFilter.AMAZON_BOW: return item.item_type == "Amazon Bow"
			WeaponFilter.AMAZON_SPEAR: return item.item_type == "Amazon Spear"
			WeaponFilter.AMAZON_JAVELIN: return item.item_type == "Amazon Javelin"
		return false
	
	
	func _item_matches_armor(item: D2Item, type: ArmorFilter) -> bool:
		match type:
			ArmorFilter.HELM: return item.item_type == "Helm"
			ArmorFilter.CIRCLET: return item.item_type == "Circlet"
			ArmorFilter.CHEST: return item.item_type == "Chest"
			ArmorFilter.SHIELD: return item.item_type == "Shield"
			ArmorFilter.GLOVES: return item.item_type == "Gloves"
			ArmorFilter.BOOTS: return item.item_type == "Boots"
			ArmorFilter.BELT: return item.item_type == "Belt"
			ArmorFilter.DRUID_HELM: return item.item_type == "Druid Helm"
			ArmorFilter.BARBARIAN_HELM: return item.item_type == "Barbarian Helm"
			ArmorFilter.PALADIN_SHIELD: return item.item_type == "Paladin Shield"
			ArmorFilter.NECROMANCER_SHIELD: return item.item_type == "Necromancer Shield"
		return false
	
	
	func _item_matches_misc(item: D2Item, type: MiscFilter) -> bool:
		match type:
			MiscFilter.RING: return item.base_name == "Ring"
			MiscFilter.AMULET: return item.base_name == "Amulet"
			MiscFilter.ARROWS: return item.item_type == "Arrows"
			MiscFilter.BOLTS: return item.item_type == "Bolts"
			MiscFilter.SMALL_CHARM: return item.base_name == "Small Charm"
			MiscFilter.LARGE_CHARM: return item.base_name == "Large Charm"
			MiscFilter.GRAND_CHARM: return item.base_name == "Grand Charm"
			MiscFilter.JEWEL: return item.item_type == "Jewel"
			MiscFilter.MAP: return item.item_type in ["Map T1", "Map T2", "Map T3", "Map T4", "Map T5"]
		return false


	func _item_matches_weapon_type(item: D2Item, weapon_type: WeaponTypeFilter) -> bool:
		match weapon_type:
			WeaponTypeFilter.MELEE: return item.is_weapon and not item.item_type in ["Bow", "Crossbow", "Amazon Bow", "Throwing Axe", "Throwing Knife", "Javelin", "Amazon Javelin", "Orb"]
			WeaponTypeFilter.MISSILE: return item.item_type in ["Bow", "Crossbow", "Amazon Bow"]
			WeaponTypeFilter.THROWING: return item.item_type in ["Throwing Axe", "Throwing Knife", "Javelin", "Amazon Javelin"]
		return false


	func _item_matches_weapon_size(item: D2Item, weapon_size: WeaponSizeFilter) -> bool:
		match weapon_size:
			WeaponSizeFilter.ONE_HANDED: return item.weapon_damage.has("onehand") and not item.weapon_damage.has("twohand")
			WeaponSizeFilter.TWO_HANDED: return item.weapon_damage.has("twohand")
		return false


	func _item_matches_class(item: D2Item, d2_class: ClassFilter) -> bool:
		match d2_class:
			ClassFilter.NON_CLASS: return item.item_class == D2Item.ClassSpecific.ANY
			ClassFilter.AMAZON: return item.item_class == D2Item.ClassSpecific.AMA
			ClassFilter.ASSASSIN: return item.item_class == D2Item.ClassSpecific.ASS
			ClassFilter.BARBARIAN: return item.item_class == D2Item.ClassSpecific.BAR
			ClassFilter.DRUID: return item.item_class == D2Item.ClassSpecific.DRU
			ClassFilter.PALADIN: return item.item_class == D2Item.ClassSpecific.PAL
			ClassFilter.SORCERESS: return item.item_class == D2Item.ClassSpecific.SOR
			ClassFilter.NECROMANCER: return item.item_class == D2Item.ClassSpecific.NEC
		return false


	func _item_matches_rarity(item: D2Item, rarity: RarityFilter) -> bool:
		match rarity:
			RarityFilter.NORMAL: return item.rarity in \
			[D2Item.ItemRarity.NORMAL, D2Item.ItemRarity.INFERIOR, D2Item.ItemRarity.SUPERIOR] and not item.has_runeword
			RarityFilter.MAGIC: return item.rarity == D2Item.ItemRarity.MAGIC
			RarityFilter.RARE: return item.rarity == D2Item.ItemRarity.RARE
			RarityFilter.CRAFTED: return item.rarity == D2Item.ItemRarity.CRAFTED
			RarityFilter.UNIQUE: return item.rarity == D2Item.ItemRarity.UNIQUE
			RarityFilter.SET:    return item.rarity == D2Item.ItemRarity.SET
		return false


	func _item_matches_property(item: D2Item, property: PropertyFilter) -> bool:
		match property:
			PropertyFilter.ETHEREAL: return item.is_ethereal
			PropertyFilter.CORRUPTED:return item.is_corrupted
		return false


	func _item_matches_tier(item: D2Item, tier: TierFilter) -> bool:
		match tier:
			TierFilter.NORMAL: return item.item_tier == D2Item.ItemTier.NORMAL
			TierFilter.EXCEPTIONAL: return item.item_tier == D2Item.ItemTier.EXCEPTIONAL
			TierFilter.ELITE: return item.item_tier == D2Item.ItemTier.ELITE
		return false


	func _item_matches_socket(item: D2Item, sockets: SocketFilter) -> bool:
		match sockets:
			SocketFilter.NONE: return item.total_sockets == 0
			SocketFilter.ONE: return item.total_sockets == 1
			SocketFilter.TWO: return item.total_sockets == 2
			SocketFilter.THREE: return item.total_sockets == 3
			SocketFilter.FOUR: return item.total_sockets == 4
			SocketFilter.FIVE: return item.total_sockets == 5
			SocketFilter.SIX: return item.total_sockets == 6
		return false


	func _item_matches_ethereal(item: D2Item, ethereal: EtherealFilter) -> bool:
		match ethereal:
			EtherealFilter.YES: return item.is_ethereal
			EtherealFilter.NO: return not item.is_ethereal
		return false
	
	
	func _item_matches_corrupted(item: D2Item, corrupt: CorruptedFilter) -> bool:
		match corrupt:
			CorruptedFilter.YES: return item.is_corrupted
			CorruptedFilter.NO: return not item.is_corrupted
		return false
	
	
	func _item_matches_runeword(item: D2Item, runeword: RunewordFilter) -> bool:
		match runeword:
			RunewordFilter.YES: return item.has_runeword
			RunewordFilter.NO: return not item.has_runeword
		return false


class CompiledStringQuery:
	enum TermKind {
		TEXT,
		TYPE,
		BASE,
		PROPERTY,
		NUMERIC,
		RESERVED,
	}
	
	const RESERVED_TERMS: Array[String] = [
		"eth",
		"runeword",
		"weapon",
		"armor",
		"misc",
		"1h",
		"2h",
		"ranged",
		"throwing",
		"normal",
		"exc",
		"elite",
		"class",
	]
	
	var _raw_query: String
	var _compiled_terms: Array
	
	func _init(query: String = "") -> void:
		compile(query)
	
	func compile(query: String) -> void:
		_raw_query = query.strip_edges().to_lower()
		_compiled_terms.clear()
		
		if _raw_query.is_empty():
			return

		for raw_term: String in _raw_query.split("&", false):
			var term := raw_term.strip_edges()
			if term.is_empty():
				continue

			var negated := term.begins_with("!")
			if negated:
				term = term.substr(1).strip_edges()
				if term.is_empty():
					continue
			
			var conditional := term.begins_with("?")
			if conditional:
				term = term.substr(1).strip_edges()

			var compiled_term := _compile_single_term(term, negated, conditional)
			if compiled_term == null:
				continue
				
			_compiled_terms.append(compiled_term)
	
	func matches(item: D2Item) -> bool:
		for compiled_term: Dictionary in _compiled_terms:
			if not _match_compiled_term(item, compiled_term):
				return false
		return true

	func get_raw_query() -> String:
		return _raw_query

	func _matches_type_filter(item: D2Item, term: String) -> bool:
		var parts: PackedStringArray = term.split(":", false)
		var item_type: String = item.item_type.to_lower()
		var value: String = parts[1].strip_edges()
		return item_type.contains(value)
	
	func _matches_base_filter(item: D2Item, term: String) -> bool:
		var parts: PackedStringArray = term.split(":", false)
		var item_base: String = item.base_name.to_lower()
		var value: String = parts[1].strip_edges()
		return item_base.contains(value)
	
	func _matches_property_filter(item: D2Item, term: String) -> bool:
		var parts: PackedStringArray = term.split(":", false)
		var value: String = parts[1].strip_edges()
		for prop: String in item.all_properties_formatted:
			if prop.to_lower().contains(value):
				return true
		return false
	
	func _matches_reserved_term(item: D2Item, term: String) -> bool:
		match term:
			"eth":
				return item.is_ethereal
			"runeword":
				return item.has_runeword
			"weapon":
				return item.is_weapon
			"armor":
				return item.is_armor
			"misc":
				return item.is_misc
			"1h":
				return item.is_weapon and not TxtDB.item_is_twohanded(item.code_string)
			"2h":
				return TxtDB.item_is_twohanded(item.code_string)
			"ranged":
				return TxtDB.item_is_ranged(item.code_string)
			"throwing":
				return TxtDB.item_is_throwing(item.code_string)
			"normal":
				return item.item_tier == D2Item.ItemTier.NORMAL
			"exc":
				return item.item_tier == D2Item.ItemTier.EXCEPTIONAL
			"elite":
				return item.item_tier == D2Item.ItemTier.ELITE
			"class":
				return item.item_class != D2Item.ClassSpecific.ANY
				
		return false

	static func matches_numeric_filter(item: D2Item, numeric_expression: NumericExpression) -> bool:
		match numeric_expression.key:
			"reqlvl":
				return NumericExpression.matches(numeric_expression, item.required_level)
			"reqdex":
				return NumericExpression.matches(numeric_expression, item.required_dexterity)
			"reqstr":
				return NumericExpression.matches(numeric_expression, item.required_strength)
			"ilvl":
				return NumericExpression.matches(numeric_expression, item.item_level)
			"sock":
				return NumericExpression.matches(numeric_expression, item.total_sockets)
			"maxsock":
				return NumericExpression.matches(numeric_expression, TxtDB.get_item_max_sockets(item.code_string))
			"def":
				return NumericExpression.matches(numeric_expression, item.defense)
			"dmg":
				return NumericExpression.matches(numeric_expression, item.average_damage)
			"res":
				return NumericExpression.matches(numeric_expression, item.total_res)
			"wsm":
				if item.is_weapon:
					return NumericExpression.matches(numeric_expression, TxtDB.get_weapon_speed(item.code_string))
				else:
					return false
			"mindmg":
				return NumericExpression.matches(numeric_expression, item.min_damage)
			"maxdmg":
				return NumericExpression.matches(numeric_expression, item.max_damage)
			"fres":
				return _matches_property(item, numeric_expression, 39)
			"lres":
				return _matches_property(item, numeric_expression, 41)
			"cres":
				return _matches_property(item, numeric_expression, 43)
			"pres":
				return _matches_property(item, numeric_expression, 45)
			"ares":
				return _matches_property(item, numeric_expression, 39) and \
				_matches_property(item, numeric_expression, 41) and \
				_matches_property(item, numeric_expression, 43) and \
				_matches_property(item, numeric_expression, 45)
			"maxfres":
				return _matches_property(item, numeric_expression, 40)
			"maxlres":
				return _matches_property(item, numeric_expression, 42)
			"maxcres":
				return _matches_property(item, numeric_expression, 44)
			"maxpres":
				return _matches_property(item, numeric_expression, 46)
			"maxares":
				return _matches_property(item, numeric_expression, 40) and \
				_matches_property(item, numeric_expression, 42) and \
				_matches_property(item, numeric_expression, 44) and \
				_matches_property(item, numeric_expression, 46)
			"fabs":
				return _matches_property(item, numeric_expression, 142)
			"flatfabs":
				return _matches_property(item, numeric_expression, 143)
			"labs":
				return _matches_property(item, numeric_expression, 144)
			"flatlabs":
				return _matches_property(item, numeric_expression, 145)
			"cabs":
				return _matches_property(item, numeric_expression, 149)
			"flatcabs":
				return _matches_property(item, numeric_expression, 150)
			"min":
				return _matches_property(item, numeric_expression, 21)
			"max":
				return _matches_property(item, numeric_expression, 22)
			"dam":
				return _matches_property(item, numeric_expression, 111)
			"fmin":
				return _matches_property(item, numeric_expression, 48)
			"fmax":
				return _matches_property(item, numeric_expression, 49)
			"lmin":
				return _matches_property(item, numeric_expression, 50)
			"lmax":
				return _matches_property(item, numeric_expression, 51)
			"mmin":
				return _matches_property(item, numeric_expression, 52)
			"mmax":
				return _matches_property(item, numeric_expression, 53)
			"cmin":
				return _matches_property(item, numeric_expression, 54)
			"cmax":
				return _matches_property(item, numeric_expression, 55)
			"pmin":
				return _matches_property(item, numeric_expression, 57)
			"pmax":
				return _matches_property(item, numeric_expression, 57)
			"fpierce":
				return _matches_property(item, numeric_expression, 333)
			"lpierce":
				return _matches_property(item, numeric_expression, 334)
			"cpierce":
				return _matches_property(item, numeric_expression, 335)
			"ppierce":
				return _matches_property(item, numeric_expression, 336)
			"phys":
				return _matches_property(item, numeric_expression, 425)
			"fdmg":
				return _matches_property(item, numeric_expression, 329)
			"ldmg":
				return _matches_property(item, numeric_expression, 330)
			"cdmg":
				return _matches_property(item, numeric_expression, 331)
			"pdmg":
				return _matches_property(item, numeric_expression, 332)
			"mdmg":
				return _matches_property(item, numeric_expression, 357)
			"flatpdr":
				return _matches_property(item, numeric_expression, 34)
			"mdr":
				return _matches_property(item, numeric_expression, 35)
			"pdr":
				return _matches_property(item, numeric_expression, 36)
			"fhr":
				return _matches_property(item, numeric_expression, 99)
			"fbr":
				return _matches_property(item, numeric_expression, 102)
			"frw":
				return _matches_property(item, numeric_expression, 96)
			"plr":
				return _matches_property(item, numeric_expression, 110)
			"clr":
				return _matches_property(item, numeric_expression, 109)
			"ed":
				return _matches_property(item, numeric_expression, 17)
			"ias":
				return _matches_property(item, numeric_expression, 93)
			"fcr":
				return _matches_property(item, numeric_expression, 105)
			"edef":
				return _matches_property(item, numeric_expression, 16)
			"life":
				return _matches_property(item, numeric_expression, 7)
			"mana":
				return _matches_property(item, numeric_expression, 9)
			"maxlife":
				return _matches_property(item, numeric_expression, 76)
			"maxmana":
				return _matches_property(item, numeric_expression, 77)
			"str":
				return _matches_property(item, numeric_expression, 0)
			"eng":
				return _matches_property(item, numeric_expression, 1)
			"dex":
				return _matches_property(item, numeric_expression, 2)
			"vit":
				return _matches_property(item, numeric_expression, 3)
			"all":
				return _matches_property(item, numeric_expression, 0) and \
				_matches_property(item, numeric_expression, 1) and \
				_matches_property(item, numeric_expression, 2) and \
				_matches_property(item, numeric_expression, 3)
			"ar":
				return _matches_property(item, numeric_expression, 19)
			"arper":
				return _matches_property(item, numeric_expression, 119)
			"ds":
				return _matches_property(item, numeric_expression, 141)
			"maxds":
				return _matches_property(item, numeric_expression, 210)
			"dsm":
				return _matches_property(item, numeric_expression, 257)
			"cb":
				return _matches_property(item, numeric_expression, 136)
			"cbe":
				return _matches_property(item, numeric_expression, 268)
			"cs":
				return _matches_property(item, numeric_expression, 258)
			"ow":
				return _matches_property(item, numeric_expression, 135)
			"owdmg":
				return _matches_property(item, numeric_expression, 501)
			"pierce":
				return _matches_property(item, numeric_expression, 156)
			"skills":
				return _matches_property(item, numeric_expression, 127)
			"mf":
				return _matches_property(item, numeric_expression, 80)
			"gf":
				return _matches_property(item, numeric_expression, 79)
			"maek":
				return _matches_property(item, numeric_expression, 138)
			"laek":
				return _matches_property(item, numeric_expression, 86)
			"xp":
				return _matches_property(item, numeric_expression, 85)
			"lifesteal":
				return _matches_property(item, numeric_expression, 60)
			"manasteal":
				return _matches_property(item, numeric_expression, 62)
			"block":
				return _matches_property(item, numeric_expression, 20)
			"regen":
				return _matches_property(item, numeric_expression, 27)
			"curse":
				return _matches_property(item, numeric_expression, 504)
			"atd":
				return _matches_property(item, numeric_expression, 78)
			"atld":
				return _matches_property(item, numeric_expression, 128)
			"replife":
				return _matches_property(item, numeric_expression, 74)
			"mapmf":
				return _matches_property(item, numeric_expression, 370)
			"mapgf":
				return _matches_property(item, numeric_expression, 371)
			"mapden":
				return _matches_property(item, numeric_expression, 372)
			"mapxp":
				return _matches_property(item, numeric_expression, 373)
			"maprar":
				return _matches_property(item, numeric_expression, 375)
			"dtm":
				return _matches_property(item, numeric_expression, 114)
			"hfd":
				return _matches_property(item, numeric_expression, 118)
			"cbf":
				return _matches_property(item, numeric_expression, 153)
			"itd":
				return _matches_property(item, numeric_expression, 115)
			"req":
				return _matches_property(item, numeric_expression, 91)
			"minmax":
				return _matches_property_pseudo(item, numeric_expression, [21, 22])
			"fminmax":
				return _matches_property_pseudo(item, numeric_expression, [48, 49])
			"cminmax":
				return _matches_property_pseudo(item, numeric_expression, [54, 55])
			"lminmax":
				return _matches_property_pseudo(item, numeric_expression, [50, 51])
			"pminmax":
				return _matches_property_pseudo(item, numeric_expression, [57, 58])
			"mminmax":
				return _matches_property_pseudo(item, numeric_expression, [52, 53])
			"emin":
				return _matches_property_pseudo(item, numeric_expression, [48, 54, 50])
			"emax":
				return _matches_property_pseudo(item, numeric_expression, [49, 55, 51])
			"eminmax":
				return _matches_property_pseudo(item, numeric_expression, [48, 49, 50, 51, 54, 55])
			"stats":
				return _matches_property_pseudo(item, numeric_expression, [0, 1, 2, 3])
			"anyclass":
				return _matches_property(item, numeric_expression, 83)
			"ama":
				return _matches_multi_param_property(item, numeric_expression, 83, 0)
			"sor":
				return _matches_multi_param_property(item, numeric_expression, 83, 1)
			"nec":
				return _matches_multi_param_property(item, numeric_expression, 83, 2)
			"pal":
				return _matches_multi_param_property(item, numeric_expression, 83, 3)
			"bar":
				return _matches_multi_param_property(item, numeric_expression, 83, 4)
			"dru":
				return _matches_multi_param_property(item, numeric_expression, 83, 5)
			"ass":
				return _matches_multi_param_property(item, numeric_expression, 83, 6)
			"anytab":
				return _matches_property(item, numeric_expression, 188)
			"amatab":
				return _matches_any_multi_param_property(item, numeric_expression, 188, [0, 1, 2])
			"amatab1":
				return _matches_multi_param_property(item, numeric_expression, 188, 0)
			"amatab2":
				return _matches_multi_param_property(item, numeric_expression, 188, 1)
			"amatab3":
				return _matches_multi_param_property(item, numeric_expression, 188, 2)
			"sortab":
				return _matches_any_multi_param_property(item, numeric_expression, 188, [8, 9, 10])
			"sortab1":
				return _matches_multi_param_property(item, numeric_expression, 188, 8)
			"sortab2":
				return _matches_multi_param_property(item, numeric_expression, 188, 9)
			"sortab3":
				return _matches_multi_param_property(item, numeric_expression, 188, 10)
			"nectab":
				return _matches_any_multi_param_property(item, numeric_expression, 188, [16, 17, 18])
			"nectab1":
				return _matches_multi_param_property(item, numeric_expression, 188, 16)
			"nectab2":
				return _matches_multi_param_property(item, numeric_expression, 188, 17)
			"nectab3":
				return _matches_multi_param_property(item, numeric_expression, 188, 18)
			"paltab":
				return _matches_any_multi_param_property(item, numeric_expression, 188, [24, 25, 26])
			"paltab1":
				return _matches_multi_param_property(item, numeric_expression, 188, 24)
			"paltab2":
				return _matches_multi_param_property(item, numeric_expression, 188, 25)
			"paltab3":
				return _matches_multi_param_property(item, numeric_expression, 188, 26)
			"bartab":
				return _matches_any_multi_param_property(item, numeric_expression, 188, [32, 33, 34])
			"bartab1":
				return _matches_multi_param_property(item, numeric_expression, 188, 32)
			"bartab2":
				return _matches_multi_param_property(item, numeric_expression, 188, 33)
			"bartab3":
				return _matches_multi_param_property(item, numeric_expression, 188, 34)
			"drutab":
				return _matches_any_multi_param_property(item, numeric_expression, 188, [40, 41, 42])
			"drutab1":
				return _matches_multi_param_property(item, numeric_expression, 188, 40)
			"drutab2":
				return _matches_multi_param_property(item, numeric_expression, 188, 41)
			"drutab3":
				return _matches_multi_param_property(item, numeric_expression, 188, 42)
			"asstab":
				return _matches_any_multi_param_property(item, numeric_expression, 188, [48, 49, 50])
			"asstab1":
				return _matches_multi_param_property(item, numeric_expression, 188, 48)
			"asstab2":
				return _matches_multi_param_property(item, numeric_expression, 188, 49)
			"asstab3":
				return _matches_multi_param_property(item, numeric_expression, 188, 50)
			_:
				return false
	
	static func _matches_property(item: D2Item, numeric_expression: NumericExpression, stat_id: int) -> bool:
		for prop: Dictionary in item.all_properties:
			if prop.stat_id == stat_id:
				return NumericExpression.matches(numeric_expression, prop.params[-1])
		return false
	
	static func _matches_property_pseudo(item: D2Item, numeric_expression: NumericExpression, stat_ids: Array[int]) -> bool:
		var value_sum := 0
		var found: bool
		for prop: Dictionary in item.all_properties:
			if prop.stat_id in stat_ids:
				found = true
				value_sum += prop.params[0]
		if numeric_expression.operator == NumericExpression.Operator.EXISTS:
			return found
		return NumericExpression.matches(numeric_expression, value_sum)
	
	static func _matches_multi_param_property(item: D2Item, numeric_expression: NumericExpression, stat_id: int, param_one: int) -> bool:
		for prop: Dictionary in item.all_properties:
			if prop.stat_id == stat_id:
				if prop.params[0] == param_one:
					return NumericExpression.matches(numeric_expression, prop.params[1])
		return false
	
	static func _matches_any_multi_param_property(item: D2Item, numeric_expression: NumericExpression, stat_id: int, params: Array[int]) -> bool:
		for param: int in params:
			if _matches_multi_param_property(item, numeric_expression, stat_id, param):
				return true
		return false
	
	func _compile_single_term(term: String, negated: bool, conditional: bool) -> Dictionary:
		var numeric_expression := NumericExpression.parse(term)
		if numeric_expression.is_valid:
			return { "kind": TermKind.NUMERIC, "numeric_expression": numeric_expression, "negated": negated, "conditional": conditional, "complete": true}
		elif CompiledStringQuery.RESERVED_TERMS.has(term):
			return { "kind": TermKind.RESERVED, "value": term, "negated": negated, "complete": true}
		elif term.begins_with("t:") or term.begins_with("type:"):
			var term_complete := term.split(":", false).size() > 1
			return { "kind": TermKind.TYPE, "value": term, "negated": negated, "complete": term_complete}
		elif term.begins_with("b:") or term.begins_with("base:"):
			var term_complete := term.split(":", false).size() > 1
			return { "kind": TermKind.BASE, "value": term, "negated": negated, "complete": term_complete}
		elif term.begins_with("p:") or term.begins_with("prop:"):
			var term_complete := term.split(":", false).size() > 1
			return { "kind": TermKind.PROPERTY, "value": term, "negated": negated, "complete": term_complete }
		# Text fallback
		return { "kind": TermKind.TEXT, "value": term, "negated": negated, "complete": true}

	func _match_compiled_term(item: D2Item, compiled_term: Dictionary) -> bool:
		if not compiled_term["complete"]:
			return true
			
		var result: bool
		match compiled_term.kind:
			TermKind.TEXT:
				result = item.search_cache.contains(compiled_term.value)
			TermKind.TYPE:
				result = _matches_type_filter(item, compiled_term.value)
			TermKind.BASE:
				result = _matches_base_filter(item, compiled_term.value)
			TermKind.PROPERTY:
				result = _matches_property_filter(item, compiled_term.value)
			TermKind.RESERVED:
				result = _matches_reserved_term(item, compiled_term.value)
			TermKind.NUMERIC:
				if compiled_term.conditional and not _numeric_property_exists(item, compiled_term.numeric_expression):
					result = true
				else:
					result = matches_numeric_filter(item, compiled_term.numeric_expression)
			
		if compiled_term["negated"]: result = not result
		return result
	
	func _numeric_property_exists(item: D2Item, expression: NumericExpression) -> bool:
		var existence_check := NumericExpression.new()
		existence_check.key = expression.key
		existence_check.operator = NumericExpression.Operator.EXISTS

		return matches_numeric_filter(item, existence_check)
	
	func continues(previous: CompiledStringQuery) -> bool:
		if _compiled_terms.size() != previous._compiled_terms.size():
			return false

		for i: int in _compiled_terms.size():
			var a = _compiled_terms[i]
			var b = previous._compiled_terms[i]

			if a.kind != b.kind:
				return false
			if a.negated != b.negated:
				return false
			if a.negated or b.negated:
				return false
			if a.complete != b.complete:
				return false
			if a.kind == TermKind.NUMERIC and b.kind == TermKind.NUMERIC:
				if a.numeric_expression.key != b.numeric_expression.key:
					return false
				if a.numeric_expression.operator != b.numeric_expression.operator:
					return false
				if a.numeric_expression.value != b.numeric_expression.value:
					return false
				if a.numeric_expression.min_value != b.numeric_expression.min_value:
					return false
				if a.numeric_expression.max_value != b.numeric_expression.max_value:
					return false
				if a.conditional != b.conditional:
					return false
			if not _raw_query.begins_with(previous._raw_query):
				return false

		return true


class NumericExpression:
	enum Operator {EQUAL, GREATER, GREATER_EQUAL, LOWER, LOWER_EQUAL, RANGE, EXISTS}
	
	const VALID_KEYS: Dictionary[String, bool] = {
		"reqlvl": true,
		"reqdex": true,
		"reqstr": true,
		"ilvl": true,
		"sock": true,
		"maxsock": true,
		"def": true,
		"dmg": true,
		"res": true,
		"fres": true,
		"lres": true,
		"cres": true,
		"pres": true,
		"ares": true,
		"maxfres": true,
		"maxlres": true,
		"maxcres": true,
		"maxpres": true,
		"maxares": true,
		"fabs": true,
		"flatfabs": true,
		"labs": true,
		"flatlabs": true,
		"cabs": true,
		"flatcabs": true,
		"min": true,
		"max": true,
		"dam": true,
		"fmin": true,
		"fmax": true,
		"lmin": true,
		"lmax": true,
		"mmin": true,
		"mmax": true,
		"cmin": true,
		"cmax": true,
		"pmin": true,
		"pmax": true,
		"fpierce": true,
		"lpierce": true,
		"cpierce": true,
		"ppierce": true,
		"phys": true,
		"fdmg": true,
		"ldmg": true,
		"cdmg": true,
		"pdmg": true,
		"mdmg": true,
		"flatpdr": true,
		"mdr": true,
		"pdr": true,
		"fhr": true,
		"fbr": true,
		"frw": true,
		"plr": true,
		"clr": true,
		"ed": true,
		"ias": true,
		"fcr": true,
		"edef": true,
		"life": true,
		"mana": true,
		"maxlife": true,
		"maxmana": true,
		"str": true,
		"eng": true,
		"dex": true,
		"vit": true,
		"all": true,
		"ar": true,
		"arper": true,
		"ds": true,
		"maxds": true,
		"dsm": true,
		"cb": true,
		"cbe": true,
		"cs": true,
		"ow": true,
		"owdmg": true,
		"pierce": true,
		"skills": true,
		"mf": true,
		"gf": true,
		"maek": true,
		"laek": true,
		"xp": true,
		"lifesteal": true,
		"manasteal": true,
		"block": true,
		"regen": true,
		"curse": true,
		"atd": true,
		"atld": true,
		"replife": true,
		"mapmf": true,
		"mapgf": true,
		"mapden": true,
		"mapxp": true,
		"maprar": true,
		"dtm": true,
		"hfd": true,
		"cbf": true,
		"itd": true,
		"minmax": true,
		"stats": true,
		"fminmax": true,
		"cminmax": true,
		"lminmax": true,
		"pminmax": true,
		"mminmax": true,
		"emin": true,
		"emax": true,
		"eminmax": true,
		"req": true,
		"ama": true,
		"sor": true,
		"nec": true,
		"pal": true,
		"bar": true,
		"dru": true,
		"ass": true,
		"amatab1": true,
		"amatab2": true,
		"amatab3": true,
		"sortab1": true,
		"sortab2": true,
		"sortab3": true,
		"nectab1": true,
		"nectab2": true,
		"nectab3": true,
		"paltab1": true,
		"paltab2": true,
		"paltab3": true,
		"bartab1": true,
		"bartab2": true,
		"bartab3": true,
		"drutab1": true,
		"drutab2": true,
		"drutab3": true,
		"asstab1": true,
		"asstab2": true,
		"asstab3": true,
		"wsm": true,
		"mindmg": true,
		"maxdmg": true,
		"amatab": true,
		"sortab": true,
		"nectab": true,
		"paltab": true,
		"bartab": true,
		"drutab": true,
		"asstab": true,
		"anytab": true,
		"anyclass": true,
	}
	
	var key: String
	var operator: Operator
	var value: int
	var min_value: int
	var max_value: int
	
	var is_valid: bool
	
	
	static func parse(input: String) -> NumericExpression:
		var expression := NumericExpression.new()
		input = input.strip_edges()
		
		var num_regex := RegEx.create_from_string(r"^([a-zA-Z_][a-zA-Z0-9_]*)(?:\s*(<=|>=|=|<|>|~)\s*((?:-?\d+)|(?:-?\d+\s*-\s*-?\d+)))?$")
		var num_result := num_regex.search(input)
		if not num_result:
			return expression
		expression.key = num_result.strings[1]
		if not NumericExpression.VALID_KEYS.has(expression.key):
			return expression
		if num_result.strings[2].is_empty():
			expression.operator = Operator.EXISTS
			expression.is_valid = true
			return expression
		match num_result.strings[2]:
			"<=":
				expression.operator = Operator.LOWER_EQUAL
			">=":
				expression.operator = Operator.GREATER_EQUAL
			"=":
				expression.operator = Operator.EQUAL
			"<":
				expression.operator = Operator.LOWER
			">":
				expression.operator = Operator.GREATER
			"~":
				expression.operator = Operator.RANGE
		if expression.operator == Operator.RANGE:
			var value_regex := RegEx.create_from_string(r"^(-?\d+)\s*-\s*(-?\d+)$")
			var value_result := value_regex.search(num_result.strings[3])
			if value_result:
				expression.min_value = int(value_result.strings[1])
				expression.max_value = int(value_result.strings[2])
				if expression.min_value <= expression.max_value:
					expression.is_valid = true
		else:
			var value_regex := RegEx.create_from_string(r"^(-?\d+)$")
			var value_result := value_regex.search(num_result.strings[3])
			if value_result:
				expression.value = int(value_result.strings[1])
				expression.is_valid = true
		return expression
	
	
	static func matches(expression: NumericExpression, op_value: int) -> bool:
		match expression.operator:
			Operator.EXISTS:
				return true
			Operator.EQUAL:
				return op_value == expression.value
			Operator.GREATER:
				return op_value > expression.value
			Operator.GREATER_EQUAL:
				return op_value >= expression.value
			Operator.LOWER:
				return op_value < expression.value
			Operator.LOWER_EQUAL:
				return op_value <= expression.value
			Operator.RANGE:
				return op_value >= expression.min_value and op_value <= expression.max_value

		return false
