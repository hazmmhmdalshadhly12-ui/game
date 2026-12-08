# EvidenceInspection — the close look at one piece of evidence (F).
# Shows name, provenance, reliability, description and the DEEP
# examination line (examine_detail) once examined. Documentary pieces
# put Edmund in the reading pose; physical ones in the inspect pose
# (handled by the orchestrator that opens this panel).
class_name EvidenceInspection
extends EdmundPanel

var _ev_title: Label
var _meta: Label
var _body: RichTextLabel
var _detail: RichTextLabel
var _current_id := ""

signal inspection_closed(evidence_id: String)


func _init() -> void:
	super("A CLOSE LOOK", Vector2i(640, 460))


func _build(content: VBoxContainer) -> void:
	_ev_title = HistoricalTheme.label("—", 20)
	content.add_child(_ev_title)
	_meta = HistoricalTheme.label("", 13, HistoricalTheme.SLATE)
	content.add_child(_meta)
	content.add_child(HistoricalTheme.rule())
	_body = RichTextLabel.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_color_override("default_color", HistoricalTheme.INK)
	content.add_child(_body)
	_detail = RichTextLabel.new()
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.add_theme_color_override("default_color", HistoricalTheme.SLATE)
	content.add_child(_detail)


func open_for(evidence_id: String) -> void:
	_current_id = evidence_id
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr == null:
		return
	var detail: Dictionary = case_mgr.examine_evidence(evidence_id)
	_ev_title.text = String(detail.get("name", "?"))
	var rel := float(detail.get("reliability", 0.0))
	_meta.text = "%s · reliability %d%% · %s" % [
		String(detail.get("type", "?")).capitalize(), int(rel * 100.0),
		String(detail.get("source", "?"))]
	_body.text = String(detail.get("description", ""))
	var deep := String(detail.get("examine_detail", ""))
	if deep != "":
		_detail.text = "[i]On closer look: %s[/i]" % deep
	else:
		_detail.text = "[i]Give it more study — Investigation will see further.[/i]"
	open()


func close() -> void:
	super.close()
	inspection_closed.emit(_current_id)
