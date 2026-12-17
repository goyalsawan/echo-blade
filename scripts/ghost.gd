extends Node2D

var frames: Array[Dictionary] = []
var frame_idx: int = 0
var _was_slashing: bool = false
var _hit_this_slash: Array[Node] = []

@onready var slash_hitbox: Area2D = $SlashHitbox
@onready var slash_poly: Polygon2D = $SlashHitbox/SlashPolygon


func _ready() -> void:
	slash_hitbox.monitoring = false
	slash_poly.visible = false
	slash_hitbox.body_entered.connect(_on_slash_body_entered)


func setup(recorded: Array[Dictionary]) -> void:
	frames = recorded
	frame_idx = 0
	if frames.size() > 0:
		global_position = frames[0]["pos"]
		rotation = frames[0]["rot"]


func reset_loop() -> void:
	frame_idx = 0
	_was_slashing = false
	_hit_this_slash.clear()


func _physics_process(_delta: float) -> void:
	if frames.is_empty():
		return

	if frame_idx >= frames.size():
		frame_idx = frames.size() - 1

	var data: Dictionary = frames[frame_idx]
	global_position = data["pos"]
	rotation = data["rot"]

	var slashing: bool = data["slashing"]
	if slashing and not _was_slashing:
		_hit_this_slash.clear()

	_was_slashing = slashing
	slash_hitbox.monitoring = slashing
	slash_poly.visible = slashing

	frame_idx += 1


func _on_slash_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy") and not _hit_this_slash.has(body):
		_hit_this_slash.append(body)
		if body.has_method("take_damage"):
			body.take_damage(1)
