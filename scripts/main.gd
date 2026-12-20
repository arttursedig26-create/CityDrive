extends Node3D

const MUSIC_RATE := 22050.0
const MUSIC_NOTES := [60, 64, 67, 71, 69, 67, 64, 62]
const MUSIC_CHORDS := [[48, 55, 60], [45, 52, 57], [41, 48, 53], [43, 50, 55]]

var car: CharacterBody3D
var cam: Camera3D
var speed_label: Label
var driving := false
var inside := false
var input_state := {"gas": false, "brake": false, "left": false, "right": false, "handbrake": false}
var menu: CanvasLayer
var hud: CanvasLayer
var settings_layer: CanvasLayer
var music_player: AudioStreamPlayer
var music_playback: AudioStreamGeneratorPlayback
var music_clock := 0.0
var music_enabled := true
var music_volume := 0.55
var shadows_enabled := true
var sun_light: DirectionalLight3D
var settings := ConfigFile.new()

func _ready() -> void:
    randomize()
    _load_settings()
    _build_city()
    _build_car()
    _build_camera()
    _start_music()
    _show_loading()

func _load_settings() -> void:
    settings.load("user://citydrive_settings.cfg")
    music_enabled = bool(settings.get_value("audio", "music_enabled", true))
    music_volume = float(settings.get_value("audio", "music_volume", 0.55))
    shadows_enabled = bool(settings.get_value("graphics", "shadows", true))

func _save_settings() -> void:
    settings.set_value("audio", "music_enabled", music_enabled)
    settings.set_value("audio", "music_volume", music_volume)
    settings.set_value("graphics", "shadows", shadows_enabled)
    settings.save("user://citydrive_settings.cfg")
    if music_player:
        music_player.volume_db = linear_to_db(maxf(music_volume, 0.001))
        music_player.stream_paused = not music_enabled
    if sun_light:
        sun_light.shadow_enabled = shadows_enabled

func _start_music() -> void:
    var stream := AudioStreamGenerator.new()
    stream.mix_rate = MUSIC_RATE
    stream.buffer_length = 0.6
    music_player = AudioStreamPlayer.new()
    music_player.stream = stream
    music_player.volume_db = linear_to_db(maxf(music_volume, 0.001))
    music_player.stream_paused = not music_enabled
    add_child(music_player)
    music_player.play()
    music_playback = music_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _process(delta: float) -> void:
    if not music_player or not music_enabled or music_playback == null:
        return
    var frames := music_playback.get_frames_available()
    if frames <= 0:
        return
    var samples := PackedVector2Array()
    samples.resize(frames)
    for i in range(frames):
        var t := music_clock
        var beat := int(floor(t / 0.5))
        var note_index := beat % MUSIC_NOTES.size()
        var chord_index := int(floor(t / 2.0)) % MUSIC_CHORDS.size()
        var melody_hz := _midi_hz(MUSIC_NOTES[note_index])
        var bass_hz := _midi_hz(MUSIC_CHORDS[chord_index][0])
        var chord_hz := _midi_hz(MUSIC_CHORDS[chord_index][1])
        var beat_phase := fposmod(t, 0.5) / 0.5
        var melody_env := minf(beat_phase * 12.0, 1.0) * (1.0 - beat_phase * 0.8)
        var sample := sin(TAU * melody_hz * t) * 0.075 * melody_env
        sample += sin(TAU * bass_hz * t) * 0.045
        sample += sin(TAU * chord_hz * t) * 0.025
        samples[i] = Vector2(sample, sample)
        music_clock += 1.0 / MUSIC_RATE
    music_playback.push_buffer(samples)

func _midi_hz(note: int) -> float:
    return 440.0 * pow(2.0, (float(note) - 69.0) / 12.0)

func _build_city() -> void:
    var env_node := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color("#203c63")
    sky_mat.sky_horizon_color = Color("#e0a77e")
    sky_mat.ground_bottom_color = Color("#202b35")
    sky_mat.ground_horizon_color = Color("#69747c")
    env.sky.sky_material = sky_mat
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#aab8ca")
    env.ambient_light_energy = 0.7
    env_node.environment = env
    add_child(env_node)
    sun_light = DirectionalLight3D.new()
    sun_light.rotation_degrees = Vector3(-38, -30, 0)
    sun_light.light_energy = 1.15
    sun_light.shadow_enabled = shadows_enabled
    add_child(sun_light)
    _block(Vector3(0, -0.6, 0), Vector3(500, 1, 500), Color("#344b39"), true)
    for i in range(-4, 5):
        var p := float(i) * 55.0
        _block(Vector3(p, -0.05, 0), Vector3(12, 0.2, 500), Color("#252a30"), true)
        _block(Vector3(0, -0.05, p), Vector3(500, 0.2, 12), Color("#252a30"), true)
        for dash in range(-8, 9):
            var offset := float(dash) * 24.0
            _block(Vector3(p, 0.07, offset), Vector3(0.22, 0.025, 8.0), Color("#d9d4b8"), false)
            _block(Vector3(offset, 0.07, p), Vector3(8.0, 0.025, 0.22), Color("#d9d4b8"), false)
        for side in [-1, 1]:
            _streetlight(Vector3(p + float(side) * 8.5, 0, 0))
            _streetlight(Vector3(0, 0, p + float(side) * 8.5))
    var palette := [Color("#8b9aa5"), Color("#b5aaa0"), Color("#657985"), Color("#c0b9ad"), Color("#526575")]
    for x in range(-4, 4):
        for z in range(-4, 4):
            for bx in range(2):
                for bz in range(2):
                    var px := x * 55.0 + bx * 19.0 - 18.0
                    var pz := z * 55.0 + bz * 19.0 - 18.0
                    if absf(px) < 23.0 and absf(pz) < 23.0:
                        continue
                    var h := randf_range(12.0, 40.0)
                    var w := randf_range(10.0, 15.0)
                    var d := randf_range(10.0, 15.0)
                    _block(Vector3(px, h * 0.5, pz), Vector3(w, h, d), palette.pick_random(), true)
                    _building_roof_detail(Vector3(px, h, pz), w, d)

func _streetlight(pos: Vector3) -> void:
    _block(pos + Vector3(0, 3.2, 0), Vector3(0.18, 6.4, 0.18), Color("#333b43"), false)
    _block(pos + Vector3(0.8, 6.25, 0), Vector3(1.7, 0.12, 0.12), Color("#333b43"), false)
    var lamp := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.22
    mesh.height = 0.35
    lamp.mesh = mesh
    lamp.position = pos + Vector3(1.55, 6.2, 0)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("#ffe4a3")
    mat.emission_enabled = true
    mat.emission = Color("#ffcf78")
    mat.emission_energy_multiplier = 1.3
    lamp.material_override = mat
    add_child(lamp)

func _building_roof_detail(pos: Vector3, width: float, depth: float) -> void:
    _block(pos + Vector3(0, 0.35, 0), Vector3(width * 0.35, 0.7, depth * 0.35), Color("#3d4c58"), false)

func _block(pos: Vector3, dims: Vector3, color: Color, solid: bool) -> void:
    var mesh := BoxMesh.new()
    mesh.size = dims
    var visual := MeshInstance3D.new()
    visual.mesh = mesh
    visual.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.8
    visual.material_override = mat
    add_child(visual)
    if solid:
        var body := StaticBody3D.new()
        body.position = pos
        var shape := CollisionShape3D.new()
        var box := BoxShape3D.new()
        box.size = dims
        shape.shape = box
        body.add_child(shape)
        add_child(body)

func _build_car() -> void:
    car = CharacterBody3D.new()
    car.position = Vector3(0, 1.0, 12)
    add_child(car)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.1, 1.6, 4.2)
    collision.shape = shape
    collision.position.y = 0.8
    car.add_child(collision)
    _car_box(Vector3(0, 0.45, 0), Vector3(2.1, 0.72, 4.2), Color("#d72d3c"))
    _car_box(Vector3(0, 1.1, -0.2), Vector3(1.65, 0.72, 2.0), Color("#263d52"))
    _car_box(Vector3(0, 0.86, -2.0), Vector3(1.7, 0.28, 0.16), Color("#f4f0dc"))
    for sx in [-1, 1]:
        for sz in [-1, 1]:
            var wheel_mesh := CylinderMesh.new()
            wheel_mesh.top_radius = 0.42
            wheel_mesh.bottom_radius = 0.42
            wheel_mesh.height = 0.28
            var wheel := MeshInstance3D.new()
            wheel.mesh = wheel_mesh
            wheel.position = Vector3(float(sx) * 1.08, 0.12, float(sz) * 1.35)
            wheel.rotation.z = PI / 2
            var rubber := StandardMaterial3D.new()
            rubber.albedo_color = Color("#151719")
            wheel.material_override = rubber
            car.add_child(wheel)

func _car_box(pos: Vector3, dims: Vector3, color: Color) -> void:
    var mesh := BoxMesh.new()
    mesh.size = dims
    var item := MeshInstance3D.new()
    item.mesh = mesh
    item.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    item.material_override = mat
    car.add_child(item)

func _build_camera() -> void:
    cam = Camera3D.new()
    cam.position = Vector3(0, 6.5, 11)
    cam.fov = 72.0
    car.add_child(cam)
    cam.current = true
    cam.look_at(car.global_position + Vector3(0, 1, -9), Vector3.UP)

func _physics_process(delta: float) -> void:
    if not driving:
        return
    var forward := -car.global_transform.basis.z
    var speed := car.velocity.dot(forward)
    var accel := (24.0 if input_state.gas else 0.0) - (32.0 if input_state.brake else 0.0)
    speed += accel * delta
    if not input_state.gas and not input_state.brake:
        speed = move_toward(speed, 0.0, 3.8 * delta)
    if input_state.handbrake:
        speed = move_toward(speed, 0.0, 18.0 * delta)
    speed = clampf(speed, -13.0, 48.0)
    var steer := (1.0 if input_state.right else 0.0) - (1.0 if input_state.left else 0.0)
    car.rotation.y -= steer * clampf(absf(speed) / 9.0, 0.18, 1.0) * 1.45 * delta * signf(speed if absf(speed) > 0.2 else 1.0)
    var velocity_target := -car.global_transform.basis.z * speed
    car.velocity.x = lerpf(car.velocity.x, velocity_target.x, minf(delta * 5.0, 1.0))
    car.velocity.z = lerpf(car.velocity.z, velocity_target.z, minf(delta * 5.0, 1.0))
    car.velocity.y -= 24.0 * delta
    car.move_and_slide()
    if car.is_on_floor():
        car.velocity.y = 0
    if is_instance_valid(speed_label):
        speed_label.text = "%03d KM/H" % int(absf(speed) * 3.6)
    if inside:
        cam.position = Vector3(0, 1.5, 0.1)
        cam.rotation = Vector3.ZERO
    else:
        cam.position = cam.position.lerp(Vector3(0, 6.5, 11), delta * 4.0)
        cam.look_at(car.global_position + Vector3(0, 1, -9), Vector3.UP)

func _show_loading() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var bg := ColorRect.new()
    bg.color = Color("#090e17")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(bg)
    var title := _label(layer, "CITYDRIVE", 42, Vector2(0.5, 0.38), Vector2(-190, 0), Vector2(380, 65))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var sub := _label(layer, "OPEN WORLD  •  DRIVE YOUR WAY", 14, Vector2(0.5, 0.45), Vector2(-200, 0), Vector2(400, 35))
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var progress := ProgressBar.new()
    progress.anchor_left = 0.5
    progress.anchor_top = 0.58
    progress.position = Vector2(-135, 0)
    progress.size = Vector2(270, 10)
    progress.max_value = 100
    layer.add_child(progress)
    var tween := create_tween()
    tween.tween_property(progress, "value", 100.0, 1.5)
    tween.tween_callback(func():
        layer.queue_free()
        _show_menu()
    )

func _show_menu() -> void:
    menu = CanvasLayer.new()
    add_child(menu)
    var bg := ColorRect.new()
    bg.color = Color(0.025, 0.045, 0.075, 0.94)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu.add_child(bg)
    var title := _label(menu, "CITYDRIVE", 42, Vector2(0.5, 0.20), Vector2(-180, 0), Vector2(360, 60))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var subtitle := _label(menu, "OPEN WORLD", 16, Vector2(0.5, 0.20), Vector2(-100, 54), Vector2(200, 30))
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var hint := _label(menu, "YOUR CITY. YOUR DRIVE.", 13, Vector2(0.5, 0.31), Vector2(-150, 0), Vector2(300, 30))
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _menu_button(menu, "DRIVE", Vector2(0.5, 0.43), Vector2(-135, 0), func():
        menu.queue_free()
        driving = true
        _make_hud()
    )
    _menu_button(menu, "SETTINGS", Vector2(0.5, 0.51), Vector2(-135, 0), _show_settings)
    _menu_button(menu, "ABOUT", Vector2(0.5, 0.59), Vector2(-135, 0), func(): _popup("ABOUT CITYDRIVE", "Explore a city, take the wheel and enjoy the ride. Version 0.2.0."))
    var footer := _label(menu, "PORTRAIT EDITION  •  v0.2.0", 11, Vector2(0.5, 0.90), Vector2(-150, 0), Vector2(300, 25))
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _make_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var top := _label(hud, "CITYDRIVE", 17, Vector2(0, 0), Vector2(18, 18), Vector2(160, 30))
    top.add_theme_color_override("font_color", Color("#e7edf5"))
    speed_label = _label(hud, "000", 34, Vector2(0.5, 0), Vector2(-75, 20), Vector2(150, 45))
    speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var unit := _label(hud, "KM/H", 12, Vector2(0.5, 0), Vector2(-40, 62), Vector2(80, 20))
    unit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _anchored_button(hud, "MENU", Vector2(1, 0), Vector2(-94, 18), Vector2(78, 42), func():
        driving = false
        input_state = {"gas": false, "brake": false, "left": false, "right": false, "handbrake": false}
        hud.queue_free()
        _show_menu()
    )
    _anchored_button(hud, "CAM", Vector2(1, 0), Vector2(-94, 68), Vector2(78, 42), func(): inside = not inside)
    _anchored_button(hud, "◀", Vector2(0, 1), Vector2(20, -150), Vector2(92, 82), func(): input_state.left = true)
    _anchored_button(hud, "▶", Vector2(0, 1), Vector2(122, -150), Vector2(92, 82), func(): input_state.right = true)
    _hold_button(hud, "BRAKE", Vector2(1, 1), Vector2(-214, -150), "brake")
    _hold_button(hud, "GAS", Vector2(1, 1), Vector2(-108, -150), "gas")
    _hold_button(hud, "HANDBRAKE", Vector2(0.5, 1), Vector2(-72, -65), "handbrake", Vector2(144, 48))

func _hold_button(parent: Node, caption: String, anchor: Vector2, pos: Vector2, key: String, size: Vector2 = Vector2(92, 82)) -> void:
    var b := Button.new()
    b.text = caption
    b.anchor_left = anchor.x
    b.anchor_top = anchor.y
    b.position = pos
    b.custom_minimum_size = size
    b.add_theme_font_size_override("font_size", 15)
    parent.add_child(b)
    b.button_down.connect(func(): input_state[key] = true)
    b.button_up.connect(func(): input_state[key] = false)

func _anchored_button(parent: Node, caption: String, anchor: Vector2, pos: Vector2, size: Vector2, action: Callable) -> void:
    var b := Button.new()
    b.text = caption
    b.anchor_left = anchor.x
    b.anchor_top = anchor.y
    b.position = pos
    b.custom_minimum_size = size
    parent.add_child(b)
    b.pressed.connect(action)

func _menu_button(parent: Node, caption: String, anchor: Vector2, pos: Vector2, action: Callable) -> void:
    var b := Button.new()
    b.text = caption
    b.anchor_left = anchor.x
    b.anchor_top = anchor.y
    b.position = pos
    b.custom_minimum_size = Vector2(270, 58)
    b.add_theme_font_size_override("font_size", 19)
    parent.add_child(b)
    b.pressed.connect(action)

func _show_settings() -> void:
    if is_instance_valid(settings_layer):
        settings_layer.queue_free()
    settings_layer = CanvasLayer.new()
    add_child(settings_layer)
    var shade := ColorRect.new()
    shade.color = Color(0.01, 0.02, 0.04, 0.94)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    settings_layer.add_child(shade)
    var heading := _label(settings_layer, "SETTINGS", 30, Vector2(0.5, 0.19), Vector2(-140, 0), Vector2(280, 50))
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _label(settings_layer, "AUDIO", 16, Vector2(0.5, 0.31), Vector2(-130, 0), Vector2(260, 28))
    var music_toggle := CheckButton.new()
    music_toggle.text = "Game music"
    music_toggle.button_pressed = music_enabled
    music_toggle.anchor_left = 0.5
    music_toggle.anchor_top = 0.36
    music_toggle.position = Vector2(-125, 0)
    music_toggle.custom_minimum_size = Vector2(250, 48)
    settings_layer.add_child(music_toggle)
    music_toggle.toggled.connect(func(value: bool):
        music_enabled = value
        _save_settings()
    )
    _label(settings_layer, "Music volume", 14, Vector2(0.5, 0.45), Vector2(-125, 0), Vector2(250, 25))
    var volume := HSlider.new()
    volume.anchor_left = 0.5
    volume.anchor_top = 0.49
    volume.position = Vector2(-125, 0)
    volume.custom_minimum_size = Vector2(250, 35)
    volume.min_value = 0.0
    volume.max_value = 1.0
    volume.step = 0.05
    volume.value = music_volume
    settings_layer.add_child(volume)
    volume.value_changed.connect(func(value: float):
        music_volume = value
        _save_settings()
    )
    _label(settings_layer, "GRAPHICS", 16, Vector2(0.5, 0.57), Vector2(-130, 0), Vector2(260, 28))
    var shadow_toggle := CheckButton.new()
    shadow_toggle.text = "Dynamic shadows"
    shadow_toggle.button_pressed = shadows_enabled
    shadow_toggle.anchor_left = 0.5
    shadow_toggle.anchor_top = 0.62
    shadow_toggle.position = Vector2(-125, 0)
    shadow_toggle.custom_minimum_size = Vector2(250, 48)
    settings_layer.add_child(shadow_toggle)
    shadow_toggle.toggled.connect(func(value: bool):
        shadows_enabled = value
        _save_settings()
    )
    _menu_button(settings_layer, "BACK", Vector2(0.5, 0.75), Vector2(-135, 0), func():
        settings_layer.queue_free()
        settings_layer = null
    )

func _popup(heading: String, message: String) -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var shade := ColorRect.new()
    shade.color = Color(0, 0, 0, 0.9)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(shade)
    var title := _label(layer, heading, 25, Vector2(0.5, 0.36), Vector2(-150, 0), Vector2(300, 45))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var body := _label(layer, message, 15, Vector2(0.5, 0.44), Vector2(-145, 0), Vector2(290, 90))
    body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _menu_button(layer, "BACK", Vector2(0.5, 0.58), Vector2(-135, 0), func(): layer.queue_free())

func _label(parent: Node, value: String, font_size: int, anchor: Vector2, pos: Vector2, dims: Vector2) -> Label:
    var l := Label.new()
    l.text = value
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", Color.WHITE)
    l.anchor_left = anchor.x
    l.anchor_top = anchor.y
    l.position = pos
    l.size = dims
    parent.add_child(l)
    return l
