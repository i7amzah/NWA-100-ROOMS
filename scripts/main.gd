extends Node3D

const PLAYER_SCRIPT := preload("res://scripts/player.gd")

var room_number: int = 1
var completed_rooms: Array[int] = []
var room_states: Dictionary = {}
const SAVE_PATH := "user://nwa_100_rooms_progress.cfg"
var player: CharacterBody3D
var door_body: StaticBody3D
var room_exit_handle_pivot: Node3D
var room_exit_frame_parts: Array[Node3D] = []
var room_label: Label
var progress_label: Label
var card_status_label: Label
var hint_label: Label
var message_label: Label
var transition_fade: ColorRect
var room_root: Node3D
var keycard_visual: MeshInstance3D
var keycard_position: Vector3
var has_keycard: bool = false
var switch_positions: Array[Vector3] = []
var switch_visuals: Array[MeshInstance3D] = []
var activated_switches: Array[bool] = []
var keypad_position := Vector3(-4.8, 1.2, -5.8)
var keypad_code := ""
var keypad_input := ""
var keypad_solved := false
var keypad_visual: MeshInstance3D
var sequence_positions: Array[Vector3] = []
var sequence_visuals: Array[MeshInstance3D] = []
var sequence_progress: int = 0
var sequence_order: Array[int] = [2, 4, 1, 3]
var room_one_note_seen := false
var room_one_first_drawer_open := false
var room_one_frame_checked := false
var room_one_checked_frames: Array[int] = []
var room_one_clock_checked := false
var room_one_drawer_one: MeshInstance3D
var room_one_drawer_two: MeshInstance3D
var room_one_drawer_one_tween: Tween
var room_one_drawer_two_tween: Tween
var room_one_drawer_one_open := false
var room_one_drawer_two_open := false
var room_one_paper_inspected := false
var room_one_final_key_found := false
var room_one_cabinet_open := false
var room_one_cabinet_token_found := false
var room_one_cabinet_door: MeshInstance3D
var room_one_cabinet_hinge: Node3D
var room_one_cabinet_door_tween: Tween
var room_one_cabinet_light: OmniLight3D
var room_one_final_key_light: OmniLight3D
var room_one_token_tween: Tween
var room_one_key_tween: Tween
var exit_door_tween: Tween
var exit_frame_dust_audio_stream: AudioStreamWAV
var exit_door_audio_stream: AudioStreamWAV
var exit_frame_dust_material: StandardMaterial3D
var exit_frame_dust_mesh: SphereMesh
var exit_door_sequence_started: bool = false
var room_transition_in_progress: bool = false
var game_completed: bool = false
var completion_overlay: Control
var completion_time_label: Label
var elapsed_play_seconds: float = 0.0
var completion_time_seconds: float = 0.0
var playtime_autosave_seconds: float = 0.0
var pause_overlay: Control
var game_paused: bool = false
var mouse_sensitivity_value: float = 0.0022
var camera_fov_value: float = 75.0
var camera_shake_value: float = 0.35
var atmosphere_fog_value: float = 0.0045
var screen_brightness_value: float = 1.0
var antialiasing_quality: int = 1
var lighting_quality: int = 1
var room_environment: Environment
var audio_volume_value: float = 1.0
var audio_muted: bool = false
var graphics_quality: int = 1
var resolution_index: int = 0
var display_mode_index: int = 0
var fps_limit_index: int = 1
var effects_quality: int = 1
var resolution_label: Label
var fps_limit_label: Label
var effects_quality_label: Label
var display_mode_label: Label
var main_directional_light: DirectionalLight3D
var graphics_quality_label: Label
var sensitivity_value_label: Label
var camera_fov_value_label: Label
var camera_shake_value_label: Label
var atmosphere_fog_value_label: Label
var screen_brightness_value_label: Label
var antialiasing_quality_label: Label
var lighting_quality_label: Label
var audio_volume_value_label: Label
var audio_mute_button: Button
var exit_door_opening := false
var room_one_drawer_code := "0420"
var room_one_code_input := ""
var room_one_code_solved := false
var room_one_code_display: Label3D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_progress()
	AudioServer.set_bus_volume_linear(0, 0.0 if audio_muted else audio_volume_value)
	_apply_display_mode()
	_apply_fps_limit()
	_apply_antialiasing_quality()
	_setup_environment()
	_build_room()
	_create_player()
	_create_ui()
	_restore_current_room_state()
	if game_completed:
		player.velocity = Vector3.ZERO
		player.set_physics_process(false)
		_show_completion_screen()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _load_progress() -> void:
	var save_file := ConfigFile.new()
	var error := save_file.load(SAVE_PATH)
	if error != OK:
		room_number = 1
		completed_rooms.clear()
		mouse_sensitivity_value = 0.0022
		camera_fov_value = 75.0
		camera_shake_value = 0.35
		atmosphere_fog_value = 0.0045
		screen_brightness_value = 1.0
		antialiasing_quality = 1
		lighting_quality = 1
		audio_volume_value = 1.0
		audio_muted = false
		graphics_quality = 1
		resolution_index = 0
		display_mode_index = 0
		fps_limit_index = 1
		effects_quality = 1
		return
	mouse_sensitivity_value = clampf(float(save_file.get_value("settings", "mouse_sensitivity", 0.0022)), 0.0008, 0.005)
	camera_fov_value = clampf(float(save_file.get_value("settings", "camera_fov", 75.0)), 60.0, 100.0)
	camera_shake_value = clampf(float(save_file.get_value("settings", "camera_shake", 0.35)), 0.0, 1.0)
	atmosphere_fog_value = clampf(float(save_file.get_value("settings", "atmosphere_fog", 0.0045)), 0.0, 0.025)
	screen_brightness_value = clampf(float(save_file.get_value("settings", "screen_brightness", 1.0)), 0.5, 1.5)
	antialiasing_quality = clampi(int(save_file.get_value("settings", "antialiasing_quality", 1)), 0, 2)
	lighting_quality = clampi(int(save_file.get_value("settings", "lighting_quality", 1)), 0, 2)
	audio_volume_value = clampf(float(save_file.get_value("settings", "master_volume", 1.0)), 0.0, 1.0)
	audio_muted = bool(save_file.get_value("settings", "audio_muted", false))
	graphics_quality = clampi(int(save_file.get_value("settings", "graphics_quality", 1)), 0, 2)
	resolution_index = clampi(int(save_file.get_value("settings", "resolution_index", 0)), 0, 2)
	display_mode_index = clampi(int(save_file.get_value("settings", "display_mode_index", 0)), 0, 1)
	fps_limit_index = clampi(int(save_file.get_value("settings", "fps_limit_index", 1)), 0, 5)
	effects_quality = clampi(int(save_file.get_value("settings", "effects_quality", 1)), 0, 2)
	elapsed_play_seconds = maxf(0.0, float(save_file.get_value("progress", "elapsed_play_seconds", 0.0)))
	completion_time_seconds = maxf(0.0, float(save_file.get_value("progress", "completion_time_seconds", 0.0)))
	room_number = clampi(int(save_file.get_value("progress", "current_room", 1)), 1, 100)
	completed_rooms.clear()
	var saved_rooms: String = str(save_file.get_value("progress", "completed_rooms", ""))
	for room_text in saved_rooms.split(",", false):
		var parsed_room := room_text.to_int()
		if parsed_room >= 1 and parsed_room <= 100 and not completed_rooms.has(parsed_room):
			completed_rooms.append(parsed_room)
	game_completed = completed_rooms.has(100)
	var loaded_room_states: Variant = save_file.get_value("room_states", "rooms", {})
	room_states = loaded_room_states if loaded_room_states is Dictionary else {}

func _capture_current_room_state() -> Dictionary:
	var state: Dictionary = {
		"has_keycard": has_keycard,
		"keypad_input": keypad_input,
		"keypad_solved": keypad_solved,
		"sequence_progress": sequence_progress,
		"activated_switches": activated_switches.duplicate(),
	}
	if room_number == 1:
		state.merge({
			"room_one_note_seen": room_one_note_seen,
			"room_one_first_drawer_open": room_one_first_drawer_open,
			"room_one_frame_checked": room_one_frame_checked,
			"room_one_checked_frames": room_one_checked_frames.duplicate(),
			"room_one_clock_checked": room_one_clock_checked,
			"room_one_drawer_one_open": room_one_drawer_one_open,
			"room_one_drawer_two_open": room_one_drawer_two_open,
			"room_one_paper_inspected": room_one_paper_inspected,
			"room_one_final_key_found": room_one_final_key_found,
			"room_one_cabinet_open": room_one_cabinet_open,
			"room_one_cabinet_token_found": room_one_cabinet_token_found,
			"room_one_code_input": room_one_code_input,
			"room_one_code_solved": room_one_code_solved,
		}, true)
	return state

func _restore_current_room_state() -> void:
	var state_value: Variant = room_states.get(str(room_number), {})
	if not state_value is Dictionary:
		return
	var state: Dictionary = state_value
	has_keycard = bool(state.get("has_keycard", false))
	keypad_input = str(state.get("keypad_input", ""))
	keypad_solved = bool(state.get("keypad_solved", false))
	sequence_progress = clampi(int(state.get("sequence_progress", 0)), 0, sequence_order.size())
	var saved_switches: Variant = state.get("activated_switches", [])
	if saved_switches is Array and saved_switches.size() == activated_switches.size():
		for i in range(activated_switches.size()):
			activated_switches[i] = bool(saved_switches[i])
	if is_instance_valid(keycard_visual):
		keycard_visual.visible = not has_keycard
	if has_keycard and room_number != 1:
		card_status_label.text = "بطاقة الدخول: تم الحصول عليها"
		card_status_label.add_theme_color_override("font_color", Color("#a9d6b5"))
	if is_instance_valid(keypad_visual) and keypad_solved:
		var solved_material := StandardMaterial3D.new()
		solved_material.albedo_color = Color("#a9d6b5")
		solved_material.emission_enabled = true
		solved_material.emission = Color("#5b9b70")
		keypad_visual.material_override = solved_material
	elif keypad_input != "" and is_instance_valid(message_label):
		message_label.text = "الرمز: " + keypad_input
	for progress_index in range(mini(sequence_progress, sequence_order.size())):
		var completed_pad_index := int(sequence_order[progress_index]) - 1
		if completed_pad_index < 0 or completed_pad_index >= sequence_visuals.size():
			continue
		var pad_material := StandardMaterial3D.new()
		pad_material.albedo_color = Color("#a9d6b5")
		pad_material.emission_enabled = true
		pad_material.emission = Color("#5b9b70")
		sequence_visuals[completed_pad_index].material_override = pad_material
	for i in range(mini(activated_switches.size(), switch_visuals.size())):
		if activated_switches[i]:
			var active_material := StandardMaterial3D.new()
			active_material.albedo_color = Color("#a9d6b5")
			active_material.emission_enabled = true
			active_material.emission = Color("#5b9b70")
			active_material.emission_energy_multiplier = 1.2
			switch_visuals[i].material_override = active_material
	if room_number != 1:
		return
	room_one_note_seen = bool(state.get("room_one_note_seen", false))
	room_one_first_drawer_open = bool(state.get("room_one_first_drawer_open", false))
	room_one_frame_checked = bool(state.get("room_one_frame_checked", false))
	room_one_checked_frames.clear()
	var saved_checked_frames: Variant = state.get("room_one_checked_frames", [])
	if saved_checked_frames is Array:
		for saved_frame in saved_checked_frames:
			var frame_number := int(saved_frame)
			if frame_number >= 1 and frame_number <= 3 and not room_one_checked_frames.has(frame_number):
				room_one_checked_frames.append(frame_number)
	room_one_clock_checked = bool(state.get("room_one_clock_checked", false))
	room_one_drawer_one_open = bool(state.get("room_one_drawer_one_open", false))
	room_one_drawer_two_open = bool(state.get("room_one_drawer_two_open", false))
	room_one_paper_inspected = bool(state.get("room_one_paper_inspected", false))
	room_one_final_key_found = bool(state.get("room_one_final_key_found", false))
	room_one_cabinet_open = bool(state.get("room_one_cabinet_open", false))
	room_one_cabinet_token_found = bool(state.get("room_one_cabinet_token_found", false))
	room_one_code_input = str(state.get("room_one_code_input", ""))
	room_one_code_solved = bool(state.get("room_one_code_solved", false))
	if is_instance_valid(room_one_drawer_one) and room_one_drawer_one_open:
		room_one_drawer_one.position.z = -0.35
	if is_instance_valid(room_one_drawer_two) and room_one_drawer_two_open:
		room_one_drawer_two.position.z = -0.35
	var drawer_slip := room_root.get_node_or_null("RoomOne_DrawerSlip") as Label3D
	if is_instance_valid(drawer_slip):
		drawer_slip.visible = room_one_first_drawer_open
		if room_one_paper_inspected:
			drawer_slip.text = "FOLDED NOTE  /  ROOM 01"
	for frame_index in room_one_checked_frames:
		var frame_node := room_root.get_node_or_null("RoomOne_Frame_%d" % frame_index) as MeshInstance3D
		if is_instance_valid(frame_node):
			frame_node.position.z = 8.48
	if is_instance_valid(room_one_cabinet_hinge) and room_one_cabinet_open:
		room_one_cabinet_hinge.rotation.y = deg_to_rad(-68.0)
	if is_instance_valid(room_one_cabinet_light):
		room_one_cabinet_light.visible = room_one_cabinet_open
		room_one_cabinet_light.light_energy = 1.35 if room_one_cabinet_open else 0.0
	var cabinet_token := room_root.get_node_or_null("RoomOne_CabinetToken") as Label3D
	var token_visual := room_root.get_node_or_null("RoomOne_CabinetTokenVisual") as Node3D
	if is_instance_valid(cabinet_token):
		cabinet_token.visible = room_one_cabinet_open
		if room_one_cabinet_token_found:
			cabinet_token.text = "TOKEN  /  COLLECTED"
	if is_instance_valid(token_visual):
		token_visual.visible = room_one_cabinet_open and not room_one_cabinet_token_found
		token_visual.position = Vector3(3.55, 1.45, -3.02)
		token_visual.scale = Vector3.ONE if token_visual.visible else Vector3(0.15, 0.15, 0.15)
	if is_instance_valid(room_one_code_display):
		if room_one_code_solved:
			room_one_code_display.text = "UNLOCKED"
			room_one_code_display.modulate = Color("#a9d6b5")
		else:
			room_one_code_display.text = "LOCK  /  " + (room_one_code_input if room_one_code_input != "" else "----")
	var hidden_key := room_root.get_node_or_null("RoomOne_FinalKey") as Label3D
	var final_key_visual := room_root.get_node_or_null("RoomOne_FinalKeyVisual") as Node3D
	var key_zone := room_root.get_node_or_null("FinalKeyInteraction") as Area3D
	if is_instance_valid(hidden_key):
		hidden_key.visible = room_one_drawer_two_open and not room_one_final_key_found
	if is_instance_valid(final_key_visual):
		final_key_visual.visible = room_one_drawer_two_open and not room_one_final_key_found
		final_key_visual.position = Vector3(-2.0, 0.68, -0.48)
		final_key_visual.scale = Vector3.ONE if final_key_visual.visible else Vector3(0.12, 0.12, 0.12)
	if is_instance_valid(room_one_final_key_light):
		room_one_final_key_light.light_energy = 0.85 if room_one_drawer_two_open and not room_one_final_key_found else 0.0
	if is_instance_valid(key_zone):
		key_zone.monitorable = room_one_drawer_two_open and not room_one_final_key_found
	if room_one_final_key_found:
		card_status_label.text = "مفتاح الخروج: تم الحصول عليه"
		card_status_label.add_theme_color_override("font_color", Color("#a9d6b5"))

func _save_progress() -> void:
	var save_file := ConfigFile.new()
	var completed_text := PackedStringArray()
	for completed_room in completed_rooms:
		completed_text.append(str(completed_room))
	save_file.set_value("progress", "current_room", room_number)
	save_file.set_value("progress", "elapsed_play_seconds", elapsed_play_seconds)
	save_file.set_value("progress", "completion_time_seconds", completion_time_seconds)
	if not room_transition_in_progress and not exit_door_opening:
		room_states[str(room_number)] = _capture_current_room_state()
	save_file.set_value("progress", "completed_rooms", ",".join(completed_text))
	save_file.set_value("room_states", "rooms", room_states)
	save_file.set_value("settings", "mouse_sensitivity", mouse_sensitivity_value)
	save_file.set_value("settings", "camera_fov", camera_fov_value)
	save_file.set_value("settings", "camera_shake", camera_shake_value)
	save_file.set_value("settings", "atmosphere_fog", atmosphere_fog_value)
	save_file.set_value("settings", "screen_brightness", screen_brightness_value)
	save_file.set_value("settings", "antialiasing_quality", antialiasing_quality)
	save_file.set_value("settings", "lighting_quality", lighting_quality)
	save_file.set_value("settings", "master_volume", audio_volume_value)
	save_file.set_value("settings", "audio_muted", audio_muted)
	save_file.set_value("settings", "graphics_quality", graphics_quality)
	save_file.set_value("settings", "resolution_index", resolution_index)
	save_file.set_value("settings", "display_mode_index", display_mode_index)
	save_file.set_value("settings", "fps_limit_index", fps_limit_index)
	save_file.set_value("settings", "effects_quality", effects_quality)
	var error := save_file.save(SAVE_PATH)
	if error != OK:
		push_warning("Could not save NWA 100 ROOMS progress.")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		_save_progress()

func _setup_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	room_environment = environment
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#090b0e")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#aab3bf")
	environment.ambient_light_energy = 0.35
	environment.fog_enabled = atmosphere_fog_value > 0.0001
	environment.fog_light_color = Color("#9aa8b8")
	environment.fog_density = atmosphere_fog_value
	environment.adjustment_enabled = true
	environment.adjustment_brightness = screen_brightness_value
	world.environment = environment
	add_child(world)

	main_directional_light = DirectionalLight3D.new()
	main_directional_light.name = "MainDirectionalLight"
	main_directional_light.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	main_directional_light.light_color = Color("#dce3ec")
	main_directional_light.light_energy = 0.8
	add_child(main_directional_light)
	_apply_graphics_quality()
	_apply_lighting_quality()

func _build_room() -> void:
	if is_instance_valid(room_root):
		room_root.queue_free()
	exit_door_sequence_started = false
	room_transition_in_progress = false
	room_root = Node3D.new()
	room_root.name = "Room_%02d" % room_number
	add_child(room_root)

	var palette_index := int((room_number - 1) / 10) % 4
	var floor_color := Color("#343a43")
	var wall_color := Color("#555e69")
	var back_color := Color("#454d58")
	var ceiling_color := Color("#20252c")
	match palette_index:
		1:
			floor_color = Color("#303943")
			wall_color = Color("#4d5b68")
			back_color = Color("#394653")
			ceiling_color = Color("#1c252e")
		2:
			floor_color = Color("#3b3b40")
			wall_color = Color("#62616a")
			back_color = Color("#4a4952")
			ceiling_color = Color("#25242a")
		3:
			floor_color = Color("#303a3b")
			wall_color = Color("#506263")
			back_color = Color("#3c4b4c")
			ceiling_color = Color("#1d2929")

	_add_block("Floor", Vector3(0, -0.25, 0), Vector3(12, 0.5, 18), floor_color)
	_add_block("Ceiling", Vector3(0, 5.5, 0), Vector3(12, 0.35, 18), ceiling_color)
	_add_block("LeftWall", Vector3(-6, 2.6, 0), Vector3(0.35, 5.2, 18), wall_color)
	_add_block("RightWall", Vector3(6, 2.6, 0), Vector3(0.35, 5.2, 18), wall_color)
	_add_block("BackWall", Vector3(0, 2.6, 9), Vector3(12, 5.2, 0.35), back_color)
	_add_block("FrontWallLeft", Vector3(-4.2, 2.6, -9), Vector3(3.6, 5.2, 0.35), back_color)
	_add_block("FrontWallRight", Vector3(4.2, 2.6, -9), Vector3(3.6, 5.2, 0.35), back_color)
	_add_block("DoorHeader", Vector3(0, 4.85, -9), Vector3(4.8, 0.7, 0.35), back_color)
	_add_block("AccentBand", Vector3(0, 0.18, -8.78), Vector3(11.2, 0.12, 0.08), Color("#9aa7b5"), false)

	# Decorative, non-colliding trim around the exit opening; it gives the frame a subtle settling response.
	room_exit_frame_parts.clear()
	var frame_trim_material := StandardMaterial3D.new()
	frame_trim_material.albedo_color = Color("#aeb8c5")
	frame_trim_material.metallic = 0.72
	frame_trim_material.roughness = 0.28
	for frame_x in [-2.12, 2.12]:
		var frame_side := MeshInstance3D.new()
		frame_side.name = "ExitFrameSideTrim"
		var frame_side_mesh := BoxMesh.new()
		frame_side_mesh.size = Vector3(0.10, 3.82, 0.12)
		frame_side.mesh = frame_side_mesh
		frame_side.position = Vector3(frame_x, 1.9, -8.77)
		frame_side.material_override = frame_trim_material
		room_root.add_child(frame_side)
		room_exit_frame_parts.append(frame_side)
	var frame_top := MeshInstance3D.new()
	frame_top.name = "ExitFrameTopTrim"
	var frame_top_mesh := BoxMesh.new()
	frame_top_mesh.size = Vector3(4.34, 0.10, 0.12)
	frame_top.mesh = frame_top_mesh
	frame_top.position = Vector3(0.0, 3.84, -8.77)
	frame_top.material_override = frame_trim_material
	room_root.add_child(frame_top)
	room_exit_frame_parts.append(frame_top)

	door_body = StaticBody3D.new()
	door_body.name = "ExitDoor"
	# Place the body at the left edge so its rotation swings around a hinge.
	door_body.position = Vector3(-2.0, 1.9, -9)
	var door_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(4.0, 3.8, 0.25)
	door_mesh.mesh = box
	door_mesh.position.x = 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#777f8a")
	material.metallic = 0.45
	material.roughness = 0.38
	door_mesh.material_override = material
	door_body.add_child(door_mesh)
	var door_collision := CollisionShape3D.new()
	var door_shape := BoxShape3D.new()
	door_shape.size = Vector3(4.0, 3.8, 0.25)
	door_collision.shape = door_shape
	door_collision.position.x = 2.0
	door_body.add_child(door_collision)

	var hinge_material := StandardMaterial3D.new()
	hinge_material.albedo_color = Color("#aeb8c5")
	hinge_material.metallic = 0.88
	hinge_material.roughness = 0.2
	for hinge_y in [-1.25, 0.0, 1.25]:
		var hinge_barrel := MeshInstance3D.new()
		var hinge_mesh := CylinderMesh.new()
		hinge_mesh.top_radius = 0.075
		hinge_mesh.bottom_radius = 0.075
		hinge_mesh.height = 0.42
		hinge_barrel.mesh = hinge_mesh
		hinge_barrel.position = Vector3(0.07, hinge_y, 0.17)
		hinge_barrel.material_override = hinge_material
		door_body.add_child(hinge_barrel)
	room_root.add_child(door_body)

	var door_center_panel := MeshInstance3D.new()
	var door_center_panel_mesh := BoxMesh.new()
	door_center_panel_mesh.size = Vector3(1.2, 1.5, 0.08)
	door_center_panel.mesh = door_center_panel_mesh
	door_center_panel.position = Vector3(2.0, -0.5, 0.28)
	var door_center_panel_material := StandardMaterial3D.new()
	door_center_panel_material.albedo_color = Color("#20252c")
	door_center_panel_material.metallic = 0.38
	door_center_panel_material.roughness = 0.42
	door_center_panel.material_override = door_center_panel_material
	door_body.add_child(door_center_panel)

	# Brushed-silver handle assembly mounted to the moving door.
	var handle_metal := StandardMaterial3D.new()
	handle_metal.albedo_color = Color("#c4ccd6")
	handle_metal.metallic = 0.92
	handle_metal.roughness = 0.18
	var handle_dark := StandardMaterial3D.new()
	handle_dark.albedo_color = Color("#343b45")
	handle_dark.metallic = 0.72
	handle_dark.roughness = 0.25

	var handle_backplate := MeshInstance3D.new()
	var handle_plate_mesh := BoxMesh.new()
	handle_plate_mesh.size = Vector3(0.22, 0.62, 0.07)
	handle_backplate.mesh = handle_plate_mesh
	handle_backplate.position = Vector3(3.48, -0.12, 0.235)
	handle_backplate.material_override = handle_dark
	door_body.add_child(handle_backplate)

	var handle_rosette := MeshInstance3D.new()
	var rosette_mesh := CylinderMesh.new()
	rosette_mesh.top_radius = 0.105
	rosette_mesh.bottom_radius = 0.105
	rosette_mesh.height = 0.09
	handle_rosette.mesh = rosette_mesh
	handle_rosette.rotation.x = PI / 2.0
	handle_rosette.position = Vector3(3.48, -0.12, 0.29)
	handle_rosette.material_override = handle_metal
	door_body.add_child(handle_rosette)

	room_exit_handle_pivot = Node3D.new()
	room_exit_handle_pivot.name = "ExitHandleLeverPivot"
	room_exit_handle_pivot.position = Vector3(3.48, -0.12, 0.34)
	door_body.add_child(room_exit_handle_pivot)

	var handle_lever := MeshInstance3D.new()
	var lever_mesh := BoxMesh.new()
	lever_mesh.size = Vector3(0.52, 0.075, 0.075)
	handle_lever.mesh = lever_mesh
	handle_lever.position = Vector3(0.25, 0.0, 0.0)
	handle_lever.material_override = handle_metal
	room_exit_handle_pivot.add_child(handle_lever)

	var handle_tip := MeshInstance3D.new()
	var tip_mesh := SphereMesh.new()
	tip_mesh.radius = 0.065
	tip_mesh.height = 0.13
	handle_tip.mesh = tip_mesh
	handle_tip.position = Vector3(0.51, 0.0, 0.0)
	handle_tip.material_override = handle_metal
	room_exit_handle_pivot.add_child(handle_tip)
	_add_block("SideDetailLeft", Vector3(-5.65, 2.4, 0), Vector3(0.12, 3.4, 12), Color("#737d89"), false)
	_add_block("SideDetailRight", Vector3(5.65, 2.4, 0), Vector3(0.12, 3.4, 12), Color("#737d89"), false)
	_add_room_number_sign()
	_create_keycard()

func _add_room_number_sign() -> void:
	var sign := Label3D.new()
	sign.name = "RoomNumberSign"
	sign.text = "NWA  /  %02d" % room_number
	sign.position = Vector3(0.0, 3.9, 8.78)
	sign.rotation_degrees.y = 180.0
	sign.font_size = 56
	sign.pixel_size = 0.01
	sign.modulate = Color("#d5dce5")
	sign.outline_size = 8
	sign.outline_modulate = Color("#20252c")
	room_root.add_child(sign)

func _create_keycard() -> void:
	has_keycard = false
	if room_number == 1:
		_create_room_one()
		return
	var side := -1.0 if room_number % 2 == 0 else 1.0
	var offset := float((room_number * 3) % 4) * 0.55
	keycard_position = Vector3(side * (2.0 + offset), 0.75, -1.0 + float(room_number % 3) * 1.2)

	var pedestal := MeshInstance3D.new()
	pedestal.name = "KeycardStand"
	var stand_mesh := BoxMesh.new()
	stand_mesh.size = Vector3(1.0, 0.5, 1.0)
	pedestal.mesh = stand_mesh
	pedestal.position = Vector3(keycard_position.x, 0.0, keycard_position.z)
	var stand_material := StandardMaterial3D.new()
	stand_material.albedo_color = Color("#343a43")
	stand_material.metallic = 0.55
	pedestal.material_override = stand_material
	room_root.add_child(pedestal)

	keycard_visual = MeshInstance3D.new()
	keycard_visual.name = "AccessCard"
	var card_mesh := BoxMesh.new()
	card_mesh.size = Vector3(0.65, 0.08, 0.42)
	keycard_visual.mesh = card_mesh
	keycard_visual.position = keycard_position
	var card_material := StandardMaterial3D.new()
	card_material.albedo_color = Color("#c5d0dc")
	card_material.emission_enabled = true
	card_material.emission = Color("#667f99")
	card_material.emission_energy_multiplier = 0.7
	keycard_visual.material_override = card_material
	room_root.add_child(keycard_visual)
	_create_room_switches()
	_create_number_keypad()
	_create_sequence_puzzle()

func _add_room_one_clue_light(light_name: String, light_position: Vector3, energy: float, light_range: float) -> void:
	var clue_light := OmniLight3D.new()
	clue_light.name = light_name
	clue_light.position = light_position
	clue_light.light_color = Color("#dce6f2")
	clue_light.light_energy = energy
	clue_light.omni_range = light_range
	clue_light.omni_attenuation = 1.4
	clue_light.shadow_enabled = false
	room_root.add_child(clue_light)

func _create_room_one() -> void:
	# Room 01 follows the approved reference layout: desk, chair, cabinet,
	# framed pictures, rug and floor. Only the NWA grayscale palette is applied.
	var rug := MeshInstance3D.new()
	rug.name = "RoomOne_Rug"
	var rug_mesh := BoxMesh.new()
	rug_mesh.size = Vector3(4.8, 0.06, 3.6)
	rug.mesh = rug_mesh
	rug.position = Vector3(0.0, 0.035, 1.0)
	var rug_mat := StandardMaterial3D.new()
	rug_mat.albedo_color = Color("#252a31")
	rug_mat.roughness = 1.0
	rug.material_override = rug_mat
	room_root.add_child(rug)

	# Desk and two drawers.
	_add_block("DeskTop", Vector3(-2.0, 1.15, -1.6), Vector3(3.2, 0.18, 1.35), Color("#424952"))
	_add_block("DeskLeftLeg", Vector3(-3.35, 0.55, -1.6), Vector3(0.18, 1.1, 1.1), Color("#252a31"))
	_add_block("DeskRightLeg", Vector3(-0.65, 0.55, -1.6), Vector3(0.18, 1.1, 1.1), Color("#252a31"))
	_add_block("DeskDrawerOne", Vector3(-2.0, 0.86, -0.88), Vector3(1.25, 0.28, 0.12), Color("#626b76"), false)
	_add_block("DeskDrawerTwo", Vector3(-2.0, 0.52, -0.88), Vector3(1.25, 0.28, 0.12), Color("#626b76"), false)
	room_one_drawer_one = room_root.get_node_or_null("DeskDrawerOne") as MeshInstance3D
	room_one_drawer_two = room_root.get_node_or_null("DeskDrawerTwo") as MeshInstance3D

	# A small physical lock display is attached to the second drawer front.
	var lock_panel := MeshInstance3D.new()
	lock_panel.name = "RoomOne_SecondDrawerLock"
	var lock_mesh := BoxMesh.new()
	lock_mesh.size = Vector3(0.4, 0.22, 0.045)
	lock_panel.mesh = lock_mesh
	lock_panel.position = Vector3(-1.65, 0.52, -0.79)
	var lock_material := StandardMaterial3D.new()
	lock_material.albedo_color = Color("#171b20")
	lock_material.metallic = 0.65
	lock_material.roughness = 0.3
	lock_panel.material_override = lock_material
	room_root.add_child(lock_panel)

	room_one_code_display = Label3D.new()
	room_one_code_display.name = "RoomOne_CodeDisplay"
	room_one_code_display.text = "LOCK  /  ----"
	room_one_code_display.position = Vector3(-1.65, 0.55, -0.755)
	room_one_code_display.font_size = 18
	room_one_code_display.pixel_size = 0.0045
	room_one_code_display.modulate = Color("#d5dce5")
	room_one_code_display.outline_size = 3
	room_one_code_display.outline_modulate = Color("#090b0e")
	room_root.add_child(room_one_code_display)
	_add_block("DrawerHandleOne", Vector3(-2.0, 0.86, -0.79), Vector3(0.32, 0.06, 0.06), Color("#c5d0dc"), false)
	_add_block("DrawerHandleTwo", Vector3(-2.0, 0.52, -0.79), Vector3(0.32, 0.06, 0.06), Color("#c5d0dc"), false)

	# Chair beside the desk.
	_add_block("ChairSeat", Vector3(-2.0, 0.62, 0.0), Vector3(1.0, 0.16, 0.9), Color("#30363e"))
	_add_block("ChairBack", Vector3(-2.0, 1.15, 0.38), Vector3(1.0, 1.0, 0.14), Color("#30363e"))
	for leg_x in [-2.38, -1.62]:
		for leg_z in [-0.28, 0.28]:
			_add_block("ChairLeg", Vector3(leg_x, 0.3, leg_z), Vector3(0.12, 0.6, 0.12), Color("#20252c"))

	# Storage cabinet with visible shelves and books.

	# Rebuild the cabinet as a hollow shell so its interior floor and back are visible.
	_add_block("CabinetBackPanel", Vector3(3.55, 1.35, -3.755), Vector3(1.55, 2.7, 0.07), Color("#242a32"))
	_add_block("CabinetLeftSidePanel", Vector3(2.835, 1.35, -3.4), Vector3(0.12, 2.7, 0.75), Color("#343a43"))
	_add_block("CabinetRightSidePanel", Vector3(4.265, 1.35, -3.4), Vector3(0.12, 2.7, 0.75), Color("#343a43"))
	_add_block("CabinetTopPanel", Vector3(3.55, 2.64, -3.4), Vector3(1.55, 0.12, 0.75), Color("#343a43"))
	_add_block("CabinetBottomPanel", Vector3(3.55, 0.06, -3.4), Vector3(1.55, 0.12, 0.75), Color("#343a43"))
	# Dark inset finish on the inner back wall and a solid lower interior floor.
	_add_block("CabinetInteriorBackFinish", Vector3(3.55, 1.35, -3.712), Vector3(1.28, 2.42, 0.018), Color("#20262e"), false)
	_add_block("CabinetInteriorFloorFinish", Vector3(3.55, 0.145, -3.38), Vector3(1.28, 0.035, 0.62), Color("#59616c"), false)
	# Hinged cabinet door: the pivot sits on the left edge, not at the door center.
	room_one_cabinet_hinge = Node3D.new()
	room_one_cabinet_hinge.name = "RoomOne_CabinetHinge"
	room_one_cabinet_hinge.position = Vector3(2.825, 1.35, -2.98)
	room_root.add_child(room_one_cabinet_hinge)
	room_one_cabinet_door = MeshInstance3D.new()
	room_one_cabinet_door.name = "RoomOne_CabinetDoor"
	var cabinet_door_mesh := BoxMesh.new()
	cabinet_door_mesh.size = Vector3(1.45, 2.55, 0.08)
	room_one_cabinet_door.mesh = cabinet_door_mesh
	room_one_cabinet_door.position = Vector3(0.725, 0.0, 0.0)
	var cabinet_door_mat := StandardMaterial3D.new()
	cabinet_door_mat.albedo_color = Color("#626b76")
	cabinet_door_mat.metallic = 0.3
	room_one_cabinet_door.material_override = cabinet_door_mat
	room_one_cabinet_hinge.add_child(room_one_cabinet_door)

	# Three visible metal hinge barrels fixed along the cabinet's pivot edge.
	var cabinet_hinge_mat := StandardMaterial3D.new()
	cabinet_hinge_mat.albedo_color = Color("#aeb7c2")
	cabinet_hinge_mat.metallic = 0.78
	cabinet_hinge_mat.roughness = 0.28
	for hinge_index in range(3):
		var hinge_barrel := MeshInstance3D.new()
		hinge_barrel.name = "CabinetHingeBarrel_%d" % (hinge_index + 1)
		var hinge_barrel_mesh := CylinderMesh.new()
		hinge_barrel_mesh.top_radius = 0.045
		hinge_barrel_mesh.bottom_radius = 0.045
		hinge_barrel_mesh.height = 0.34
		hinge_barrel.mesh = hinge_barrel_mesh
		hinge_barrel.position = Vector3(2.825, 0.55 + float(hinge_index) * 0.8, -2.98)
		hinge_barrel.material_override = cabinet_hinge_mat
		room_root.add_child(hinge_barrel)

	# Small metal leaves attached to the moving door.
	for plate_y in [-0.82, 0.82]:
		var hinge_plate := MeshInstance3D.new()
		hinge_plate.name = "CabinetHingePlate"
		var hinge_plate_mesh := BoxMesh.new()
		hinge_plate_mesh.size = Vector3(0.16, 0.27, 0.025)
		hinge_plate.mesh = hinge_plate_mesh
		hinge_plate.position = Vector3(0.09, plate_y, 0.052)
		hinge_plate.material_override = cabinet_hinge_mat
		room_one_cabinet_door.add_child(hinge_plate)

	# Brushed-silver handle and backplate on the outer edge of the door.
	var cabinet_handle_plate := MeshInstance3D.new()
	cabinet_handle_plate.name = "CabinetHandleBackplate"
	var handle_plate_mesh := BoxMesh.new()
	handle_plate_mesh.size = Vector3(0.2, 0.48, 0.035)
	cabinet_handle_plate.mesh = handle_plate_mesh
	cabinet_handle_plate.position = Vector3(1.22, 0.0, 0.075)
	cabinet_handle_plate.material_override = cabinet_hinge_mat
	room_one_cabinet_door.add_child(cabinet_handle_plate)

	for handle_mount_y in [-0.14, 0.14]:
		var handle_mount := MeshInstance3D.new()
		handle_mount.name = "CabinetHandleMount"
		var mount_mesh := CylinderMesh.new()
		mount_mesh.top_radius = 0.04
		mount_mesh.bottom_radius = 0.04
		mount_mesh.height = 0.07
		handle_mount.mesh = mount_mesh
		handle_mount.rotation_degrees.x = 90.0
		handle_mount.position = Vector3(1.22, handle_mount_y, 0.13)
		handle_mount.material_override = cabinet_hinge_mat
		room_one_cabinet_door.add_child(handle_mount)

	var cabinet_handle_bar := MeshInstance3D.new()
	cabinet_handle_bar.name = "CabinetHandleBar"
	var handle_bar_mesh := CylinderMesh.new()
	handle_bar_mesh.top_radius = 0.025
	handle_bar_mesh.bottom_radius = 0.025
	handle_bar_mesh.height = 0.28
	cabinet_handle_bar.mesh = handle_bar_mesh
	cabinet_handle_bar.position = Vector3(1.22, 0.0, 0.19)
	cabinet_handle_bar.material_override = cabinet_hinge_mat
	room_one_cabinet_door.add_child(cabinet_handle_bar)
	_add_block("CabinetShelfOne", Vector3(3.55, 0.72, -3.4), Vector3(1.35, 0.09, 0.08), Color("#8993a0"), false)
	_add_block("CabinetShelfTwo", Vector3(3.55, 1.48, -3.4), Vector3(1.35, 0.09, 0.08), Color("#8993a0"), false)
	_add_block("CabinetShelfThree", Vector3(3.55, 2.22, -3.4), Vector3(1.35, 0.09, 0.08), Color("#8993a0"), false)

	# Small non-interactive props add scale and visual interest to unused shelves.
	var cabinet_prop_mat := StandardMaterial3D.new()
	cabinet_prop_mat.albedo_color = Color("#59636f")
	cabinet_prop_mat.metallic = 0.58
	cabinet_prop_mat.roughness = 0.32

	var cabinet_case := MeshInstance3D.new()
	cabinet_case.name = "CabinetTopStorageCase"
	var cabinet_case_mesh := BoxMesh.new()
	cabinet_case_mesh.size = Vector3(0.42, 0.24, 0.34)
	cabinet_case.mesh = cabinet_case_mesh
	cabinet_case.position = Vector3(3.88, 2.39, -3.42)
	cabinet_case.material_override = cabinet_prop_mat
	room_root.add_child(cabinet_case)

	var cabinet_case_lid := MeshInstance3D.new()
	cabinet_case_lid.name = "CabinetTopStorageCaseLid"
	var cabinet_case_lid_mesh := BoxMesh.new()
	cabinet_case_lid_mesh.size = Vector3(0.44, 0.035, 0.36)
	cabinet_case_lid.mesh = cabinet_case_lid_mesh
	cabinet_case_lid.position = Vector3(3.88, 2.525, -3.42)
	cabinet_case_lid.material_override = cabinet_trim_mat
	room_root.add_child(cabinet_case_lid)

	var cabinet_canister := MeshInstance3D.new()
	cabinet_canister.name = "CabinetLowerCanister"
	var cabinet_canister_mesh := CylinderMesh.new()
	cabinet_canister_mesh.top_radius = 0.105
	cabinet_canister_mesh.bottom_radius = 0.12
	cabinet_canister_mesh.height = 0.32
	cabinet_canister.mesh = cabinet_canister_mesh
	cabinet_canister.position = Vector3(3.12, 0.925, -3.42)
	cabinet_canister.material_override = cabinet_prop_mat
	room_root.add_child(cabinet_canister)

	var cabinet_canister_lid := MeshInstance3D.new()
	cabinet_canister_lid.name = "CabinetLowerCanisterLid"
	var cabinet_canister_lid_mesh := CylinderMesh.new()
	cabinet_canister_lid_mesh.top_radius = 0.115
	cabinet_canister_lid_mesh.bottom_radius = 0.115
	cabinet_canister_lid_mesh.height = 0.035
	cabinet_canister_lid.mesh = cabinet_canister_lid_mesh
	cabinet_canister_lid.position = Vector3(3.12, 1.105, -3.42)
	cabinet_canister_lid.material_override = cabinet_trim_mat
	room_root.add_child(cabinet_canister_lid)

	# Fine interior shelf edging and concealed side supports (decorative, no collision).
	var cabinet_trim_mat := StandardMaterial3D.new()
	cabinet_trim_mat.albedo_color = Color("#aeb7c2")
	cabinet_trim_mat.metallic = 0.82
	cabinet_trim_mat.roughness = 0.2

	for shelf_index in range(3):
		var shelf_y := [0.72, 1.48, 2.22][shelf_index]
		# Narrow front lip follows the shelf without changing its footprint.
		var shelf_lip := MeshInstance3D.new()
		shelf_lip.name = "CabinetShelfFrontTrim_%d" % (shelf_index + 1)
		var shelf_lip_mesh := BoxMesh.new()
		shelf_lip_mesh.size = Vector3(1.31, 0.035, 0.025)
		shelf_lip.mesh = shelf_lip_mesh
		shelf_lip.position = Vector3(3.55, shelf_y + 0.005, -3.345)
		shelf_lip.material_override = cabinet_trim_mat
		room_root.add_child(shelf_lip)

		# Two small brackets sit beneath each shelf, inside the cabinet.
		for support_x in [2.99, 4.11]:
			var shelf_bracket := MeshInstance3D.new()
			shelf_bracket.name = "CabinetShelfBracket_%d_%s" % [shelf_index + 1, str(support_x)]
			var bracket_mesh := BoxMesh.new()
			bracket_mesh.size = Vector3(0.045, 0.16, 0.055)
			shelf_bracket.mesh = bracket_mesh
			shelf_bracket.position = Vector3(support_x, shelf_y - 0.105, -3.455)
			shelf_bracket.material_override = cabinet_trim_mat
			room_root.add_child(shelf_bracket)

	# Slim vertical rails reinforce both inner cabinet sides.
	for rail_x in [2.91, 4.19]:
		var side_rail := MeshInstance3D.new()
		side_rail.name = "CabinetInnerSideRail_%s" % str(rail_x)
		var side_rail_mesh := BoxMesh.new()
		side_rail_mesh.size = Vector3(0.035, 2.48, 0.035)
		side_rail.mesh = side_rail_mesh
		side_rail.position = Vector3(rail_x, 1.35, -3.43)
		side_rail.material_override = cabinet_trim_mat
		room_root.add_child(side_rail)
	for i in range(5):
		var book := MeshInstance3D.new()
		book.name = "CabinetBook_%d" % (i + 1)
		var book_mesh := BoxMesh.new()
		book_mesh.size = Vector3(0.18, 0.55 + float(i % 2) * 0.12, 0.32)
		book.mesh = book_mesh
		book.position = Vector3(3.05 + float(i) * 0.22, 1.05, -3.42)
		var book_mat := StandardMaterial3D.new()
		var book_colors := [Color("#414a56"), Color("#596575"), Color("#343d48"), Color("#68717d"), Color("#4b5663")]
		book_mat.albedo_color = book_colors[i]
		book_mat.roughness = 0.82
		book.material_override = book_mat
		room_root.add_child(book)

		# Small contrasting spine bands make each book visually distinct.
		var spine_band_mat := StandardMaterial3D.new()
		spine_band_mat.albedo_color = Color("#aeb7c2")
		spine_band_mat.metallic = 0.58
		spine_band_mat.roughness = 0.3
		for band_index in range(2):
			var spine_band := MeshInstance3D.new()
			spine_band.name = "CabinetBookSpineBand_%d_%d" % [i + 1, band_index + 1]
			var band_mesh := BoxMesh.new()
			band_mesh.size = Vector3(0.13, 0.025, 0.012)
			spine_band.mesh = band_mesh
			spine_band.position = book.position + Vector3(0.0, -0.17 + float(band_index) * 0.34, 0.166)
			spine_band.material_override = spine_band_mat
			room_root.add_child(spine_band)

		var spine_label := MeshInstance3D.new()
		spine_label.name = "CabinetBookSpineLabel_%d" % (i + 1)
		var spine_label_mesh := BoxMesh.new()
		spine_label_mesh.size = Vector3(0.085, 0.07, 0.014)
		spine_label.mesh = spine_label_mesh
		spine_label.position = book.position + Vector3(0.0, 0.035, 0.168)
		spine_label.material_override = spine_band_mat
		room_root.add_child(spine_label)

	# Framed pictures on the back wall and a clock used by the room puzzle.
	for i in range(3):
		var frame := MeshInstance3D.new()
		frame.name = "RoomOne_Frame_%d" % (i + 1)
		var frame_mesh := BoxMesh.new()
		frame_mesh.size = Vector3(1.35, 1.0, 0.12)
		frame.mesh = frame_mesh
		frame.position = Vector3(-3.6 + float(i) * 3.6, 2.8, 8.72)
		var frame_mat := StandardMaterial3D.new()
		frame_mat.albedo_color = Color("#aab3bf")
		frame_mat.metallic = 0.35
		frame.material_override = frame_mat
		room_root.add_child(frame)
		var picture := MeshInstance3D.new()
		picture.name = "RoomOne_Picture_%d" % (i + 1)
		var picture_mesh := BoxMesh.new()
		picture_mesh.size = Vector3(1.12, 0.78, 0.035)
		picture.mesh = picture_mesh
		picture.position = Vector3(-3.6 + float(i) * 3.6, 2.8, 8.63)
		var picture_mat := StandardMaterial3D.new()
		picture_mat.albedo_color = Color("#3d444e")
		picture.material_override = picture_mat
		room_root.add_child(picture)

	var clock := Label3D.new()
	clock.name = "RoomOne_Clock"
	clock.text = "STOPPED  /  04:20"
	clock.position = Vector3(0.0, 4.0, 8.7)
	clock.font_size = 32
	clock.pixel_size = 0.01
	clock.modulate = Color("#d5dce5")
	clock.outline_size = 6
	clock.outline_modulate = Color("#20252c")
	room_root.add_child(clock)
	_add_room_one_clue_light("RoomOne_ClockClueLight", Vector3(0.0, 4.75, 7.0), 0.42, 2.8)

	# Evidence note on the desk; its content is intentionally a clue prompt,
	# not a fabricated numeric solution.
	var note := Label3D.new()
	note.name = "RoomOne_DeskNote"
	note.text = "THE LOST KEY  /  READ CLOCK\nHOURS THEN MINUTES"
	note.position = Vector3(-2.0, 1.38, -1.55)
	note.font_size = 28
	note.pixel_size = 0.009
	note.modulate = Color("#e2e6ec")
	note.outline_size = 5
	note.outline_modulate = Color("#20252c")
	room_root.add_child(note)
	_add_room_one_clue_light("RoomOne_DeskClueLight", Vector3(-2.0, 2.0, -1.5), 0.32, 1.9)

	# Hidden evidence slip revealed when the first drawer is opened.
	var drawer_slip := Label3D.new()
	drawer_slip.name = "RoomOne_DrawerSlip"
	drawer_slip.text = "EVIDENCE  /  INSPECT"
	drawer_slip.position = Vector3(-2.0, 0.98, -0.48)
	drawer_slip.font_size = 20
	drawer_slip.pixel_size = 0.008
	drawer_slip.modulate = Color("#e2e6ec")
	drawer_slip.outline_size = 4
	drawer_slip.outline_modulate = Color("#20252c")
	drawer_slip.visible = false
	room_root.add_child(drawer_slip)

	room_one_note_seen = false
	room_one_first_drawer_open = false
	room_one_frame_checked = false
	room_one_checked_frames.clear()
	room_one_clock_checked = false
	room_one_drawer_one_open = false
	room_one_paper_inspected = false
	room_one_code_solved = false
	room_one_code_input = ""
	room_one_drawer_two_open = false
	room_one_final_key_found = false
	room_one_cabinet_open = false
	room_one_cabinet_token_found = false
	var cabinet_token := Label3D.new()
	cabinet_token.name = "RoomOne_CabinetToken"
	cabinet_token.text = "METAL TOKEN"
	cabinet_token.position = Vector3(3.55, 1.45, -2.65)
	cabinet_token.font_size = 20
	cabinet_token.pixel_size = 0.009
	cabinet_token.modulate = Color("#e2e6ec")
	cabinet_token.outline_size = 4
	cabinet_token.outline_modulate = Color("#20252c")
	cabinet_token.visible = false
	room_root.add_child(cabinet_token)

	# Physical brushed-silver token: a coin body with a raised inset ring.
	var token_visual := Node3D.new()
	token_visual.name = "RoomOne_CabinetTokenVisual"
	token_visual.position = Vector3(3.55, 1.45, -3.02)
	token_visual.scale = Vector3(0.15, 0.15, 0.15)
	token_visual.visible = false
	var token_body := MeshInstance3D.new()
	token_body.name = "TokenCoinBody"
	var token_body_mesh := CylinderMesh.new()
	token_body_mesh.top_radius = 0.16
	token_body_mesh.bottom_radius = 0.16
	token_body_mesh.height = 0.035
	token_body.mesh = token_body_mesh
	var token_metal_mat := StandardMaterial3D.new()
	token_metal_mat.albedo_color = Color("#c5ced8")
	token_metal_mat.metallic = 0.9
	token_metal_mat.roughness = 0.19
	token_body.material_override = token_metal_mat
	token_visual.add_child(token_body)

	var token_face := MeshInstance3D.new()
	token_face.name = "TokenInsetFace"
	var token_face_mesh := CylinderMesh.new()
	token_face_mesh.top_radius = 0.115
	token_face_mesh.bottom_radius = 0.115
	token_face_mesh.height = 0.039
	token_face.mesh = token_face_mesh
	token_face.position.y = 0.004
	var token_face_mat := StandardMaterial3D.new()
	token_face_mat.albedo_color = Color("#7f8b99")
	token_face_mat.metallic = 0.86
	token_face_mat.roughness = 0.24
	token_face.material_override = token_face_mat
	token_visual.add_child(token_face)

	var token_emblem := MeshInstance3D.new()
	token_emblem.name = "TokenCenterEmblem"
	var token_emblem_mesh := BoxMesh.new()
	token_emblem_mesh.size = Vector3(0.105, 0.012, 0.025)
	token_emblem.mesh = token_emblem_mesh
	token_emblem.position = Vector3(0.0, 0.026, 0.0)
	var token_emblem_mat := StandardMaterial3D.new()
	token_emblem_mat.albedo_color = Color("#e4eaf1")
	token_emblem_mat.metallic = 0.72
	token_emblem_mat.roughness = 0.22
	token_emblem.material_override = token_emblem_mat
	token_visual.add_child(token_emblem)
	room_root.add_child(token_visual)

	# Soft cool-white interior light stays off until the cabinet door opens.
	room_one_cabinet_light = OmniLight3D.new()
	room_one_cabinet_light.name = "RoomOne_CabinetInteriorLight"
	room_one_cabinet_light.position = Vector3(3.55, 2.48, -3.58)
	room_one_cabinet_light.light_color = Color("#dce6f2")
	room_one_cabinet_light.light_energy = 1.35
	room_one_cabinet_light.omni_range = 3.2
	room_one_cabinet_light.omni_attenuation = 1.25
	room_one_cabinet_light.shadow_enabled = false
	room_one_cabinet_light.visible = false
	room_root.add_child(room_one_cabinet_light)
	var hidden_key := Label3D.new()
	hidden_key.name = "RoomOne_FinalKey"
	hidden_key.text = "NWA  /  KEY"
	hidden_key.position = Vector3(-2.0, 0.68, -0.48)
	hidden_key.scale = Vector3(0.12, 0.12, 0.12)
	hidden_key.font_size = 22
	hidden_key.pixel_size = 0.009
	hidden_key.modulate = Color("#e2e6ec")
	hidden_key.outline_size = 5
	hidden_key.outline_modulate = Color("#20252c")
	hidden_key.visible = false
	room_root.add_child(hidden_key)

	var final_key_visual := Node3D.new()
	final_key_visual.name = "RoomOne_FinalKeyVisual"
	final_key_visual.position = Vector3(-2.0, 0.68, -0.48)
	final_key_visual.scale = Vector3(0.12, 0.12, 0.12)
	final_key_visual.visible = false
	room_root.add_child(final_key_visual)
	room_one_final_key_light = OmniLight3D.new()
	room_one_final_key_light.name = "RoomOne_FinalKeyHighlight"
	room_one_final_key_light.position = Vector3(-2.0, 0.92, -0.48)
	room_one_final_key_light.light_color = Color("#dce6f2")
	room_one_final_key_light.light_energy = 0.0
	room_one_final_key_light.omni_range = 1.6
	room_one_final_key_light.omni_attenuation = 1.5
	room_one_final_key_light.shadow_enabled = false
	room_root.add_child(room_one_final_key_light)
	var final_key_metal := StandardMaterial3D.new()
	final_key_metal.albedo_color = Color("#cbd3df")
	final_key_metal.metallic = 0.92
	final_key_metal.roughness = 0.2
	var final_key_dark := StandardMaterial3D.new()
	final_key_dark.albedo_color = Color("#343d4b")
	final_key_dark.metallic = 0.78
	final_key_dark.roughness = 0.27
	var key_ring_mesh := TorusMesh.new()
	key_ring_mesh.inner_radius = 0.105
	key_ring_mesh.outer_radius = 0.16
	key_ring_mesh.rings = 24
	key_ring_mesh.ring_segments = 12
	var key_ring := MeshInstance3D.new()
	key_ring.name = "KeyRing"
	key_ring.mesh = key_ring_mesh
	key_ring.position = Vector3(-0.23, 0.025, 0)
	key_ring.material_override = final_key_metal
	final_key_visual.add_child(key_ring)
	var key_shaft := MeshInstance3D.new()
	key_shaft.name = "KeyShaft"
	var key_shaft_mesh := BoxMesh.new()
	key_shaft_mesh.size = Vector3(0.48, 0.055, 0.075)
	key_shaft.mesh = key_shaft_mesh
	key_shaft.position = Vector3(0.075, 0.025, 0)
	key_shaft.material_override = final_key_metal
	final_key_visual.add_child(key_shaft)
	var key_tooth_one := MeshInstance3D.new()
	key_tooth_one.name = "KeyToothOne"
	var key_tooth_mesh := BoxMesh.new()
	key_tooth_mesh.size = Vector3(0.075, 0.055, 0.13)
	key_tooth_one.mesh = key_tooth_mesh
	key_tooth_one.position = Vector3(0.22, 0.025, 0.075)
	key_tooth_one.material_override = final_key_metal
	final_key_visual.add_child(key_tooth_one)
	var key_tooth_two := MeshInstance3D.new()
	key_tooth_two.name = "KeyToothTwo"
	var key_tooth_two_mesh := BoxMesh.new()
	key_tooth_two_mesh.size = Vector3(0.075, 0.055, 0.105)
	key_tooth_two.mesh = key_tooth_two_mesh
	key_tooth_two.position = Vector3(0.055, 0.025, -0.065)
	key_tooth_two.material_override = final_key_metal
	final_key_visual.add_child(key_tooth_two)
	var key_head_detail := MeshInstance3D.new()
	key_head_detail.name = "KeyHeadDetail"
	var key_head_mesh := CylinderMesh.new()
	key_head_mesh.top_radius = 0.07
	key_head_mesh.bottom_radius = 0.07
	key_head_mesh.height = 0.018
	key_head_detail.mesh = key_head_mesh
	key_head_detail.position = Vector3(-0.23, 0.055, 0)
	key_head_detail.material_override = final_key_dark
	final_key_visual.add_child(key_head_detail)

	_add_interaction_zone("DeskInteraction", "المكتب والأدراج", Vector3(-2.0, 1.35, -1.35), Vector3(3.5, 1.4, 1.0))
	_add_interaction_zone("ClockInteraction", "الساعة", Vector3(0.0, 3.9, 8.35), Vector3(1.8, 1.1, 0.7))
	_add_interaction_zone("FrameInteraction1", "الإطار 1", Vector3(-3.6, 2.8, 8.35), Vector3(1.7, 1.25, 0.55))
	_add_interaction_zone("FrameInteraction2", "الإطار 2", Vector3(0.0, 2.8, 8.35), Vector3(1.7, 1.25, 0.55))
	_add_interaction_zone("FrameInteraction3", "الإطار 3", Vector3(3.6, 2.8, 8.35), Vector3(1.7, 1.25, 0.55))
	_add_interaction_zone("CabinetInteraction", "الخزانة", Vector3(3.55, 1.4, -2.65), Vector3(2.0, 2.9, 1.0))
	_add_interaction_zone("FinalKeyInteraction", "مفتاح الخروج", Vector3(-2.0, 0.78, -0.48), Vector3(1.0, 0.75, 0.8))
	var final_key_zone := room_root.get_node_or_null("FinalKeyInteraction") as Area3D
	if is_instance_valid(final_key_zone):
		final_key_zone.monitorable = false

func _add_interaction_zone(zone_name: String, display_name: String, zone_position: Vector3, zone_size: Vector3) -> void:
	var area := Area3D.new()
	area.name = zone_name
	area.position = zone_position
	area.set_meta("interaction_name", display_name)
	area.collision_layer = 1
	area.collision_mask = 0
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = zone_size
	collision.shape = shape
	area.add_child(collision)
	room_root.add_child(area)

func _create_number_keypad() -> void:
	keypad_input = ""
	keypad_solved = false
	keypad_visual = null
	if room_number % 7 != 0:
		return
	keypad_code = str(room_number * 11 + 7)
	keypad_visual = MeshInstance3D.new()
	keypad_visual.name = "NumberKeypad"
	var keypad_mesh := BoxMesh.new()
	keypad_mesh.size = Vector3(0.55, 0.8, 0.16)
	keypad_visual.mesh = keypad_mesh
	keypad_visual.position = keypad_position
	var keypad_material := StandardMaterial3D.new()
	keypad_material.albedo_color = Color("#596574")
	keypad_material.metallic = 0.65
	keypad_material.emission_enabled = true
	keypad_material.emission = Color("#34495e")
	keypad_visual.material_override = keypad_material
	room_root.add_child(keypad_visual)
	var clue := Label3D.new()
	clue.name = "KeypadClue"
	clue.text = "CODE = ROOM x 11 + 7"
	clue.position = Vector3(-4.7, 2.0, -5.8)
	clue.font_size = 30
	clue.pixel_size = 0.008
	clue.modulate = Color("#e0e5ec")
	clue.outline_size = 5
	clue.outline_modulate = Color("#20252c")
	room_root.add_child(clue)

func _create_sequence_puzzle() -> void:
	sequence_positions.clear()
	sequence_visuals.clear()
	sequence_order.clear()
	sequence_progress = 0
	if room_number % 10 != 0:
		return

	# Give each sequence room its own repeatable order.
	var order_rng := RandomNumberGenerator.new()
	order_rng.seed = int(room_number * 7919 + 104729)
	var generated_order: Array[int] = [1, 2, 3, 4]
	for order_index in range(generated_order.size() - 1, 0, -1):
		var swap_index := order_rng.randi_range(0, order_index)
		var held_value := generated_order[order_index]
		generated_order[order_index] = generated_order[swap_index]
		generated_order[swap_index] = held_value
	sequence_order = generated_order

	var spots := [Vector3(-3.0, 0.18, 1.0), Vector3(-1.0, 0.18, 1.0), Vector3(1.0, 0.18, 1.0), Vector3(3.0, 0.18, 1.0)]
	for i in range(spots.size()):
		var spot: Vector3 = spots[i]
		sequence_positions.append(spot)
		var pad := MeshInstance3D.new()
		pad.name = "SequencePad_%d" % (i + 1)
		var pad_mesh := BoxMesh.new()
		pad_mesh.size = Vector3(1.25, 0.18, 1.25)
		pad.mesh = pad_mesh
		pad.position = spot
		var pad_material := StandardMaterial3D.new()
		pad_material.albedo_color = Color("#596574")
		pad_material.metallic = 0.35
		pad.material_override = pad_material
		room_root.add_child(pad)
		sequence_visuals.append(pad)
		var number_label := Label3D.new()
		number_label.text = str(i + 1)
		number_label.position = spot + Vector3(0.0, 0.35, 0.0)
		number_label.font_size = 64
		number_label.pixel_size = 0.012
		number_label.modulate = Color("#f0f2f5")
		room_root.add_child(number_label)
	var clue := Label3D.new()
	clue.name = "SequenceClue"
	var order_parts := PackedStringArray()
	for order_value in sequence_order:
		order_parts.append(str(order_value))
	clue.text = "ORDER: " + "  -  ".join(order_parts)
	clue.position = Vector3(0.0, 2.6, 2.8)
	clue.font_size = 38
	clue.pixel_size = 0.01
	clue.modulate = Color("#e0e5ec")
	clue.outline_size = 6
	clue.outline_modulate = Color("#20252c")
	room_root.add_child(clue)

func _create_room_switches() -> void:
	switch_positions.clear()
	switch_visuals.clear()
	activated_switches.clear()
	if room_number % 5 != 0:
		return
	var spots := [Vector3(-4.2, 1.0, -3.0), Vector3(4.2, 1.0, 0.0), Vector3(0.0, 1.0, 6.5)]
	for i in range(spots.size()):
		var spot: Vector3 = spots[i]
		switch_positions.append(spot)
		activated_switches.append(false)
		var switch := MeshInstance3D.new()
		switch.name = "PuzzleSwitch_%d" % (i + 1)
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.5, 0.7, 0.18)
		switch.mesh = mesh
		switch.position = spot
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#697583")
		mat.emission_enabled = true
		mat.emission = Color("#34495e")
		switch.material_override = mat
		room_root.add_child(switch)
		switch_visuals.append(switch)

func _add_block(block_name: String, block_position: Vector3, block_size: Vector3, color: Color, solid: bool = true) -> void:
	if solid:
		var body := StaticBody3D.new()
		body.name = block_name
		body.position = block_position
		var mesh_instance := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = block_size
		mesh_instance.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_configure_surface_finish(material, block_name)
		mesh_instance.material_override = material
		body.add_child(mesh_instance)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = block_size
		collision.shape = shape
		body.add_child(collision)
		room_root.add_child(body)
	else:
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.name = block_name
		mesh_instance.position = block_position
		var mesh := BoxMesh.new()
		mesh.size = block_size
		mesh_instance.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_configure_surface_finish(material, block_name)
		mesh_instance.material_override = material
		room_root.add_child(mesh_instance)

func _configure_surface_finish(material: StandardMaterial3D, block_name: String) -> void:
	# Subtle material response adds surface definition without changing room colors or geometry.
	var surface_name := block_name.to_lower()
	material.metallic = 0.04
	material.roughness = 0.72
	if surface_name.contains("floor") or surface_name.contains("wall") or surface_name.contains("ceiling"):
		material.roughness = 0.9
	elif surface_name.contains("desk") or surface_name.contains("drawer") or surface_name.contains("cabinet") or surface_name.contains("chair") or surface_name.contains("table"):
		material.roughness = 0.66
	elif surface_name.contains("metal") or surface_name.contains("trim") or surface_name.contains("hinge") or surface_name.contains("handle") or surface_name.contains("lock"):
		material.metallic = 0.58
		material.roughness = 0.34

func _create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.set("mouse_sensitivity", mouse_sensitivity_value)
	player.set("camera_fov", camera_fov_value)
	player.set("camera_shake_strength", camera_shake_value)
	player.position = Vector3(0, 0.05, 5.0)
	add_child(player)

func _create_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(24, 20)
	panel.custom_minimum_size = Vector2(250, 64)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.04, 0.05, 0.88)
	style.border_color = Color("#737d89")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)

	room_label = Label.new()
	room_label.text = "NWA  •  ROOM  %02d / 100" % room_number
	room_label.add_theme_color_override("font_color", Color("#f0f2f5"))
	room_label.add_theme_font_size_override("font_size", 19)
	panel.add_child(room_label)

	progress_label = Label.new()
	progress_label.name = "CompletedRoomsLabel"
	progress_label.position = Vector2(26, 88)
	progress_label.add_theme_color_override("font_color", Color("#aeb8c4"))
	progress_label.add_theme_font_size_override("font_size", 14)
	layer.add_child(progress_label)
	_update_progress_label()

	card_status_label = Label.new()
	card_status_label.anchor_left = 1.0
	card_status_label.anchor_right = 1.0
	card_status_label.offset_left = -270
	card_status_label.offset_top = 24
	card_status_label.offset_right = -24
	card_status_label.offset_bottom = 60
	card_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	card_status_label.text = "بطاقة الدخول: غير موجودة"
	card_status_label.add_theme_color_override("font_color", Color("#c5d0dc"))
	card_status_label.add_theme_font_size_override("font_size", 17)
	layer.add_child(card_status_label)

	hint_label = Label.new()
	hint_label.anchor_left = 0.5
	hint_label.anchor_top = 1.0
	hint_label.anchor_right = 0.5
	hint_label.anchor_bottom = 1.0
	hint_label.offset_left = -260
	hint_label.offset_top = -76
	hint_label.offset_right = 260
	hint_label.offset_bottom = -36
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.text = "W A S D  للحركة     •     E  للتفاعل"
	hint_label.add_theme_color_override("font_color", Color("#e2e6ec"))
	hint_label.add_theme_font_size_override("font_size", 17)
	layer.add_child(hint_label)

	message_label = Label.new()
	message_label.anchor_left = 0.5
	message_label.anchor_top = 0.5
	message_label.anchor_right = 0.5
	message_label.anchor_bottom = 0.5
	message_label.offset_left = -250
	message_label.offset_top = -70
	message_label.offset_right = 250
	message_label.offset_bottom = -35
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_color_override("font_color", Color("#ffffff"))
	message_label.add_theme_font_size_override("font_size", 24)
	layer.add_child(message_label)

	var crosshair := Label.new()
	crosshair.name = "InteractionCrosshair"
	crosshair.text = "+"
	crosshair.anchor_left = 0.5
	crosshair.anchor_top = 0.5
	crosshair.anchor_right = 0.5
	crosshair.anchor_bottom = 0.5
	crosshair.offset_left = -8
	crosshair.offset_top = -15
	crosshair.offset_right = 8
	crosshair.offset_bottom = 15
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crosshair.add_theme_color_override("font_color", Color("#e2e6ec"))
	crosshair.add_theme_font_size_override("font_size", 22)
	layer.add_child(crosshair)

	var target_label := Label.new()
	target_label.name = "InteractionTargetLabel"
	target_label.anchor_left = 0.5
	target_label.anchor_top = 0.5
	target_label.anchor_right = 0.5
	target_label.anchor_bottom = 0.5
	target_label.offset_left = -160
	target_label.offset_top = 22
	target_label.offset_right = 160
	target_label.offset_bottom = 48
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_label.add_theme_color_override("font_color", Color("#e2e6ec"))
	target_label.add_theme_font_size_override("font_size", 16)
	layer.add_child(target_label)

	transition_fade = ColorRect.new()
	transition_fade.name = "RoomTransitionFade"
	transition_fade.color = Color(0, 0, 0, 0)
	transition_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transition_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	transition_fade.z_index = 100
	layer.add_child(transition_fade)

	completion_overlay = Control.new()
	completion_overlay.name = "CompletionOverlay"
	completion_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	completion_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	completion_overlay.visible = false
	completion_overlay.z_index = 110
	layer.add_child(completion_overlay)

	var completion_backdrop := ColorRect.new()
	completion_backdrop.color = Color(0.008, 0.01, 0.014, 0.94)
	completion_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	completion_overlay.add_child(completion_backdrop)

	var completion_center := CenterContainer.new()
	completion_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	completion_overlay.add_child(completion_center)

	var completion_panel := PanelContainer.new()
	completion_panel.custom_minimum_size = Vector2(460, 300)
	var completion_style := StyleBoxFlat.new()
	completion_style.bg_color = Color(0.035, 0.04, 0.05, 0.99)
	completion_style.border_color = Color("#737d89")
	completion_style.set_border_width_all(2)
	completion_style.set_corner_radius_all(14)
	completion_style.content_margin_left = 32
	completion_style.content_margin_right = 32
	completion_style.content_margin_top = 30
	completion_style.content_margin_bottom = 30
	completion_panel.add_theme_stylebox_override("panel", completion_style)
	completion_center.add_child(completion_panel)

	var completion_content := VBoxContainer.new()
	completion_content.alignment = BoxContainer.ALIGNMENT_CENTER
	completion_content.add_theme_constant_override("separation", 18)
	completion_panel.add_child(completion_content)

	var completion_title := Label.new()
	completion_title.text = "NWA  •  100 ROOMS"
	completion_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	completion_title.add_theme_color_override("font_color", Color("#ffffff"))
	completion_title.add_theme_font_size_override("font_size", 30)
	completion_content.add_child(completion_title)

	var completion_message := Label.new()
	completion_message.text = "أحسنت! لقد أكملت جميع الغرف المئة."
	completion_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	completion_message.add_theme_color_override("font_color", Color("#d5dce5"))
	completion_message.add_theme_font_size_override("font_size", 19)
	completion_content.add_child(completion_message)

	var completion_progress := Label.new()
	completion_progress.text = "100 / 100 غرفة مكتملة"
	completion_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	completion_progress.add_theme_color_override("font_color", Color("#aeb8c4"))
	completion_progress.add_theme_font_size_override("font_size", 16)
	completion_content.add_child(completion_progress)

	completion_time_label = Label.new()
	completion_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	completion_time_label.add_theme_color_override("font_color", Color("#d5dce5"))
	completion_time_label.add_theme_font_size_override("font_size", 17)
	completion_content.add_child(completion_time_label)

	var completion_exit_button := Button.new()
	completion_exit_button.text = "إنهاء اللعبة"
	completion_exit_button.custom_minimum_size = Vector2(0, 44)
	completion_exit_button.focus_mode = Control.FOCUS_ALL
	completion_exit_button.pressed.connect(func() -> void: get_tree().quit())
	completion_content.add_child(completion_exit_button)

	pause_overlay = Control.new()
	pause_overlay.name = "PauseOverlay"
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_overlay.visible = false
	pause_overlay.z_index = 120
	pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(pause_overlay)

	var pause_backdrop := ColorRect.new()
	pause_backdrop.color = Color(0.008, 0.01, 0.014, 0.92)
	pause_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.add_child(pause_backdrop)

	var pause_center := CenterContainer.new()
	pause_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.add_child(pause_center)

	var pause_panel := PanelContainer.new()
	var pause_viewport_size := get_viewport_rect().size
	pause_panel.custom_minimum_size = Vector2(
		minf(440.0, maxf(300.0, pause_viewport_size.x - 32.0)),
		minf(620.0, maxf(280.0, pause_viewport_size.y - 32.0))
	)
	var pause_style := StyleBoxFlat.new()
	pause_style.bg_color = Color(0.035, 0.04, 0.05, 0.98)
	pause_style.border_color = Color("#737d89")
	pause_style.set_border_width_all(2)
	pause_style.set_corner_radius_all(12)
	pause_style.content_margin_left = 28
	pause_style.content_margin_right = 28
	pause_style.content_margin_top = 24
	pause_style.content_margin_bottom = 24
	pause_panel.add_theme_stylebox_override("panel", pause_style)
	pause_center.add_child(pause_panel)

	var pause_scroll := ScrollContainer.new()
	pause_scroll.name = "PauseSettingsScroll"
	pause_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pause_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pause_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pause_panel.add_child(pause_scroll)

	var pause_content := VBoxContainer.new()
	pause_content.alignment = BoxContainer.ALIGNMENT_CENTER
	pause_content.add_theme_constant_override("separation", 18)
	pause_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pause_scroll.add_child(pause_content)

	var pause_title := Label.new()
	pause_title.text = "PAUSED"
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_title.add_theme_color_override("font_color", Color("#ffffff"))
	pause_title.add_theme_font_size_override("font_size", 30)
	pause_content.add_child(pause_title)

	var pause_hint := Label.new()
	pause_hint.text = "اللعبة متوقفة مؤقتاً"
	pause_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_hint.add_theme_color_override("font_color", Color("#b8c2ce"))
	pause_hint.add_theme_font_size_override("font_size", 17)
	pause_content.add_child(pause_hint)

	var sensitivity_title := Label.new()
	sensitivity_title.text = "حساسية الماوس"
	sensitivity_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sensitivity_title.add_theme_color_override("font_color", Color("#e2e6ec"))
	sensitivity_title.add_theme_font_size_override("font_size", 16)
	pause_content.add_child(sensitivity_title)

	var sensitivity_slider := HSlider.new()
	sensitivity_slider.name = "MouseSensitivitySlider"
	sensitivity_slider.min_value = 0.0008
	sensitivity_slider.max_value = 0.005
	sensitivity_slider.step = 0.0001
	sensitivity_slider.value = mouse_sensitivity_value
	sensitivity_slider.custom_minimum_size = Vector2(320, 24)
	sensitivity_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sensitivity_slider.value_changed.connect(_on_mouse_sensitivity_changed)
	pause_content.add_child(sensitivity_slider)

	sensitivity_value_label = Label.new()
	sensitivity_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sensitivity_value_label.add_theme_color_override("font_color", Color("#aeb8c4"))
	sensitivity_value_label.add_theme_font_size_override("font_size", 13)
	sensitivity_value_label.text = "القيمة: %.4f" % mouse_sensitivity_value
	pause_content.add_child(sensitivity_value_label)

	var fov_title := Label.new()
	fov_title.text = "مجال الرؤية (FOV)"
	fov_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fov_title.add_theme_color_override("font_color", Color("#e2e6ec"))
	fov_title.add_theme_font_size_override("font_size", 16)
	pause_content.add_child(fov_title)

	var fov_slider := HSlider.new()
	fov_slider.name = "CameraFOVSlider"
	fov_slider.min_value = 60.0
	fov_slider.max_value = 100.0
	fov_slider.step = 1.0
	fov_slider.value = camera_fov_value
	fov_slider.custom_minimum_size = Vector2(320, 24)
	fov_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fov_slider.value_changed.connect(_on_camera_fov_changed)
	pause_content.add_child(fov_slider)

	camera_fov_value_label = Label.new()
	camera_fov_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camera_fov_value_label.add_theme_color_override("font_color", Color("#aeb8c4"))
	camera_fov_value_label.add_theme_font_size_override("font_size", 13)
	camera_fov_value_label.text = "مجال الرؤية: %d°" % roundi(camera_fov_value)
	pause_content.add_child(camera_fov_value_label)

	var shake_title := Label.new()
	shake_title.text = "اهتزاز الكاميرا أثناء الحركة"
	shake_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shake_title.add_theme_color_override("font_color", Color("#e2e6ec"))
	shake_title.add_theme_font_size_override("font_size", 16)
	pause_content.add_child(shake_title)

	var shake_slider := HSlider.new()
	shake_slider.name = "CameraShakeSlider"
	shake_slider.min_value = 0.0
	shake_slider.max_value = 1.0
	shake_slider.step = 0.05
	shake_slider.value = camera_shake_value
	shake_slider.custom_minimum_size = Vector2(320, 24)
	shake_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_slider.value_changed.connect(_on_camera_shake_changed)
	pause_content.add_child(shake_slider)

	camera_shake_value_label = Label.new()
	camera_shake_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camera_shake_value_label.add_theme_color_override("font_color", Color("#aeb8c4"))
	camera_shake_value_label.add_theme_font_size_override("font_size", 13)
	camera_shake_value_label.text = _camera_shake_description()
	pause_content.add_child(camera_shake_value_label)

	var fog_title := Label.new()
	fog_title.text = "كثافة الضباب الجوي"
	fog_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fog_title.add_theme_color_override("font_color", Color("#e2e6ec"))
	fog_title.add_theme_font_size_override("font_size", 16)
	pause_content.add_child(fog_title)

	var fog_slider := HSlider.new()
	fog_slider.name = "AtmosphereFogSlider"
	fog_slider.min_value = 0.0
	fog_slider.max_value = 0.025
	fog_slider.step = 0.0005
	fog_slider.value = atmosphere_fog_value
	fog_slider.custom_minimum_size = Vector2(320, 24)
	fog_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fog_slider.value_changed.connect(_on_atmosphere_fog_changed)
	pause_content.add_child(fog_slider)

	atmosphere_fog_value_label = Label.new()
	atmosphere_fog_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	atmosphere_fog_value_label.add_theme_color_override("font_color", Color("#aeb8c4"))
	atmosphere_fog_value_label.add_theme_font_size_override("font_size", 13)
	atmosphere_fog_value_label.text = _atmosphere_fog_description()
	pause_content.add_child(atmosphere_fog_value_label)

	var brightness_title := Label.new()
	brightness_title.text = "سطوع الصورة"
	brightness_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brightness_title.add_theme_color_override("font_color", Color("#e2e6ec"))
	brightness_title.add_theme_font_size_override("font_size", 16)
	pause_content.add_child(brightness_title)

	var brightness_slider := HSlider.new()
	brightness_slider.name = "ScreenBrightnessSlider"
	brightness_slider.min_value = 0.5
	brightness_slider.max_value = 1.5
	brightness_slider.step = 0.05
	brightness_slider.value = screen_brightness_value
	brightness_slider.custom_minimum_size = Vector2(320, 24)
	brightness_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brightness_slider.value_changed.connect(_on_screen_brightness_changed)
	pause_content.add_child(brightness_slider)

	screen_brightness_value_label = Label.new()
	screen_brightness_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen_brightness_value_label.add_theme_color_override("font_color", Color("#aeb8c4"))
	screen_brightness_value_label.add_theme_font_size_override("font_size", 13)
	screen_brightness_value_label.text = _screen_brightness_description()
	pause_content.add_child(screen_brightness_value_label)

	var antialiasing_title := Label.new()
	antialiasing_title.text = "نعومة حواف المجسمات"
	antialiasing_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	antialiasing_title.add_theme_color_override("font_color", Color("#e2e6ec"))
	antialiasing_title.add_theme_font_size_override("font_size", 16)
	pause_content.add_child(antialiasing_title)

	var antialiasing_option := OptionButton.new()
	antialiasing_option.name = "AntialiasingQualityOption"
	antialiasing_option.add_item("إيقاف • أداء أعلى", 0)
	antialiasing_option.add_item("متوسطة • 2x", 1)
	antialiasing_option.add_item("عالية • 4x", 2)
	antialiasing_option.select(antialiasing_quality)
	antialiasing_option.custom_minimum_size = Vector2(320, 36)
	antialiasing_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	antialiasing_option.item_selected.connect(_on_antialiasing_quality_selected)
	pause_content.add_child(antialiasing_option)

	antialiasing_quality_label = Label.new()
	antialiasing_quality_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	antialiasing_quality_label.add_theme_color_override("font_color", Color("#aeb8c4"))
	antialiasing_quality_label.add_theme_font_size_override("font_size", 12)
	antialiasing_quality_label.text = _antialiasing_quality_description()
	pause_content.add_child(antialiasing_quality_label)

	var lighting_title := Label.new()
	lighting_title.text = "جودة الإضاءة المحيطية"
	lighting_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lighting_title.add_theme_color_override("font_color", Color("#e2e6ec"))
	lighting_title.add_theme_font_size_override("font_size", 16)
	pause_content.add_child(lighting_title)

	var lighting_option := OptionButton.new()
	lighting_option.name = "LightingQualityOption"
	lighting_option.add_item("منخفضة • أداء أعلى", 0)
	lighting_option.add_item("متوسطة • متوازنة", 1)
	lighting_option.add_item("عالية • إضاءة أغنى", 2)
	lighting_option.select(lighting_quality)
	lighting_option.custom_minimum_size = Vector2(320, 36)
	lighting_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lighting_option.item_selected.connect(_on_lighting_quality_selected)
	pause_content.add_child(lighting_option)

	lighting_quality_label = Label.new()
	lighting_quality_label.name = "LightingQualityDescription"
	lighting_quality_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lighting_quality_label.add_theme_color_override("font_color", Color("#aeb8c4"))
	lighting_quality_label.add_theme_font_size_override("font_size", 12)
	lighting_quality_label.text = _lighting_quality_description()
	pause_content.add_child(lighting_quality_label)

	var volume_title := Label.new()
	volume_title.text = "مستوى الصوت العام"
	volume_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	volume_title.add_theme_color_override("font_color", Color("#e2e6ec"))
	volume_title.add_theme_font_size_override("font_size", 16)
	pause_content.add_child(volume_title)

	var volume_slider := HSlider.new()
	volume_slider.name = "MasterVolumeSlider"
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.01
	volume_slider.value = audio_volume_value
	volume_slider.custom_minimum_size = Vector2(320, 24)
	volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume_slider.value_changed.connect(_on_master_volume_changed)
	pause_content.add_child(volume_slider)

	var graphics_title := Label.new()
	graphics_title.text = "جودة الرسومات"
	graphics_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	graphics_title.add_theme_color_override("font_color", Color("#e2e6ec"))
	graphics_title.add_theme_font_size_override("font_size", 16)
	pause_content.add_child(graphics_title)

	var graphics_quality_option := OptionButton.new()
	graphics_quality_option.name = "GraphicsQualityOption"
	graphics_quality_option.add_item("منخفضة • بدون ظلال", 0)
	graphics_quality_option.add_item("متوسطة • ظلال ناعمة", 1)
	graphics_quality_option.add_item("عالية • ظلال أوضح", 2)
	graphics_quality_option.select(graphics_quality)
	graphics_quality_option.custom_minimum_size = Vector2(320, 36)
	graphics_quality_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graphics_quality_option.item_selected.connect(_on_graphics_quality_selected)
	pause_content.add_child(graphics_quality_option)

	graphics_quality_label = Label.new()
	graphics_quality_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	graphics_quality_label.add_theme_color_override("font_color", Color("#aeb8c4"))
	graphics_quality_label.add_theme_font_size_override("font_size", 12)
	graphics_quality_label.text = _graphics_quality_description()
	pause_content.add_child(graphics_quality_label)

	var resolution_title := Label.new()
	resolution_title.text = "دقة العرض"
	resolution_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	resolution_title.add_theme_color_override("font_color", Color("#e2e6ec"))
	resolution_title.add_theme_font_size_override("font_size", 16)
	pause_content.add_child(resolution_title)

	var resolution_option := OptionButton.new()
	resolution_option.name = "ResolutionOption"
	resolution_option.add_item("1280 × 720", 0)
	resolution_option.add_item("1600 × 900", 1)
	resolution_option.add_item("1920 × 1080", 2)
	resolution_option.select(resolution_index)
	resolution_option.custom_minimum_size = Vector2(320, 36)
	resolution_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resolution_option.item_selected.connect(_on_resolution_selected)
	pause_content.add_child(resolution_option)

	resolution_label = Label.new()
	resolution_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	resolution_label.add_theme_color_override("font_color", Color("#aeb8c4"))
	resolution_label.add_theme_font_size_override("font_size", 12)
	resolution_label.text = _resolution_description()
	pause_content.add_child(resolution_label)

	var display_mode_title := Label.new()
	display_mode_title.text = "وضع الشاشة"
	display_mode_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	display_mode_title.add_theme_color_override("font_color", Color("#e2e6ec"))
	display_mode_title.add_theme_font_size_override("font_size", 16)
	pause_content.add_child(display_mode_title)

	var display_mode_option := OptionButton.new()
	display_mode_option.name = "DisplayModeOption"
	display_mode_option.add_item("وضع النافذة", 0)
	display_mode_option.add_item("ملء الشاشة", 1)
	display_mode_option.select(display_mode_index)
	display_mode_option.custom_minimum_size = Vector2(320, 36)
	display_mode_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	display_mode_option.item_selected.connect(_on_display_mode_selected)
	pause_content.add_child(display_mode_option)

	display_mode_label = Label.new()
	display_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	display_mode_label.add_theme_color_override("font_color", Color("#aeb8c4"))
	display_mode_label.add_theme_font_size_override("font_size", 12)
	display_mode_label.text = _display_mode_description()
	pause_content.add_child(display_mode_label)

	var fps_title := Label.new()
	fps_title.text = "حدّ معدل الإطارات (FPS)"
	fps_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fps_title.add_theme_color_override("font_color", Color("#e2e6ec"))
	fps_title.add_theme_font_size_override("font_size", 16)
	pause_content.add_child(fps_title)

	var fps_option := OptionButton.new()
	fps_option.name = "FPSLimitOption"
	fps_option.add_item("30 FPS", 0)
	fps_option.add_item("60 FPS", 1)
	fps_option.add_item("90 FPS", 2)
	fps_option.add_item("120 FPS", 3)
	fps_option.add_item("144 FPS", 4)
	fps_option.add_item("بدون حدّ", 5)
	fps_option.select(fps_limit_index)
	fps_option.custom_minimum_size = Vector2(320, 36)
	fps_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fps_option.item_selected.connect(_on_fps_limit_selected)
	pause_content.add_child(fps_option)

	fps_limit_label = Label.new()
	fps_limit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fps_limit_label.add_theme_color_override("font_color", Color("#aeb8c4"))
	fps_limit_label.add_theme_font_size_override("font_size", 12)
	fps_limit_label.text = _fps_limit_description()
	pause_content.add_child(fps_limit_label)

	var effects_title := Label.new()
	effects_title.text = "جودة المؤثرات البصرية"
	effects_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	effects_title.add_theme_color_override("font_color", Color("#e2e6ec"))
	effects_title.add_theme_font_size_override("font_size", 16)
	pause_content.add_child(effects_title)

	var effects_option := OptionButton.new()
	effects_option.name = "EffectsQualityOption"
	effects_option.add_item("منخفضة • مؤثرات أقل", 0)
	effects_option.add_item("متوسطة • متوازنة", 1)
	effects_option.add_item("عالية • مؤثرات كاملة", 2)
	effects_option.select(effects_quality)
	effects_option.custom_minimum_size = Vector2(320, 36)
	effects_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	effects_option.item_selected.connect(_on_effects_quality_selected)
	pause_content.add_child(effects_option)

	effects_quality_label = Label.new()
	effects_quality_label.name = "EffectsQualityDescription"
	effects_quality_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	effects_quality_label.add_theme_color_override("font_color", Color("#aeb8c4"))
	effects_quality_label.add_theme_font_size_override("font_size", 12)
	effects_quality_label.text = _effects_quality_description()
	pause_content.add_child(effects_quality_label)

	audio_mute_button = Button.new()
	audio_mute_button.name = "AudioMuteButton"
	audio_mute_button.custom_minimum_size = Vector2(0, 38)
	audio_mute_button.focus_mode = Control.FOCUS_ALL
	audio_mute_button.pressed.connect(_toggle_audio_mute)
	pause_content.add_child(audio_mute_button)
	_update_audio_mute_button()

	audio_volume_value_label = Label.new()
	audio_volume_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	audio_volume_value_label.add_theme_color_override("font_color", Color("#aeb8c4"))
	audio_volume_value_label.add_theme_font_size_override("font_size", 13)
	audio_volume_value_label.text = "مستوى الصوت: %d%%" % roundi(audio_volume_value * 100.0)
	pause_content.add_child(audio_volume_value_label)

	var resume_button := Button.new()
	resume_button.text = "متابعة اللعب  •  ESC"
	resume_button.custom_minimum_size = Vector2(0, 46)
	resume_button.focus_mode = Control.FOCUS_ALL
	resume_button.pressed.connect(_resume_game)
	pause_content.add_child(resume_button)

	var completion_backdrop := ColorRect.new()
	completion_backdrop.color = Color(0.008, 0.01, 0.014, 0.94)
	completion_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	completion_overlay.add_child(completion_backdrop)

	var completion_center := CenterContainer.new()
	completion_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	completion_overlay.add_child(completion_center)

	var completion_panel := PanelContainer.new()
	completion_panel.custom_minimum_size = Vector2(520, 300)
	var completion_style := StyleBoxFlat.new()
	completion_style.bg_color = Color(0.035, 0.04, 0.05, 0.98)
	completion_style.border_color = Color("#8b98a8")
	completion_style.set_border_width_all(2)
	completion_style.set_corner_radius_all(14)
	completion_style.content_margin_left = 34
	completion_style.content_margin_right = 34
	completion_style.content_margin_top = 28
	completion_style.content_margin_bottom = 28
	completion_panel.add_theme_stylebox_override("panel", completion_style)
	completion_center.add_child(completion_panel)

	var completion_content := VBoxContainer.new()
	completion_content.alignment = BoxContainer.ALIGNMENT_CENTER
	completion_content.add_theme_constant_override("separation", 16)
	completion_panel.add_child(completion_content)

	var completion_brand := Label.new()
	completion_brand.text = "NWA  •  100 ROOMS"
	completion_brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	completion_brand.add_theme_color_override("font_color", Color("#aeb8c4"))
	completion_brand.add_theme_font_size_override("font_size", 19)
	completion_content.add_child(completion_brand)

	var completion_title := Label.new()
	completion_title.text = "اكتملت الغرف المئة"
	completion_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	completion_title.add_theme_color_override("font_color", Color("#ffffff"))
	completion_title.add_theme_font_size_override("font_size", 34)
	completion_content.add_child(completion_title)

	var completion_subtitle := Label.new()
	completion_subtitle.text = "لقد أنهيت التحدي بالكامل"
	completion_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	completion_subtitle.add_theme_color_override("font_color", Color("#c5ced8"))
	completion_subtitle.add_theme_font_size_override("font_size", 19)
	completion_content.add_child(completion_subtitle)

	var completion_progress := Label.new()
	completion_progress.text = "100 / 100 ROOMS"
	completion_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	completion_progress.add_theme_color_override("font_color", Color("#e1e7ee"))
	completion_progress.add_theme_font_size_override("font_size", 23)
	completion_content.add_child(completion_progress)

	var completion_footer := Label.new()
	completion_footer.text = "تم حفظ إنجازك تلقائياً"
	completion_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	completion_footer.add_theme_color_override("font_color", Color("#8e9aa8"))
	completion_footer.add_theme_font_size_override("font_size", 15)
	completion_content.add_child(completion_footer)

func _update_progress_label() -> void:
	if is_instance_valid(progress_label):
		progress_label.text = "ROOMS CLEARED  •  %d / 100" % completed_rooms.size()

func _lighting_quality_description() -> String:
	match lighting_quality:
		0:
			return "إضاءة محيطية أخف لتقليل الحمل"
		1:
			return "إضاءة متوازنة للمشهد"
		_:
			return "إضاءة محيطية أقوى وتفاصيل أوضح"

func _on_lighting_quality_selected(index: int) -> void:
	lighting_quality = clampi(index, 0, 2)
	_apply_lighting_quality()
	if is_instance_valid(lighting_quality_label):
		lighting_quality_label.text = _lighting_quality_description()
	_save_progress()

func _apply_lighting_quality() -> void:
	if not is_instance_valid(room_environment):
		return
	match lighting_quality:
		0:
			room_environment.ambient_light_energy = 0.22
		1:
			room_environment.ambient_light_energy = 0.35
		_:
			room_environment.ambient_light_energy = 0.48

func _antialiasing_quality_description() -> String:
	match antialiasing_quality:
		0:
			return "مكافحة التعرج متوقفة لتقليل استهلاك الجهاز"
		1:
			return "تنعيم متوسط للحواف"
		_:
			return "تنعيم أعلى للحواف مع استهلاك أكبر"

func _on_antialiasing_quality_selected(index: int) -> void:
	antialiasing_quality = clampi(index, 0, 2)
	_apply_antialiasing_quality()
	if is_instance_valid(antialiasing_quality_label):
		antialiasing_quality_label.text = _antialiasing_quality_description()
	_save_progress()

func _apply_antialiasing_quality() -> void:
	var viewport := get_viewport()
	if not is_instance_valid(viewport):
		return
	match antialiasing_quality:
		0:
			viewport.msaa_3d = Viewport.MSAA_DISABLED
		1:
			viewport.msaa_3d = Viewport.MSAA_2X
		_:
			viewport.msaa_3d = Viewport.MSAA_4X

func _screen_brightness_description() -> String:
	return "سطوع الصورة: %d%%" % roundi(screen_brightness_value * 100.0)

func _on_screen_brightness_changed(value: float) -> void:
	screen_brightness_value = clampf(value, 0.5, 1.5)
	_apply_screen_brightness()
	if is_instance_valid(screen_brightness_value_label):
		screen_brightness_value_label.text = _screen_brightness_description()
	_save_progress()

func _apply_screen_brightness() -> void:
	if not is_instance_valid(room_environment):
		return
	room_environment.adjustment_enabled = true
	room_environment.adjustment_brightness = screen_brightness_value

func _atmosphere_fog_description() -> String:
	if atmosphere_fog_value <= 0.0001:
		return "الضباب: متوقف"
	return "كثافة الضباب: %.3f" % atmosphere_fog_value

func _on_atmosphere_fog_changed(value: float) -> void:
	atmosphere_fog_value = clampf(value, 0.0, 0.025)
	_apply_atmosphere_fog()
	if is_instance_valid(atmosphere_fog_value_label):
		atmosphere_fog_value_label.text = _atmosphere_fog_description()
	_save_progress()

func _apply_atmosphere_fog() -> void:
	if not is_instance_valid(room_environment):
		return
	room_environment.fog_enabled = atmosphere_fog_value > 0.0001
	room_environment.fog_density = atmosphere_fog_value

func _camera_shake_description() -> String:
	if camera_shake_value <= 0.01:
		return "اهتزاز الكاميرا: متوقف"
	return "قوة الاهتزاز: %d%%" % roundi(camera_shake_value * 100.0)

func _on_camera_shake_changed(value: float) -> void:
	camera_shake_value = clampf(value, 0.0, 1.0)
	if is_instance_valid(player):
		player.set("camera_shake_strength", camera_shake_value)
	if is_instance_valid(camera_shake_value_label):
		camera_shake_value_label.text = _camera_shake_description()
	_save_progress()

func _on_camera_fov_changed(value: float) -> void:
	camera_fov_value = clampf(value, 60.0, 100.0)
	if is_instance_valid(player):
		var camera := player.get_node_or_null("Camera3D") as Camera3D
		if is_instance_valid(camera):
			camera.fov = camera_fov_value
	if is_instance_valid(camera_fov_value_label):
		camera_fov_value_label.text = "مجال الرؤية: %d°" % roundi(camera_fov_value)
	_save_progress()

func _on_mouse_sensitivity_changed(value: float) -> void:
	mouse_sensitivity_value = clampf(value, 0.0008, 0.005)
	if is_instance_valid(player):
		player.set("mouse_sensitivity", mouse_sensitivity_value)
	if is_instance_valid(sensitivity_value_label):
		sensitivity_value_label.text = "القيمة: %.4f" % mouse_sensitivity_value
	_save_progress()

func _get_selected_resolution() -> Vector2i:
	match resolution_index:
		1:
			return Vector2i(1600, 900)
		2:
			return Vector2i(1920, 1080)
		_:
			return Vector2i(1280, 720)

func _resolution_description() -> String:
	var selected := _get_selected_resolution()
	if display_mode_index == 1:
		return "الدقة المحفوظة للنافذة: %d × %d" % [selected.x, selected.y]
	return "حجم النافذة: %d × %d" % [selected.x, selected.y]

func _display_mode_description() -> String:
	return "ملء الشاشة" if display_mode_index == 1 else "تشغيل داخل نافذة"

func _apply_display_resolution() -> void:
	var target_size := _get_selected_resolution()
	var screen_size := DisplayServer.screen_get_size()
	var safe_size := Vector2i(maxi(800, screen_size.x - 80), maxi(600, screen_size.y - 120))
	target_size.x = mini(target_size.x, safe_size.x)
	target_size.y = mini(target_size.y, safe_size.y)
	DisplayServer.window_set_size(target_size)
	var screen := DisplayServer.window_get_current_screen()
	var centered_position := DisplayServer.screen_get_position(screen) + (screen_size - target_size) / 2
	DisplayServer.window_set_position(centered_position)

func _on_resolution_selected(index: int) -> void:
	resolution_index = clampi(index, 0, 2)
	if display_mode_index == 0:
		_apply_display_resolution()
	if is_instance_valid(resolution_label):
		resolution_label.text = _resolution_description()
	_save_progress()

func _on_display_mode_selected(index: int) -> void:
	display_mode_index = clampi(index, 0, 1)
	_apply_display_mode()
	if is_instance_valid(display_mode_label):
		display_mode_label.text = _display_mode_description()
	if is_instance_valid(resolution_label):
		resolution_label.text = _resolution_description()
	_save_progress()

func _fps_limit_value() -> int:
	match fps_limit_index:
		0: return 30
		1: return 60
		2: return 90
		3: return 120
		4: return 144
		_: return 0

func _fps_limit_description() -> String:
	var limit := _fps_limit_value()
	return "معدل الإطارات: بدون حدّ" if limit == 0 else "الحد الأقصى: %d إطار/ثانية" % limit

func _on_fps_limit_selected(index: int) -> void:
	fps_limit_index = clampi(index, 0, 5)
	_apply_fps_limit()
	if is_instance_valid(fps_limit_label):
		fps_limit_label.text = _fps_limit_description()
	_save_progress()

func _apply_fps_limit() -> void:
	Engine.max_fps = _fps_limit_value()

func _effects_quality_description() -> String:
	match effects_quality:
		0:
			return "إيقاف الغبار لتخفيف الحمل على الجهاز"
		1:
			return "كمية متوازنة من الغبار مع حركة هادئة"
		_:
			return "غبار أكثر وانتشار أوسع وظهور أطول"

func _on_effects_quality_selected(index: int) -> void:
	effects_quality = clampi(index, 0, 2)
	if is_instance_valid(effects_quality_label):
		effects_quality_label.text = _effects_quality_description()
	_save_progress()

func _apply_display_mode() -> void:
	if display_mode_index == 1:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		_apply_display_resolution()

func _graphics_quality_description() -> String:
	match graphics_quality:
		0:
			return "إيقاف الظلال لتقليل استهلاك الجهاز"
		1:
			return "ظلال ناعمة ومتوازنة مع أداء مستقر"
		_:
			return "ظلال أكثر وضوحاً وتفاصيل أدق عند ملامسة الأسطح"

func _on_graphics_quality_selected(index: int) -> void:
	graphics_quality = clampi(index, 0, 2)
	_apply_graphics_quality()
	if is_instance_valid(graphics_quality_label):
		graphics_quality_label.text = _graphics_quality_description()
	_save_progress()

func _apply_graphics_quality() -> void:
	if not is_instance_valid(main_directional_light):
		return
	main_directional_light.shadow_enabled = graphics_quality > 0
	if graphics_quality == 0:
		main_directional_light.shadow_blur = 0.0
		main_directional_light.shadow_bias = 0.06
		main_directional_light.shadow_normal_bias = 1.0
	elif graphics_quality == 1:
		main_directional_light.shadow_blur = 0.35
		main_directional_light.shadow_bias = 0.045
		main_directional_light.shadow_normal_bias = 0.85
	else:
		main_directional_light.shadow_blur = 0.12
		main_directional_light.shadow_bias = 0.03
		main_directional_light.shadow_normal_bias = 0.7

func _on_master_volume_changed(value: float) -> void:
	audio_volume_value = clampf(value, 0.0, 1.0)
	if not audio_muted:
		AudioServer.set_bus_volume_linear(0, audio_volume_value)
	if is_instance_valid(audio_volume_value_label):
		audio_volume_value_label.text = "مستوى الصوت: %d%%" % roundi(audio_volume_value * 100.0)
	_save_progress()

func _toggle_audio_mute() -> void:
	audio_muted = not audio_muted
	AudioServer.set_bus_volume_linear(0, 0.0 if audio_muted else audio_volume_value)
	_update_audio_mute_button()
	_save_progress()

func _update_audio_mute_button() -> void:
	if is_instance_valid(audio_mute_button):
		audio_mute_button.text = "إلغاء كتم الصوت" if audio_muted else "كتم الصوت"

func _pause_game() -> void:
	if game_completed or game_paused or not is_instance_valid(pause_overlay):
		return
	game_paused = true
	pause_overlay.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var initial_pause_focus := pause_overlay.find_child("MouseSensitivitySlider", true, false) as Control
	if is_instance_valid(initial_pause_focus):
		initial_pause_focus.call_deferred("grab_focus")

func _resume_game() -> void:
	if not game_paused:
		return
	game_paused = false
	if is_instance_valid(pause_overlay):
		pause_overlay.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _format_play_time(total_seconds: float) -> String:
	var whole_seconds := maxi(0, int(floor(total_seconds)))
	var hours := whole_seconds / 3600
	var minutes := (whole_seconds % 3600) / 60
	var seconds := whole_seconds % 60
	return "%02d:%02d:%02d" % [hours, minutes, seconds]

func _show_completion_screen() -> void:
	if is_instance_valid(completion_time_label):
		completion_time_label.text = "وقت إكمال اللعبة: %s" % _format_play_time(completion_time_seconds)
	if is_instance_valid(completion_overlay):
		completion_overlay.visible = true
	if is_instance_valid(message_label):
		message_label.text = ""

func _is_near_room_one_code_lock() -> bool:
	if not is_instance_valid(player):
		return false
	return player.global_position.distance_to(Vector3(-1.65, 1.0, -0.9)) < 2.0

func _play_key_pickup_hud_pulse() -> void:
	if not is_instance_valid(card_status_label):
		return
	card_status_label.pivot_offset = card_status_label.size * 0.5
	card_status_label.scale = Vector2.ONE
	var pulse := create_tween()
	pulse.set_trans(Tween.TRANS_SINE)
	pulse.set_ease(Tween.EASE_OUT)
	pulse.tween_property(card_status_label, "scale", Vector2(1.12, 1.12), 0.12)
	pulse.tween_property(card_status_label, "scale", Vector2.ONE, 0.28)

func _play_room_one_key_sound(is_collecting: bool) -> void:
	if not is_instance_valid(room_root):
		return
	var sample_rate := 22050
	var duration := 0.38
	var sample_count := int(sample_rate * duration)
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	var first_frequency := 740.0 if is_collecting else 520.0
	var second_frequency := 490.0 if is_collecting else 880.0
	for i in range(sample_count):
		var time := float(i) / float(sample_rate)
		var progress := time / duration
		var envelope := pow(1.0 - progress, 2.2)
		var blend := clamp(progress * 2.4, 0.0, 1.0)
		var frequency := lerp(first_frequency, second_frequency, blend)
		var tone := sin(TAU * frequency * time) * 0.72
		tone += sin(TAU * frequency * 2.0 * time) * 0.18
		var sample_value := int(clamp(tone * envelope * 0.16, -1.0, 1.0) * 32767.0)
		pcm.encode_s16(i * 2, sample_value)
	var sound_stream := AudioStreamWAV.new()
	sound_stream.format = AudioStreamWAV.FORMAT_16_BITS
	sound_stream.mix_rate = sample_rate
	sound_stream.stereo = false
	sound_stream.data = pcm
	var sound_player := AudioStreamPlayer3D.new()
	sound_player.name = "RoomOneKeySound"
	sound_player.stream = sound_stream
	sound_player.position = Vector3(-2.0, 0.72, -0.48)
	sound_player.unit_size = 3.0
	sound_player.max_distance = 14.0
	sound_player.volume_db = -5.0
	room_root.add_child(sound_player)
	sound_player.finished.connect(sound_player.queue_free)
	sound_player.play()

func _process(_delta: float) -> void:
	if not game_paused and not game_completed:
		elapsed_play_seconds += _delta
		playtime_autosave_seconds += _delta
		if playtime_autosave_seconds >= 10.0:
			playtime_autosave_seconds = 0.0
			_save_progress()
	if get_tree().paused or room_transition_in_progress:
		return
	if not is_instance_valid(player) or not is_instance_valid(door_body):
		return
	if room_number == 1 and not room_one_final_key_found:
		var floating_key := room_root.get_node_or_null("RoomOne_FinalKeyVisual") as Node3D if is_instance_valid(room_root) else null
		if is_instance_valid(floating_key) and floating_key.visible:
			floating_key.rotate_y(_delta * 1.15)
	var look_target := player.get_look_target() if player.has_method("get_look_target") else null
	var crosshair := get_node_or_null("HUD/InteractionCrosshair") as Label
	var target_label := get_node_or_null("HUD/InteractionTargetLabel") as Label
	if is_instance_valid(crosshair):
		crosshair.modulate = Color("#a9d6b5") if look_target != null else Color("#e2e6ec")
	if is_instance_valid(target_label):
		var target_name := ""
		if look_target is Area3D and look_target.has_meta("interaction_name"):
			target_name = str(look_target.get_meta("interaction_name"))
		if target_name == "مفتاح الخروج":
			target_label.text = "E  •  اضغط لالتقاط مفتاح الخروج"
		else:
			target_label.text = "E  •  " + target_name if target_name != "" else ""
	if room_number == 1 and room_one_paper_inspected and room_one_clock_checked and room_one_frame_checked and room_one_cabinet_token_found and not room_one_code_solved:
		if _is_near_room_one_code_lock():
			hint_label.text = "أدخل رمز القفل: " + room_one_code_input + "  ثم Enter — Backspace للتصحيح"
		else:
			hint_label.text = "اقترب من قفل الدرج الثاني لإدخال الرمز"
	elif room_number == 1 and not has_keycard:
		hint_label.text = "استكشف المكتب والساعة واللوحات والخزانة"
	elif not has_keycard and player.global_position.distance_to(keycard_position) < 2.2:
		hint_label.text = "اضغط E لالتقاط بطاقة الدخول"
	elif has_keycard and keypad_visual != null and not keypad_solved and player.global_position.distance_to(keypad_position) < 2.5:
		hint_label.text = "أدخل الرمز على لوحة الأرقام ثم اضغط Enter: " + keypad_input
	elif has_keycard and sequence_positions.size() > 0 and sequence_progress < sequence_order.size():
		var near_pad := false
		for spot in sequence_positions:
			if player.global_position.distance_to(spot) < 2.0:
				near_pad = true
				break
		if near_pad:
			hint_label.text = "اضغط E لاختيار الرقم"
		else:
			var sequence_hint_parts := PackedStringArray()
			for order_value in sequence_order:
				sequence_hint_parts.append(str(order_value))
			hint_label.text = "رتّب الأرقام: " + " ثم ".join(sequence_hint_parts)
	elif has_keycard and switch_positions.size() > 0 and activated_switches.has(false):
		var near_switch := false
		for i in range(switch_positions.size()):
			if not activated_switches[i] and player.global_position.distance_to(switch_positions[i]) < 2.0:
				near_switch = true
				break
		hint_label.text = "اضغط E لتفعيل المفتاح" if near_switch else "فعّل المفاتيح الثلاثة لفتح الباب"
	elif player.global_position.distance_to(door_body.global_position) < 4.5:
		hint_label.text = "اضغط E لفتح الباب والانتقال للغرفة التالية" if has_keycard else "الباب مغلق — ابحث عن بطاقة الدخول أولاً"
	else:
		hint_label.text = "W A S D  للحركة     •     الماوس  للنظر"

func _get_key_digit(event: InputEventKey) -> String:
	# Logical keycodes cover normal typing and numpad with NumLock enabled.
	if event.keycode >= KEY_0 and event.keycode <= KEY_9:
		return str(event.keycode - KEY_0)
	if event.keycode >= KEY_KP_0 and event.keycode <= KEY_KP_9:
		return str(event.keycode - KEY_KP_0)
	# Physical keycodes also identify numpad digits when NumLock is disabled.
	if event.physical_keycode >= KEY_0 and event.physical_keycode <= KEY_9:
		return str(event.physical_keycode - KEY_0)
	if event.physical_keycode >= KEY_KP_0 and event.physical_keycode <= KEY_KP_9:
		return str(event.physical_keycode - KEY_KP_0)
	return ""


func _unhandled_input(event: InputEvent) -> void:
	# Keep interactions and pause from interrupting the room handoff.
	if room_transition_in_progress:
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if game_paused:
			_resume_game()
		else:
			_pause_game()
		get_viewport().set_input_as_handled()
		return
	if game_paused or game_completed or exit_door_opening:
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and not event.echo:
		if room_number == 1 and _is_near_room_one_code_lock() and room_one_paper_inspected and room_one_clock_checked and room_one_frame_checked and room_one_cabinet_token_found and not room_one_code_solved:
			var room_one_digit := _get_key_digit(event)
			if room_one_digit != "" and room_one_code_input.length() < 4:
				room_one_code_input += room_one_digit
				_save_progress()
				if is_instance_valid(room_one_code_display):
					room_one_code_display.text = "LOCK  /  " + room_one_code_input + "_"
				message_label.text = "رمز الدرج الثاني: " + room_one_code_input
			elif event.keycode == KEY_BACKSPACE:
				room_one_code_input = room_one_code_input.left(-1)
				_save_progress()
				if is_instance_valid(room_one_code_display):
					room_one_code_display.text = "LOCK  /  " + (room_one_code_input if room_one_code_input != "" else "----")
				message_label.text = "رمز الدرج الثاني: " + room_one_code_input
			elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				if room_one_code_input == room_one_drawer_code:
					room_one_code_solved = true
					if is_instance_valid(room_one_code_display):
						room_one_code_display.text = "UNLOCKED"
						room_one_code_display.modulate = Color("#a9d6b5")
					message_label.text = "الرمز صحيح! اضغط E لفتح الدرج الثاني."
				else:
					if is_instance_valid(room_one_code_display):
						room_one_code_display.text = "TRY AGAIN"
					message_label.text = "الرمز غير صحيح — راجع الورقة والساعة."
				room_one_code_input = ""
				_save_progress()
				if not room_one_code_solved and is_instance_valid(room_one_code_display) and room_one_code_display.text == "TRY AGAIN":
					room_one_code_display.text = "LOCK  /  ----"
			elif event.keycode == KEY_E:
				_interact_room_one(_get_look_interaction_name())
		elif event.keycode == KEY_E:
			if room_number == 1:
				_interact_room_one(_get_look_interaction_name())
			else:
				_try_open_door()
		elif has_keycard and keypad_visual != null and not keypad_solved and is_instance_valid(player) and player.global_position.distance_to(keypad_position) < 2.5:
			var keypad_digit := _get_key_digit(event)
			if keypad_digit != "" and keypad_input.length() < 4:
				keypad_input += keypad_digit
				_save_progress()
				message_label.text = "الرمز: " + keypad_input
			elif event.keycode == KEY_BACKSPACE:
				keypad_input = keypad_input.left(-1)
				_save_progress()
				message_label.text = "الرمز: " + keypad_input
			elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				if keypad_input == keypad_code:
					keypad_solved = true
					var solved_material := StandardMaterial3D.new()
					solved_material.albedo_color = Color("#a9d6b5")
					solved_material.emission_enabled = true
					solved_material.emission = Color("#5b9b70")
					keypad_visual.material_override = solved_material
					message_label.text = "رمز صحيح — تم فتح القفل"
				else:
					message_label.text = "رمز غير صحيح — حاول مجدداً"
				keypad_input = ""
				_save_progress()
				var keypad_message := message_label.text
				await get_tree().create_timer(1.0).timeout
				# Keep a newer interaction or keypad message visible.
				if message_label.text == keypad_message:
					message_label.text = ""

func _get_look_interaction_name() -> String:
	if not is_instance_valid(player) or not player.has_method("get_look_target"):
		return ""
	var target := player.get_look_target()
	if target is Area3D and target.has_meta("interaction_name"):
		return str(target.get_meta("interaction_name"))
	return ""

func _interact_room_one(target_name: String = "") -> void:
	if not is_instance_valid(player):
		return
	var p := player.global_position
	if target_name == "المكتب والأدراج":
		if not room_one_note_seen:
			room_one_note_seen = true
			_save_progress()
			message_label.text = "وجدت أول دليل على المكتب. افحص الأدراج والساعة."
		elif not room_one_first_drawer_open:
			room_one_first_drawer_open = true
			room_one_drawer_one_open = true
			_save_progress()
			var slip := room_root.get_node_or_null("RoomOne_DrawerSlip") as Label3D
			if is_instance_valid(slip):
				slip.visible = true
			if is_instance_valid(room_one_drawer_one):
				if is_instance_valid(room_one_drawer_one_tween):
					room_one_drawer_one_tween.kill()
				room_one_drawer_one_tween = create_tween()
				room_one_drawer_one_tween.set_trans(Tween.TRANS_CUBIC)
				room_one_drawer_one_tween.set_ease(Tween.EASE_OUT)
				room_one_drawer_one_tween.tween_property(room_one_drawer_one, "position:z", -0.28, 0.38)
				room_one_drawer_one_tween.set_trans(Tween.TRANS_SINE)
				room_one_drawer_one_tween.tween_property(room_one_drawer_one, "position:z", -0.35, 0.12)
			message_label.text = "فُتح الدرج الأول — افحص ما بداخله."
		elif room_one_drawer_one_open and not room_one_paper_inspected:
			room_one_paper_inspected = true
			_save_progress()
			var slip := room_root.get_node_or_null("RoomOne_DrawerSlip") as Label3D
			if is_instance_valid(slip):
				slip.text = "FOLDED NOTE  /  ROOM 01"
			var camera := player.get_node_or_null("Camera3D") as Camera3D
			if is_instance_valid(camera):
				var zoom_tween := create_tween()
				zoom_tween.tween_property(camera, "fov", 38.0, 0.35)
				zoom_tween.tween_interval(1.8)
				zoom_tween.tween_property(camera, "fov", camera_fov_value, 0.45)
			message_label.text = "قرّبت الورقة وفحصت طيّاتها. لاحظت أن الساعة والإطار قد يكملان الدليل."
		elif room_one_paper_inspected and room_one_clock_checked and room_one_frame_checked and room_one_cabinet_token_found and not room_one_drawer_two_open:
			if not room_one_code_solved:
				message_label.text = "لوحة الدرج مقفلة. أدخل الوقت من الورقة والساعة: 4 أرقام ثم Enter."
			else:
				room_one_drawer_two_open = true
				_save_progress()
				if is_instance_valid(room_one_drawer_two):
					if is_instance_valid(room_one_drawer_two_tween):
						room_one_drawer_two_tween.kill()
					room_one_drawer_two_tween = create_tween()
					room_one_drawer_two_tween.set_trans(Tween.TRANS_CUBIC)
					room_one_drawer_two_tween.set_ease(Tween.EASE_OUT)
					room_one_drawer_two_tween.tween_property(room_one_drawer_two, "position:z", -0.28, 0.38)
					room_one_drawer_two_tween.set_trans(Tween.TRANS_SINE)
					room_one_drawer_two_tween.tween_property(room_one_drawer_two, "position:z", -0.35, 0.12)
				var hidden_key := room_root.get_node_or_null("RoomOne_FinalKey") as Label3D
				var key_visual := room_root.get_node_or_null("RoomOne_FinalKeyVisual") as Node3D
				if is_instance_valid(hidden_key) and is_instance_valid(key_visual):
					if is_instance_valid(room_one_key_tween):
						room_one_key_tween.kill()
					var key_rest_position := Vector3(-2.0, 0.68, -0.48)
					hidden_key.position = key_rest_position + Vector3(0, -0.14, 0)
					hidden_key.scale = Vector3(0.12, 0.12, 0.12)
					hidden_key.visible = false
					key_visual.position = key_rest_position + Vector3(0, -0.14, 0)
					key_visual.scale = Vector3(0.12, 0.12, 0.12)
					key_visual.visible = true
					if is_instance_valid(room_one_final_key_light):
						room_one_final_key_light.light_energy = 0.0
						var key_light_tween := create_tween()
						key_light_tween.set_trans(Tween.TRANS_SINE)
						key_light_tween.set_ease(Tween.EASE_OUT)
						key_light_tween.tween_property(room_one_final_key_light, "light_energy", 0.85, 0.55)
					var key_zone := room_root.get_node_or_null("FinalKeyInteraction") as Area3D
					if is_instance_valid(key_zone):
						key_zone.monitorable = true
					_play_room_one_key_sound(false)
					room_one_key_tween = create_tween()
					room_one_key_tween.set_parallel(true)
					room_one_key_tween.set_trans(Tween.TRANS_BACK)
					room_one_key_tween.set_ease(Tween.EASE_OUT)
					room_one_key_tween.tween_property(key_visual, "scale", Vector3.ONE, 0.5)
					room_one_key_tween.tween_property(key_visual, "position", key_rest_position, 0.5)
				message_label.text = "انفتح الدرج الثاني! وجدت مفتاح الخروج بداخله."
		elif target_name == "مفتاح الخروج" and room_one_drawer_two_open and not room_one_final_key_found:
			room_one_final_key_found = true
			has_keycard = true
			_save_progress()
			var key_visual := room_root.get_node_or_null("RoomOne_FinalKeyVisual") as Node3D
			var key_zone := room_root.get_node_or_null("FinalKeyInteraction") as Area3D
			if is_instance_valid(key_zone):
				key_zone.monitorable = false
			if is_instance_valid(key_visual):
				_play_room_one_key_sound(true)
				if is_instance_valid(room_one_key_tween):
					room_one_key_tween.kill()
				room_one_key_tween = create_tween()
				room_one_key_tween.set_parallel(true)
				room_one_key_tween.set_trans(Tween.TRANS_CUBIC)
				room_one_key_tween.set_ease(Tween.EASE_IN)
				room_one_key_tween.tween_property(key_visual, "scale", Vector3.ZERO, 0.3)
				room_one_key_tween.tween_property(key_visual, "position", key_visual.position + Vector3(0, 0.22, 0), 0.3)
				room_one_key_tween.chain().tween_callback(func(): key_visual.visible = false)
			if is_instance_valid(room_one_final_key_light):
				var key_light_fade := create_tween()
				key_light_fade.set_trans(Tween.TRANS_SINE)
				key_light_fade.tween_property(room_one_final_key_light, "light_energy", 0.0, 0.3)
			card_status_label.text = "مفتاح الخروج: تم الحصول عليه"
			card_status_label.add_theme_color_override("font_color", Color("#a9d6b5"))
			_play_key_pickup_hud_pulse()
			message_label.text = "حصلت على مفتاح الخروج. اتجه إلى الباب واضغط E."
		else:
			message_label.text = "فحصت الدرجين. مفتاح الخروج أصبح معك."
	elif target_name == "الساعة":
		room_one_clock_checked = true
		_save_progress()
		message_label.text = "الساعة متوقفة عند 04:20. الورقة تطلب قراءة الساعات ثم الدقائق."
	elif target_name.begins_with("الإطار "):
		var frame_number := int(target_name.get_slice(" ", 1))
		room_one_frame_checked = true
		if frame_number >= 1 and frame_number <= 3 and not room_one_checked_frames.has(frame_number):
			room_one_checked_frames.append(frame_number)
		_save_progress()
		var frame_node := room_root.get_node_or_null("RoomOne_Frame_%d" % frame_number) as MeshInstance3D
		if is_instance_valid(frame_node):
			var frame_tween := create_tween()
			frame_tween.set_trans(Tween.TRANS_QUAD)
			frame_tween.set_ease(Tween.EASE_OUT)
			frame_tween.tween_property(frame_node, "position:z", 8.48, 0.3)
		message_label.text = "فحصت الإطار %d — الدليل يؤكد أن الرمز من أربعة أرقام." % frame_number
	elif target_name == "الخزانة":
		if not (room_one_paper_inspected and room_one_clock_checked and room_one_frame_checked):
			message_label.text = "الخزانة مقفلة. أكمل أدلة الورقة والساعة والإطار أولاً."
		elif not room_one_cabinet_open:
			room_one_cabinet_open = true
			_save_progress()
			if is_instance_valid(room_one_cabinet_door) and is_instance_valid(room_one_cabinet_hinge):
				if is_instance_valid(room_one_cabinet_door_tween):
					room_one_cabinet_door_tween.kill()
				room_one_cabinet_door_tween = create_tween()
				room_one_cabinet_door_tween.set_trans(Tween.TRANS_CUBIC)
				room_one_cabinet_door_tween.set_ease(Tween.EASE_OUT)
				room_one_cabinet_door_tween.tween_property(room_one_cabinet_hinge, "rotation:y", deg_to_rad(-72.0), 0.62)
				room_one_cabinet_door_tween.set_trans(Tween.TRANS_SINE)
				room_one_cabinet_door_tween.set_ease(Tween.EASE_OUT)
				room_one_cabinet_door_tween.tween_property(room_one_cabinet_hinge, "rotation:y", deg_to_rad(-68.0), 0.14)
			if is_instance_valid(room_one_cabinet_light):
				room_one_cabinet_light.visible = true
				room_one_cabinet_light.light_energy = 0.0
				var light_tween := create_tween()
				light_tween.set_trans(Tween.TRANS_SINE)
				light_tween.set_ease(Tween.EASE_OUT)
				light_tween.tween_property(room_one_cabinet_light, "light_energy", 1.35, 0.7)
			var token := room_root.get_node_or_null("RoomOne_CabinetToken") as Label3D
			if is_instance_valid(token):
				token.visible = true
			var token_visual := room_root.get_node_or_null("RoomOne_CabinetTokenVisual") as Node3D
			if is_instance_valid(token_visual):
				if is_instance_valid(room_one_token_tween):
					room_one_token_tween.kill()
				var token_rest_position := Vector3(3.55, 1.45, -3.02)
				token_visual.position = token_rest_position + Vector3(0, -0.12, 0)
				token_visual.scale = Vector3(0.15, 0.15, 0.15)
				token_visual.visible = true
				room_one_token_tween = create_tween()
				room_one_token_tween.set_parallel(true)
				room_one_token_tween.set_trans(Tween.TRANS_BACK)
				room_one_token_tween.set_ease(Tween.EASE_OUT)
				room_one_token_tween.tween_property(token_visual, "scale", Vector3.ONE, 0.48)
				room_one_token_tween.tween_property(token_visual, "position", token_rest_position, 0.48)
			message_label.text = "انفتحت الخزانة! يوجد غرض معدني في الداخل، افحصه."
		elif not room_one_cabinet_token_found:
			room_one_cabinet_token_found = true
			_save_progress()
			var token := room_root.get_node_or_null("RoomOne_CabinetToken") as Label3D
			if is_instance_valid(token):
				token.text = "TOKEN  /  COLLECTED"
				var token_visual := room_root.get_node_or_null("RoomOne_CabinetTokenVisual") as Node3D
				if is_instance_valid(token_visual):
					if is_instance_valid(room_one_token_tween):
						room_one_token_tween.kill()
					token_visual.visible = true
					room_one_token_tween = create_tween()
					room_one_token_tween.set_parallel(true)
					room_one_token_tween.set_trans(Tween.TRANS_BACK)
					room_one_token_tween.set_ease(Tween.EASE_IN)
					room_one_token_tween.tween_property(token_visual, "scale", Vector3.ZERO, 0.32)
					room_one_token_tween.tween_property(token_visual, "position", token_visual.position + Vector3(0, 0.18, 0), 0.32)
			message_label.text = "أخذت القطعة المعدنية. عد إلى المكتب وافحص الدرج الثاني."
		else:
			message_label.text = "الخزانة فارغة الآن."
	elif p.distance_to(door_body.global_position) < 4.5:
		if room_one_final_key_found:
			message_label.text = "تم العثور على المفتاح — يجري فتح باب الغرفة التالية."
			var door_message := message_label.text
			await get_tree().create_timer(0.8).timeout
			# Cancel this delayed door action if a newer interaction replaced it.
			if message_label.text != door_message:
				return
			if not is_instance_valid(player) or room_number != 1 or not room_one_final_key_found:
				message_label.text = ""
				return
			if player.global_position.distance_to(door_body.global_position) > 4.5:
				message_label.text = ""
				return
			message_label.text = ""
			_try_open_door()
			return
		message_label.text = "الباب يحتاج مفتاح الخروج من لغز الغرفة."
	else:
		message_label.text = "اقترب من المكتب أو الساعة أو اللوحات أو الخزانة للتفاعل."
	var interaction_message := message_label.text
	await get_tree().create_timer(1.8).timeout
	# A later interaction may have replaced this message already.
	if message_label.text == interaction_message:
		message_label.text = ""

func _try_open_door() -> void:
	if not is_instance_valid(player):
		return

	if room_number == 1 and room_one_final_key_found:
		if exit_door_opening:
			return
		exit_door_opening = true
		player.set_physics_process(false)
		message_label.text = "تم فتح قفل الباب..."
		_animate_exit_handle()
		return

	if not has_keycard and player.global_position.distance_to(keycard_position) < 2.2:
		has_keycard = true
		_save_progress()
		if is_instance_valid(keycard_visual):
			keycard_visual.visible = false
		card_status_label.text = "بطاقة الدخول: تم الحصول عليها"
		card_status_label.add_theme_color_override("font_color", Color("#a9d6b5"))
		message_label.text = "تم الحصول على بطاقة الدخول"
		var timed_message := message_label.text
		await get_tree().create_timer(1.1).timeout
		if message_label.text == timed_message:
			message_label.text = ""
		return

	if has_keycard and sequence_positions.size() > 0 and sequence_progress < sequence_order.size():
		for i in range(sequence_positions.size()):
			if player.global_position.distance_to(sequence_positions[i]) < 2.0:
				if i + 1 == sequence_order[sequence_progress]:
					sequence_progress += 1
					_save_progress()
					var pad_mat := StandardMaterial3D.new()
					pad_mat.albedo_color = Color("#a9d6b5")
					pad_mat.emission_enabled = true
					pad_mat.emission = Color("#5b9b70")
					sequence_visuals[i].material_override = pad_mat
					if sequence_progress >= sequence_order.size():
						message_label.text = "اكتمل ترتيب الأرقام — أصبح الباب جاهزاً"
					else:
						message_label.text = "ترتيب صحيح %d / %d" % [sequence_progress, sequence_order.size()]
				else:
					sequence_progress = 0
					_save_progress()
					for pad in sequence_visuals:
						var reset_mat := StandardMaterial3D.new()
						reset_mat.albedo_color = Color("#596574")
						pad.material_override = reset_mat
					message_label.text = "ترتيب خاطئ — أُعيد اللغز من البداية"
				var sequence_message := message_label.text
				await get_tree().create_timer(0.9).timeout
				if message_label.text == sequence_message:
					message_label.text = ""
				return
	if has_keycard:
		for i in range(switch_positions.size()):
			if not activated_switches[i] and player.global_position.distance_to(switch_positions[i]) < 2.0:
				activated_switches[i] = true
				_save_progress()
				if i < switch_visuals.size():
					var active_mat := StandardMaterial3D.new()
					active_mat.albedo_color = Color("#a9d6b5")
					active_mat.emission_enabled = true
					active_mat.emission = Color("#5b9b70")
					active_mat.emission_energy_multiplier = 1.2
					switch_visuals[i].material_override = active_mat
				message_label.text = "تم تفعيل المفتاح %d / %d" % [i + 1, switch_positions.size()]
				var timed_message := message_label.text
				await get_tree().create_timer(0.9).timeout
				if message_label.text == timed_message:
					message_label.text = ""
				return
	if not is_instance_valid(door_body):
		return
	if player.global_position.distance_to(door_body.global_position) > 4.5:
		return
	if not has_keycard:
		message_label.text = "الباب مقفل — اعثر على بطاقة الدخول"
		var timed_message := message_label.text
		await get_tree().create_timer(1.2).timeout
		if message_label.text == timed_message:
			message_label.text = ""
		return
	if keypad_visual != null and not keypad_solved:
		message_label.text = "أكمل لغز لوحة الأرقام أولاً"
		var timed_message := message_label.text
		await get_tree().create_timer(1.2).timeout
		if message_label.text == timed_message:
			message_label.text = ""
		return
	if sequence_positions.size() > 0 and sequence_progress < sequence_order.size():
		message_label.text = "أكمل لغز ترتيب الأرقام أولاً"
		var timed_message := message_label.text
		await get_tree().create_timer(1.2).timeout
		if message_label.text == timed_message:
			message_label.text = ""
		return
	if activated_switches.has(false):
		message_label.text = "الباب يحتاج تفعيل المفاتيح الثلاثة أولاً"
		var timed_message := message_label.text
		await get_tree().create_timer(1.2).timeout
		if message_label.text == timed_message:
			message_label.text = ""
		return
	if room_number >= 100:
		if game_completed:
			return
		game_completed = true
		completion_time_seconds = elapsed_play_seconds
		if not completed_rooms.has(100):
			completed_rooms.append(100)
		_save_progress()
		_update_progress_label()
		player.velocity = Vector3.ZERO
		player.set_physics_process(false)
		_show_completion_screen()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return

	if exit_door_opening:
		return
	exit_door_opening = true
	player.set_physics_process(false)
	_animate_exit_handle()

func _play_doorway_footsteps() -> void:
	if not is_instance_valid(player):
		return
	var sample_rate := 22050
	var duration := 0.88
	var sample_count := int(sample_rate * duration)
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	var step_times := [0.04, 0.27, 0.50, 0.73]
	for i in range(sample_count):
		var time := float(i) / float(sample_rate)
		var footstep := 0.0
		for step_time in step_times:
			var local_time: float = time - float(step_time)
			if local_time >= 0.0 and local_time < 0.16:
				var envelope := exp(-local_time * 28.0)
				var thump := sin(TAU * 72.0 * local_time) * 0.65
				thump += sin(TAU * 118.0 * local_time) * 0.22
				footstep += thump * envelope
		var sample_value := int(clamp(footstep * 0.12, -1.0, 1.0) * 32767.0)
		pcm.encode_s16(i * 2, sample_value)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = pcm
	var audio := AudioStreamPlayer3D.new()
	audio.name = "DoorwayFootsteps"
	audio.stream = stream
	audio.unit_size = 3.0
	audio.max_distance = 12.0
	audio.volume_db = -7.0
	player.add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()

func _animate_exit_handle() -> void:
	# Ignore repeated interaction while the handle and door animation is already running.
	if exit_door_sequence_started:
		return
	exit_door_sequence_started = true
	if is_instance_valid(room_exit_handle_pivot):
		var handle_tween := create_tween()
		handle_tween.set_trans(Tween.TRANS_SINE)
		handle_tween.set_ease(Tween.EASE_OUT)
		handle_tween.tween_property(room_exit_handle_pivot, "rotation:z", deg_to_rad(-28.0), 0.22)
		handle_tween.tween_interval(0.12)
		handle_tween.set_ease(Tween.EASE_IN_OUT)
		handle_tween.tween_property(room_exit_handle_pivot, "rotation:z", 0.0, 0.22)
		handle_tween.tween_callback(_swing_exit_door)
	else:
		_swing_exit_door()


func _swing_exit_door() -> void:
	_play_exit_door_sound()
	_animate_exit_frame_settle()
	_emit_exit_frame_dust()
	# A tiny hinge-side shudder gives the heavy door a touch of weight as it breaks free.
	if is_instance_valid(door_body):
		var door_rest_position := door_body.position
		var door_shudder_tween := create_tween()
		door_shudder_tween.set_trans(Tween.TRANS_SINE)
		door_shudder_tween.set_ease(Tween.EASE_OUT)
		door_shudder_tween.tween_property(door_body, "position:z", door_rest_position.z + 0.012, 0.055)
		door_shudder_tween.tween_property(door_body, "position:z", door_rest_position.z - 0.006, 0.075)
		door_shudder_tween.set_ease(Tween.EASE_IN_OUT)
		door_shudder_tween.tween_property(door_body, "position:z", door_rest_position.z, 0.14)
	if is_instance_valid(room_exit_handle_pivot):
		var handle_settle_tween := create_tween()
		handle_settle_tween.set_trans(Tween.TRANS_SINE)
		handle_settle_tween.set_ease(Tween.EASE_OUT)
		handle_settle_tween.tween_property(room_exit_handle_pivot, "rotation:z", deg_to_rad(-5.0), 0.14)
		handle_settle_tween.set_ease(Tween.EASE_IN_OUT)
		handle_settle_tween.tween_property(room_exit_handle_pivot, "rotation:z", 0.0, 0.26)
	if is_instance_valid(exit_door_tween):
		exit_door_tween.kill()
	exit_door_tween = create_tween()
	exit_door_tween.set_trans(Tween.TRANS_CUBIC)
	exit_door_tween.set_ease(Tween.EASE_OUT)
	exit_door_tween.tween_property(door_body, "rotation:y", deg_to_rad(92.0), 0.95)
	exit_door_tween.set_trans(Tween.TRANS_SINE)
	exit_door_tween.set_ease(Tween.EASE_OUT)
	exit_door_tween.tween_property(door_body, "rotation:y", deg_to_rad(94.0), 0.12)
	exit_door_tween.set_ease(Tween.EASE_IN_OUT)
	exit_door_tween.tween_property(door_body, "rotation:y", deg_to_rad(92.0), 0.16)
	exit_door_tween.tween_callback(_complete_room_transition)


func _animate_exit_frame_settle() -> void:
	# A tiny lateral vibration, then a damped return to the original position.
	for frame_part in room_exit_frame_parts:
		if not is_instance_valid(frame_part):
			continue
		var base_position := frame_part.position
		var frame_tween := create_tween()
		frame_tween.set_trans(Tween.TRANS_SINE)
		frame_tween.set_ease(Tween.EASE_OUT)
		frame_tween.tween_property(frame_part, "position:x", base_position.x + 0.012, 0.045)
		frame_tween.tween_property(frame_part, "position:x", base_position.x - 0.006, 0.07)
		frame_tween.set_ease(Tween.EASE_IN_OUT)
		frame_tween.tween_property(frame_part, "position:x", base_position.x, 0.13)


func _emit_exit_frame_dust() -> void:
	_play_exit_frame_dust_sound()
	if effects_quality == 0:
		return
	# Two restrained dust puffs drift out from the lower sides of the frame.
	# Reuse the same lightweight particle resources across all room transitions.
	if not is_instance_valid(exit_frame_dust_material):
		exit_frame_dust_material = StandardMaterial3D.new()
		exit_frame_dust_material.albedo_color = Color(0.72, 0.77, 0.83, 0.34)
		exit_frame_dust_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		exit_frame_dust_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if not is_instance_valid(exit_frame_dust_mesh):
		exit_frame_dust_mesh = SphereMesh.new()
		exit_frame_dust_mesh.radius = 0.018
		exit_frame_dust_mesh.height = 0.036
		exit_frame_dust_mesh.material = exit_frame_dust_material
	for side_x in [-1.82, 1.82]:
		var dust := CPUParticles3D.new()
		dust.name = "ExitFrameDust"
		dust.amount = 10 if effects_quality == 1 else 18
		dust.lifetime = 0.58 if effects_quality == 1 else 0.82
		dust.one_shot = true
		dust.explosiveness = 0.88
		dust.direction = Vector3(0.0, 0.18, 1.0)
		dust.spread = 38.0 if effects_quality == 1 else 52.0
		dust.gravity = Vector3(0.0, -0.22, 0.0)
		dust.initial_velocity_min = 0.12 if effects_quality == 1 else 0.16
		dust.initial_velocity_max = 0.42 if effects_quality == 1 else 0.58
		dust.scale_amount_min = 0.45 if effects_quality == 1 else 0.5
		dust.scale_amount_max = 1.25 if effects_quality == 1 else 1.5
		dust.draw_pass_1 = exit_frame_dust_mesh
		dust.position = Vector3(side_x, 1.15, -8.70)
		room_root.add_child(dust)
		dust.finished.connect(dust.queue_free)
		dust.emitting = true


func _play_exit_frame_dust_sound() -> void:
	if not is_instance_valid(room_root):
		return
	# A very soft airy scrape accompanies the dust; kept separate from the main hinge sound.
	if not is_instance_valid(exit_frame_dust_audio_stream):
		var sample_rate := 22050
		var duration := 0.62
		var sample_count := int(sample_rate * duration)
		var pcm := PackedByteArray()
		pcm.resize(sample_count * 2)
		for i in range(sample_count):
			var t := float(i) / float(sample_rate)
			var envelope := exp(-t * 5.8) * clamp(t / 0.035, 0.0, 1.0)
			var airy_noise := sin(TAU * 317.0 * t) * 0.42
			airy_noise += sin(TAU * 487.0 * t + 0.7) * 0.31
			airy_noise += sin(TAU * 733.0 * t + 1.4) * 0.19
			airy_noise += sin(TAU * 109.0 * t) * 0.08
			var value := int(clamp(airy_noise * envelope * 0.055, -1.0, 1.0) * 32767.0)
			pcm.encode_s16(i * 2, value)
		exit_frame_dust_audio_stream = AudioStreamWAV.new()
		exit_frame_dust_audio_stream.format = AudioStreamWAV.FORMAT_16_BITS
		exit_frame_dust_audio_stream.mix_rate = sample_rate
		exit_frame_dust_audio_stream.stereo = false
		exit_frame_dust_audio_stream.data = pcm
	var audio := AudioStreamPlayer3D.new()
	audio.name = "ExitFrameDustSoftScrape"
	audio.stream = exit_frame_dust_audio_stream
	audio.position = Vector3(0.0, 1.25, -8.7)
	audio.unit_size = 3.0
	audio.max_distance = 12.0
	audio.volume_db = -12.0
	room_root.add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()


func _play_exit_door_sound() -> void:
	if not is_instance_valid(room_root):
		return
	if not is_instance_valid(exit_door_audio_stream):
		var sample_rate := 22050
		var duration := 1.45
		var sample_count := int(sample_rate * duration)
		var pcm := PackedByteArray()
		pcm.resize(sample_count * 2)
		for i in range(sample_count):
			var t := float(i) / float(sample_rate)
			var progress := t / 1.23
			var latch_envelope := exp(-t * 38.0)
			var latch := sin(TAU * 920.0 * t) * latch_envelope * 0.18
			var creak_start := maxf(0.0, t - 0.08)
			var creak_envelope := 0.0
			if t >= 0.08:
				creak_envelope = pow(sin(PI * clamp((t - 0.08) / 1.15, 0.0, 1.0)), 0.7)
			var scrape_frequency := 82.0 + 19.0 * sin(TAU * 1.7 * progress)
			var scrape := sin(TAU * scrape_frequency * creak_start)
			scrape += sin(TAU * scrape_frequency * 1.63 * creak_start) * 0.38
			scrape += sin(TAU * 214.0 * creak_start) * 0.12
			var noise := sin(TAU * 1371.0 * t) * sin(TAU * 37.0 * t) * 0.035
			# A restrained wooden-metallic knock lands as the door settles at its final angle.
			var impact := 0.0
			if t >= 1.20:
				var impact_time := t - 1.20
				var impact_envelope := exp(-impact_time * 34.0)
				impact = (sin(TAU * 92.0 * impact_time) * 0.20 + sin(TAU * 184.0 * impact_time) * 0.07) * impact_envelope
				impact += sin(TAU * 1180.0 * impact_time) * exp(-impact_time * 95.0) * 0.035
			var value := int(clamp(latch + scrape * creak_envelope * 0.19 + noise * creak_envelope + impact, -1.0, 1.0) * 32767.0)
			pcm.encode_s16(i * 2, value)
		exit_door_audio_stream = AudioStreamWAV.new()
		exit_door_audio_stream.format = AudioStreamWAV.FORMAT_16_BITS
		exit_door_audio_stream.mix_rate = sample_rate
		exit_door_audio_stream.stereo = false
		exit_door_audio_stream.data = pcm
	var audio := AudioStreamPlayer3D.new()
	audio.name = "ExitDoorHingeCreak"
	audio.stream = exit_door_audio_stream
	audio.position = Vector3(-2.0, 1.9, -9)
	audio.unit_size = 4.0
	audio.max_distance = 18.0
	audio.volume_db = -5.0
	room_root.add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()

func _complete_room_transition() -> void:
	if room_transition_in_progress:
		return
	if not is_instance_valid(door_body) or not is_instance_valid(transition_fade) or not is_instance_valid(player):
		return

	room_transition_in_progress = true
	# Save a safe checkpoint before the doorway handoff begins.
	# If the game closes during the animation, it resumes in the current room.
	_save_progress()
	# Move the player through the opened doorway before changing rooms.
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	_play_doorway_footsteps()
	var doorway_walk := create_tween()
	doorway_walk.set_trans(Tween.TRANS_SINE)
	doorway_walk.set_ease(Tween.EASE_IN_OUT)
	doorway_walk.tween_property(player, "global_position", Vector3(0.0, 0.05, -7.7), 0.85)
	await doorway_walk.finished

	var fade_out := create_tween()
	fade_out.set_trans(Tween.TRANS_SINE)
	fade_out.set_ease(Tween.EASE_IN_OUT)
	fade_out.tween_property(transition_fade, "color:a", 1.0, 0.42)
	await fade_out.finished

	if is_instance_valid(door_body):
		door_body.queue_free()
	if not completed_rooms.has(room_number):
		completed_rooms.append(room_number)
	_update_progress_label()
	room_number += 1
	exit_door_opening = false
	exit_door_tween = null
	_save_progress()
	message_label.text = "تم فتح الباب"
	room_label.text = "NWA  •  ROOM  %02d / 100" % room_number
	await get_tree().create_timer(0.25).timeout
	_build_room()
	# _build_room resets the flag; keep the new room locked until it is visible.
	room_transition_in_progress = true
	card_status_label.text = "بطاقة الدخول: غير موجودة"
	card_status_label.add_theme_color_override("font_color", Color("#c5d0dc"))
	_restore_current_room_state()
	player.position = Vector3(0, 0.05, 5.0)
	player.velocity = Vector3.ZERO
	message_label.text = "الغرفة %02d — ابحث عن البطاقة" % room_number

	var fade_in := create_tween()
	fade_in.set_trans(Tween.TRANS_SINE)
	fade_in.set_ease(Tween.EASE_IN_OUT)
	fade_in.tween_property(transition_fade, "color:a", 0.0, 0.55)
	await fade_in.finished
	room_transition_in_progress = false
	player.set_physics_process(true)

	var arrival_message := message_label.text
	await get_tree().create_timer(1.5).timeout
	# Do not erase a newer interaction message after the player starts exploring.
	if message_label.text == arrival_message:
		message_label.text = ""
