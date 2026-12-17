extends CharacterBody2D

signal hp_changed(current_hp: int, max_hp: int)
signal died

@export var speed: float = 340.0
@export var max_hp: int = 5
@export var slash_duration: float = 0.18
@export var slash_cooldown: float = 0.32
@export var invuln_duration: float = 0.6

var hp: int = max_hp
var is_slashing: bool = false
var _slash_timer: float = 0.0
var _cooldown_timer: float = 0.0
var _invuln_timer: float = 0.0
var _joystick_input: Vector2 = Vector2.ZERO
var _hit_this_slash: Array[Node] = []

var recorded_frames: Array[Dictionary] = []

@onready var body_poly: Polygon2D = $BodyPolygon
@onready var slash_hitbox: Area2D = $SlashHitbox
@onready var slash_poly: Polygon2D = $SlashHitbox/SlashPolygon


func _ready() -> void:
	add_to_group("player")
	slash_hitbox.monitoring = false
	slash_poly.visible = false
	slash_hitbox.body_entered.connect(_on_slash_body_entered)
	hp_changed.emit(hp, max_hp)


func set_joystick_input(vec: Vector2) -> void:
	_joystick_input = vec


func trigger_slash() -> void:
	if _cooldown_timer > 0.0 or is_slashing:
		return
	is_slashing = true
	_slash_timer = slash_duration
	_cooldown_timer = slash_cooldown
	_hit_this_slash.clear()
	slash_hitbox.monitoring = true
	slash_poly.visible = true
	SfxManager.play_slash()


func _physics_process(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer -= delta
		body_poly.modulate.a = 0.4 if int(_invuln_timer * 20.0) % 2 == 0 else 1.0
	else:
		body_poly.modulate.a = 1.0

	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta

	if is_slashing:
		_slash_timer -= delta
		if _slash_timer <= 0.0:
			is_slashing = false
			slash_hitbox.monitoring = false
			slash_poly.visible = false

	if Input.is_action_just_pressed("slash"):
		trigger_slash()

	var move_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if _joystick_input.length() > 0.1:
		move_vec = _joystick_input

	if move_vec.length() > 1.0:
		move_vec = move_vec.normalized()

	velocity = move_vec * speed
	move_and_slide()

	if move_vec.length() > 0.1:
		rotation = lerp_angle(rotation, move_vec.angle(), 18.0 * delta)

	recorded_frames.append({
		"pos": global_position,
		"rot": rotation,
		"slashing": is_slashing
	})


func take_damage(amount: int = 1) -> void:
	if _invuln_timer > 0.0 or hp <= 0:
		return
	hp = max(0, hp - amount)
	_invuln_timer = invuln_duration
	SfxManager.play_player_hit()
	_trigger_hit_flash()
	hp_changed.emit(hp, max_hp)
	if hp <= 0:
		died.emit()


func _trigger_hit_flash() -> void:
	var mat := body_poly.material as ShaderMaterial
	if mat == null:
		return
	mat.set_shader_parameter("flash_amount", 1.0)
	var tween := create_tween()
	tween.tween_method(func(v: float): mat.set_shader_parameter("flash_amount", v), 1.0, 0.0, 0.16)


func reset_for_new_loop(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	recorded_frames.clear()


func reset_full(spawn_pos: Vector2) -> void:
	hp = max_hp
	_invuln_timer = 0.0
	is_slashing = false
	_slash_timer = 0.0
	_cooldown_timer = 0.0
	slash_hitbox.monitoring = false
	slash_poly.visible = false
	body_poly.modulate.a = 1.0
	reset_for_new_loop(spawn_pos)
	hp_changed.emit(hp, max_hp)


func get_recorded_frames() -> Array[Dictionary]:
	return recorded_frames.duplicate(true)


func _on_slash_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy") and not _hit_this_slash.has(body):
		_hit_this_slash.append(body)
		if body.has_method("take_damage"):
			body.take_damage(1)
