class_name EnemyFactory
extends RefCounted
## Creates enemy instances from entity type ids (used by Room when spawning ASCII `E#` markers).
## Prefix `unique_` (e.g. `unique_pilgrim`) marks the enemy as non-respawning on Altar rest (03 §7).

const DATA_DIR: String = "res://data/enemies"


static func create(enemy_id: String, persist_id: String = "") -> EnemyBase:
	var unique: bool = enemy_id.begins_with("unique_")
	var base_id: String = enemy_id.trim_prefix("unique_") if unique else enemy_id
	var enemy: EnemyBase
	match base_id:
		"gutterling":
			enemy = Gutterling.new()
		"gloam_crow":
			enemy = GloamCrow.new()
		"pilgrim":
			enemy = ReliquaryPilgrim.new()
		"parry_totem":
			enemy = ParryTotem.new()
		"weeping_statue":
			enemy = WeepingStatue.new()
		"coffin_crawler":
			enemy = CoffinCrawler.new()
		"censer_bearer":
			enemy = CenserBearer.new()
		"gloam_rat":
			enemy = GloamRat.new()
		"lychgate_guard":
			enemy = LychgateGuard.new()
		"boss_lychgate_sentinel":
			enemy = LychgateSentinel.new()
		"boss_snuffer_1":
			enemy = Snuffer.new()
		"boss_gravewarden":
			enemy = Gravewarden.new()
		_:
			return null
	var data_path: String = "%s/%s.tres" % [DATA_DIR, base_id]
	if ResourceLoader.exists(data_path):
		enemy.data = load(data_path) as EnemyData
	enemy.persist_id = persist_id
	enemy.is_unique = unique
	return enemy
