class_name EnemyFactory
extends RefCounted
## Creates enemy instances from entity type ids (used by Room when spawning ASCII `E#` markers).

const DATA_DIR: String = "res://data/enemies"


static func create(enemy_id: String, persist_id: String = "") -> EnemyBase:
	var enemy: EnemyBase
	match enemy_id:
		"gutterling":
			enemy = Gutterling.new()
		"gloam_crow":
			enemy = GloamCrow.new()
		"pilgrim":
			enemy = ReliquaryPilgrim.new()
		"parry_totem":
			enemy = ParryTotem.new()
		_:
			return null
	var data_path: String = "%s/%s.tres" % [DATA_DIR, enemy_id]
	if ResourceLoader.exists(data_path):
		enemy.data = load(data_path) as EnemyData
	enemy.persist_id = persist_id
	return enemy
