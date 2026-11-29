class_name SafePoint
extends Marker2D
## Hazard respawn position (08 §3.4: "về SafePoint gần nhất đã chạm"). Placed by `S#` entities of type safe_point.


func _ready() -> void:
	add_to_group(&"safe_point")
