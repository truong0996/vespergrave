class_name ShopItemData
extends Resource
## Data definition for one purchasable vendor entry (08 §5, 04 §3–§5).

@export var item_id: String = ""
@export var title_key: String = ""
@export var desc_key: String = ""
@export var price: int = 100
## Category: "wax_shard" | "sigil" | "beeswax_ring" | "map_region" | "flag"
@export var category: String = ""
## Target payload (e.g. "sigil_kindling", "r0", "r1", "pins_owned").
@export var target_id: String = ""
