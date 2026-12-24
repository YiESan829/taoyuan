class_name WorldScene
extends Node2D

const WORLD_W: float = 1600.0
const WORLD_H: float = 900.0

# 4x3 Terraced Farm Plots
const FARM_ORIGIN := Vector2(180.0, 490.0)
const PLOT_SIZE := Vector2(138.0, 82.0)
const PLOT_GAP := Vector2(18.0, 14.0)

# 6x4 Scenic Courtyard
const COURT_ORIGIN := Vector2(855.0, 480.0)
const TILE_SIZE := Vector2(86.0, 68.0)

# Building placement & hit rects
const BUILDING_LAYOUT: Dictionary = {
	"kitchen": {"pos": Vector2(360.0, 345.0), "size": Vector2(210.0, 190.0), "sprite": "res://assets/sprites/building_kitchen.png", "label": "农家灶台"},
	"workshop": {"pos": Vector2(735.0, 338.0), "size": Vector2(230.0, 198.0), "sprite": "res://assets/sprites/building_workshop.png", "label": "山间工坊"},
	"orders": {"pos": Vector2(1155.0, 342.0), "size": Vector2(210.0, 198.0), "sprite": "res://assets/sprites/building_orders.png", "label": "蒲公英驿站"}
}

@export var camera_path: NodePath

var _camera: CameraController
var _day_modulate: CanvasModulate
var _ysort_layer: Node2D
var _deco_container: Node2D
var _radish_container: Node2D
var _fx_layer: Node2D
var _fireflies: GPUParticles2D
var _wind_shader: Shader
var _water_shader: Shader

var _radish_nodes: Dictionary = {} # radish_id -> Dictionary { node, sprite, bubble, label, tx, ty, wait, hop, bubble_timer }
var _building_badges: Dictionary = {}
var _deco_glows: Array[Sprite2D] = []
var _sweeping_plots: bool = false
var _swept_indices: Dictionary = {}
var _anim_time: float = 0.0
var _default_font: Font

func _ready() -> void:
	_default_font = ThemeDB.fallback_font
	if not camera_path.is_empty():
		_camera = get_node_or_null(camera_path) as CameraController
	_wind_shader = load("res://shaders/wind_sway.gdshader")
	_water_shader = load("res://shaders/water_ripple.gdshader")

	_build_scene_layers()
	_rebuild_decorations()
	_sync_radishes()

	GameManager.state_changed.connect(_on_state_changed)
	GameManager.decorate_mode_changed.connect(func(_e: bool): queue_redraw())
	GameManager.plot_feedback.connect(_on_plot_feedback)
	GameManager.tile_feedback.connect(_on_tile_feedback)
	GameManager.building_feedback.connect(_on_building_feedback)
	GameManager.radish_spoke.connect(_on_radish_spoke)

func _build_scene_layers() -> void:
	# Day-night global color grading
	_day_modulate = CanvasModulate.new()
	add_child(_day_modulate)

	# 1. Hand-painted Qing-Lu Shan-Shui watercolor backdrop
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/sprites/backdrop.png")
	bg.centered = false
	bg.position = Vector2.ZERO
	bg.z_index = -20
	add_child(bg)

	# 2. Animated GLSL water shimmer overlay along the right mountain stream
	var stream := ColorRect.new()
	stream.position = Vector2(1380.0, 390.0)
	stream.size = Vector2(220.0, 510.0)
	stream.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stream.z_index = -15
	var wmat := ShaderMaterial.new()
	wmat.shader = _water_shader
	stream.material = wmat
	add_child(stream)

	# 3. Y-sorted village layer for buildings, courtyard decorations, and radish spirits
	_ysort_layer = Node2D.new()
	_ysort_layer.y_sort_enabled = true
	_ysort_layer.z_index = 5
	add_child(_ysort_layer)

	_deco_container = Node2D.new()
	_deco_container.y_sort_enabled = true
	_ysort_layer.add_child(_deco_container)

	_radish_container = Node2D.new()
	_radish_container.y_sort_enabled = true
	_ysort_layer.add_child(_radish_container)

	# 4. Hand-painted Buildings
	for bid in BUILDING_LAYOUT.keys():
		var info: Dictionary = BUILDING_LAYOUT[bid]
		var holder := Node2D.new()
		holder.position = info["pos"]
		_ysort_layer.add_child(holder)

		var spr := Sprite2D.new()
		spr.texture = load(info["sprite"])
		var tex_size := spr.texture.get_size()
		var scale_f: float = 215.0 / maxf(tex_size.x, tex_size.y)
		spr.scale = Vector2(scale_f, scale_f)
		spr.offset = Vector2(0.0, -tex_size.y * 0.28)
		holder.add_child(spr)

		# Plaque label under building
		var plaque := _create_pill_label(info["label"], Color("#4A3628"), Color(0.98, 0.95, 0.88, 0.92))
		plaque.position = Vector2(-56.0, 42.0)
		holder.add_child(plaque)

		# Floating status badge above building
		var badge := _create_pill_label("", Color("#FFFDF8"), Color("#C94C3E"))
		badge.position = Vector2(-60.0, -148.0)
		badge.visible = false
		holder.add_child(badge)
		_building_badges[bid] = badge

	# 5. GPU Particle Systems (Peach petals, chimney smoke, night fireflies)
	_fx_layer = Node2D.new()
	_fx_layer.z_index = 20
	add_child(_fx_layer)
	_setup_particles()

func _setup_particles() -> void:
	# Falling pink peach blossom petals
	var petals := GPUParticles2D.new()
	petals.position = Vector2(WORLD_W * 0.55, -20.0)
	petals.amount = 36
	petals.lifetime = 12.0
	petals.preprocess = 6.0
	petals.texture = load("res://assets/sprites/petal.png")
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(WORLD_W * 0.65, 20.0, 1.0)
	pmat.direction = Vector3(-0.6, 1.0, 0.0)
	pmat.spread = 22.0
	pmat.initial_velocity_min = 38.0
	pmat.initial_velocity_max = 72.0
	pmat.gravity = Vector3(-8.0, 12.0, 0.0)
	pmat.angular_velocity_min = -90.0
	pmat.angular_velocity_max = 90.0
	pmat.scale_min = 0.35
	pmat.scale_max = 0.72
	petals.process_material = pmat
	_fx_layer.add_child(petals)

	# Rising white cooking smoke from kitchen cottage chimney
	var smoke := GPUParticles2D.new()
	smoke.position = Vector2(310.0, 224.0)
	smoke.amount = 14
	smoke.lifetime = 3.8
	smoke.texture = load("res://assets/sprites/soft_glow.png")
	var smat := ParticleProcessMaterial.new()
	smat.direction = Vector3(0.35, -1.0, 0.0)
	smat.spread = 16.0
	smat.initial_velocity_min = 24.0
	smat.initial_velocity_max = 42.0
	smat.gravity = Vector3(6.0, -4.0, 0.0)
	smat.scale_min = 0.35
	smat.scale_max = 0.95
	smat.color = Color(0.98, 0.96, 0.92, 0.34)
	smoke.process_material = smat
	_fx_layer.add_child(smoke)

	# Warm golden night fireflies
	_fireflies = GPUParticles2D.new()
	_fireflies.position = Vector2(WORLD_W * 0.5, 580.0)
	_fireflies.amount = 24
	_fireflies.lifetime = 6.0
	_fireflies.texture = load("res://assets/sprites/soft_glow.png")
	var fmat := ParticleProcessMaterial.new()
	fmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fmat.emission_box_extents = Vector3(660.0, 220.0, 1.0)
	fmat.initial_velocity_min = 6.0
	fmat.initial_velocity_max = 18.0
	fmat.spread = 180.0
	fmat.gravity = Vector3.ZERO
	fmat.scale_min = 0.16
	fmat.scale_max = 0.34
	fmat.color = Color(1.0, 0.95, 0.58, 0.85)
	_fireflies.process_material = fmat
	_fireflies.emitting = false
	_fx_layer.add_child(_fireflies)

func _create_pill_label(text_val: String, fg: Color, bg: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.45, 0.33, 0.22, 0.65)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = text_val
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", fg)
	lbl.add_theme_font_size_override("font_size", 16)
	panel.add_child(lbl)
	return panel

func _set_pill_text(panel: PanelContainer, text_val: String) -> void:
	if panel.get_child_count() > 0:
		(panel.get_child(0) as Label).text = text_val

func _get_plot_rect(index: int) -> Rect2:
	var col: int = index % 4
	var row: int = int(index / 4)
	var stagger: float = float(row) * 14.0
	var pos := FARM_ORIGIN + Vector2(col * (PLOT_SIZE.x + PLOT_GAP.x) + stagger, row * (PLOT_SIZE.y + PLOT_GAP.y))
	return Rect2(pos, PLOT_SIZE)

func _get_courtyard_rect(col: int, row: int) -> Rect2:
	return Rect2(COURT_ORIGIN + Vector2(col * TILE_SIZE.x, row * TILE_SIZE.y), TILE_SIZE)

func _on_state_changed() -> void:
	_rebuild_decorations()
	_sync_radishes()
	_update_building_badges()
	queue_redraw()

func _rebuild_decorations() -> void:
	for c in _deco_container.get_children():
		c.queue_free()
	_deco_glows.clear()
	if GameManager.state == null:
		return
	for d in GameManager.state.decorations:
		var def: Dictionary = GameData.DECORATIONS.get(d["type"], {})
		if def.is_empty():
			continue
		var rect := _get_courtyard_rect(int(d["col"]), int(d["row"]))
		var holder := Node2D.new()
		holder.position = Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.72)
		_deco_container.add_child(holder)

		var spr := Sprite2D.new()
		spr.texture = load(def["sprite"])
		var ts := spr.texture.get_size()
		var target_h: float = 112.0 if d["type"] == "pavilion" or d["type"] == "peach_tree" else 84.0
		var s: float = target_h / maxf(1.0, ts.y)
		spr.scale = Vector2(s, s)
		spr.offset = Vector2(0.0, -ts.y * 0.36)
		if bool(def.get("sway", false)):
			var smat := ShaderMaterial.new()
			smat.shader = _wind_shader
			smat.set_shader_parameter("phase_offset", float(int(d["col"]) * 2 + int(d["row"])))
			smat.set_shader_parameter("sway_strength", 4.2)
			spr.material = smat
		holder.add_child(spr)

		if bool(def.get("glow_night", false)):
			var glow := Sprite2D.new()
			glow.texture = load("res://assets/sprites/soft_glow.png")
			glow.position = Vector2(0.0, -34.0)
			glow.scale = Vector2(1.9, 1.9)
			glow.modulate = Color(1.0, 0.84, 0.45, 0.0)
			var am := CanvasItemMaterial.new()
			am.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			glow.material = am
			holder.add_child(glow)
			_deco_glows.append(glow)

func _pick_radish_target(rid: String) -> Vector2:
	var zones: Array[Rect2] = [
		Rect2(240.0, 520.0, 520.0, 210.0),
		Rect2(880.0, 500.0, 440.0, 220.0),
		Rect2(360.0, 420.0, 720.0, 45.0)
	]
	var z: Rect2 = zones[randi() % zones.size()]
	if rid == "gengtian" and randf() < 0.6:
		z = zones[0]
	elif rid == "guanhua" and randf() < 0.6:
		z = zones[1]
	return Vector2(randf_range(z.position.x, z.end.x), randf_range(z.position.y, z.end.y))

func _sync_radishes() -> void:
	if GameManager.state == null:
		return
	var unlocked := GameManager.state.get_unlocked_radishes()
	for r in unlocked:
		var rid: String = r["id"]
		if _radish_nodes.has(rid):
			continue
		var start_pos := _pick_radish_target(rid)
		var holder := Node2D.new()
		holder.position = start_pos
		_radish_container.add_child(holder)

		var spr := Sprite2D.new()
		spr.texture = load(r["sprite"])
		var ts := spr.texture.get_size()
		var s: float = 68.0 / maxf(1.0, ts.y)
		spr.scale = Vector2(s, s)
		spr.offset = Vector2(0.0, -ts.y * 0.42)
		holder.add_child(spr)

		var bubble := _create_pill_label("", Color("#473324"), Color(1.0, 0.98, 0.94, 0.96))
		bubble.position = Vector2(-110.0, -106.0)
		bubble.visible = false
		bubble.z_index = 40
		holder.add_child(bubble)

		_radish_nodes[rid] = {
			"node": holder, "sprite": spr, "bubble": bubble,
			"tx": start_pos.x, "ty": start_pos.y,
			"wait": randf_range(1.0, 3.0), "hop": 0.0, "bubble_timer": 0.0
		}

func _update_building_badges() -> void:
	if GameManager.state == null:
		return
	var st := GameManager.state
	var ready_ws: int = 0
	for wid in GameData.WORKSHOP_ORDER:
		ready_ws += int(st.workshops[wid]["ready_count"])
	var wbadge: PanelContainer = _building_badges["workshop"]
	wbadge.visible = ready_ws > 0
	if ready_ws > 0:
		_set_pill_text(wbadge, "成品 x%d" % ready_ws)

	var deliverable: int = 0
	for ord in st.orders:
		if st.has_items(ord["reqs"]):
			deliverable += 1
	var obadge: PanelContainer = _building_badges["orders"]
	if deliverable > 0:
		obadge.visible = true
		_set_pill_text(obadge, "可交付 x%d" % deliverable)
	elif not st.guest.is_empty():
		var dish: Dictionary = GameData.RECIPES.get(st.guest["dish_id"], {})
		obadge.visible = true
		_set_pill_text(obadge, "食客求 %s" % dish.get("name", "热菜"))
	else:
		obadge.visible = false

func _process(delta: float) -> void:
	_anim_time += delta
	if GameManager.state == null:
		return

	# Smooth day/dusk/night atmosphere modulation
	var tod: float = GameManager.state.time_of_day
	var night_amt: float = 0.0
	var tint := Color(1.0, 1.0, 1.0, 1.0)
	if tod < 0.22: # night -> dawn
		night_amt = lerpf(0.75, 0.1, tod / 0.22)
		tint = Color(0.68, 0.75, 0.90).lerp(Color(1.0, 0.94, 0.86), tod / 0.22)
	elif tod < 0.68: # bright warm day
		night_amt = 0.0
		tint = Color(1.0, 0.99, 0.96)
	elif tod < 0.84: # golden sunset dusk
		var f: float = (tod - 0.68) / 0.16
		night_amt = lerpf(0.0, 0.55, f)
		tint = Color(1.0, 0.96, 0.90).lerp(Color(0.95, 0.78, 0.68), sin(f * PI)).lerp(Color(0.66, 0.72, 0.88), f * 0.65)
	else: # deep serene night
		night_amt = 0.75
		tint = Color(0.66, 0.73, 0.89)

	_day_modulate.color = tint
	_fireflies.emitting = night_amt > 0.35
	for glow in _deco_glows:
		glow.modulate.a = clampf((night_amt - 0.15) * 1.15, 0.0, 0.85)

	# Roaming radish spirit AI & cute waddle
	for rid in _radish_nodes.keys():
		var info: Dictionary = _radish_nodes[rid]
		var node: Node2D = info["node"]
		var spr: Sprite2D = info["sprite"]
		var bubble: PanelContainer = info["bubble"]

		if float(info["bubble_timer"]) > 0.0:
			info["bubble_timer"] = maxf(0.0, float(info["bubble_timer"]) - delta)
			if float(info["bubble_timer"]) <= 0.0:
				bubble.visible = false
		if float(info["hop"]) > 0.0:
			info["hop"] = maxf(0.0, float(info["hop"]) - delta * 2.6)

		var target := Vector2(float(info["tx"]), float(info["ty"]))
		var diff := target - node.position
		var dist := diff.length()
		if dist > 6.0:
			node.position += diff.normalized() * 44.0 * delta
			spr.flip_h = diff.x < 0.0
			var waddle: float = absf(sin(_anim_time * 9.5)) * 5.0
			spr.position.y = -waddle - sin(float(info["hop"]) * PI) * 20.0
		else:
			spr.position.y = -sin(_anim_time * 2.5 + node.position.x * 0.02) * 1.8 - sin(float(info["hop"]) * PI) * 20.0
			info["wait"] = float(info["wait"]) - delta
			if float(info["wait"]) <= 0.0:
				var next := _pick_radish_target(rid)
				info["tx"] = next.x
				info["ty"] = next.y
				info["wait"] = randf_range(2.2, 4.8)

	_update_building_badges()
	queue_redraw()

func _draw() -> void:
	if GameManager.state == null:
		return
	var st := GameManager.state

	# Terraced farm bed frame
	var frame_rect := Rect2(FARM_ORIGIN - Vector2(18.0, 14.0), Vector2(654.0, 304.0))
	draw_rect(frame_rect, Color(0.46, 0.36, 0.24, 0.28), true)
	draw_rect(frame_rect, Color(0.45, 0.35, 0.22, 0.42), false, 2.0)

	# Draw 12 farm plots
	for i in range(st.plots.size()):
		var p: Dictionary = st.plots[i]
		var r := _get_plot_rect(i)
		if not bool(p["unlocked"]):
			draw_rect(r, Color(0.44, 0.58, 0.35, 0.72), true)
			draw_rect(r, Color(0.30, 0.42, 0.24, 0.8), false, 2.0)
			var req_lv: int = GameData.PLOT_UNLOCK_LEVELS[i]
			var cost: int = GameData.PLOT_UNLOCK_COSTS[i]
			var txt := "Lv.%d 开垦" % req_lv if st.level < req_lv else "%d文 开垦" % cost
			draw_string(_default_font, Vector2(r.position.x + 18.0, r.position.y + r.size.y * 0.56), txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 36.0, 16, Color("#FBF6E8"))
			continue

		var soil := Color("#6E4C32") if bool(p["watered"]) else Color("#966C48")
		draw_rect(r, soil, true)
		draw_rect(r, Color("#5E412A"), false, 2.5)
		for f in range(3):
			var fy := r.position.y + 20.0 + float(f) * 20.0
			draw_line(Vector2(r.position.x + 12.0, fy), Vector2(r.end.x - 12.0, fy), Color(0.28, 0.18, 0.10, 0.38), 2.5)

		var cid: String = String(p["crop_id"])
		if cid != "":
			var crop: Dictionary = GameData.CROPS[cid]
			var prog: float = float(p["progress"])
			var ready: bool = prog >= 1.0
			var sway: float = sin(_anim_time * 2.8 + float(i)) * (3.5 if ready else 1.6)
			var tufts: Array[Vector2] = [
				r.position + Vector2(34.0, 34.0),
				r.position + Vector2(96.0, 32.0),
				r.position + Vector2(44.0, 60.0),
				r.position + Vector2(104.0, 58.0)
			]
			for tpos in tufts:
				if prog < 0.35:
					draw_line(tpos, tpos + Vector2(0.0, -10.0), Color("#6FB459"), 3.0)
					draw_circle(tpos + Vector2(-4.0, -11.0), 4.5, Color("#87CE6D"))
					draw_circle(tpos + Vector2(4.0, -11.0), 4.5, Color("#87CE6D"))
				elif prog < 1.0:
					var h: float = 12.0 + prog * 12.0
					draw_line(tpos, tpos + Vector2(sway, -h), crop["stalk_color"], 3.0)
					draw_circle(tpos + Vector2(sway, -h), 7.0, crop["stalk_color"])
				else:
					draw_line(tpos, tpos + Vector2(sway, -22.0), crop["stalk_color"], 3.2)
					draw_circle(tpos + Vector2(sway, -22.0), 10.0, crop["color"])
					draw_circle(tpos + Vector2(sway - 2.5, -24.5), 3.2, Color(1.0, 0.98, 0.9, 0.55))

			if ready:
				var pulse := 0.55 + sin(_anim_time * 5.0 + float(i)) * 0.35
				draw_rect(r.grow(3.0), Color(1.0, 0.88, 0.45, pulse), false, 3.5)
				var pill := Rect2(r.position.x + r.size.x * 0.5 - 38.0, r.position.y - 12.0, 76.0, 22.0)
				draw_rect(pill, Color(1.0, 0.97, 0.88, 0.94), true)
				draw_string(_default_font, Vector2(pill.position.x + 6.0, pill.position.y + 16.0), "%s 可收" % crop["icon"], HORIZONTAL_ALIGNMENT_CENTER, 64.0, 14, Color("#9E5822"))
			else:
				var bw := r.size.x - 24.0
				draw_rect(Rect2(r.position.x + 12.0, r.end.y - 11.0, bw, 6.0), Color(0.14, 0.09, 0.06, 0.48), true)
				var bar_col := Color("#6CD4E0") if bool(p["watered"]) else Color("#F3CA62")
				draw_rect(Rect2(r.position.x + 12.0, r.end.y - 11.0, maxf(6.0, bw * prog), 6.0), bar_col, true)

	# Courtyard border & decorate grid
	var court_rect := Rect2(COURT_ORIGIN - Vector2(10.0, 10.0), Vector2(GameData.COURTYARD_COLS * TILE_SIZE.x + 20.0, GameData.COURTYARD_ROWS * TILE_SIZE.y + 20.0))
	draw_rect(court_rect, Color(0.58, 0.74, 0.45, 0.30), true)
	draw_rect(court_rect, Color(0.98, 0.88, 0.55, 0.88) if GameManager.decorate_mode else Color(0.45, 0.36, 0.25, 0.35), false, 2.5)

	if GameManager.decorate_mode:
		for row in range(GameData.COURTYARD_ROWS):
			for col in range(GameData.COURTYARD_COLS):
				var tr := _get_courtyard_rect(col, row).grow(-3.0)
				var occ := false
				for d in st.decorations:
					if int(d["col"]) == col and int(d["row"]) == row:
						occ = true
						break
				draw_rect(tr, Color(0.88, 0.36, 0.30, 0.22) if occ else Color(1.0, 0.96, 0.72, 0.22), true)
				draw_rect(tr, Color(1.0, 0.96, 0.84, 0.55), false, 1.5)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_handle_press(get_global_mouse_position())
			else:
				_sweeping_plots = false
				_swept_indices.clear()
				if _camera:
					_camera.set_pan_locked(false)
	elif event is InputEventMouseMotion and _sweeping_plots:
		var world_pos := get_global_mouse_position()
		var idx := _hit_test_plot(world_pos)
		if idx >= 0 and not _swept_indices.has(idx):
			_swept_indices[idx] = true
			GameManager.interact_plot(idx, true)

func _handle_press(world_pos: Vector2) -> void:
	# 1. Courtyard decorate mode priority
	if GameManager.decorate_mode:
		var tile := _hit_test_courtyard(world_pos)
		if tile.x >= 0:
			GameManager.interact_courtyard(tile.x, tile.y)
			return

	# 2. Tap a Radish Spirit
	for rid in _radish_nodes.keys():
		var node: Node2D = _radish_nodes[rid]["node"]
		if world_pos.distance_to(node.position + Vector2(0.0, -24.0)) <= 40.0:
			GameManager.tap_radish(rid)
			return

	# 3. Tap or drag-sweep a Farm Plot
	var p_idx := _hit_test_plot(world_pos)
	if p_idx >= 0:
		_sweeping_plots = true
		_swept_indices.clear()
		_swept_indices[p_idx] = true
		if _camera:
			_camera.set_pan_locked(true)
		GameManager.interact_plot(p_idx, false)
		return

	# 4. Tap a Building
	for bid in BUILDING_LAYOUT.keys():
		var info: Dictionary = BUILDING_LAYOUT[bid]
		var pos: Vector2 = info["pos"]
		var sz: Vector2 = info["size"]
		var b_rect := Rect2(pos - Vector2(sz.x * 0.5, sz.y * 0.72), sz)
		if b_rect.has_point(world_pos):
			AudioManager.play("click")
			GameManager.set_decorate_mode(false)
			GameManager.open_panel_requested.emit(bid)
			return

	# 5. Tap Courtyard lawn to enter decorate mode
	var c_tile := _hit_test_courtyard(world_pos)
	if c_tile.x >= 0:
		GameManager.interact_courtyard(c_tile.x, c_tile.y)

func _hit_test_plot(pos: Vector2) -> int:
	for i in range(12):
		if _get_plot_rect(i).has_point(pos):
			return i
	return -1

func _hit_test_courtyard(pos: Vector2) -> Vector2i:
	var col := int(floor((pos.x - COURT_ORIGIN.x) / TILE_SIZE.x))
	var row := int(floor((pos.y - COURT_ORIGIN.y) / TILE_SIZE.y))
	if col >= 0 and col < GameData.COURTYARD_COLS and row >= 0 and row < GameData.COURTYARD_ROWS:
		return Vector2i(col, row)
	return Vector2i(-1, -1)

func _spawn_floating_text(world_pos: Vector2, text_val: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.position = world_pos - Vector2(60.0, 20.0)
	lbl.custom_minimum_size = Vector2(120.0, 28.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.22, 0.14, 0.08, 0.9))
	lbl.add_theme_constant_override("outline_size", 4)
	_fx_layer.add_child(lbl)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 54.0, 1.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 1.25).set_delay(0.2)
	tw.chain().tween_callback(lbl.queue_free)

func _on_plot_feedback(plot_index: int, text_val: String, col: Color) -> void:
	var r := _get_plot_rect(plot_index)
	_spawn_floating_text(r.get_center(), text_val, col)

func _on_tile_feedback(col: int, row: int, text_val: String, color_val: Color) -> void:
	var r := _get_courtyard_rect(col, row)
	_spawn_floating_text(r.get_center(), text_val, color_val)

func _on_building_feedback(building_id: String, text_val: String, col: Color) -> void:
	if BUILDING_LAYOUT.has(building_id):
		var pos: Vector2 = BUILDING_LAYOUT[building_id]["pos"]
		_spawn_floating_text(pos + Vector2(0.0, -70.0), text_val, col)

func _on_radish_spoke(radish_id: String, text_val: String) -> void:
	if _radish_nodes.has(radish_id):
		var info: Dictionary = _radish_nodes[radish_id]
		var bubble: PanelContainer = info["bubble"]
		_set_pill_text(bubble, text_val)
		bubble.visible = true
		info["bubble_timer"] = 4.2
		info["hop"] = 1.0
