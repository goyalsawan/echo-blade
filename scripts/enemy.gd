extends CharacterBody2D

signal died(pos: Vector2)

@export var speed: float = 155.0
@export var max_hp: int = 1

var hp: int = max_hp
var _target: Node2D = null

@onready var damage_area: Area2D = $DamageArea


func _ready() -> void:
	add_to_group("enemy")
	_target = get_tree().get_first_node_in_group("player")
	damage_area.body_entered.connect(_on_damage_area_body_entered)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group("player")
		return

	var dir := (_target.global_position - global_position).normalized()
	velocity = dir * speed
	move_and_slide()
	rotation = lerp_angle(rotation, dir.angle(), 10.0 * delta)


func take_damage(amount: int = 1) -> void:
	hp -= amount
	if hp <= 0:
		died.emit(global_position)
		queue_free()


func _on_damage_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(1)
