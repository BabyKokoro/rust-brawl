class_name SlotBox
extends Control
## One weapon slot in the HUD: picture, ammunition, and a bright frame when it is in use.

const SIZE := Vector2(146.0, 62.0)

var kind: String = ""
var ammo: int = 0
var active: bool = false
var _flash: float = 0.0


func _init() -> void:
	custom_minimum_size = SIZE


func show_slot(slot: WeaponSlots.Slot, in_use: bool) -> void:
	if slot.kind == kind and slot.ammo == ammo and in_use == active and _flash <= 0.0:
		return
	if slot.ammo > ammo or slot.kind != kind and not slot.kind.is_empty():
		_flash = 1.0
	kind = slot.kind
	ammo = slot.ammo
	active = in_use
	queue_redraw()


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta * 2.5
		queue_redraw()


func _draw() -> void:
	var color := UiStyle.LINE if kind.is_empty() else Items.color(kind)
	var full := Rect2(Vector2.ZERO, size)
	draw_rect(full, Color(UiStyle.BUTTON, 0.9) if active and not kind.is_empty() else Color(UiStyle.INK, 0.75))
	draw_rect(full, Color(color, clampf(_flash, 0.0, 1.0) * 0.5))
	draw_rect(full.grow(-1.5), color if active and not kind.is_empty() else Color(UiStyle.LINE, 0.45), false, 3.0)
	if kind.is_empty():
		var text := "EMPTY"
		var width := UiStyle.MEDIUM.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(UiStyle.MEDIUM, Vector2((size.x - width) * 0.5, size.y * 0.5 + 6.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(UiStyle.MUTED, 0.6))
		return
	var picture := Items.icon(kind)
	draw_texture_rect(picture, Rect2(6.0, (size.y - 54.0) * 0.5, 54.0, 54.0), false, Color.WHITE if active else Color(1.0, 1.0, 1.0, 0.7))
	draw_string(UiStyle.BOLD, Vector2(70.0, size.y * 0.5 + 12.0), "x%d" % ammo, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE if active else UiStyle.MUTED)
