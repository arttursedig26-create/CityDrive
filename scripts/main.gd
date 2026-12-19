extends Node3D

var car: CharacterBody3D
var cam: Camera3D
var speed_label: Label
var driving := false
var inside := false
var input_state := {"gas": false, "brake": false, "left": false, "right": false, "handbrake": false}
var menu: CanvasLayer
var hud: CanvasLayer

func _ready() -> void:
    randomize()
    _build_city()
    _build_car()
    _build_camera()
    _show_loading()

func _build_city() -> void:
    var env_node := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color("#31577f")
    sky_mat.sky_horizon_color = Color("#c4d0d8")
    env.sky.sky_material = sky_mat
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#aab8ca")
    env_node.environment = env
    add_child(env_node)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -30, 0)
    sun.shadow_enabled = true
    add_child(sun)
    _block(Vector3(0, -0.6, 0), Vector3(500, 1, 500), Color("#344b39"), true)
    for i in range(-4, 5):
        var p := float(i) * 55.0
        _block(Vector3(p, -0.05, 0), Vector3(12, 0.2, 500), Color("#252a30"), true)
        _block(Vector3(0, -0.05, p), Vector3(500, 0.2, 12), Color("#252a30"), true)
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
                    _block(Vector3(px, h * 0.5, pz), Vector3(randf_range(10, 15), h, randf_range(10, 15)), palette.pick_random(), true)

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
    cam.position = Vector3(0, 5, 9)
    car.add_child(cam)
    cam.current = true
    cam.look_at(car.global_position + Vector3(0, 1, -8), Vector3.UP)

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
    speed_label.text = "%03d KM/H" % int(absf(speed) * 3.6)
    if inside:
        cam.position = Vector3(0, 1.5, 0.1)
        cam.rotation = Vector3.ZERO
    else:
        cam.position = cam.position.lerp(Vector3(0, 5, 9), delta * 4)
        cam.look_at(car.global_position + Vector3(0, 1, -8), Vector3.UP)

func _show_loading() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var bg := ColorRect.new()
    bg.color = Color("#090e17")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(bg)
    var title := _label(layer, "CITYDRIVE", 48, Vector2(0.5, 0.38), Vector2(-190, 0), Vector2(380, 70))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var sub := _label(layer, "OPEN WORLD  •  FREE TO EXPLORE", 16, Vector2(0.5, 0.48), Vector2(-220, 0), Vector2(440, 32))
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var progress := ProgressBar.new()
    progress.anchor_left = 0.5
    progress.anchor_top = 0.68
    progress.position = Vector2(-180, 0)
    progress.size = Vector2(360, 12)
    progress.max_value = 100
    layer.add_child(progress)
    var tween := create_tween()
    tween.tween_property(progress, "value", 100.0, 2.0)
    tween.tween_callback(func(): layer.queue_free(); _show_menu())

func _show_menu() -> void:
    menu = CanvasLayer.new()
    add_child(menu)
    var bg := ColorRect.new()
    bg.color = Color(0.02, 0.035, 0.06, 0.88)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu.add_child(bg)
    _label(menu, "CITYDRIVE", 54, Vector2(0, 0), Vector2(55, 70), Vector2(520, 80))
    _label(menu, "OPEN WORLD", 20, Vector2(0, 0), Vector2(62, 145), Vector2(300, 35))
    _menu_button(menu, "DRIVE", Vector2(62, 260), func(): menu.queue_free(); driving = true; _make_hud())
    _menu_button(menu, "SETTINGS", Vector2(62, 330), func(): _popup("SETTINGS", "Prototype settings are coming soon."))
    _menu_button(menu, "ABOUT", Vector2(62, 400), func(): _popup("ABOUT CITYDRIVE", "A mobile 3D driving prototype. Version 0.1.0"))

func _make_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    speed_label = _label(hud, "000 KM/H", 25, Vector2(1, 0), Vector2(-220, 18), Vector2(200, 40))
    speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _touch(hud, "◀", Vector2(25, -105), "left", false)
    _touch(hud, "▶", Vector2(115, -105), "right", false)
    _touch(hud, "BRAKE", Vector2(-245, -105), "brake", true)
    _touch(hud, "GAS", Vector2(-125, -105), "gas", true)
    _touch(hud, "HANDBRAKE", Vector2(-245, -180), "handbrake", true)
    _button(hud, "CAM", Vector2(-100, 18), func(): inside = not inside)
    _button(hud, "MENU", Vector2(20, 18), func(): driving = false; hud.queue_free(); _show_menu())

func _touch(parent: Node, caption: String, pos: Vector2, key: String, right_side: bool) -> void:
    var b := Button.new()
    b.text = caption
    b.custom_minimum_size = Vector2(92, 64)
    b.anchor_top = 1.0
    b.anchor_left = 1.0 if right_side else 0.0
    b.position = pos
    parent.add_child(b)
    b.button_down.connect(func(): input_state[key] = true)
    b.button_up.connect(func(): input_state[key] = false)

func _button(parent: Node, caption: String, pos: Vector2, action: Callable) -> void:
    var b := Button.new()
    b.text = caption
    b.position = pos
    b.custom_minimum_size = Vector2(76, 44)
    parent.add_child(b)
    b.pressed.connect(action)

func _menu_button(parent: Node, caption: String, pos: Vector2, action: Callable) -> void:
    var b := Button.new()
    b.text = caption
    b.position = pos
    b.custom_minimum_size = Vector2(240, 56)
    parent.add_child(b)
    b.pressed.connect(action)

func _popup(heading: String, message: String) -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var shade := ColorRect.new()
    shade.color = Color(0, 0, 0, 0.86)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(shade)
    _label(layer, heading, 30, Vector2.ZERO, Vector2(60, 220), Vector2(650, 50))
    _label(layer, message, 18, Vector2.ZERO, Vector2(60, 285), Vector2(650, 80))
    _menu_button(layer, "BACK", Vector2(60, 400), func(): layer.queue_free())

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
