class_name CombatEffects
extends Node
## Sounds and impact sparks for every fighter, driven by match events.

## Several takes of each sound, picked at random.
const SOUNDS := {
	&"swing_light": [
		preload("res://audio/swing_light_1.wav"),
		preload("res://audio/swing_light_2.wav"),
		preload("res://audio/swing_light_3.wav"),
	],
	&"swing_medium": [
		preload("res://audio/swing_medium_1.wav"),
		preload("res://audio/swing_medium_2.wav"),
		preload("res://audio/swing_medium_3.wav"),
	],
	&"swing_heavy": [
		preload("res://audio/swing_heavy_1.wav"),
		preload("res://audio/swing_heavy_2.wav"),
		preload("res://audio/swing_heavy_3.wav"),
	],
	&"hit_light": [
		preload("res://audio/hit_light_1.wav"),
		preload("res://audio/hit_light_2.wav"),
		preload("res://audio/hit_light_3.wav"),
		preload("res://audio/hit_light_4.wav"),
	],
	&"hit_heavy": [
		preload("res://audio/hit_heavy_1.wav"),
		preload("res://audio/hit_heavy_2.wav"),
		preload("res://audio/hit_heavy_3.wav"),
		preload("res://audio/hit_heavy_4.wav"),
	],
	&"hit_wall": [
		preload("res://audio/hit_wall_1.wav"),
		preload("res://audio/hit_wall_2.wav"),
		preload("res://audio/hit_wall_3.wav"),
	],
	&"kill": [
		preload("res://audio/kill_1.wav"),
	],
	&"hit_deep": [preload("res://audio/hit_deep_1.wav"), preload("res://audio/hit_deep_2.wav")],
	&"kill_deep": [preload("res://audio/kill_deep_1.wav")],
	&"swing_deep": [preload("res://audio/swing_deep_1.wav"), preload("res://audio/swing_deep_2.wav")],
	&"slide": [preload("res://audio/slide_1.wav"), preload("res://audio/slide_2.wav")],
	&"bray": [preload("res://audio/bray_1.wav")],
	&"wind_small": [preload("res://audio/wind_small_1.wav")],
	&"wind_big": [preload("res://audio/wind_big_1.wav")],
	&"wind_burst": [preload("res://audio/wind_burst_1.wav")],
	&"bull_snort": [preload("res://audio/bull_snort_1.wav")],
	&"bull_charge": [preload("res://audio/bull_charge_1.wav")],
	&"bull_rage": [preload("res://audio/bull_rage_1.wav")],
	&"rock_lift": [preload("res://audio/rock_lift_1.wav")],
	&"rock_break": [preload("res://audio/rock_break_1.wav")],
	&"slam": [preload("res://audio/slam_1.wav")],
	&"fire_burst": [preload("res://audio/fire_burst_1.wav")],
	&"fire_ignite": [preload("res://audio/fire_ignite_1.wav")],
	&"fire_shield": [preload("res://audio/fire_shield_1.wav")],
	&"beam_charge": [preload("res://audio/beam_charge_1.wav")],
	&"beam_fire": [preload("res://audio/beam_fire_1.wav")],
	&"smoke": [preload("res://audio/smoke_1.wav")],
	&"smoke_burst": [preload("res://audio/smoke_burst_1.wav")],
	&"chain_spin": [preload("res://audio/chain_spin_1.wav")],
	&"chain_throw": [preload("res://audio/chain_throw_1.wav")],
	&"chain_hit": [preload("res://audio/chain_hit_1.wav")],
	&"crow_call": [preload("res://audio/crow_call_1.wav")],
	&"wing_flap": [preload("res://audio/wing_flap_1.wav")],
	&"shadow_walk": [preload("res://audio/shadow_walk_1.wav")],
	&"flurry": [preload("res://audio/flurry_1.wav")],
	&"giant_crow": [preload("res://audio/giant_crow_1.wav")],
	&"shadow_mark": [preload("res://audio/shadow_mark_1.wav")],
	&"shadow_cut": [preload("res://audio/shadow_cut_1.wav")],
	&"claw_circle": [preload("res://audio/claw_circle_1.wav")],
	&"pounce": [preload("res://audio/pounce_1.wav")],
	&"blood_drain": [preload("res://audio/blood_drain_1.wav")],
	&"blood_cloud": [preload("res://audio/blood_cloud_1.wav")],
	&"feast_mark": [preload("res://audio/feast_mark_1.wav")],
	&"zap_orb": [preload("res://audio/zap_orb_1.wav")],
	&"zap_burst": [preload("res://audio/zap_burst_1.wav")],
	&"zap_dash": [preload("res://audio/zap_dash_1.wav")],
	&"thunder_mark": [preload("res://audio/thunder_mark_1.wav")],
	&"thunder": [preload("res://audio/thunder_1.wav")],
	&"bolt_charge": [preload("res://audio/bolt_charge_1.wav")],
	&"big_bolt": [preload("res://audio/big_bolt_1.wav")],
	&"iai": [preload("res://audio/iai_1.wav")],
	&"guard_up": [preload("res://audio/guard_up_1.wav")],
	&"parry": [preload("res://audio/parry_1.wav")],
	&"parry_miss": [preload("res://audio/parry_miss_1.wav")],
	&"blade_wave": [preload("res://audio/blade_wave_1.wav")],
	&"dragon_call": [preload("res://audio/dragon_call_1.wav")],
	&"dragon_roar": [preload("res://audio/dragon_roar_1.wav")],
	&"dragon_bite": [preload("res://audio/dragon_bite_1.wav")],
	&"dragon_dive": [preload("res://audio/dragon_dive_1.wav")],
	&"dragon_cut": [preload("res://audio/dragon_cut_1.wav")],
	&"shade_whirl": [preload("res://audio/shade_whirl_1.wav")],
	&"shade_throw": [preload("res://audio/shade_throw_1.wav")],
	&"shade_step": [preload("res://audio/shade_step_1.wav")],
	&"sharpen": [preload("res://audio/sharpen_1.wav")],
	&"umbra": [preload("res://audio/umbra_1.wav")],
}
## Blows at least this strong use the heavy sounds.
const HEAVY_KNOCKBACK := 4.0
## Seconds until the deep part of a swing is loudest.
const SWING_DEEP_LEAD := 0.1

@export var match_: Match
@export var local: LocalPlayer


## A hit that the host confirms within this time has been heard already.
const HEARD_MSEC := 500

var _screen := ScreenFx.new()
## Own hits that sounded before the host confirmed them: victim -> time.
var _heard: Dictionary[int, int] = {}
## Dust below whoever slides.
var _slides: Dictionary[int, CPUParticles3D] = {}


func _ready() -> void:
	HighFx.local = local
	_screen.local = local
	add_child(_screen)
	match_.fighter_attacked.connect(_on_attacked)
	match_.fighter_damaged.connect(_on_damaged)
	match_.fighter_died.connect(_on_died)
	match_.session_reset.connect(func() -> void: _heard.clear())
	local.struck.connect(_on_struck)


func _process(_delta: float) -> void:
	for id: int in _slides.keys():
		var fighter: Fighter = match_.fighters.get(id)
		if fighter == null or not fighter.shows_slide():
			_slides[id].emitting = false
			_slides.erase(id)
	if not match_.active:
		return
	for fighter: Fighter in match_.fighters.values():
		# Neither sound nor dust may give away somebody who hides.
		if not fighter.shows_slide() or fighter.model != null and fighter.model._cloaked:
			continue
		var feet := _chest(fighter) - Vector3.UP * 1.05
		if not _slides.has(fighter.id):
			play_at(match_, &"slide", feet, 3.0, 1.1)
			_slides[fighter.id] = _dust(feet)
		_slides[fighter.id].global_position = feet


## The own blow is heard at the moment of the contact, not when the host has answered.
func _on_struck(victims: Array[Fighter], push: float) -> void:
	var me := match_.local_fighter()
	for victim in victims:
		if victim.has_status(&"guard"):
			continue
		if victim.has_status(&"parry") and me != null \
				and Parry.is_in_front(victim, ((match_.seen_position(victim) - me.global_position) * Vector3(1.0, 0.0, 1.0)).normalized()):
			# Most likely turned away. If not, the host says so.
			continue
		_heard[victim.id] = Time.get_ticks_msec()
		_play_hit(victim, push, OWN_GAIN)
		if Feel.has_weight() and me != null:
			# The victim stops and leans along with the blade, or the stop would only be half of one.
			var way := (match_.seen_position(victim) - me.global_position) * Vector3(1.0, 0.0, 1.0)
			victim.show_blow((way.normalized() + Vector3.UP * 0.4) * push, Feel.stop_seconds(push))


## Hits of the player are a little louder than those of others.
const OWN_GAIN := 2.5


func _play_hit(victim: Fighter, push: float, gain := 0.0) -> void:
	var strong := push >= HEAVY_KNOCKBACK - 0.1
	play_at(match_, &"hit_heavy" if strong else &"hit_light", _chest(victim), gain)
	if Feel.has_weight():
		var weight := clampf(push / Feel.MOST_PUSH, 0.0, 1.0)
		play_at(match_, &"hit_deep", _chest(victim), gain + lerpf(-3.0, 2.0, weight), lerpf(1.25, 0.85, weight))
	elif strong and Feel.on:
		play_at(match_, &"hit_deep", _chest(victim), gain)


func _was_heard(victim: Fighter, attacker: Fighter) -> bool:
	if attacker == null or attacker != match_.local_fighter() or not _heard.has(victim.id):
		return false
	var at := _heard[victim.id]
	_heard.erase(victim.id)
	return Time.get_ticks_msec() - at < HEARD_MSEC


static func play_at(parent: Node, sound: StringName, at: Vector3, gain := 0.0, pitch := 1.0) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = SOUNDS[sound].pick_random()
	player.pitch_scale = pitch * randf_range(0.92, 1.08)
	player.unit_size = 7.0
	player.volume_db = -5.0 + gain
	player.max_db = -5.0 + gain
	player.max_distance = 60.0
	player.finished.connect(player.queue_free)
	parent.add_child(player)
	player.global_position = at
	player.play()


func _on_attacked(fighter: Fighter, heavy: bool) -> void:
	# Each take is loudest just before a blow with this windup connects.
	var windup := fighter.stats.weapon.windup(heavy)
	var sound := &"swing_light"
	if windup > 0.3:
		sound = &"swing_heavy"
	elif windup > 0.1:
		sound = &"swing_medium"
	play_at(match_, sound, _chest(fighter))
	if windup > 0.1 and Feel.has_weight():
		get_tree().create_timer(maxf(windup - SWING_DEEP_LEAD, 0.01), false).timeout.connect(_push_air.bind(fighter.id, heavy))
	if heavy:
		get_tree().create_timer(windup, false).timeout.connect(_break_ground.bind(fighter.id))


## The air that a heavy weapon pushes out of its way.
func _push_air(id: int, heavy: bool) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or fighter.health <= 0 or fighter.model != null and not fighter.model._attack_active:
		return
	var weight := clampf(fighter.stats.weapon.knockback(heavy) / Feel.MOST_PUSH, 0.0, 1.0)
	play_at(match_, &"swing_deep", _chest(fighter), lerpf(-2.0, 4.0, weight), lerpf(1.15, 0.85, weight))


## A heavy blow goes on into the ground in front of the fighter.
func _break_ground(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	# The marks must not give away somebody who hides, or belong to somebody who was struck down before the hit.
	if fighter == null or fighter.health <= 0 or fighter.model != null and (fighter.model._cloaked or not fighter.model._attack_active):
		return
	var feet := fighter.visual.global_position if fighter.visual != null else fighter.global_position
	var forward := -fighter.visual.global_basis.z if fighter.visual != null else Melee.aim_direction(fighter.look_yaw, 0.0)
	GroundBlow.land(match_, feet, forward, 1.55, BlowTheme.of(fighter.stats.display_name))


func _on_damaged(victim: Fighter, attacker: Fighter, impulse: Vector3) -> void:
	var me := match_.local_fighter()
	if impulse == Vector3.ZERO:
		# Continuous damage, such as a whirlwind.
		if victim == me:
			local.add_shake(0.45)
		return
	var push := Vector2(impulse.x, impulse.z).length()
	var strong := push >= HEAVY_KNOCKBACK - 0.1
	if not _was_heard(victim, attacker):
		_play_hit(victim, push)
	if victim.model != null:
		victim.model.ignite(attacker.stats.color if attacker != null else Color(1.0, 0.6, 0.2), strong)
	if attacker != null and attacker.model != null:
		attacker.model.land_blow(strong)
	if victim == me:
		local.take_hit(attacker, strong)
		_screen.hurt(0.8 if strong else 0.45)
		return
	var from := attacker.global_position if attacker != null else victim.global_position
	var contact := _chest(victim) + (from - victim.global_position).normalized() * 0.5
	if Graphics.high:
		var theme := BlowTheme.of(attacker.stats.display_name) if attacker != null else {}
		var away := victim.global_position - from
		HighFx.strike(match_, contact, away, strong, theme.get("color", Color(1.0, 0.62, 0.22)))
		if not theme.is_empty():
			Petals.burst(match_, contact, away.normalized(), theme, 14 if strong else 6, 6.0 if strong else 4.0)
	else:
		_sparks(contact, strong)


func _on_died(victim: Fighter, attacker: Fighter) -> void:
	if Graphics.high and not match_.through_eyes(victim):
		HighFx.death(match_, _chest(victim), victim.stats.color)
	if attacker != null and attacker == match_.local_fighter():
		play_at(match_, &"kill", _chest(attacker))
		if Feel.on and attacker != victim:
			play_at(match_, &"kill_deep", _chest(attacker))
			local.feel_kill()
			_screen.triumph()


func _chest(fighter: Fighter) -> Vector3:
	var feet := fighter.visual.global_position if fighter.visual != null else fighter.global_position
	return feet + Vector3.UP * 1.1


## A trail of dust that is moved along with the feet and goes out by itself.
func _dust(feet: Vector3) -> CPUParticles3D:
	var dust := CPUParticles3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * 0.55
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.74, 0.69, 0.61, 0.34)
	material.albedo_texture = soft
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	# Set where it is needed at once: a node that slides there from the middle of the map leaves dust on its way.
	dust.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	dust.position = feet
	dust.mesh = mesh
	dust.amount = 30
	dust.lifetime = 0.45
	dust.local_coords = false
	dust.spread = 60.0
	dust.direction = Vector3.UP
	dust.gravity = Vector3.UP * 0.6
	dust.initial_velocity_min = 0.4
	dust.initial_velocity_max = 1.5
	dust.scale_amount_min = 0.6
	dust.scale_amount_max = 1.5
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 0.45))
	shrink.add_point(Vector2(0.25, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	dust.scale_amount_curve = shrink
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match_.add_child(dust)
	get_tree().create_timer(2.5, false).timeout.connect(dust.queue_free)
	return dust


func _sparks(at: Vector3, strong: bool) -> void:
	_flash(at, strong)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.9, 0.35)
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.07, 0.24, 0.04) * (1.5 if strong else 1.0)
	mesh.material = material
	var burst := CPUParticles3D.new()
	burst.mesh = mesh
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = 18 if strong else 8
	burst.lifetime = 0.3
	burst.spread = 180.0
	burst.gravity = Vector3.DOWN * 6.0
	burst.initial_velocity_min = 4.0
	burst.initial_velocity_max = 9.0 if strong else 6.0
	burst.particle_flag_align_y = true
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	burst.scale_amount_curve = shrink
	burst.finished.connect(burst.queue_free)
	match_.add_child(burst)
	burst.global_position = at
	burst.emitting = true


## A cartoon star that pops at the point of impact.
func _flash(at: Vector3, strong: bool) -> void:
	var points := 8
	var mesh := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for layer: Array in [[1.0, Color(1.0, 0.72, 0.15), 0.0], [0.62, Color(1.0, 1.0, 0.9), 0.01]]:
		for i in points * 2:
			mesh.surface_set_color(layer[1])
			mesh.surface_add_vertex(Vector3(0.0, 0.0, layer[2]))
			for corner: int in [i, i + 1]:
				var radius: float = layer[0] * (1.0 if corner % 2 == 0 else 0.42)
				var angle: float = TAU * corner / (points * 2)
				mesh.surface_add_vertex(Vector3(cos(angle) * radius, sin(angle) * radius, layer[2]))
	mesh.surface_end()
	var star := MeshInstance3D.new()
	star.mesh = mesh
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match_.add_child(star)
	star.global_position = at
	var size := 0.75 if strong else 0.38
	star.scale = Vector3.ONE * size * 0.4
	var tween := star.create_tween()
	tween.tween_property(star, "scale", Vector3.ONE * size, 0.05)
	tween.tween_property(star, "scale", Vector3.ONE * 0.01, 0.11)
	tween.tween_callback(star.queue_free)
