extends Control
## Main menu: Missions (mission select), language settings and Quit.
## The mission list comes from data/missions/*.json (sorted by "order"). Locked missions are greyed
## out. A mission with a saved checkpoint offers Continue and Start over.

@export var main_panel: Control
@export var missions_panel: Control
@export var missions_button: Button
@export var quit_button: Button
@export var language_option: OptionButton
@export var help_language_option: OptionButton
@export var mission_list: VBoxContainer
@export var detail_title: Label
@export var detail_place: Label
@export var detail_summary: Label
@export var start_button: Button
@export var continue_button: Button
@export var back_button: Button

var _missions: Array[Dictionary] = []
var _selected: Dictionary = {}


func _ready() -> void:
	get_tree().paused = false
	missions_button.pressed.connect(_show_missions)
	quit_button.pressed.connect(get_tree().quit)
	back_button.pressed.connect(_show_main)
	start_button.pressed.connect(_launch.bind(true))
	continue_button.pressed.connect(_launch.bind(false))
	language_option.item_selected.connect(_on_language_selected)
	help_language_option.item_selected.connect(_on_help_language_selected)
	Localization.language_changed.connect(_on_language_changed.unbind(1))
	_fill_languages()
	_show_main()


func _show_main() -> void:
	main_panel.visible = true
	missions_panel.visible = false
	missions_button.grab_focus()


func _show_missions() -> void:
	main_panel.visible = false
	missions_panel.visible = true
	_build_list()


func _build_list() -> void:
	for child: Node in mission_list.get_children():
		child.queue_free()
	_missions = MissionFlow.list_missions()
	var first: Button = null
	for mission: Dictionary in _missions:
		var button: Button = Button.new()
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var unlocked: bool = MissionFlow.is_unlocked(mission)
		button.text = "%s: %s" % [tr(str(mission.get("number", ""))), tr(str(mission.get("name", "")))]
		if not unlocked:
			button.text += "  (%s)" % JsonData.ui("menu_locked")
		button.disabled = not unlocked
		button.focus_entered.connect(_select.bind(mission))
		button.pressed.connect(_on_mission_pressed.bind(mission))
		mission_list.add_child(button)
		if first == null and unlocked:
			first = button
	if first != null:
		first.grab_focus.call_deferred()


func _select(mission: Dictionary) -> void:
	_selected = mission
	detail_title.text = "%s: %s" % [tr(str(mission.get("number", ""))), tr(str(mission.get("name", "")))]
	detail_place.text = "%s  ·  %s" % [tr(str(mission.get("city", ""))), tr(str(mission.get("time", "")))]
	detail_summary.text = tr(str(mission.get("summary", "")))
	var saved: bool = MissionFlow.has_checkpoint(mission)
	continue_button.visible = saved
	start_button.text = JsonData.ui("menu_start_over" if saved else "menu_start")


## Pressing a mission moves focus to its first button, so keyboard and gamepad can pick it.
func _on_mission_pressed(mission: Dictionary) -> void:
	_select(mission)
	(continue_button if continue_button.visible else start_button).grab_focus()


func _launch(fresh: bool) -> void:
	if _selected.is_empty():
		return
	MissionFlow.prepare(str(_selected.get("id", "")), fresh)
	get_tree().change_scene_to_file(str(_selected.get("scene", "")))


func _fill_languages() -> void:
	language_option.clear()
	help_language_option.clear()
	for code: String in Localization.languages:
		language_option.add_item(Localization.language_name(code))
		help_language_option.add_item(Localization.language_name(code))
	language_option.select(Localization.languages.find(Localization.language))
	help_language_option.select(Localization.languages.find(Localization.help_language))


func _on_language_selected(index: int) -> void:
	SaveSystem.set_setting("language", Localization.languages[index])


func _on_help_language_selected(index: int) -> void:
	SaveSystem.set_setting("help_language", Localization.languages[index])


func _on_language_changed() -> void:
	if missions_panel.visible:
		_build_list()
		if not _selected.is_empty():
			_select(_selected)


func _unhandled_input(event: InputEvent) -> void:
	if missions_panel.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_show_main()
