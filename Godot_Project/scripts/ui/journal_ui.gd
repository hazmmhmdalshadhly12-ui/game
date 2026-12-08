# Journal / evidence UI (phase 2): bottom-left evidence ticker and a full
# journal overlay (J). Shows the REAL data from 05_Narrative — evidence names,
# descriptions, day acquired, reliability — not placeholders.
extends CanvasLayer

const STYLE_BG := Color(0.043, 0.058, 0.066, 0.86)   # INK
const STYLE_PAPER := Color(0.85, 0.79, 0.70, 0.95)   # PPR
const STYLE_CANDLE := Color(0.91, 0.64, 0.30)        # CDL

var _journal_open := false

@onready var ticker: Label = $Ticker
@onready var journal_panel: PanelContainer = $JournalPanel
@onready var journal_title: Label = $JournalPanel/Margin/VBox/Title
@onready var journal_body: RichTextLabel = $JournalPanel/Margin/VBox/Body
@onready var quest_label: Label = $JournalPanel/Margin/VBox/Quest


func _ready() -> void:
	journal_panel.visible = false
	var core: Node = get_tree().get_first_node_in_group("narrative_core")
	if core:
		core.evidence_collected.connect(_on_evidence_collected)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_journal"):
		_toggle_journal()


func _on_evidence_collected(ev: Dictionary) -> void:
	ticker.text = "Evidence: %s" % str(ev.get("name", "unknown"))
	ticker.modulate = STYLE_CANDLE


func _toggle_journal() -> void:
	_journal_open = not _journal_open
	journal_panel.visible = _journal_open
	if _journal_open:
		_rebuild_journal()


func _rebuild_journal() -> void:
	var core: Node = get_tree().get_first_node_in_group("narrative_core")
	if core == null:
		journal_body.text = "narrative core missing"
		return
	journal_title.text = "EDMUND VALE — INVESTIGATION LEDGER"
	var lines := "[color=#D9CBB2]Blackthorne, Wales — October 1847[/color]\n\n"
	var collected: Array = core.evidence_collected_list()
	if collected.is_empty():
		lines += "[i]No evidence collected yet. Look near the boundary stone and the cottage.[/i]\n"
	for e in collected:
		lines += "[b]%s[/b]\n%s\n[color=#7FA8C9]Day %s · reliability %s[/color]\n\n" % [
			str(e.get("name", "?")),
			str(e.get("description", "?")),
			str(e.get("day_acquired", "?")),
			str(e.get("reliability", "?")),
		]
	var remaining: int = core.evidence_all().size() - collected.size()
	lines += "[color=#5A6B4A]%d of %d evidence entries remain in the world.[/color]\n" % [remaining, core.evidence_all().size()]
	lines += "[color=#E8A34D]Objective: the Day-1 evidence set — %s[/color]" % core.quest_progress()
	journal_body.text = lines
	quest_label.text = "Quest: The Burial and the Dish — %s" % core.quest_progress()
