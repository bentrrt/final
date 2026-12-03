extends Control

@onready var battleship_l1_button: Button = %BattleshipL1Button
@onready var train_l1_button: Button = %TrainL1Button
@onready var train_l2_button: Button = %TrainL2Button
@onready var train_l3_button: Button = %TrainL3Button
@onready var fishing_button: Button = %FishingButton

func _ready() -> void:
	battleship_l1_button.pressed.connect(_on_battleship_l1_pressed)
	train_l1_button.pressed.connect(_on_train_l1_pressed)
	train_l2_button.pressed.connect(_on_train_l2_pressed)
	train_l3_button.pressed.connect(_on_train_l3_pressed)
	fishing_button.pressed.connect(_on_fishing_pressed)

func _go_to_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)

func _go_to_scene_with(path: String, property: String, value: Variant) -> void:
	var packed: PackedScene = load(path)
	if packed == null:
		push_error("Could not load scene: %s" % path)
		return
	var scene := packed.instantiate()
	scene.set(property, value)
	var tree := get_tree()
	var current := tree.current_scene
	tree.root.add_child(scene)
	tree.current_scene = scene
	if current != null:
		current.queue_free()

func _on_battleship_l1_pressed() -> void:
	_go_to_scene_with("res://PirateListening.tscn", "level_id", "l1")

func _on_train_l1_pressed() -> void:
	_go_to_scene_with("res://SentenceExpress.tscn", "level_index", 0)

func _on_train_l2_pressed() -> void:
	_go_to_scene_with("res://SentenceExpress.tscn", "level_index", 1)


func _on_train_l3_pressed() -> void:
	_go_to_scene_with("res://SentenceExpress.tscn", "level_index", 2)


func _on_fishing_pressed() -> void:
	_go_to_scene("res://WordReels.tscn")
