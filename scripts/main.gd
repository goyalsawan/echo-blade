extends Node2D

const LOOP_DURATION: float = 10.0
const ARENA_CENTER: Vector2 = Vector2(360.0, 640.0)
const ARENA_SIZE: Vector2 = Vector2(720.0, 1280.0)

@export var ghost_scene: PackedScene = preload("res://scenes/ghost.tscn")
@export var enemy_scene: PackedScene = preload("res://scenes/enemy.tscn")
@export var death_particles_scene: PackedScene = preload("res://scenes/death_particles.tscn")

var wave: int = 1
var score: int = 0
var loop_time_left: float = LOOP_DURATION
var is_game_over: bool = false
var _shake_strength: float = 0.0
var _bonus_ghost_pending: bool = false

@onready var camera: Camera2D = $Camera2D
@onready var player: CharacterBody2D = $Player
@onready var ghosts_container: Node2D = $GhostsContainer
@onready var enemies_container: Node2D = $EnemiesContainer
@onready var ui: CanvasLayer = $UI


func _ready() -> void:
	player.hp_changed.connect(_on_player_hp_changed)
	player.died.connect(_on_player_died)
	ui.slash_pressed.connect(player.trigger_slash)
	ui.joystick_moved.connect(player.set_joystick_input)
	ui.restart_pressed.connect(_restart_game)
	ui.rewarded_ad_pressed.connect(MonetizationManager.show_rewarded_ad)
	ui.remove_ads_pressed.connect(MonetizationManager.purchase_remove_ads)
	MonetizationManager.rewarded_ad_completed.connect(_on_rewarded_ad_completed)
	MonetizationManager.ads_removed_purchased.connect(_on_ads_removed_purchased)
	_start_game()


func _start_game() -> void:
	is_game_over = false
	wave = 1
	score = 0
	loop_time_left = LOOP_DURATION

	for child in ghosts_container.get_children():
		child.queue_free()
	for child in enemies_container.get_children():
		child.queue_free()

	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.reset_full(ARENA_CENTER)
	if _bonus_ghost_pending:
		_bonus_ghost_pending = false
		_spawn_bonus_ghost()
	ui.hide_game_over()
	_spawn_wave(wave)
	_refresh_hud()


func _physics_process(delta: float) -> void:
	if _shake_strength > 0.0:
		_shake_strength = max(0.0, _shake_strength - 28.0 * delta)
		camera.offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
	else:
		camera.offset = Vector2.ZERO

	if is_game_over:
		return

	loop_time_left -= delta
	ui.update_timer(max(0.0, loop_time_left), LOOP_DURATION)

	if loop_time_left <= 0.0:
		_trigger_loop_reset()


func _trigger_loop_reset() -> void:
	var recorded: Array[Dictionary] = player.get_recorded_frames()
	if recorded.size() > 0:
		var ghost := ghost_scene.instantiate()
		ghosts_container.add_child(ghost)
		ghost.setup(recorded)

	for ghost in ghosts_container.get_children():
		if ghost.has_method("reset_loop"):
			ghost.reset_loop()

	player.reset_for_new_loop(ARENA_CENTER)
	wave += 1
	loop_time_left = LOOP_DURATION
	SfxManager.play_loop_reset()
	_add_shake(5.0)
	_spawn_wave(wave)
	_refresh_hud()


func _spawn_wave(wave_num: int) -> void:
	var count := 3 + wave_num * 2
	for i in count:
		var enemy := enemy_scene.instantiate()
		enemy.global_position = _random_edge_position()
		enemy.died.connect(_on_enemy_died)
		enemies_container.add_child(enemy)


func _random_edge_position() -> Vector2:
	var margin := 40.0
	var side := randi() % 4
	match side:
		0:
			return Vector2(randf_range(margin, ARENA_SIZE.x - margin), margin)
		1:
			return Vector2(randf_range(margin, ARENA_SIZE.x - margin), ARENA_SIZE.y - margin)
		2:
			return Vector2(margin, randf_range(margin, ARENA_SIZE.y - margin))
		_:
			return Vector2(ARENA_SIZE.x - margin, randf_range(margin, ARENA_SIZE.y - margin))


func _on_enemy_died(pos: Vector2) -> void:
	score += 10
	SaveManager.add_coins(1)
	SfxManager.play_enemy_die()
	_add_shake(4.5)
	var fx := death_particles_scene.instantiate()
	fx.global_position = pos
	add_child(fx)
	_refresh_hud()


func _on_player_hp_changed(_current: int, _max_hp: int) -> void:
	_add_shake(8.0)
	_refresh_hud()


func _on_player_died() -> void:
	is_game_over = true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	SaveManager.update_high_score(score)
	ui.show_game_over(wave, score, SaveManager.high_score, SaveManager.coins)


func _add_shake(amount: float) -> void:
	_shake_strength = min(14.0, _shake_strength + amount)


func _restart_game() -> void:
	_start_game()


func _on_rewarded_ad_completed() -> void:
	_bonus_ghost_pending = true
	_start_game()


func _on_ads_removed_purchased() -> void:
	ui.remove_ads_button.visible = false


func _spawn_bonus_ghost() -> void:
	var frames: Array[Dictionary] = []
	for i in 600:
		var angle := float(i) * 0.05
		frames.append({
			"pos": ARENA_CENTER + Vector2(cos(angle), sin(angle)) * 110.0,
			"rot": angle + PI * 0.5,
			"slashing": (i % 30) < 10
		})
	var ghost := ghost_scene.instantiate()
	ghosts_container.add_child(ghost)
	ghost.setup(frames)


func _refresh_hud() -> void:
	ui.update_stats(wave, player.hp, player.max_hp, ghosts_container.get_child_count(), score, SaveManager.coins)
