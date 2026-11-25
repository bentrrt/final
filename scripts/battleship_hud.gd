extends CanvasLayer

signal replay_pressed
signal restart_pressed
signal subtitle_toggled(enabled: bool)
signal vocab_started
signal vocab_hear_pressed

@onready var status_label: Label = %StatusLabel
@onready var prompt_label: Label = %PromptLabel
@onready var hull_label: Label = %HullLabel
@onready var ships_label: Label = %ShipsLabel
@onready var accuracy_label: Label = %AccuracyLabel
@onready var compass_label: Label = %CompassLabel
@onready var voice_label: Label = %VoiceLabel
@onready var replay_button: Button = %ReplayButton
@onready var restart_button: Button = %RestartButton
@onready var subtitle_check: CheckButton = %SubtitleCheck
@onready var vocab_overlay: Control = %VocabOverlay
@onready var vocab_words: Label = %VocabWords
@onready var result_overlay: Control = %ResultOverlay
@onready var result_title: Label = %ResultTitle
@onready var result_stars: Label = %ResultStars
@onready var result_accuracy: Label = %ResultAccuracy
@onready var hull_icons: Array[TextureRect] = [
	%HullIcon1 as TextureRect,
	%HullIcon2 as TextureRect,
	%HullIcon3 as TextureRect,
]

var prompt_text := ""
var subtitle_visible := false


func _ready() -> void:
	layer = 10
	replay_button.pressed.connect(_on_replay_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	subtitle_check.toggled.connect(_on_subtitle_toggled)
	%VocabHearButton.pressed.connect(_on_vocab_hear_pressed)
	%VocabStartButton.pressed.connect(_on_vocab_start_pressed)
	%ResultAgainButton.pressed.connect(_on_restart_pressed)


func set_status(text: String) -> void:
	status_label.text = text


func set_prompt(text: String) -> void:
	prompt_text = text
	prompt_label.text = text
	prompt_label.visible = subtitle_visible and not text.is_empty()


func set_subtitle_visible(enabled: bool) -> void:
	subtitle_visible = enabled
	if subtitle_check.button_pressed != enabled:
		subtitle_check.set_pressed_no_signal(enabled)
	prompt_label.visible = enabled and not prompt_text.is_empty()


func force_subtitle_visible() -> void:
	set_subtitle_visible(true)


func set_hulls(current: int, total: int) -> void:
	hull_label.text = "Your hull: %d / %d" % [current, total]
	for index in range(hull_icons.size()):
		var icon: TextureRect = hull_icons[index]
		if index < current:
			icon.modulate = Color(1, 1, 1, 1)
		else:
			icon.modulate = Color(0.28, 0.30, 0.33, 0.35)


func set_ships_remaining(count: int) -> void:
	ships_label.text = "Enemy ships: %d" % count


func set_accuracy(value: float) -> void:
	accuracy_label.text = "Accuracy: %d%%" % int(round(value * 100.0))


func set_voice(name: String, is_available: bool) -> void:
	if is_available:
		voice_label.text = "Voice: %s" % name
		voice_label.add_theme_color_override("font_color", Color(0.60, 0.82, 0.70))
	else:
		voice_label.text = "Audio unavailable. Text is shown."
		voice_label.add_theme_color_override("font_color", Color(0.95, 0.55, 0.45))


func show_vocab(words: Array) -> void:
	var text := ""
	for item in words:
		text += "%s  -  %s\n" % [String(item.get("word", "")), String(item.get("meaning", ""))]
	vocab_words.text = text.strip_edges()
	vocab_overlay.visible = true
	result_overlay.visible = false


func hide_vocab() -> void:
	vocab_overlay.visible = false


func show_result(won: bool, stars: int, accuracy: float, hulls_lost: int) -> void:
	if won:
		result_title.text = "You sank the fleet!"
	else:
		result_title.text = "Your ship was sunk."
	result_stars.text = "Stars: %d / 3" % stars
	result_accuracy.text = "Accuracy: %d%%    Hulls lost: %d" % [
		int(round(accuracy * 100.0)),
		hulls_lost
	]
	result_overlay.visible = true


func hide_result() -> void:
	result_overlay.visible = false


func _on_replay_pressed() -> void:
	replay_pressed.emit()


func _on_restart_pressed() -> void:
	restart_pressed.emit()


func _on_subtitle_toggled(enabled: bool) -> void:
	subtitle_visible = enabled
	prompt_label.visible = enabled and not prompt_text.is_empty()
	subtitle_toggled.emit(enabled)


func _on_vocab_hear_pressed() -> void:
	vocab_hear_pressed.emit()


func _on_vocab_start_pressed() -> void:
	vocab_overlay.visible = false
	vocab_started.emit()
