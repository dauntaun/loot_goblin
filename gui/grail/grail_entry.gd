class_name GrailEntry
extends Resource

# Grail
@export var txt_id: int ## unique/set_id
@export var paired_id := -1
@export var main_category: int
@export var subcategory: String
@export var discovered: bool
@export var owned: bool
@export var is_excluded: bool
# Item
@export var item_rarity: D2Item.ItemRarity
@export var item_name: String
@export var item_base_name: String
@export var item_tier: D2Item.ItemTier
@export var item_type: String
@export var item_tc: String
@export var item_qlvl: int
@export var eth_possible: bool
@export var req_level: int
@export var item_code: String

var item: D2Item
