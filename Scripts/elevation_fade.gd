extends TileMapLayer
@export_range(0.0,1.0) var fade_alpha := 0.6
@export var sprite_rect := Rect2(-16, 16, 32, 0)
var player: Node2D
var level := 0
var cell_groups: Dictionary = {}
var faded_groups: Dictionary = {}
var refresh_groups: Dictionary = {}
var face_offsets: Dictionary = {}

var distanceEnemyFade = 250

func _ready() -> void:
	var parent := get_parent()
	if parent == null or parent.name != "Floors" or get_index() == 0:
		set_process(false)
		return
	level = get_index()
	player = get_tree().get_first_node_in_group("player")
	build_groups()
	build_face_offsets()

func build_groups() -> void:
	cell_groups.clear()
	faded_groups.clear()
	var group_id := 0
	for start in get_used_cells():
		if cell_groups.has(start):
			continue
		var pending: Array[Vector2i] = [start]
		cell_groups[start] = group_id
		while not pending.is_empty():
			var cell: Vector2i = pending.pop_back()
			for neighbor in get_surrounding_cells(cell):
				if get_cell_source_id(neighbor) != -1 and not cell_groups.has(neighbor):
					cell_groups[neighbor] = group_id
					pending.append(neighbor)
		group_id += 1
		
func build_face_offsets() -> void:
	face_offsets.clear()
	var tile_h := tile_set.tile_size.y
	for cell in get_used_cells():
		if not _is_face(cell):
			continue
		var above := 0
		while _is_face(cell + Vector2i(0, -above - 1)):
			above += 1
		face_offsets[cell] = -tile_h * above - 1
	notify_runtime_tile_data_update()

func _is_face(cell: Vector2i) -> bool:
	var data := get_cell_tile_data(cell)
	return data != null and not data.get_custom_data("is_floor")

func _process(_delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player")
		return

	var tracked: Array[Node2D] = [player]
	for e in get_tree().get_nodes_in_group("Enemy"):
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			continue
		if not ("elevation" in e and "feet" in e):
			continue
		if e.global_position.distance_to(player.global_position) > distanceEnemyFade:
			continue
		tracked.append(e)

	var new_faded: Dictionary = {}
	for t in tracked:
		_collect_faded(t, new_faded)

	if new_faded != faded_groups:
		refresh_groups = faded_groups.duplicate()
		refresh_groups.merge(new_faded)
		faded_groups = new_faded
		notify_runtime_tile_data_update()


func _collect_faded(target: Node2D, out: Dictionary) -> void:
	if level <= target.elevation:
		return
	var top := sprite_rect.position.y
	var area := Rect2(target.global_position + Vector2(sprite_rect.position.x, top),
			Vector2(sprite_rect.size.x, target.feet.y - top))
	var c0 := local_to_map(to_local(area.position))
	var c1 := local_to_map(to_local(area.end))
	for y in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			var cell := Vector2i(x, y)
			if cell_groups.has(cell) and _drawn_over(cell, target):
				out[cell_groups[cell]] = true


func _drawn_over(cell: Vector2i, target: Node2D) -> bool:
	var data := get_cell_tile_data(cell)
	if data == null:
		return false
	var sort_y: float = to_global(map_to_local(cell)).y + y_sort_origin + face_offsets.get(cell, data.y_sort_origin)
	return sort_y > target.global_position.y

func _drawn_over_player(cell: Vector2i) -> bool:
	var data := get_cell_tile_data(cell)
	if data == null:
		return false
	var sort_y: float = to_global(map_to_local(cell)).y + y_sort_origin + face_offsets.get(cell, data.y_sort_origin)
	return sort_y > player.global_position.y

func _use_tile_data_runtime_update(coords: Vector2i) -> bool:
	if face_offsets.has(coords):
		return true
	return cell_groups.has(coords) and refresh_groups.has(cell_groups[coords])


func _tile_data_runtime_update(coords: Vector2i, tile_data: TileData) -> void:
	if face_offsets.has(coords):
		tile_data.y_sort_origin = face_offsets[coords]
	if cell_groups.has(coords) and faded_groups.has(cell_groups[coords]):
		tile_data.modulate.a *= fade_alpha
		var count := tile_data.get_occluder_polygons_count(0)
		for i in range(count):
			tile_data.set_occluder_polygon(0, i, OccluderPolygon2D.new())
