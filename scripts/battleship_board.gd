extends Control

signal cell_clicked(cell: Vector2i)

const GridMath = preload("res://scripts/grid_math.gd")
const LandmarkScene = preload("res://Scenes/battleship_landmark.tscn")
const COLUMN_LABELS := "ABCDEFGHIJ"
const MAX_CELLS := 8
const NOMINAL_CELL_SIZE := 120.0

@export var input_enabled := true
@export var light_cell_color := Color(1.0, 1.0, 1.0, 0.035)
@export var dark_cell_color := Color(0.0, 0.0, 0.0, 0.0)

var cells := 6
var landmarks: Array = []
var blocked: Dictionary = {}
var hit_cells: Dictionary = {}
var miss_cells: Dictionary = {}
var sunk_ships: Array = []
var sunk_colors: Dictionary = {}
var hover_cell := Vector2i(-999, -999)

var cell_views: Array[CellView] = []
var views_by_cell: Dictionary = {}

@onready var grid: GridContainer = $Grid
@onready var landmark_layer: Control = $Landmarks
@onready var column_labels: HBoxContainer = $ColumnLabels
@onready var row_labels: VBoxContainer = $RowLabels


class CellView:
	var node: Panel
	var cell: Vector2i
	var base: ColorRect
	var blocked: ColorRect
	var hover: ColorRect
	var hit: Control
	var miss: Control
	var sunk: Panel
	var cross: Label


func _ready() -> void:
	set_process_unhandled_input(true)
	_build_cell_views()
	_apply_layout()
	_rebuild_landmarks()
	_refresh_marks()
	resized.connect(_place_landmarks)


func configure(p_cells: int, p_landmarks: Array, p_blocked: Dictionary) -> void:
	cells = p_cells
	landmarks = p_landmarks
	blocked = p_blocked
	hit_cells.clear()
	miss_cells.clear()
	sunk_ships.clear()
	sunk_colors.clear()
	hover_cell = Vector2i(-999, -999)
	if is_node_ready():
		_apply_layout()
		_rebuild_landmarks()
		_refresh_marks()


func reset_marks() -> void:
	hit_cells.clear()
	miss_cells.clear()
	sunk_ships.clear()
	sunk_colors.clear()
	_refresh_marks()


func mark_hit(cell: Vector2i) -> void:
	hit_cells[cell] = true
	_refresh_marks()


func mark_miss(cell: Vector2i) -> void:
	miss_cells[cell] = true
	_refresh_marks()


func mark_sunk(ship_cells: Array, color: Color) -> void:
	sunk_ships.append({"cells": ship_cells, "color": color})
	for cell in ship_cells:
		sunk_colors[cell] = color
	_refresh_marks()


func set_input_enabled(enabled: bool) -> void:
	input_enabled = enabled


func board_rect() -> Rect2:
	return Rect2(Vector2.ZERO, size)


func cell_size() -> float:
	return size.x / float(cells)


func cell_top_left(cell: Vector2i) -> Vector2:
	var s := cell_size()
	var top_row := cells - 1 - cell.y
	return Vector2(float(cell.x) * s, float(top_row) * s)


func world_to_cell(world_position: Vector2) -> Vector2i:
	return GridMath.world_to_cell(world_position, global_position, size.x, cells)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hovered := world_to_cell(get_global_mouse_position())
		if hovered != hover_cell:
			hover_cell = hovered
			_refresh_marks()
		return

	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
			return
		if not input_enabled:
			return
		var clicked := world_to_cell(get_global_mouse_position())
		if not GridMath.in_bounds(clicked, cells):
			return
		if blocked.has(clicked):
			return
		cell_clicked.emit(clicked)


func _build_cell_views() -> void:
	cell_views.clear()
	views_by_cell.clear()
	for index in grid.get_child_count():
		var node := grid.get_child(index) as Panel
		if node == null:
			continue
		var top_row := floori(float(index) / float(MAX_CELLS))
		var view := CellView.new()
		view.node = node
		view.cell = Vector2i(index % MAX_CELLS, MAX_CELLS - 1 - top_row)
		view.base = node.get_node("Base")
		view.blocked = node.get_node("Blocked")
		view.hover = node.get_node("Hover")
		view.hit = node.get_node("Hit")
		view.miss = node.get_node("Miss")
		view.sunk = node.get_node("Sunk")
		view.cross = node.get_node("Hit/Cross")
		cell_views.append(view)
		views_by_cell[view.cell] = view


func _apply_layout() -> void:
	if cell_views.is_empty():
		return

	if cells <= 0:
		return
	if cells > MAX_CELLS:
		push_warning("Board supports %d cells, requested %d." % [MAX_CELLS, cells])
	grid.columns = clampi(cells, 1, MAX_CELLS)

	var s := size.x / float(maxi(cells, 1))
	for view in cell_views:
		var visible := GridMath.in_bounds(view.cell, cells)
		view.node.visible = visible
		if not visible:
			continue
		var shaded := (view.cell.x + view.cell.y) % 2 == 0
		view.base.color = light_cell_color if shaded else dark_cell_color
		view.cross.add_theme_font_size_override("font_size", int(s * 0.23))

	for index in column_labels.get_child_count():
		var label := column_labels.get_child(index) as Label
		label.visible = index < cells
		label.text = COLUMN_LABELS.substr(index, 1)

	for index in row_labels.get_child_count():
		var label := row_labels.get_child(index) as Label
		label.visible = index < cells
		label.text = str(cells - index)

	_place_landmarks()


func _rebuild_landmarks() -> void:
	if landmark_layer == null:
		return
	for child in landmark_layer.get_children():
		landmark_layer.remove_child(child)
		child.queue_free()
	for landmark in landmarks:
		var node := LandmarkScene.instantiate()
		landmark_layer.add_child(node)
		node.name = "Landmark_%s" % String(landmark.get("id", "cell"))
		var label := node.get_node("Name") as Label
		label.text = String(landmark.get("name", ""))
		var ring := node.get_node("Ring") as Panel
		var box: StyleBoxFlat = ring.get_theme_stylebox("panel").duplicate()
		box.border_color = landmark.get("color", Color("#ffd166"))
		ring.add_theme_stylebox_override("panel", box)
	_place_landmarks()


func _place_landmarks() -> void:
	if landmark_layer == null or cells <= 0:
		return
	var s := size.x / float(cells)
	var ring_scale := s / NOMINAL_CELL_SIZE
	var index := 0
	for landmark in landmarks:
		var cell: Vector2i = landmark["cell"]
		if index >= landmark_layer.get_child_count():
			break
		var node := landmark_layer.get_child(index) as Control
		index += 1
		if not GridMath.in_bounds(cell, cells):
			node.visible = false
			continue
		node.visible = true
		node.position = GridMath.cell_center(cell, Vector2.ZERO, size.x, cells)
		var ring := node.get_node("Ring") as Panel
		ring.scale = Vector2.ONE * ring_scale


func _refresh_marks() -> void:
	for view in cell_views:
		if not view.node.visible:
			continue
		var cell := view.cell
		var is_blocked := blocked.has(cell)
		view.blocked.visible = is_blocked
		view.hover.visible = hover_cell == cell and not is_blocked
		view.hit.visible = hit_cells.has(cell)
		view.miss.visible = miss_cells.has(cell)
		var sunk_color: Color = sunk_colors.get(cell, Color.TRANSPARENT)
		if sunk_color.a <= 0.0:
			view.sunk.visible = false
			continue
		var current: StyleBoxFlat = view.sunk.get_theme_stylebox("panel")
		if current.border_color != sunk_color:
			var box: StyleBoxFlat = current.duplicate()
			box.border_color = sunk_color
			view.sunk.add_theme_stylebox_override("panel", box)
		view.sunk.visible = true
