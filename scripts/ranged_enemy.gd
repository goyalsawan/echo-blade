extends CharacterBody2D

signal died(pos: Vector2)

@export var speed: float = 130.0
@export var max_hp: int = 1
@export var preferred_range: float = 280.0
@export var fire_interval: float = 2.2
@export var projectile_scene: PackedScene = preload("res://scenes/projectile.tscn")

var hp: int = max_hp
var _target: Node2D = null
var _fire_timer: float = 1.2


func _ready() -> void:
	add_to_group("enemy")
	_target = get_tree().get_first_node_in_group("player")


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group("player")
		return

	var to_target := _target.global_position - global_position
	var dist := to_target.length()
	var dir := to_target.normalized() if dist > 0.01 else Vector2.RIGHT

	if dist > preferred_range:
		velocity = dir * speed
	elif dist < preferred_range - 60.0:
		velocity = -dir * (speed * 0.6)
	else:
		velocity = Vector2(-dir.y, dir.x) * (speed * 0.5)

	move_and_slide()
	rotation = lerp_angle(rotation, dir.angle(), 10.0 * delta)

	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = fire_interval
		_shoot(dir)


func _shoot(dir: Vector2) -> void:
	var proj := projectile_scene.instantiate()
	proj.global_position = global_position + dir * 20.0
	proj.direction = dir
	proj.rotation = dir.angle()
	get_parent().add_child(proj)


func take_damage(amount: int = 1) -> void:
	hp -= amount
	if hp <= 0:
		died.emit(global_position)
		queue_free()
