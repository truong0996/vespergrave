class_name UiFocus
extends RefCounted
## Keyboard/gamepad focus helpers: every menu must be fully usable without a mouse (03 §10).


## Focuses the `index`-th enabled, visible Button under `root` (clamped). Skips nodes queued for
## deletion so it can be called right after a menu rebuilds its rows. Returns the focused button.
static func focus_button(root: Node, index: int = 0) -> Button:
	var buttons: Array[Button] = enabled_buttons(root)
	if buttons.is_empty():
		return null
	var btn: Button = buttons[clampi(index, 0, buttons.size() - 1)]
	btn.grab_focus()
	return btn


## Index of the currently focused button under `root`, or -1.
static func focused_index(root: Node) -> int:
	var buttons: Array[Button] = enabled_buttons(root)
	for i: int in buttons.size():
		if buttons[i].has_focus():
			return i
	return -1


static func enabled_buttons(root: Node) -> Array[Button]:
	var out: Array[Button] = []
	_collect(root, out)
	return out


static func _collect(node: Node, out: Array[Button]) -> void:
	for child: Node in node.get_children():
		if child.is_queued_for_deletion():
			continue
		var ctrl: Control = child as Control
		if ctrl != null and not ctrl.visible:
			continue
		var btn: Button = child as Button
		if btn != null and not btn.disabled and btn.focus_mode != Control.FOCUS_NONE:
			out.append(btn)
		_collect(child, out)
