extends Node3D

const DREAMER_SCENE := preload("res://little_dreamer.glb")

const LEVELS := [
	{
		"title": "月影結晶室",
		"subtitle": "找回消失在水裡的鹽",
		"intro": "海島上的月光燈塔停電了！小小夢魔發現一碟海水裡有能讓燈塔發光的鹽晶。你能選對方法，把溶解的鹽找回來嗎？",
		"prompt": "鹽已經溶解在水裡，要怎麼把鹽分離出來？",
		"answers": ["用濾紙把鹽水過濾", "讓水分慢慢蒸發", "用磁鐵吸出鹽粒"],
		"correct": 1,
		"hint": "鹽粒溶解後很小，會跟著水通過濾紙。想一想：水變成水蒸氣離開後，還會留下什麼？",
		"fact": "鹽是溶質、水是溶劑；溶解前後總重量不變。水分蒸發後，鹽會留下來形成晶體。溶解不代表物質消失了！",
		"room_color": Color(0.28, 0.20, 0.32),
		"glow_color": Color(0.48, 0.76, 1.0)
	},
	{
		"title": "石蕊星塔",
		"subtitle": "紅藍石蕊揭開水溶液的祕密",
		"intro": "塔裡有三瓶由老師準備的安全教學用水溶液。用紅、藍色石蕊試紙觀察變化，再判斷每一瓶是酸性、中性或鹼性。只用眼睛觀察，絕對不要品嚐！",
		"prompt": "依序檢測 A、B、C 三瓶水溶液，再記錄它們的酸鹼性。",
		"room_color": Color(0.16, 0.22, 0.36),
		"glow_color": Color(0.66, 0.42, 1.0)
	}
]

const SOLUTIONS := ["酸性", "鹼性", "中性"]

var stage := 0
var phase := "intro"
var total_score := 0
var stage_scores := [0, 0]
var stage_one_attempts := 0
var stage_two_mistakes := 0
var solved := [false, false]
var selected_sample := 0
var red_tested := [false, false, false]
var blue_tested := [false, false, false]
var sample_classified := [false, false, false]

var world_root: Node3D
var key_prop: Node3D
var key_spin_time := 0.0

var ui_root: Control
var chapter_label: Label
var key_status_label: Label
var score_label: Label
var room_title_label: Label
var room_blurb_label: Label
var progress_label: Label
var progress_bar: ProgressBar
var card_title: Label
var status_label: Label
var question_label: Label
var feedback_label: Label
var stage_area: VBoxContainer
var action_button: Button
var sample_buttons: Array[Button] = []
var record_label: Label


func _ready() -> void:
	_build_hud()
	_start_level(0)
	_show_intro()


func _process(delta: float) -> void:
	if is_instance_valid(key_prop) and not solved[stage]:
		key_spin_time += delta
		key_prop.rotation.y += delta * 0.65
		key_prop.position.y = 1.55 + sin(key_spin_time * 2.2) * 0.12


func _start_level(level_index: int) -> void:
	stage = level_index
	key_spin_time = 0.0
	_build_world()
	_update_hud()


func _build_world() -> void:
	if is_instance_valid(world_root):
		world_root.queue_free()

	world_root = Node3D.new()
	world_root.name = "DreamRoom"
	add_child(world_root)

	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.035, 0.043, 0.078)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.43, 0.48, 0.65)
	environment.ambient_light_energy = 0.68
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment_node.environment = environment
	world_root.add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -28, 0)
	sun.light_color = Color(0.75, 0.81, 1.0)
	sun.light_energy = 0.68
	world_root.add_child(sun)

	var room_light := OmniLight3D.new()
	room_light.position = Vector3(0.2, 4.6, -2.4)
	room_light.light_color = LEVELS[stage]["glow_color"]
	room_light.light_energy = 3.0
	room_light.omni_range = 12.0
	world_root.add_child(room_light)

	var camera := Camera3D.new()
	camera.position = Vector3(-0.15, 4.0, 12.5)
	camera.fov = 47
	world_root.add_child(camera)
	camera.look_at(Vector3(-0.15, 1.55, -0.1), Vector3.UP)
	camera.current = true

	_make_room()
	_make_stage_props()
	_make_dreamer()
	_make_key()


func _material(color: Color, roughness := 0.78, metallic := 0.0, glow := false) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = roughness
	result.metallic = metallic
	if glow:
		result.emission_enabled = true
		result.emission = color
		result.emission_energy_multiplier = 1.35
	return result


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, metal := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = pos
	item.material_override = _material(color, 0.82, metal)
	parent.add_child(item)
	return item


func _cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, metal := 0.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = pos
	item.material_override = _material(color, 0.38, metal)
	parent.add_child(item)
	return item


func _sphere(parent: Node3D, radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = pos
	item.material_override = _material(color, 0.24, 0.08, true)
	parent.add_child(item)
	return item


func _make_room() -> void:
	var tint: Color = LEVELS[stage]["room_color"]
	_box(world_root, Vector3(17.5, 0.36, 12), Vector3(-0.2, -0.2, 0), Color(0.085, 0.085, 0.13))
	_box(world_root, Vector3(17.5, 7.8, 0.4), Vector3(-0.2, 3.65, -5.8), tint.darkened(0.34))
	_box(world_root, Vector3(0.4, 7.8, 12), Vector3(-8.95, 3.65, 0), tint.darkened(0.48))
	_box(world_root, Vector3(0.4, 7.8, 12), Vector3(8.55, 3.65, 0), tint.darkened(0.48))
	_box(world_root, Vector3(17.5, 0.28, 12), Vector3(-0.2, 7.55, 0), Color(0.065, 0.075, 0.12))

	# An original dream-lab silhouette: tall arched door, star lamps and rainy glass.
	_box(world_root, Vector3(2.5, 4.25, 0.5), Vector3(-0.4, 1.9, -5.42), Color(0.07, 0.082, 0.13), 0.2)
	_box(world_root, Vector3(1.75, 3.05, 0.22), Vector3(-0.4, 1.5, -5.12), Color(0.19, 0.15, 0.28), 0.35)
	_box(world_root, Vector3(0.11, 3.15, 0.09), Vector3(-1.08, 1.55, -4.95), Color(0.92, 0.69, 0.32), 0.5)
	_box(world_root, Vector3(0.11, 3.15, 0.09), Vector3(0.28, 1.55, -4.95), Color(0.92, 0.69, 0.32), 0.5)
	_box(world_root, Vector3(2.0, 2.4, 0.12), Vector3(-7.0, 3.0, -5.48), Color(0.095, 0.19, 0.29), 0.2)
	for x in [-7.55, -7.0, -6.45]:
		_box(world_root, Vector3(0.035, 2.24, 0.04), Vector3(x, 3.0, -5.38), Color(0.42, 0.69, 0.82), 0.2)

	var lamp := _sphere(world_root, 0.19, Vector3(-5.1, 5.1, -4.7), Color(1.0, 0.73, 0.36))
	var lamp_light := OmniLight3D.new()
	lamp_light.position = lamp.position
	lamp_light.light_color = Color(1.0, 0.51, 0.2)
	lamp_light.light_energy = 1.5
	lamp_light.omni_range = 4.5
	world_root.add_child(lamp_light)


func _make_dreamer() -> void:
	var hero := DREAMER_SCENE.instantiate() as Node3D
	hero.name = "MoriDreamGuide"
	hero.position = Vector3(-3.55, 0.0, 1.05)
	hero.scale = Vector3.ONE * 0.83
	world_root.add_child(hero)


func _make_stage_props() -> void:
	if stage == 0:
		# Salt-water recovery station.
		_box(world_root, Vector3(2.8, 0.2, 1.18), Vector3(0.7, 0.76, 0.3), Color(0.24, 0.15, 0.12))
		_box(world_root, Vector3(0.18, 1.42, 0.18), Vector3(-0.42, 0.0, 0.48), Color(0.33, 0.22, 0.17))
		_box(world_root, Vector3(0.18, 1.42, 0.18), Vector3(1.82, 0.0, 0.48), Color(0.33, 0.22, 0.17))
		_cylinder(world_root, 0.47, 0.72, Vector3(0.48, 1.28, 0.23), Color(0.2, 0.57, 0.73, 0.82), 0.2)
		_cylinder(world_root, 0.42, 0.22, Vector3(0.48, 1.06, 0.23), Color(0.34, 0.71, 0.8))
		_cylinder(world_root, 0.24, 0.2, Vector3(1.55, 0.97, 0.3), Color(0.49, 0.31, 0.22), 0.45)
		for i in range(5):
			_sphere(world_root, 0.08, Vector3(1.37 + float(i % 3) * 0.16, 1.15 + float(i / 3) * 0.12, 0.3), Color(0.79, 0.9, 1.0))
		_box(world_root, Vector3(0.62, 0.11, 0.45), Vector3(-0.26, 0.95, 0.95), Color(0.87, 0.55, 0.3))
		_sphere(world_root, 0.16, Vector3(-0.26, 1.1, 0.95), Color(0.6, 0.88, 1.0))
	else:
		# Three softly glowing sample flasks at the indicator tower.
		_box(world_root, Vector3(3.1, 0.2, 1.1), Vector3(0.72, 0.75, 0.3), Color(0.19, 0.14, 0.28))
		for i in range(3):
			var x := -0.15 + float(i) * 0.86
			_cylinder(world_root, 0.26, 0.92, Vector3(x, 1.3, 0.25), Color(0.35, 0.27, 0.47), 0.18)
			_cylinder(world_root, 0.22, 0.48, Vector3(x, 1.08, 0.25), [Color(0.88, 0.34, 0.43), Color(0.62, 0.82, 0.55), Color(0.55, 0.62, 0.94)][i])
			_cylinder(world_root, 0.11, 0.16, Vector3(x, 1.85, 0.25), Color(0.91, 0.74, 0.4), 0.42)
			var bubble := _sphere(world_root, 0.08, Vector3(x, 2.05, 0.25), Color(0.8, 0.74, 1.0))
			bubble.scale = Vector3(0.75, 1.2, 0.75)
		_box(world_root, Vector3(0.8, 0.12, 0.55), Vector3(1.9, 0.94, 0.4), Color(0.61, 0.43, 0.78))
		for i in range(3):
			_box(world_root, Vector3(0.13, 0.36, 0.07), Vector3(1.65 + float(i) * 0.24, 1.18, 0.48), [Color(0.87, 0.37, 0.46), Color(0.54, 0.72, 0.98), Color(0.79, 0.68, 0.93)][i])


func _make_key() -> void:
	key_prop = Node3D.new()
	key_prop.position = Vector3(0.15, 1.55, -3.65)
	world_root.add_child(key_prop)
	var gold := _material(Color(1.0, 0.76, 0.31), 0.25, 0.66, true)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.14
	ring_mesh.outer_radius = 0.24
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.rotation_degrees.x = 90
	ring.material_override = gold
	key_prop.add_child(ring)
	var shaft := _box(key_prop, Vector3(0.11, 0.58, 0.11), Vector3(0, -0.34, 0), Color.WHITE, 0.7)
	shaft.material_override = gold
	var tooth := _box(key_prop, Vector3(0.28, 0.11, 0.11), Vector3(0.08, -0.52, 0), Color.WHITE, 0.7)
	tooth.material_override = gold


func _panel(parent: Control, left: float, top: float, right: float, bottom: float, background: Color, border: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.anchor_left = left
	panel.anchor_top = top
	panel.anchor_right = right
	panel.anchor_bottom = bottom
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(17)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 15
	style.content_margin_bottom = 15
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel


func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(ui_root)

	var ui_theme := Theme.new()
	var ui_font := SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft JhengHei UI", "Microsoft JhengHei", "Noto Sans CJK TC"])
	ui_font.allow_system_fallback = true
	ui_theme.default_font = ui_font
	ui_theme.default_font_size = 18
	ui_root.theme = ui_theme

	var header := _panel(ui_root, 0.0, 0.0, 1.0, 0.0, Color(0.015, 0.024, 0.05, 0.93), Color(0.79, 0.63, 0.36, 0.55))
	header.offset_bottom = 76
	header.offset_left = 0
	header.offset_right = 0
	header.offset_top = 0
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 18)
	header.add_child(header_row)

	var title := Label.new()
	title.text = "小小夢魔"
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color(1.0, 0.83, 0.53))
	header_row.add_child(title)

	chapter_label = Label.new()
	chapter_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chapter_label.add_theme_font_size_override("font_size", 17)
	chapter_label.add_theme_color_override("font_color", Color(0.78, 0.85, 0.94))
	header_row.add_child(chapter_label)

	key_status_label = Label.new()
	key_status_label.add_theme_font_size_override("font_size", 17)
	key_status_label.add_theme_color_override("font_color", Color(1.0, 0.79, 0.37))
	header_row.add_child(key_status_label)

	score_label = Label.new()
	score_label.custom_minimum_size.x = 210
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_label.add_theme_font_size_override("font_size", 17)
	score_label.add_theme_color_override("font_color", Color(0.68, 0.91, 0.85))
	header_row.add_child(score_label)

	var left_panel := _panel(ui_root, 0.025, 0.135, 0.305, 0.97, Color(0.018, 0.03, 0.055, 0.85), Color(0.6, 0.68, 0.8, 0.35))
	var left_column := VBoxContainer.new()
	left_column.add_theme_constant_override("separation", 13)
	left_panel.add_child(left_column)

	var notebook := Label.new()
	notebook.text = "✦　夢境探究筆記"
	notebook.add_theme_font_size_override("font_size", 20)
	notebook.add_theme_color_override("font_color", Color(0.73, 0.84, 0.96))
	left_column.add_child(notebook)

	room_title_label = Label.new()
	room_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room_title_label.add_theme_font_size_override("font_size", 27)
	room_title_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.45))
	left_column.add_child(room_title_label)

	room_blurb_label = Label.new()
	room_blurb_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room_blurb_label.add_theme_font_size_override("font_size", 18)
	room_blurb_label.add_theme_color_override("font_color", Color(0.87, 0.9, 0.95))
	left_column.add_child(room_blurb_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_column.add_child(spacer)
	var divider := HSeparator.new()
	left_column.add_child(divider)

	var safety := Label.new()
	safety.text = "實驗小提醒\n只用眼睛觀察，不要品嚐不明液體。"
	safety.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	safety.add_theme_font_size_override("font_size", 16)
	safety.add_theme_color_override("font_color", Color(0.84, 0.82, 0.96))
	left_column.add_child(safety)

	progress_label = Label.new()
	progress_label.add_theme_font_size_override("font_size", 16)
	progress_label.add_theme_color_override("font_color", Color(1.0, 0.81, 0.46))
	left_column.add_child(progress_label)
	progress_bar = ProgressBar.new()
	progress_bar.min_value = 0
	progress_bar.max_value = 2
	progress_bar.show_percentage = false
	progress_bar.custom_minimum_size.y = 14
	progress_bar.add_theme_stylebox_override("background", _progress_style(Color(0.12, 0.16, 0.25)))
	progress_bar.add_theme_stylebox_override("fill", _progress_style(Color(0.91, 0.66, 0.3)))
	left_column.add_child(progress_bar)

	var right_panel := _panel(ui_root, 0.59, 0.13, 0.978, 0.97, Color(0.018, 0.028, 0.052, 0.94), Color(0.82, 0.64, 0.34, 0.64))
	var right_column := VBoxContainer.new()
	right_column.add_theme_constant_override("separation", 9)
	right_panel.add_child(right_column)

	card_title = Label.new()
	card_title.add_theme_font_size_override("font_size", 23)
	card_title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.48))
	right_column.add_child(card_title)

	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.add_theme_color_override("font_color", Color(0.73, 0.86, 0.89))
	right_column.add_child(status_label)

	var separator := HSeparator.new()
	right_column.add_child(separator)

	question_label = Label.new()
	question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question_label.custom_minimum_size.y = 75
	question_label.add_theme_font_size_override("font_size", 20)
	question_label.add_theme_color_override("font_color", Color(0.96, 0.95, 0.9))
	right_column.add_child(question_label)

	stage_area = VBoxContainer.new()
	stage_area.add_theme_constant_override("separation", 10)
	right_column.add_child(stage_area)

	feedback_label = Label.new()
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_label.custom_minimum_size.y = 52
	feedback_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	feedback_label.add_theme_font_size_override("font_size", 16)
	feedback_label.add_theme_color_override("font_color", Color(0.85, 0.91, 0.84))
	right_column.add_child(feedback_label)

	var action_row := HBoxContainer.new()
	action_row.alignment = BoxContainer.ALIGNMENT_END
	right_column.add_child(action_row)
	action_button = _make_button("開始挑戰", true)
	action_button.custom_minimum_size = Vector2(225, 48)
	action_button.pressed.connect(_on_action)
	action_row.add_child(action_button)


func _progress_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(8)
	return style


func _button_style(color: Color, border: Color, text_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(11)
	style.content_margin_left = 12
	style.content_margin_right = 12
	return style


func _make_button(text: String, primary := false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 17)
	if primary:
		button.add_theme_color_override("font_color", Color(0.1, 0.09, 0.08))
		button.add_theme_stylebox_override("normal", _button_style(Color(0.97, 0.75, 0.37), Color(1.0, 0.88, 0.6), Color(0.1, 0.09, 0.08)))
		button.add_theme_stylebox_override("hover", _button_style(Color(1.0, 0.84, 0.5), Color(1.0, 0.94, 0.7), Color(0.1, 0.09, 0.08)))
	else:
		button.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
		button.add_theme_color_override("font_hover_color", Color(1.0, 0.86, 0.58))
		button.add_theme_stylebox_override("normal", _button_style(Color(0.085, 0.12, 0.19), Color(0.3, 0.39, 0.51), Color(0.92, 0.94, 0.98)))
		button.add_theme_stylebox_override("hover", _button_style(Color(0.14, 0.19, 0.28), Color(0.78, 0.61, 0.33), Color(1.0, 0.86, 0.58)))
	return button


func _clear_stage_area() -> void:
	for child in stage_area.get_children():
		child.queue_free()
	sample_buttons.clear()
	record_label = null


func _update_hud() -> void:
	var complete_count := int(solved[0]) + int(solved[1])
	chapter_label.text = "翰林五上・第三單元　神奇的水溶液"
	key_status_label.text = "KEY　[%s]　[%s]" % ["✦" if solved[0] else "◇", "✦" if solved[1] else "◇"]
	score_label.text = "本關 %03d　｜　總分 %03d" % [stage_scores[stage], total_score]
	progress_label.text = "秘境探索　%d / 2 把 KEY" % complete_count
	progress_bar.value = complete_count
	room_title_label.text = LEVELS[stage]["title"]
	room_blurb_label.text = LEVELS[stage]["subtitle"]


func _show_intro() -> void:
	phase = "intro"
	_update_hud()
	_clear_stage_area()
	card_title.text = "第 %d 關　%s" % [stage + 1, LEVELS[stage]["title"]]
	status_label.text = "觀察夢境實驗室，準備好就開始探究。"
	question_label.text = LEVELS[stage]["intro"]
	feedback_label.text = "完成互動挑戰，就能取得本關 KEY。"
	action_button.text = "開始本關探究"
	action_button.visible = true


func _start_challenge() -> void:
	phase = "challenge"
	_clear_stage_area()
	_update_hud()
	card_title.text = "互動探究　｜　用觀察找答案"
	status_label.text = "先觀察，再操作。答錯時會有提示，可以重新挑戰。"
	question_label.text = LEVELS[stage]["prompt"]
	feedback_label.text = "每關通過可得分，兩關都完成就能看到學習成果。"
	action_button.visible = false
	if stage == 0:
		_build_level_one_interaction()
	else:
		_build_level_two_interaction()


func _build_level_one_interaction() -> void:
	for i in range(3):
		var option := _make_button("%02d　%s" % [i + 1, LEVELS[0]["answers"][i]])
		option.custom_minimum_size.y = 54
		option.pressed.connect(_on_level_one_choice.bind(i))
		stage_area.add_child(option)


func _on_level_one_choice(index: int) -> void:
	if phase != "challenge":
		return
	stage_one_attempts += 1
	if index == int(LEVELS[0]["correct"]):
		stage_scores[0] = 100 if stage_one_attempts == 1 else 80
		total_score += stage_scores[0]
		feedback_label.text = "做到了！%s" % LEVELS[0]["fact"]
		feedback_label.add_theme_color_override("font_color", Color(0.73, 0.95, 0.75))
		_unlock_current_stage()
	else:
		phase = "retry"
		feedback_label.text = "水裡的鹽粒太小，濾紙攔不住；磁鐵也吸不動鹽。\n提示：%s" % LEVELS[0]["hint"]
		feedback_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.56))
		status_label.text = "再想一想　｜　讀完提示後重新試試看。"
		action_button.text = "看懂了，再挑戰一次"
		action_button.visible = true
		_update_hud()


func _build_level_two_interaction() -> void:
	var sample_row := HBoxContainer.new()
	sample_row.add_theme_constant_override("separation", 9)
	stage_area.add_child(sample_row)
	for i in range(3):
		var sample_button := _make_button("%s 瓶" % char(65 + i))
		sample_button.custom_minimum_size.y = 48
		sample_button.pressed.connect(_select_sample.bind(i))
		sample_row.add_child(sample_button)
		sample_buttons.append(sample_button)

	var test_caption := Label.new()
	test_caption.text = "選好水溶液後，分別滴上兩種石蕊試紙："
	test_caption.add_theme_font_size_override("font_size", 16)
	test_caption.add_theme_color_override("font_color", Color(0.8, 0.86, 0.96))
	stage_area.add_child(test_caption)

	var test_row := HBoxContainer.new()
	test_row.add_theme_constant_override("separation", 9)
	stage_area.add_child(test_row)
	var red_button := _make_button("紅色石蕊測試")
	red_button.pressed.connect(_test_litmus.bind(true))
	test_row.add_child(red_button)
	var blue_button := _make_button("藍色石蕊測試")
	blue_button.pressed.connect(_test_litmus.bind(false))
	test_row.add_child(blue_button)

	record_label = Label.new()
	record_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	record_label.custom_minimum_size.y = 82
	record_label.text = "A 瓶：尚未測試\nB 瓶：尚未測試\nC 瓶：尚未測試"
	record_label.add_theme_font_size_override("font_size", 15)
	record_label.add_theme_color_override("font_color", Color(0.85, 0.9, 0.98))
	stage_area.add_child(record_label)

	var classify_caption := Label.new()
	classify_caption.text = "兩種試紙都觀察過後，再記錄 %s 瓶：" % char(65 + selected_sample)
	classify_caption.add_theme_font_size_override("font_size", 16)
	classify_caption.add_theme_color_override("font_color", Color(0.8, 0.86, 0.96))
	stage_area.add_child(classify_caption)

	var class_row := HBoxContainer.new()
	class_row.add_theme_constant_override("separation", 9)
	stage_area.add_child(class_row)
	for category in ["酸性", "中性", "鹼性"]:
		var class_button := _make_button(category)
		class_button.custom_minimum_size.y = 48
		class_button.pressed.connect(_record_classification.bind(category))
		class_row.add_child(class_button)

	_update_level_two_display()


func _select_sample(index: int) -> void:
	selected_sample = index
	_update_level_two_display()
	feedback_label.text = "現在觀察 %s 瓶；紅、藍石蕊各測一次，再選擇分類。" % char(65 + index)
	feedback_label.add_theme_color_override("font_color", Color(0.85, 0.91, 0.84))


func _solution_kind(sample_index: int) -> String:
	# A is acidic, B is alkaline, C is neutral; the labels stay hidden until results.
	return ["酸性", "鹼性", "中性"][sample_index]


func _test_litmus(is_red: bool) -> void:
	if phase != "challenge":
		return
	var kind := _solution_kind(selected_sample)
	var color_name := "紅色" if is_red else "藍色"
	var observation := "沒有改變"
	if is_red:
		if kind == "鹼性":
			observation = "變成藍色"
		red_tested[selected_sample] = true
	else:
		if kind == "酸性":
			observation = "變成紅色"
		blue_tested[selected_sample] = true
	feedback_label.text = "%s 瓶的%s石蕊試紙%s。" % [char(65 + selected_sample), color_name, observation]
	feedback_label.add_theme_color_override("font_color", Color(0.84, 0.9, 0.98))
	_update_level_two_display()


func _record_classification(category: String) -> void:
	if phase != "challenge":
		return
	if not red_tested[selected_sample] or not blue_tested[selected_sample]:
		feedback_label.text = "先用紅色和藍色石蕊各測一次，觀察完再記錄。"
		feedback_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.56))
		return
	if category == _solution_kind(selected_sample):
		sample_classified[selected_sample] = true
		feedback_label.text = "%s 瓶記錄正確！接著檢查其他水溶液。" % char(65 + selected_sample)
		feedback_label.add_theme_color_override("font_color", Color(0.73, 0.95, 0.75))
		_update_level_two_display()
		if sample_classified.all(func(value: bool) -> bool: return value):
			stage_scores[1] = maxi(60, 100 - stage_two_mistakes * 10)
			total_score += stage_scores[1]
			feedback_label.text = "三瓶都判斷正確！石蕊試紙能幫我們辨認水溶液的酸鹼性。"
			_unlock_current_stage()
	else:
		stage_two_mistakes += 1
		feedback_label.text = "再觀察一次顏色變化。\n紅石蕊遇到鹼性會變藍；藍石蕊遇到酸性會變紅。"
		feedback_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.56))
	_update_hud()


func _update_level_two_display() -> void:
	if not is_instance_valid(record_label):
		return
	for i in range(3):
		var sample_name := "%s 瓶" % char(65 + i)
		var red_result := "尚未測" if not red_tested[i] else ("變藍" if _solution_kind(i) == "鹼性" else "不變")
		var blue_result := "尚未測" if not blue_tested[i] else ("變紅" if _solution_kind(i) == "酸性" else "不變")
		var state := "已分類" if sample_classified[i] else "待觀察"
		if i == selected_sample:
			state = "目前選取"
			sample_buttons[i].add_theme_stylebox_override("normal", _button_style(Color(0.24, 0.2, 0.37), Color(0.91, 0.71, 0.4), Color(1.0, 0.86, 0.58)))
		else:
			sample_buttons[i].add_theme_stylebox_override("normal", _button_style(Color(0.085, 0.12, 0.19), Color(0.3, 0.39, 0.51), Color(0.92, 0.94, 0.98)))
		sample_buttons[i].text = ("✓ " if sample_classified[i] else "") + sample_name
		if i == selected_sample:
			sample_buttons[i].tooltip_text = "目前選取：" + state
	if is_instance_valid(record_label):
		var lines := PackedStringArray()
		for i in range(3):
			var sample_name := "%s 瓶" % char(65 + i)
			var red_result := "尚未測" if not red_tested[i] else ("變藍" if _solution_kind(i) == "鹼性" else "不變")
			var blue_result := "尚未測" if not blue_tested[i] else ("變紅" if _solution_kind(i) == "酸性" else "不變")
			lines.append("%s　紅石蕊：%s　｜　藍石蕊：%s" % [sample_name, red_result, blue_result])
		record_label.text = "\n".join(lines)
	var caption := stage_area.get_child(4) as Label
	if is_instance_valid(caption):
		caption.text = "兩種試紙都觀察過後，再記錄 %s 瓶：" % char(65 + selected_sample)


func _unlock_current_stage() -> void:
	phase = "unlocked"
	status_label.text = "探究完成　｜　本關 KEY 已收入夢境日誌。"
	action_button.text = "前往下一關" if stage == 0 else "查看學習成果"
	action_button.visible = true
	if is_instance_valid(key_prop):
		var tween := create_tween()
		tween.tween_property(key_prop, "position:y", 2.55, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.tween_callback(key_prop.queue_free)
	_update_hud()


func _on_action() -> void:
	match phase:
		"intro", "retry":
			_start_challenge()
		"unlocked":
			if stage == 0:
				_start_level(1)
				_show_intro()
			else:
				_show_results()
		"results":
			_reset_game()


func _show_results() -> void:
	phase = "results"
	_clear_stage_area()
	card_title.text = "兩把 KEY 都找到了　｜　夢境探索完成！"
	status_label.text = "學習成果回顧　・　翰林五年級上學期第三單元"
	question_label.text = "你完成了兩次水溶液探究，也知道要用觀察和證據來解開科學謎題。"
	feedback_label.text = "最終得分：%d / 200　　通關：2 / 2\n\n第 1 關　分離水溶液：%03d 分\n你學會鹽是溶質、水是溶劑；水分蒸發後鹽會留下，溶解不等於消失。\n\n第 2 關　石蕊試紙辨酸鹼：%03d 分\n你學會觀察紅、藍石蕊的變化，判斷酸性、鹼性和中性。\n\n探索進度：兩把 KEY 已收集。記得不明水溶液不可以品嚐。" % [total_score, stage_scores[0], stage_scores[1]]
	feedback_label.add_theme_color_override("font_color", Color(0.89, 0.93, 0.86))
	action_button.text = "再玩一次"
	action_button.visible = true
	_update_hud()
	score_label.text = "最終得分 %03d / 200" % total_score
	progress_label.text = "學習成果　2 / 2 把 KEY"
	progress_bar.value = 2


func _reset_game() -> void:
	stage = 0
	phase = "intro"
	total_score = 0
	stage_scores = [0, 0]
	stage_one_attempts = 0
	stage_two_mistakes = 0
	solved = [false, false]
	selected_sample = 0
	red_tested = [false, false, false]
	blue_tested = [false, false, false]
	sample_classified = [false, false, false]
	_start_level(0)
	_show_intro()
