class_name DamageInfo
extends RefCounted
## Payload describing a single hit (08 §3.3). One entity takes damage at most once per `attack_id`.

enum Kind { SLASH, SPELL, CONTACT, HAZARD }

static var _next_id: int = 1

var amount: int = 1
var source: Node = null
var origin: Vector2 = Vector2.ZERO
var direction: Vector2 = Vector2.RIGHT
var knockback: float = 0.0
var kind: Kind = Kind.SLASH
var parryable: bool = false
var can_clash: bool = false
var attack_id: int = 0


static func next_attack_id() -> int:
	var id: int = _next_id
	_next_id += 1
	return id


static func create(
	p_amount: int,
	p_source: Node,
	p_direction: Vector2,
	p_knockback: float = 0.0,
	p_kind: Kind = Kind.SLASH,
	p_parryable: bool = false,
	p_attack_id: int = 0
) -> DamageInfo:
	var info: DamageInfo = DamageInfo.new()
	info.amount = p_amount
	info.source = p_source
	var source_2d: Node2D = p_source as Node2D
	info.origin = source_2d.global_position if source_2d != null else Vector2.ZERO
	info.direction = p_direction.normalized() if p_direction.length_squared() > 0.0 else Vector2.RIGHT
	info.knockback = p_knockback
	info.kind = p_kind
	info.parryable = p_parryable
	info.can_clash = p_parryable
	info.attack_id = p_attack_id if p_attack_id > 0 else next_attack_id()
	return info
