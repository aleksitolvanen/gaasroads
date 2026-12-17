extends CharacterBody3D

signal warped
# The moment a crash begins; exploded follows when the ship is ready to reset
signal crashed
signal exploded

enum State { NORMAL, WARPING, EXPLODING }

@export var min_speed := 0.0
@export var max_speed := 30.0
@export var acceleration := 12.0
@export var lateral_speed := 15.0
@export var jump_velocity := 8.0
@export var gravity := 20.0
@export var bounce_factor := 0.45
# Seconds the sideways speed takes to catch up with the steering on a slippery
# road (the time constant of an exponential approach); 0 grips at once
@export var slide := 0.0

var current_speed := 0.0
var frozen := true
var _vertical_velocity := 0.0
var _was_on_floor := true
var _last_floor_y := 0.0
var _jump_airborne := false
var _locked_lateral := 0.0
var _drift := 0.0  # sideways speed on a slippery road
var _frost: FrostTrail
var _can_jump := true
var _press_age := JUMP_BUFFER_TICKS + 1  # ticks since a press that has not jumped yet
var _stale_hold := false  # Space held since before the run started does not jump
var _bouncing := false  # rising or falling after a landing bounce
var _jumped := false  # no floor contact since the last jump
# The jump as it was before the whole bounce counted: the autopilot was tuned
# to it, since a jump from a bounce made it crash on the twin-bore tracks
var _autopilot_can_jump := true
var _start_position: Vector3
var _state := State.NORMAL
var _warp_tween: Tween
var _wait_serial := 0
var _warp_trail: MeshInstance3D
var _warp_trail_mesh: BoxMesh
var _land_player: AudioStreamPlayer
var _ship_parts: Array[MeshInstance3D] = []
var _debris: Array[Node3D] = []
var _engine_mat: StandardMaterial3D
var _exhaust: ShipExhaust
var _lights: ShipLights
var _hull_style := -1
# Hull, exhaust and lights hang off this pivot. Banking turns only the
# pivot: the body and its collision box stay level, so how the ship looks
# never changes how it flies.
var _visual: Node3D
var _banks := false
var _steer_smooth := 0.0
var _crash_pieces: Array = []

const BANK_ROLL := deg_to_rad(15.0)
const BANK_YAW := deg_to_rad(6.0)
# Steering as a fraction of lateral_speed that gives the full bank: the most
# classical mode reaches (0.25 + 0.35 at full throttle)
const BANK_FULL_STEER := 0.6
const PITCH_PER_SPEED := 0.028  # rad per unit/s of vertical speed
const PITCH_DOWN := -0.22       # rad, falling
const PITCH_UP := 0.26          # rad, climbing

# How early before landing a tap of Space still jumps: 150 ms
const JUMP_BUFFER_TICKS := 9

# Three takes each of a soft, a normal and a hard landing, made by
# raw/sounds/make_sounds.py
const LAND_SOUNDS: Array = [
	[preload("res://Sounds/land_soft_1.wav"), preload("res://Sounds/land_soft_2.wav"), preload("res://Sounds/land_soft_3.wav")],
	[preload("res://Sounds/land_normal_1.wav"), preload("res://Sounds/land_normal_2.wav"), preload("res://Sounds/land_normal_3.wav")],
	[preload("res://Sounds/land_hard_1.wav"), preload("res://Sounds/land_hard_2.wav"), preload("res://Sounds/land_hard_3.wav")],
]
# Landing speeds below the first are soft, from the second on hard
const LAND_NORMAL_IMPACT := 5.6
const LAND_HARD_IMPACT := 11.0
var _land_takes := [0, 0, 0]  # the last take played of each group
# Four takes, made by the same script; their loudness is in the files
const JUMP_SOUNDS: Array = [
	preload("res://Sounds/jump_1.wav"), preload("res://Sounds/jump_2.wav"),
	preload("res://Sounds/jump_3.wav"), preload("res://Sounds/jump_4.wav"),
]
var _jump_take := 0
var _jump_player: AudioStreamPlayer
# Playback levels below the files' own: the landing thud sits this many dB under
# the impact's level, and the jump sits at JUMP_VOLUME_DB
const LAND_QUIETER_DB := 6.0
const JUMP_VOLUME_DB := -2.0
# On the web every play() of a sample adds to what the browser mixes, and a
# phone's page that kept doing so for minutes was closed by the browser (Godot
# issue 116750). A thud or a jump is mostly over within 250 ms, so spacing each
# kind by this much drops only what would have been heard as one. The two are
# spaced apart from each other: with Space held they start on the same tick.
const WEB_SFX_GAP_MSEC := 250
var _last_land_msec := -WEB_SFX_GAP_MSEC
var _last_jump_msec := -WEB_SFX_GAP_MSEC

func _ready():
	add_to_group("ship")
	_start_position = global_position
	_visual = Node3D.new()
	add_child(_visual)
	_build_warp_trail_mesh()
	_frost = FrostTrail.new()
	add_child(_frost)
	_build_ship_mesh()
	_land_player = AudioStreamPlayer.new()
	add_child(_land_player)
	_jump_player = AudioStreamPlayer.new()
	_jump_player.volume_db = JUMP_VOLUME_DB
	add_child(_jump_player)

# True when a landing thud may play now; the web build also keeps a gap between them
func land_sound_due(web := OS.has_feature("web"), now := Time.get_ticks_msec()) -> bool:
	if not web:
		return true
	if now - _last_land_msec < WEB_SFX_GAP_MSEC:
		return false
	_last_land_msec = now
	return true

# The same for the jump sound
func jump_sound_due(web := OS.has_feature("web"), now := Time.get_ticks_msec()) -> bool:
	if not web:
		return true
	if now - _last_jump_msec < WEB_SFX_GAP_MSEC:
		return false
	_last_jump_msec = now
	return true

func _part(mesh: Mesh, pos: Vector3, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	m.rotation_degrees = rot_deg
	m.scale = scl
	_visual.add_child(m)
	_ship_parts.append(m)
	return m

func _build_ship_mesh():
	for pt in _ship_parts:
		if is_instance_valid(pt):
			pt.queue_free()
	_ship_parts.clear()
	_hull_style = GameState.ship_style
	var spec := ShipDesigns.build(_hull_style, _part, GameState.selected_group)
	_engine_mat = spec.engine_mat
	_crash_pieces = spec.get("pieces", [])
	_banks = spec.get("banks", false)
	_steer_smooth = 0.0
	_visual.rotation = Vector3.ZERO
	if _exhaust:
		_exhaust.queue_free()
	_exhaust = ShipExhaust.new(spec.nozzles)
	_visual.add_child(_exhaust)
	if _lights:
		_lights.queue_free()
		_lights = null
	if spec.has("ribbon_tips"):
		_lights = ShipLights.new(spec.nozzles, spec.ribbon_tips, spec.ribbon)
		_visual.add_child(_lights)

func _physics_process(delta):
	if _state != State.NORMAL or frozen:
		_stale_hold = Input.is_action_pressed("ui_accept")
		return

	var input_dir := 0.0
	var input_jump := false
	# Space held, or tapped a moment ago, and still waiting for a chance to jump
	var jump_waiting := false
	_stale_hold = _stale_hold and Input.is_action_pressed("ui_accept")
	if GameState.autopilot:
		_press_age = JUMP_BUFFER_TICKS + 1
		var ap := _compute_autopilot()
		input_dir = ap.dir
		input_jump = ap.jump
		if current_speed < ap.target_speed - 1.0:
			current_speed += acceleration * delta
		elif current_speed > ap.target_speed + 1.0:
			current_speed -= acceleration * delta
	else:
		if Input.is_action_pressed("ui_up") or Input.is_physical_key_pressed(KEY_W):
			current_speed += acceleration * delta
		elif Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S):
			current_speed -= acceleration * delta
		if Input.is_action_pressed("ui_left") or Input.is_physical_key_pressed(KEY_A):
			input_dir = -1.0
		elif Input.is_action_pressed("ui_right") or Input.is_physical_key_pressed(KEY_D):
			input_dir = 1.0
		input_jump = Input.is_action_just_pressed("ui_accept")
		_press_age = 0 if input_jump else mini(_press_age + 1, JUMP_BUFFER_TICKS + 1)
		var held := Input.is_action_pressed("ui_accept") and not _stale_hold
		jump_waiting = held or _press_age <= JUMP_BUFFER_TICKS
	current_speed = clamp(current_speed, min_speed, max_speed)

	# Engine glow and exhaust scale with speed
	var speed_t := current_speed / max_speed
	if _engine_mat:
		_engine_mat.albedo_color = Color(
			lerpf(0.05, 0.9, speed_t),
			lerpf(0.05, 0.15, speed_t),
			lerpf(0.05, 0.05, speed_t)
		)
		_engine_mat.emission_energy_multiplier = lerpf(0.0, 5.0, speed_t)
		_engine_mat.emission = Color(
			lerpf(0.0, 0.8, speed_t),
			lerpf(0.0, 0.1, speed_t),
			lerpf(0.0, 0.05, speed_t)
		)
	if _exhaust:
		if _hull_style != GameState.ship_style:
			_build_ship_mesh()
		_exhaust.update(speed_t, current_speed)
		if _lights:
			_lights.update(speed_t, current_speed, _exhaust.flicker)

	var vel := Vector3(0, 0, -current_speed)

	# Lateral input
	var lateral_input := 0.0
	var dir := input_dir

	if GameState.classical_mode:
		var effective_lateral := dir * lateral_speed * (0.25 + 0.35 * speed_t)
		if _jump_airborne:
			vel.x = _locked_lateral
			_drift = _locked_lateral
		elif slide > 0.0:
			_drift += (effective_lateral - _drift) * (1.0 - exp(-delta / slide))
			vel.x = _drift
		else:
			vel.x = effective_lateral
		# On a slippery road a jump keeps the speed the ship really has
		lateral_input = vel.x if slide > 0.0 else effective_lateral
	else:
		lateral_input = dir * lateral_speed
		vel.x = lateral_input

	if is_on_floor():
		_last_floor_y = global_position.y
		if not _was_on_floor and _vertical_velocity < -1.0:
			var impact := absf(_vertical_velocity)
			_vertical_velocity = impact * bounce_factor
			_jump_airborne = false
			_can_jump = true
			_bouncing = true
			if impact > 2.0 and GameState.sfx_enabled and land_sound_due():
				PerfMonitor.mark("land_sfx")
				var group := 0 if impact < LAND_NORMAL_IMPACT else (1 if impact < LAND_HARD_IMPACT else 2)
				# Counted per group: a bounce sounds between two landings of a group
				_land_takes[group] = (_land_takes[group] + 1) % LAND_SOUNDS[group].size()
				_land_player.stream = LAND_SOUNDS[group][_land_takes[group]]
				_land_player.volume_db = linear_to_db(clampf(impact / 12.0, 0.3, 0.8)) - LAND_QUIETER_DB
				_land_player.play()
		else:
			_vertical_velocity = 0
			_jump_airborne = false
			_can_jump = true
			_bouncing = false
		_jumped = false
		_autopilot_can_jump = true
	else:
		_vertical_velocity -= gravity * delta
	var coyote: bool
	if GameState.classical_mode:
		# vy floor expires the window shortly into a fall - without it, y
		# stays below last_floor forever and jump-hammering flies over gaps
		coyote = is_on_floor() or (global_position.y < _last_floor_y + 0.4 and _vertical_velocity < 0 and _vertical_velocity > -2.5)
	else:
		coyote = is_on_floor() or (global_position.y < _last_floor_y + 0.55 and _vertical_velocity > -2.5)
	# As in SkyRoads, the whole landing bounce counts as floor. It ends just
	# below the landing height, so bouncing off an edge into a gap gives no jump
	var near_floor := coyote or (_bouncing and global_position.y > _last_floor_y - 0.05)
	# The banked jump expires with the coyote window - matches the physics
	# solve_level.py proves (strict mode); without this, driving off a ledge
	# banks one air-jump usable at any depth mid-fall
	if not is_on_floor() and not near_floor:
		_can_jump = false
	if not coyote:
		_autopilot_can_jump = false
	var can_jump_now := _can_jump or near_floor
	# Normal mode's coyote window covers the first ticks of a jump: without the
	# rising check a held Space would fire again there and jump higher
	if (input_jump or (jump_waiting and not (_jumped and _vertical_velocity > 0.0))) and can_jump_now:
		_vertical_velocity = jump_velocity
		_can_jump = false
		_bouncing = false
		_jumped = true
		_autopilot_can_jump = false
		_press_age = JUMP_BUFFER_TICKS + 1
		if GameState.sfx_enabled and jump_sound_due():
			PerfMonitor.mark("jump_sfx")
			_jump_take = (_jump_take + 1) % JUMP_SOUNDS.size()
			_jump_player.stream = JUMP_SOUNDS[_jump_take]
			_jump_player.play()
		if GameState.classical_mode:
			_jump_airborne = true
			_locked_lateral = lateral_input
	_was_on_floor = is_on_floor()

	vel.y = _vertical_velocity
	velocity = vel
	var pre_slide_vel := vel
	move_and_slide()
	if slide > 0.0:
		if not _jump_airborne:
			_drift = velocity.x  # a wall stops the slide
		var steered := dir * lateral_speed * (0.25 + 0.35 * speed_t)
		_frost.mark(global_position, is_on_floor() and absf(velocity.x - steered) > FrostTrail.MIN_SLIP, absf(velocity.x - steered))
	if _banks:
		_bank(vel.x / lateral_speed, delta)

	# Wall collision — only head-on (forward into wall) destroys ship
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var normal := col.get_normal()
		var collider := col.get_collider()
		var forward_impact := absf(pre_slide_vel.z * normal.z)
		# Tunnel walls: nudge sideways on side contact, explode only on forward hit
		if collider and collider.has_meta("tunnel_wall"):
			if forward_impact > 8.0 and absf(normal.z) > 0.3:
				if GameState.autopilot:
					var row := int(-global_position.z / 2.0)
					print("[AP CRASH] tunnel wall | pos=(%.1f, %.1f, %.1f) row=%d col=%.1f speed=%.0f impact=%.1f" % [global_position.x, global_position.y, global_position.z, row, global_position.x / 2.0, current_speed, forward_impact])
				start_explosion()
				return
			if absf(normal.x) > 0.2:
				global_position.x += normal.x * 1.0
			continue
		# Regular wall: only forward collision into a Z-facing wall
		if normal.y < 0.5 and normal.z > 0.5 and forward_impact > 5.0:
			if GameState.autopilot:
				var row := int(-global_position.z / 2.0)
				print("[AP CRASH] wall | pos=(%.1f, %.1f, %.1f) row=%d col=%.1f speed=%.0f normal=%s impact=%.1f" % [global_position.x, global_position.y, global_position.z, row, global_position.x / 2.0, current_speed, normal, forward_impact])
			start_explosion()
			return

	if global_position.y < -10:
		if GameState.autopilot:
			var row := int(-global_position.z / 2.0)
			print("[AP CRASH] fell | pos=(%.1f, %.1f, %.1f) row=%d col=%.1f speed=%.0f" % [global_position.x, global_position.y, global_position.z, row, global_position.x / 2.0, current_speed])
		start_explosion()

# Leans the hull into the steer with a touch of yaw, and pitches it with
# climb and fall. Runs in the physics tick so physics interpolation smooths
# it like the ship's own motion.
func _bank(steer: float, delta: float):
	var lean := clampf(steer / BANK_FULL_STEER, -1.0, 1.0)
	_steer_smooth = lerpf(_steer_smooth, lean, 1.0 - exp(-9.0 * delta))
	var pitch := clampf(_vertical_velocity * PITCH_PER_SPEED, PITCH_DOWN, PITCH_UP)
	_visual.rotation.z = -_steer_smooth * BANK_ROLL
	_visual.rotation.y = -_steer_smooth * BANK_YAW
	_visual.rotation.x = lerpf(_visual.rotation.x, pitch, 1.0 - exp(-12.0 * delta))

# Bright engine trail, made at load so the shader warmup can draw it
func _build_warp_trail_mesh():
	var trail_mat := StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.albedo_color = Color(0.4, 0.7, 1.0)
	trail_mat.emission_enabled = true
	trail_mat.emission = Color(0.3, 0.6, 1.0)
	trail_mat.emission_energy_multiplier = 4.0
	_warp_trail_mesh = BoxMesh.new()
	_warp_trail_mesh.size = Vector3(0.3, 0.12, 0.5)
	_warp_trail_mesh.material = trail_mat

# Materials the ship first draws mid-round: the finish trail, and the wingtip
# ribbons, which only get a surface above 45% throttle
func late_materials() -> Array:
	var late: Array = [_warp_trail_mesh.material]
	if slide > 0.0:
		late.append(_frost.material)
	if _lights:
		late.append(_lights.ribbon_material_in_use())
	return late

func start_warp():
	if _state != State.NORMAL:
		return
	_state = State.WARPING
	PerfMonitor.mark("warp")
	_frost.clear()

	_warp_trail = MeshInstance3D.new()
	_warp_trail.mesh = _warp_trail_mesh
	_warp_trail.position = Vector3(0, 0, 1.3)
	add_child(_warp_trail)

	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_warp_tween = tween
	# Phase 1: Engine powers up - trail grows bright
	tween.tween_property(_warp_trail, "scale:z", 20.0, 0.8)
	tween.parallel().tween_property(_warp_trail, "position:z", 6.0, 0.8)
	# Banking stopped with the physics tick: level the hull onto the trail
	tween.parallel().tween_property(_visual, "rotation", Vector3.ZERO, 0.3)

	# Phase 2: Ship shoots up into space and disappears off the top of the screen
	tween.tween_property(self, "position:y", position.y + 500, 1.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "position:z", position.z - 100, 1.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)

	# Brief pause then return to menu
	tween.tween_interval(0.3)
	tween.tween_callback(func(): warped.emit())

func start_explosion():
	if _state != State.NORMAL:
		return
	_state = State.EXPLODING
	PerfMonitor.mark("explosion")
	_frost.clear()
	crashed.emit()
	velocity = Vector3.ZERO
	if _exhaust:
		_exhaust.shut_down()
	if _lights:
		_lights.shut_down()

	# A one-mesh hull flies apart as its pre-cut pieces
	if not _crash_pieces.is_empty():
		for part in _ship_parts:
			part.queue_free()
		_ship_parts.clear()
		for piece in _crash_pieces:
			_part(piece.mesh, piece.at)

	# Reparent ship parts to scene and fling them
	var scene_root := get_parent()
	for part in _ship_parts:
		var world_pos := part.global_position
		var world_rot := part.global_rotation
		_visual.remove_child(part)
		scene_root.add_child(part)
		part.global_position = world_pos
		part.global_rotation = world_rot
		part.reset_physics_interpolation()
		_debris.append(part)

		var rng_vel := Vector3(
			randf_range(-4, 4),
			randf_range(2, 8),
			randf_range(-3, 3)
		)
		var rng_rot := Vector3(
			randf_range(-10, 10),
			randf_range(-10, 10),
			randf_range(-10, 10)
		)

		var tween := part.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tween.set_parallel(true)
		tween.tween_property(part, "position", world_pos + rng_vel, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(part, "position:y", world_pos.y - 5, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.3)
		tween.tween_property(part, "rotation", world_rot + rng_rot, 1.2)
		tween.tween_property(part, "scale", Vector3.ZERO, 0.4).set_delay(0.8)

	visible = false
	_wait_serial += 1
	var serial := _wait_serial
	var timer := get_tree().create_timer(1.5)
	timer.timeout.connect(func(): _end_explosion(serial))

# The crash or finish is playing out and the ship takes no input
func is_waiting() -> bool:
	return _state != State.NORMAL

# Ends the crash or finish wait now instead of when its timer runs out
func skip_wait():
	if _state == State.EXPLODING:
		_end_explosion(_wait_serial)
	elif _state == State.WARPING and _warp_tween and _warp_tween.is_valid():
		_warp_tween.kill()
		_warp_tween = null
		warped.emit()

# A timer from a crash that was already skipped or reset must not end the next one
func _end_explosion(serial: int):
	if serial != _wait_serial or _state != State.EXPLODING:
		return
	_wait_serial += 1
	exploded.emit()

func reset_ship():
	PerfMonitor.mark("ship_reset")
	_state = State.NORMAL
	visible = true
	scale = Vector3.ONE
	global_position = _start_position
	reset_physics_interpolation()
	_vertical_velocity = 0
	_was_on_floor = true
	_jump_airborne = false
	_locked_lateral = 0.0
	_drift = 0.0
	_frost.clear()
	_can_jump = true
	_press_age = JUMP_BUFFER_TICKS + 1
	_bouncing = false
	_jumped = false
	_autopilot_can_jump = true
	current_speed = 12.0
	if _warp_trail:
		_warp_trail.queue_free()
		_warp_trail = null
	# Clean up debris and rebuild ship
	for d in _debris:
		if is_instance_valid(d):
			d.queue_free()
	_debris.clear()
	_ship_parts.clear()
	_build_ship_mesh()

func _compute_autopilot() -> Dictionary:
	var game = get_parent()
	return Autopilot.compute(game._grid, game._tunnels, game._cols,
		global_position, current_speed, max_speed, lateral_speed,
		is_on_floor(), _autopilot_can_jump, _vertical_velocity,
		2.0 * jump_velocity / gravity, game._row_base)
