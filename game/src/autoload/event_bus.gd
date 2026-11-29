extends Node
## Global signal hub. UI listens here instead of touching gameplay nodes (08 §9).

signal wax_changed(current: int, max_value: int)
signal flame_changed(current: int, cap: int)
signal obol_changed(amount: int)
signal player_damaged(amount: int, info: DamageInfo)
signal player_died
signal parry_triggered(is_perfect: bool, world_pos: Vector2)
signal enemy_killed(enemy: Node, obol_reward: int)
