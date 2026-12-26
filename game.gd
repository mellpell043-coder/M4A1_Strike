extends Node3D
# =====================================================================
#  M4A1 STRIKE — 3D шутер от первого лица. ВСЯ ИГРА В ОДНОМ ФАЙЛЕ.
#  ПК:      WASD — ходьба, Shift — бег, Мышь — обзор, ЛКМ — огонь,
#           ПКМ — прицел, R — перезарядка, Пробел — прыжок, Esc — курсор.
#  Телефон: левый джойстик — ходьба (до упора вперёд — бег),
#           правая часть экрана — обзор, кнопки ОГОНЬ / ПРИЦЕЛ / R / ПРЫЖОК.
# =====================================================================

var rng := RandomNumberGenerator.new()
var is_mobile := false

func _ready() -> void:
	is_mobile = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	rng.seed = 1337
	Snd.build()
	_setup_env()
	_build_map()
	var player := Player.new()
	player.name = "Player"
	add_child(player)
	player.global_position = Vector3(0, 1.2, 20)
	var hud := Hud.new()
	hud.player = player
	add_child(hud)

# ------------------------------------------------------------------ ГРАФИКА
func _setup_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.18, 0.32, 0.6)
	sm.sky_horizon_color = Color(0.95, 0.7, 0.5)
	sm.ground_horizon_color = Color(0.6, 0.45, 0.35)
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 0.9
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.15
	if not is_mobile:   # тяжёлые эффекты только на ПК
		env.ssao_enabled = true
		env.ssao_intensity = 2.5
		env.ssil_enabled = true
		env.ssr_enabled = true
		env.sdfgi_enabled = true
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.012
		env.volumetric_fog_albedo = Color(1, 0.85, 0.7)
	else:
		env.fog_enabled = true
		env.fog_density = 0.008
		env.fog_light_color = Color(0.9, 0.7, 0.55)
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -50, 0)
	sun.light_color = Color(1, 0.88, 0.72)
	sun.light_energy = 2.2
	sun.shadow_enabled = true
	sun.light_volumetric_fog_energy = 1.5
	add_child(sun)

func mat(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	var n := NoiseTexture2D.new()
	n.noise = FastNoiseLite.new()
	n.noise.frequency = 0.05
	n.seamless = true
	n.as_normal_map = true
	n.bump_strength = 4.0
	m.normal_enabled = true
	m.normal_texture = n
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.5, 0.5, 0.5)
	return m

func box(pos: Vector3, size: Vector3, m: Material, rot := 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(mi)
	sb.add_child(cs)
	add_child(sb)
	sb.position = pos
	sb.rotation.y = rot
	return sb

# ------------------------------------------------------------------ КАРТА
func _build_map() -> void:
	var ground := mat(Color(0.42, 0.36, 0.28), 0.95)
	var concrete := mat(Color(0.62, 0.6, 0.56), 0.85)
	var brick := mat(Color(0.55, 0.28, 0.2), 0.9)
	var crate := mat(Color(0.5, 0.36, 0.18), 0.7)
	var metal := mat(Color(0.25, 0.3, 0.32), 0.35, 0.8)
	var red := mat(Color(0.6, 0.1, 0.08), 0.5, 0.4)
	box(Vector3(0, -0.5, 0), Vector3(120, 1, 120), ground)
	for i in 4:
		var a := i * PI / 2
		box(Vector3(sin(a) * 60, 4, cos(a) * 60), Vector3(120, 10, 2), concrete, a)
	for h in [Vector3(-25, 0, -20), Vector3(25, 0, -25), Vector3(-30, 0, 25), Vector3(28, 0, 20)]:
		_house(h, brick, concrete)
	for i in 40:
		var p := Vector3(rng.randf_range(-50, 50), 0, rng.randf_range(-50, 50))
		if p.length() < 6: continue
		var s := rng.randf_range(1.0, 1.8)
		box(p + Vector3(0, s / 2, 0), Vector3(s, s, s), crate, rng.randf() * PI)
		if rng.randf() < 0.4:
			box(p + Vector3(0, s * 1.5, 0), Vector3(s * 0.8, s, s * 0.8), crate, rng.randf() * PI)
	for i in 8:
		var p := Vector3(rng.randf_range(-45, 45), 1.3, rng.randf_range(-45, 45))
		box(p, Vector3(6, 2.6, 2.4), red if i % 2 == 0 else metal, rng.randf() * PI)
	# Центральная башня с пандусом
	box(Vector3(0, 0.5, 0), Vector3(8, 1, 8), concrete)
	for x in [-3.5, 3.5]:
		box(Vector3(x, 3, 0), Vector3(1, 6, 1), metal)
	box(Vector3(0, 6, 0), Vector3(9, 0.4, 9), concrete)
	var ramp := box(Vector3(0, 3, 9.5), Vector3(3, 0.4, 13), concrete)
	ramp.rotation.x = deg_to_rad(26)
	# Мишени
	for i in 12:
		var t := Target.new()
		add_child(t)
		var a := i * TAU / 12.0
		t.position = Vector3(sin(a) * 18, 0, cos(a) * 18 - 4)
		t.look_at(Vector3(0, 0, 20), Vector3.UP)
		t.rotation.x = 0
		t.rotation.z = 0
	# Фонари
	for i in 6:
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.6, 0.3)
		l.light_energy = 3.0
		l.omni_range = 9
		l.shadow_enabled = not is_mobile
		add_child(l)
		l.position = Vector3(rng.randf_range(-40, 40), 3, rng.randf_range(-40, 40))

func _house(p: Vector3, wall: Material, roof: Material) -> void:
	var w := 12.0
	var h := 5.0
	box(p + Vector3(0, h / 2, -w / 2), Vector3(w, h, 0.5), wall)
	box(p + Vector3(-w / 2, h / 2, 0), Vector3(0.5, h, w), wall)
	box(p + Vector3(w / 2, h / 2, 0), Vector3(0.5, h, w), wall)
	box(p + Vector3(-3.75, h / 2, w / 2), Vector3(4.5, h, 0.5), wall)
	box(p + Vector3(3.75, h / 2, w / 2), Vector3(4.5, h, 0.5), wall)
	box(p + Vector3(0, h - 0.75, w / 2), Vector3(3, 1.5, 0.5), wall)
	box(p + Vector3(0, h + 0.2, 0), Vector3(w + 0.6, 0.4, w + 0.6), roof)

# =====================================================================
#  ЗВУКИ — синтезируются в коде, файлы не нужны
# =====================================================================
class Snd:
	const SR := 22050
	static var lib := {}

	static func build() -> void:
		if not lib.is_empty(): return
		var r := RandomNumberGenerator.new()
		r.seed = 7
		lib["shot"] = _wav(_shot(r))
		lib["empty"] = _wav(_click(r, 0.08, 2400, 120, 0.6))
		lib["hit"] = _wav(_click(r, 0.15, 900, 40, 0.4))
		var mo := _click(r, 0.06, 1800, 90, 0.5)
		mo.append_array(_silence(0.05))
		mo.append_array(_noise(r, 0.14, 0.2, 20, 1.0))
		lib["mag_out"] = _wav(mo)
		var mi := _noise(r, 0.07, 0.15, 5, 0.3)
		mi.append_array(_click(r, 0.12, 1200, 50, 0.6))
		mi.append_array(_click(r, 0.08, 2600, 80, 0.5))
		lib["mag_in"] = _wav(mi)
		var b := _click(r, 0.07, 1500, 70, 0.5)
		b.append_array(_noise(r, 0.11, 0.3, 10, 0.4))
		b.append_array(_click(r, 0.12, 900, 45, 0.5))
		lib["bolt"] = _wav(b)
		lib["shell"] = _wav(_shell(r))
		lib["step"] = _wav(_noise(r, 0.18, 0.06, 30, 1.0))

	static func _silence(d: float) -> PackedFloat32Array:
		var a := PackedFloat32Array()
		a.resize(int(SR * d))
		a.fill(0.0)
		return a

	static func _click(r: RandomNumberGenerator, d: float, f: float, decay: float, nz: float) -> PackedFloat32Array:
		var a := PackedFloat32Array()
		for i in int(SR * d):
			var t := float(i) / SR
			a.append((sin(TAU * f * t) * (1.0 - nz) + r.randf_range(-1, 1) * nz) * exp(-t * decay))
		return a

	static func _noise(r: RandomNumberGenerator, d: float, lpk: float, decay: float, amp: float) -> PackedFloat32Array:
		var a := PackedFloat32Array()
		var s := 0.0
		for i in int(SR * d):
			var t := float(i) / SR
			s += lpk * 2.0 * (r.randf_range(-1, 1) - s)
			a.append(s * exp(-t * decay) * amp)
		return a

	static func _shot(r: RandomNumberGenerator) -> PackedFloat32Array:
		var a := PackedFloat32Array()
		var s := 0.0
		for i in int(SR * 0.6):
			var t := float(i) / SR
			s += 0.6 * (r.randf_range(-1, 1) * exp(-t * 14.0) - s)
			var v := s + 0.8 * sin(TAU * 70 * t) * exp(-t * 18.0) + 0.3 * r.randf_range(-1, 1) * exp(-t * 60.0)
			a.append(tanh(v * 3.0))
		return a

	static func _shell(r: RandomNumberGenerator) -> PackedFloat32Array:
		var a := PackedFloat32Array()
		for i in int(SR * 0.25):
			var t := float(i) / SR
			var v := sin(TAU * 4200 * t) * exp(-t * 18) + sin(TAU * 6100 * t) * exp(-t * 25) + sin(TAU * 7900 * t) * exp(-t * 30)
			a.append(v + 0.2 * r.randf_range(-1, 1) * exp(-t * 200))
		return a

	static func _wav(a: PackedFloat32Array) -> AudioStreamWAV:
		var peak := 0.0001
		for v in a: peak = maxf(peak, absf(v))
		var bytes := PackedByteArray()
		bytes.resize(a.size() * 2)
		for i in a.size():
			bytes.encode_s16(i * 2, int(clampf(a[i] / peak * 0.9, -1, 1) * 32767))
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = SR
		w.data = bytes
		return w

# =====================================================================
#  ИГРОК — движение, обзор, анимация ходьбы (покачивание камеры)
# =====================================================================
class Player extends CharacterBody3D:
	const SPEED := 5.5
	const SPRINT := 8.5
	const JUMP := 5.0
	const GRAV := 14.0
	var head := Node3D.new()
	var cam := Camera3D.new()
	var weapon: Weapon
	var joy_input := Vector2.ZERO
	var look_sens := 0.0025
	var touch_sens := 0.006
	var bob_t := 0.0
	var step_t := 0.0
	var want_jump := false
	var steps := AudioStreamPlayer.new()
	var base_fov := 75.0

	func _ready() -> void:
		collision_layer = 2
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.4
		cap.height = 1.8
		cs.shape = cap
		add_child(cs)
		head.position.y = 0.7
		add_child(head)
		cam.fov = base_fov
		cam.near = 0.02
		head.add_child(cam)
		weapon = Weapon.new()
		weapon.player = self
		cam.add_child(weapon)
		steps.stream = Snd.lib["step"]
		steps.volume_db = -8
		add_child(steps)

	func look(rel: Vector2, sens: float) -> void:
		var k := 0.5 if weapon.aiming else 1.0
		rotate_y(-rel.x * sens * k)
		head.rotation.x = clampf(head.rotation.x - rel.y * sens * k, -1.5, 1.5)
		weapon.sway += Vector2(-rel.x, -rel.y) * 0.0006

	func _unhandled_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			look(e.relative, look_sens)
		if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	func _kb() -> Vector2:
		var v := Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): v.y -= 1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): v.y += 1
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): v.x -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): v.x += 1
		return v

	func _physics_process(dt: float) -> void:
		var inp := _kb() + joy_input
		if inp.length() > 1: inp = inp.normalized()
		var sprint: bool = (Input.is_physical_key_pressed(KEY_SHIFT) or joy_input.length() > 0.95) and inp.y < -0.5 and not weapon.aiming
		var spd := SPRINT if sprint else SPEED
		if weapon.aiming: spd *= 0.55
		var dir := transform.basis * Vector3(inp.x, 0, inp.y)
		if not is_on_floor():
			velocity.y -= GRAV * dt
		if (want_jump or Input.is_physical_key_pressed(KEY_SPACE)) and is_on_floor():
			velocity.y = JUMP
		want_jump = false
		var accel := 12.0 if is_on_floor() else 3.0
		velocity.x = lerpf(velocity.x, dir.x * spd, accel * dt)
		velocity.z = lerpf(velocity.z, dir.z * spd, accel * dt)
		move_and_slide()
		var hv := Vector2(velocity.x, velocity.z).length()
		if is_on_floor() and hv > 0.5:
			bob_t += dt * hv * 1.6
			step_t += dt * hv
			if step_t > 2.2:
				step_t = 0
				steps.pitch_scale = randf_range(0.85, 1.15)
				steps.play()
		else:
			bob_t = lerpf(bob_t, round(bob_t / PI) * PI, 5 * dt)
		var amp := 0.012 if weapon.aiming else 0.05
		cam.position.y = sin(bob_t * 2.0) * amp
		cam.position.x = cos(bob_t) * amp * 0.6
		cam.rotation.z = lerpf(cam.rotation.z, -inp.x * 0.03 + cos(bob_t) * amp * 0.15, 8 * dt)
		weapon.move_amount = clampf(hv / SPRINT, 0, 1)
		weapon.bob_t = bob_t
		weapon.sprinting = sprint and hv > 6
		var tfov := 50.0 if weapon.aiming else (base_fov + (8.0 if weapon.sprinting else 0.0))
		cam.fov = lerpf(cam.fov, tfov, 12 * dt)

# =====================================================================
#  M4A1 — модель, стрельба, отдача, прицел, гильзы, перезарядка
# =====================================================================
class Weapon extends Node3D:
	const MAG_SIZE := 30
	const FIRE_RATE := 0.085
	const HIP := Vector3(0.16, -0.17, -0.36)
	const ADS := Vector3(0, -0.086, -0.2)
	var player: Player
	var ammo := MAG_SIZE
	var reserve := 150
	var aiming := false
	var reloading := false
	var sprinting := false
	var move_amount := 0.0
	var bob_t := 0.0
	var fire_held := false
	var aim_toggle := false
	var pivot := Node3D.new()
	var model := Node3D.new()
	var mag := Node3D.new()
	var handle: MeshInstance3D
	var muzzle := Node3D.new()
	var eject := Node3D.new()
	var flash_light := OmniLight3D.new()
	var flash_mesh := Node3D.new()
	var cooldown := 0.0
	var recoil_pos := Vector3.ZERO
	var recoil_rot := Vector3.ZERO
	var cam_kick := Vector2.ZERO
	var sway := Vector2.ZERO
	var shots_in_row := 0
	var wall_pull := 0.0
	var ray := RayCast3D.new()
	var snd := {}
	var hole_tex: GradientTexture2D
	var spark_mesh: BoxMesh
	var tracer_mat: StandardMaterial3D

	func _ready() -> void:
		position = HIP
		add_child(pivot)
		pivot.add_child(model)
		_build_model()
		for n in ["shot", "mag_out", "mag_in", "bolt", "empty", "hit"]:
			var p := AudioStreamPlayer.new()
			p.stream = Snd.lib[n]
			p.max_polyphony = 6
			add_child(p)
			snd[n] = p
		snd["shot"].volume_db = -2
		ray.target_position = Vector3(0, 0, -1.0)
		ray.add_exception(player)
		add_child(ray)
		var g := Gradient.new()
		g.set_color(0, Color(0.02, 0.02, 0.02, 1))
		g.set_color(1, Color(0, 0, 0, 0))
		g.add_point(0.35, Color(0.05, 0.04, 0.03, 0.95))
		hole_tex = GradientTexture2D.new()
		hole_tex.gradient = g
		hole_tex.fill = GradientTexture2D.FILL_RADIAL
		hole_tex.fill_from = Vector2(0.5, 0.5)
		hole_tex.fill_to = Vector2(0.5, 0.0)
		hole_tex.width = 64
		hole_tex.height = 64
		spark_mesh = BoxMesh.new()
		spark_mesh.size = Vector3(0.012, 0.012, 0.05)
		spark_mesh.material = _glow(Color(1, 0.6, 0.2), 6)
		tracer_mat = _glow(Color(1, 0.8, 0.45), 10)

	func _glow(c: Color, e: float) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = e
		return m

	func _m(c: Color, r := 0.5, me := 0.6) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = r
		m.metallic = me
		return m

	func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rx := 0.0) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = size
		mi.mesh = b
		mi.material_override = m
		mi.position = pos
		mi.rotation.x = deg_to_rad(rx)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		return mi

	func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, m: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = h
		c.radial_segments = 16
		mi.mesh = c
		mi.material_override = m
		mi.position = pos
		mi.rotation.x = PI / 2
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		return mi

	func _build_model() -> void:
		var black := _m(Color(0.07, 0.07, 0.075), 0.45, 0.7)
		var dark := _m(Color(0.13, 0.13, 0.12), 0.6, 0.4)
		var tan := _m(Color(0.42, 0.36, 0.26), 0.75, 0.1)
		var steel := _m(Color(0.3, 0.3, 0.32), 0.25, 1.0)
		_box(model, Vector3(0.05, 0.07, 0.28), Vector3(0, 0, 0), black)              # ствольная коробка
		_box(model, Vector3(0.032, 0.014, 0.27), Vector3(0, 0.042, -0.01), dark)     # планка
		for i in 12:
			_box(model, Vector3(0.036, 0.006, 0.008), Vector3(0, 0.05, -0.13 + i * 0.022), black)
		_box(model, Vector3(0.062, 0.066, 0.24), Vector3(0, 0.0, -0.26), tan)         # цевьё
		for s in [-1, 1]:
			_box(model, Vector3(0.008, 0.012, 0.22), Vector3(s * 0.033, 0.0, -0.26), dark)
		_cyl(model, 0.011, 0.22, Vector3(0, 0.005, -0.47), steel)                     # ствол
		_cyl(model, 0.017, 0.06, Vector3(0, 0.005, -0.6), black)                      # пламегаситель
		_box(model, Vector3(0.012, 0.055, 0.016), Vector3(0, 0.035, -0.36), black)    # мушка
		_box(model, Vector3(0.036, 0.036, 0.14), Vector3(0, 0.012, 0.2), black)       # трубка приклада
		_box(model, Vector3(0.046, 0.1, 0.15), Vector3(0, -0.012, 0.31), tan)         # приклад
		_box(model, Vector3(0.05, 0.11, 0.02), Vector3(0, -0.012, 0.39), black)
		_box(model, Vector3(0.032, 0.1, 0.045), Vector3(0, -0.075, 0.085), tan, -20)  # рукоять
		_box(model, Vector3(0.008, 0.006, 0.07), Vector3(0, -0.06, 0.02), black)      # скоба
		_box(model, Vector3(0.006, 0.02, 0.006), Vector3(0, -0.045, 0.02), steel)     # спуск
		_box(model, Vector3(0.038, 0.045, 0.075), Vector3(0, -0.045, -0.06), black)   # приёмник магазина
		handle = _box(model, Vector3(0.022, 0.012, 0.035), Vector3(0, 0.035, 0.13), dark)
		_box(model, Vector3(0.004, 0.02, 0.05), Vector3(0.026, 0.015, 0.0), steel)    # окно гильз
		# Коллиматор с красной точкой
		_box(model, Vector3(0.03, 0.02, 0.05), Vector3(0, 0.058, -0.02), black)
		_cyl(model, 0.021, 0.075, Vector3(0, 0.086, -0.02), black)
		var lens := _m(Color(0.4, 0.9, 0.8, 0.18), 0.05, 0.3)
		lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cyl(model, 0.018, 0.005, Vector3(0, 0.086, -0.05), lens)
		var dot := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.0012
		sp.height = 0.0024
		dot.mesh = sp
		dot.material_override = _glow(Color(1, 0.05, 0.05), 8)
		dot.position = Vector3(0, 0.086, -0.052)
		model.add_child(dot)
		# Магазин
		mag.position = Vector3(0, -0.07, -0.065)
		model.add_child(mag)
		_box(mag, Vector3(0.026, 0.09, 0.062), Vector3(0, -0.04, 0), dark, 6)
		_box(mag, Vector3(0.026, 0.07, 0.06), Vector3(0, -0.11, -0.012), dark, 16)
		muzzle.position = Vector3(0, 0.005, -0.64)
		model.add_child(muzzle)
		eject.position = Vector3(0.03, 0.015, 0.0)
		model.add_child(eject)
		flash_light.light_color = Color(1, 0.7, 0.3)
		flash_light.omni_range = 6
		flash_light.light_energy = 0
		muzzle.add_child(flash_light)
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fm.albedo_color = Color(1, 0.65, 0.25)
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		for i in 3:
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.07, 0.16)
			q.mesh = qm
			q.material_override = fm
			q.rotation = Vector3(PI / 2, i * PI / 3, 0)
			q.position.z = -0.06
			flash_mesh.add_child(q)
		var front := MeshInstance3D.new()
		var fq := QuadMesh.new()
		fq.size = Vector2(0.12, 0.12)
		front.mesh = fq
		front.material_override = fm
		flash_mesh.add_child(front)
		flash_mesh.visible = false
		muzzle.add_child(flash_mesh)

	func _process(dt: float) -> void:
		var mouse := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		var want_fire := fire_held or (mouse and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
		aiming = (aim_toggle or (mouse and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))) and not reloading and not sprinting
		if Input.is_physical_key_pressed(KEY_R): reload()
		cooldown -= dt
		if want_fire and cooldown <= 0 and not reloading and not sprinting:
			if ammo > 0:
				_shoot()
			else:
				cooldown = 0.3
				snd["empty"].play()
				if reserve > 0: reload()
		if not want_fire: shots_in_row = 0
		recoil_pos = recoil_pos.lerp(Vector3.ZERO, 14 * dt)
		recoil_rot = recoil_rot.lerp(Vector3.ZERO, 12 * dt)
		var k: Vector2 = cam_kick * minf(1.0, 25 * dt)
		cam_kick -= k
		player.head.rotation.x = clampf(player.head.rotation.x + k.y, -1.5, 1.5)
		player.rotate_y(k.x)
		var target := ADS if aiming else HIP
		var bob := Vector3(cos(bob_t) * 0.012, absf(sin(bob_t)) * 0.012, 0) * move_amount * (0.2 if aiming else 1.0)
		var near := 0.0
		if ray.is_colliding():
			near = 1.0 - player.cam.global_position.distance_to(ray.get_collision_point())
		wall_pull = lerpf(wall_pull, near, 10 * dt)
		position = position.lerp(target + bob + Vector3(0, 0, wall_pull * 0.25), 16 * dt)
		ray.position = -position
		ray.rotation = -rotation
		sway = sway.lerp(Vector2.ZERO, 6 * dt)
		var sprint_rot := Vector3(-0.35, 0.9, 0.25) if sprinting else Vector3.ZERO
		rotation = rotation.lerp(Vector3(sway.y + wall_pull * 0.8, sway.x, sway.x * 0.5) + sprint_rot, 10 * dt)
		pivot.position = recoil_pos
		pivot.rotation = recoil_rot
		flash_light.light_energy = lerpf(flash_light.light_energy, 0.0, 30 * dt)

	func _shoot() -> void:
		cooldown = FIRE_RATE
		ammo -= 1
		shots_in_row += 1
		snd["shot"].pitch_scale = randf_range(0.93, 1.07)
		snd["shot"].play()
		var a := 0.35 if aiming else 1.0
		recoil_pos += Vector3(randf_range(-0.004, 0.004), 0.004, 0.045 * a)
		recoil_rot += Vector3(0.06 * a, randf_range(-0.02, 0.02), randf_range(-0.04, 0.04))
		var climb: float = 0.012 + mini(shots_in_row, 10) * 0.0012
		cam_kick += Vector2(randf_range(-0.006, 0.006), climb * (0.6 if aiming else 1.0))
		flash_light.light_energy = 6
		flash_mesh.visible = true
		flash_mesh.rotation.z = randf() * TAU
		flash_mesh.scale = Vector3.ONE * randf_range(0.7, 1.3)
		get_tree().create_timer(0.04).timeout.connect(func(): flash_mesh.visible = false)
		handle.position.z = 0.15
		create_tween().tween_property(handle, "position:z", 0.13, 0.06)
		_spawn_shell()
		var cam := player.cam
		var spread := 0.002 if aiming else 0.02 + move_amount * 0.03
		var b := cam.global_transform.basis
		var dir := (-b.z + b.x * randf_range(-spread, spread) + b.y * randf_range(-spread, spread)).normalized()
		var from := cam.global_position
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * 300)
		q.exclude = [player.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		var end: Vector3 = from + dir * 300
		if hit:
			end = hit.position
			_impact(hit)
		_tracer(muzzle.global_position, end)

	func _spawn_shell() -> void:
		var s := Shell.new()
		player.get_parent().add_child(s)
		s.global_transform = eject.global_transform
		var b := eject.global_transform.basis
		s.linear_velocity = player.velocity + b.x * randf_range(2.5, 3.5) + b.y * randf_range(1.5, 2.5) + b.z * randf_range(0.3, 0.8)
		s.angular_velocity = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20))

	func _impact(hit: Dictionary) -> void:
		var col = hit.collider
		var world := player.get_parent()
		if col.has_method("hit"):
			col.hit(hit.position)
			snd["hit"].play()
		if col is RigidBody3D:
			col.apply_impulse((hit.position - player.cam.global_position).normalized() * 0.05, hit.position - col.global_position)
		var n: Vector3 = hit.normal
		var d := Decal.new()
		d.texture_albedo = hole_tex
		d.size = Vector3(0.09, 0.1, 0.09)
		world.add_child(d)
		d.global_position = hit.position
		var up := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
		d.global_transform.basis = Basis.looking_at(-n, up) * Basis(Vector3.RIGHT, -PI / 2)
		if col is Node3D and not (col is StaticBody3D and not col.has_method("hit")):
			d.reparent(col)
		get_tree().create_timer(20).timeout.connect(d.queue_free)
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.amount = 18
		p.lifetime = 0.5
		p.explosiveness = 1.0
		p.direction = n
		p.spread = 35
		p.initial_velocity_min = 2
		p.initial_velocity_max = 6
		p.gravity = Vector3(0, -12, 0)
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.2
		p.mesh = spark_mesh
		p.particle_flag_align_y = true
		world.add_child(p)
		p.global_position = hit.position + n * 0.02
		p.emitting = true
		get_tree().create_timer(1.0).timeout.connect(p.queue_free)

	func _tracer(a: Vector3, b: Vector3) -> void:
		var len := a.distance_to(b)
		if len < 0.5: return
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.008, 0.008, minf(len, 6.0))
		bm.material = tracer_mat
		mi.mesh = bm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		player.get_parent().add_child(mi)
		var up := Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT
		mi.look_at_from_position(a, b, up)
		var t := mi.create_tween()
		t.tween_method(func(f: float): mi.global_position = a.lerp(b, f), 0.0, 1.0, len / 400.0)
		t.tween_callback(mi.queue_free)

	func reload() -> void:
		if reloading or ammo >= MAG_SIZE or reserve <= 0: return
		reloading = true
		var empty := ammo == 0
		var t := create_tween()
		t.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(model, "rotation", Vector3(0.25, 0.5, 0.6), 0.25)
		t.tween_callback(func(): snd["mag_out"].play())
		t.tween_property(mag, "position:y", -0.45, 0.25).set_ease(Tween.EASE_IN)
		t.tween_callback(func(): mag.visible = false)
		t.tween_interval(0.35)
		t.tween_callback(func(): mag.visible = true)
		t.tween_property(mag, "position:y", -0.07, 0.3).set_ease(Tween.EASE_OUT)
		t.tween_callback(func(): snd["mag_in"].play())
		t.tween_property(model, "position:y", 0.02, 0.06)
		t.tween_property(model, "position:y", 0.0, 0.1)
		if empty:
			t.tween_property(model, "rotation", Vector3(0.1, -0.3, -0.3), 0.2)
			t.tween_callback(func(): snd["bolt"].play())
			t.tween_property(handle, "position:z", 0.2, 0.1)
			t.tween_property(handle, "position:z", 0.13, 0.06)
		t.tween_property(model, "rotation", Vector3.ZERO, 0.25)
		t.tween_callback(_finish_reload)

	func _finish_reload() -> void:
		var take: int = mini(MAG_SIZE - ammo, reserve)
		ammo += take
		reserve -= take
		reloading = false

# =====================================================================
#  ГИЛЬЗА 5.56
# =====================================================================
class Shell extends RigidBody3D:
	static var mesh: CylinderMesh
	var clinked := 0

	func _ready() -> void:
		if mesh == null:
			mesh = CylinderMesh.new()
			mesh.top_radius = 0.0045
			mesh.bottom_radius = 0.0048
			mesh.height = 0.045
			mesh.radial_segments = 10
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.85, 0.62, 0.25)
			m.metallic = 1.0
			m.roughness = 0.25
			mesh.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.rotation.x = PI / 2
		add_child(mi)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.01, 0.01, 0.045)
		cs.shape = sh
		add_child(cs)
		mass = 0.02
		collision_layer = 4
		collision_mask = 1
		contact_monitor = true
		max_contacts_reported = 1
		continuous_cd = true
		body_entered.connect(_on_hit)
		get_tree().create_timer(8.0).timeout.connect(queue_free)

	func _on_hit(_b: Node) -> void:
		if clinked < 2 and linear_velocity.length() > 0.8:
			clinked += 1
			var p := AudioStreamPlayer3D.new()
			p.stream = Snd.lib["shell"]
			p.pitch_scale = randf_range(0.8, 1.3)
			p.volume_db = -6 - clinked * 4
			add_child(p)
			p.play()

# =====================================================================
#  МИШЕНЬ — падает после 3 попаданий и поднимается снова
# =====================================================================
class Target extends StaticBody3D:
	var hp := 3
	var board := Node3D.new()
	var down := false
	var mat := StandardMaterial3D.new()

	func _ready() -> void:
		add_child(board)
		var pole := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.08, 0.9, 0.08)
		pole.mesh = pm
		pole.position.y = 0.45
		board.add_child(pole)
		mat.albedo_color = Color(0.9, 0.9, 0.85)
		mat.roughness = 0.6
		_disc(0.4, 0.05, mat)
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(0.85, 0.05, 0.05)
		rm.emission_enabled = true
		rm.emission = Color(0.6, 0, 0)
		_disc(0.15, 0.06, rm)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.8, 0.8, 0.1)
		cs.shape = sh
		cs.position.y = 1.3
		add_child(cs)

	func _disc(r: float, h: float, m: Material) -> void:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = h
		mi.mesh = cm
		mi.rotation.x = PI / 2
		mi.position.y = 1.3
		mi.material_override = m
		board.add_child(mi)

	func hit(_p: Vector3) -> void:
		if down: return
		hp -= 1
		mat.albedo_color = Color(1, 0.4, 0.2)
		create_tween().tween_property(mat, "albedo_color", Color(0.9, 0.9, 0.85), 0.15)
		if hp <= 0:
			down = true
			var d := create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			d.tween_property(board, "rotation:x", -PI / 2, 0.5)
			d.tween_interval(3.0)
			d.tween_property(board, "rotation:x", 0.0, 0.6).set_trans(Tween.TRANS_BACK)
			d.tween_callback(_reset)

	func _reset() -> void:
		down = false
		hp = 3

# =====================================================================
#  HUD — прицел, патроны, джойстик и сенсорные кнопки
# =====================================================================
class Hud extends CanvasLayer:
	var player: Player
	var joy_base := Vector2(170, 540)
	var joy_radius := 110.0
	var joy_touch := -1
	var joy_knob := Vector2.ZERO
	var look_touch := -1
	var btns := {}
	var btn_touch := {}
	var root := Control.new()
	var ammo_lbl := Label.new()
	var hint := Label.new()
	var touch_mode := false

	func _ready() -> void:
		touch_mode = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
		root.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.draw.connect(_draw_hud)
		add_child(root)
		ammo_lbl.add_theme_font_size_override("font_size", 44)
		ammo_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
		ammo_lbl.add_theme_constant_override("outline_size", 8)
		root.add_child(ammo_lbl)
		hint.text = "Клик — играть | WASD — ходьба, Shift — бег, ЛКМ — огонь, ПКМ — прицел, R — перезарядка, Пробел — прыжок, Esc — курсор"
		hint.position = Vector2(20, 14)
		hint.add_theme_color_override("font_outline_color", Color.BLACK)
		hint.add_theme_constant_override("outline_size", 6)
		root.add_child(hint)
		hint.visible = not touch_mode

	func _layout() -> Vector2:
		var s := root.size
		var u := clampf(s.y / 720.0, 0.7, 2.0)
		joy_radius = 110.0 * u
		joy_base = Vector2(200 * u, s.y - 190 * u)
		btns = {
			"fire": [Vector2(s.x - 170 * u, s.y - 200 * u), 85.0 * u, "ОГОНЬ"],
			"fire2": [Vector2(150 * u, s.y - 430 * u), 55.0 * u, "ОГОНЬ"],
			"aim": [Vector2(s.x - 340 * u, s.y - 120 * u), 60.0 * u, "ПРИЦЕЛ"],
			"reload": [Vector2(s.x - 330 * u, s.y - 300 * u), 55.0 * u, "R"],
			"jump": [Vector2(s.x - 130 * u, s.y - 390 * u), 55.0 * u, "ПРЫЖОК"],
		}
		return s

	func _process(_dt: float) -> void:
		var s := _layout()
		var w := player.weapon
		ammo_lbl.text = "ПЕРЕЗАРЯДКА..." if w.reloading else "%d / %d" % [w.ammo, w.reserve]
		ammo_lbl.position = Vector2(s.x - 360, 20) if touch_mode else Vector2(s.x - 260, s.y - 80)
		ammo_lbl.modulate = Color(1, 0.3, 0.2) if w.ammo <= 5 else Color.WHITE
		hint.visible = not touch_mode and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
		player.joy_input = joy_knob / joy_radius
		root.queue_redraw()

	func _input(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			touch_mode = true
			if e.pressed:
				if e.position.distance_to(joy_base) < joy_radius * 1.6 and joy_touch == -1:
					joy_touch = e.index
					_set_knob(e.position)
					return
				for n in btns:
					if e.position.distance_to(btns[n][0]) < btns[n][1]:
						btn_touch[e.index] = n
						_press(n, true)
						if n.begins_with("fire") and look_touch == -1:
							look_touch = e.index   # можно стрелять и вести прицел одним пальцем
						return
				if e.position.x > root.size.x * 0.35 and look_touch == -1:
					look_touch = e.index
			else:
				if e.index == joy_touch:
					joy_touch = -1
					joy_knob = Vector2.ZERO
				if e.index == look_touch:
					look_touch = -1
				if btn_touch.has(e.index):
					_press(btn_touch[e.index], false)
					btn_touch.erase(e.index)
		elif e is InputEventScreenDrag:
			if e.index == joy_touch:
				_set_knob(e.position)
			elif e.index == look_touch:
				player.look(e.relative, player.touch_sens)

	func _set_knob(p: Vector2) -> void:
		joy_knob = (p - joy_base).limit_length(joy_radius)

	func _press(n: String, on: bool) -> void:
		var w := player.weapon
		match n:
			"fire", "fire2": w.fire_held = on
			"aim":
				if on: w.aim_toggle = not w.aim_toggle
			"reload":
				if on: w.reload()
			"jump":
				if on: player.want_jump = true

	func _draw_hud() -> void:
		var c := root.size / 2
		var w := player.weapon
		if not w.aiming:
			var gap: float = 8.0 + w.move_amount * 18.0 + w.recoil_pos.z * 300.0
			for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				root.draw_line(c + d * gap, c + d * (gap + 12), Color(0, 0, 0, 0.6), 4)
				root.draw_line(c + d * gap, c + d * (gap + 12), Color(1, 1, 1, 0.9), 2)
			root.draw_circle(c, 1.5, Color.WHITE)
		if not touch_mode: return
		var font := ThemeDB.fallback_font
		root.draw_circle(joy_base, joy_radius, Color(1, 1, 1, 0.12))
		root.draw_arc(joy_base, joy_radius, 0, TAU, 48, Color(1, 1, 1, 0.5), 3)
		root.draw_circle(joy_base + joy_knob, joy_radius * 0.44, Color(1, 1, 1, 0.45))
		for n in btns:
			var b: Array = btns[n]
			var active: bool = btn_touch.values().has(n) or (n == "aim" and w.aim_toggle)
			root.draw_circle(b[0], b[1], Color(1, 0.4, 0.2, 0.45) if active else Color(0, 0, 0, 0.3))
			root.draw_arc(b[0], b[1], 0, TAU, 40, Color(1, 1, 1, 0.6), 3)
			var fs := 20
			var tw := font.get_string_size(b[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			root.draw_string(font, b[0] + Vector2(-tw / 2, 7), b[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
