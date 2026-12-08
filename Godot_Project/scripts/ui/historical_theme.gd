# HistoricalTheme — the 1847 investigation UI look, built in code.
#
# Palette comes from the repo's own world data (blackthorne_blockout.json):
#   PPR parchment D9CBB2 · INK ink 1C2226 · SLT slate 3A4550 ·
#   CDL candle E8A34D · SBL steel-blue 7FA8C9 · MSS moor 5A6B4A
# Parchment panels, ink borders, candle-gold accents. No modern glass
# effects, no default Godot blue.
class_name HistoricalTheme
extends RefCounted

const PARCHMENT := Color("d9cbb2")
const PARCHMENT_DARK := Color("c4b497")
const INK := Color("1c2226")
const INK_SOFT := Color("2e3438")
const SLATE := Color("3a4550")
const CANDLE := Color("e8a34d")
const STEEL := Color("7fa8c9")
const MOOR := Color("5a6b4a")
const BLOOD := Color("7a2e2a")


static func build() -> Theme:
	var t := Theme.new()

	# default text: ink on transparent
	t.default_font_size = 15

	var ink_text := StyleBoxEmpty.new()
	t.set_stylebox("normal", "Label", ink_text)
	t.set_color("font_color", "Label", INK)

	# Buttons: parchment squares with ink border, candle highlight on hover
	var btn := StyleBoxFlat.new()
	btn.bg_color = PARCHMENT
	btn.border_color = INK
	btn.set_border_width_all(2)
	btn.set_content_margin_all(8)
	btn.corner_radius_top_left = 2
	btn.corner_radius_top_right = 2
	btn.corner_radius_bottom_left = 2
	btn.corner_radius_bottom_right = 2
	var btn_hover := btn.duplicate()
	btn_hover.bg_color = Color("e3d5b8")
	btn_hover.border_color = CANDLE
	btn_hover.set_border_width_all(2)
	var btn_pressed := btn.duplicate()
	btn_pressed.bg_color = PARCHMENT_DARK
	var btn_disabled := btn.duplicate()
	btn_disabled.bg_color = Color("9a917f")
	btn_disabled.border_color = INK_SOFT
	t.set_stylebox("normal", "Button", btn)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_pressed)
	t.set_stylebox("disabled", "Button", btn_disabled)
	t.set_stylebox("focus", "Button", btn_hover)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", Color("4a4438"))

	# Panels: parchment sheet with double ink rule (ledger page)
	t.set_stylebox("panel", "PanelContainer", sheet_box(0))
	t.set_stylebox("panel", "Panel", sheet_box(0))

	# LineEdit: ruled ledger line
	var line := StyleBoxFlat.new()
	line.bg_color = Color("e8dcc2")
	line.border_color = INK_SOFT
	line.set_border_width_all(1)
	line.border_width_bottom = 2
	line.set_content_margin_all(6)
	t.set_stylebox("normal", "LineEdit", line)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", CANDLE)

	# Tabs (journal): ledger dividers
	var tab := StyleBoxFlat.new()
	tab.bg_color = PARCHMENT_DARK
	tab.border_color = INK
	tab.set_border_width_all(1)
	tab.set_content_margin_all(6)
	var tab_sel := tab.duplicate()
	tab_sel.bg_color = PARCHMENT
	tab_sel.border_color = CANDLE
	tab_sel.border_width_bottom = 3
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_unselected", "TabContainer", tab)
	t.set_stylebox("tab_hovered", "TabContainer", tab_sel)
	t.set_color("font_selected_color", "TabContainer", INK)
	t.set_color("font_unselected_color", "TabContainer", Color("4a4438"))
	t.set_stylebox("panel", "TabContainer", sheet_box(0))

	# ProgressBar: ink well with candle fill (skill XP)
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color("2a2f33")
	pb_bg.border_color = INK
	pb_bg.set_border_width_all(1)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = CANDLE
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)

	# ScrollBar: thin ink
	t.set_stylebox("scroll", "ScrollBar", _slim_box(SLATE))
	t.set_stylebox("grabber", "ScrollBar", _slim_box(CANDLE))

	return t


# A parchment "ledger page" sheet: double ink border, aged paper.
static func sheet_box(margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PARCHMENT
	s.border_color = INK
	s.set_border_width_all(2)
	s.set_content_margin_all(maxi(14, margin))
	s.corner_radius_top_left = 3
	s.corner_radius_top_right = 3
	s.corner_radius_bottom_left = 3
	s.corner_radius_bottom_right = 3
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 10
	return s


# dark ink card (for the dialogue plate / prompts)
static func ink_box(margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(INK.r, INK.g, INK.b, 0.93)
	s.border_color = CANDLE
	s.set_border_width_all(1)
	s.set_content_margin_all(maxi(12, margin))
	s.corner_radius_top_left = 2
	s.corner_radius_top_right = 2
	s.corner_radius_bottom_left = 2
	s.corner_radius_bottom_right = 2
	return s


static func _slim_box(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_content_margin_all(4)
	return s


# shared label helpers ------------------------------------------------
static func label(text: String, size: int, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(INK.r, INK.g, INK.b, 0.55)
	r.custom_minimum_size = Vector2(0, 2)
	return r
