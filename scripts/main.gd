extends Node2D

const LOOP_DURATION: float = 10.0
const ARENA_CENTER: Vector2 = Vector2(360.0, 640.0)
const ARENA_SIZE: Vector2 = Vector2(720.0, 1280.0)

@export var ghost_scene: PackedScene = preload("res://scenes/ghost.tscn")
@export var enemy_scene: PackedScene = preload("res://scenes/enemy.tscn")
@export var ranged_enemy_scene: PackedScene = preload("res://scenes/ranged_enemy.tscn")
@export var death_particles_scene: PackedScene = preload("res://scenes/death_particles.tscn")

var wave: int = 1
var score: int = 0
var loop_time_left: float = LOOP_DURATION
var is_game_over: bool = false
var _is_started: bool = false
var _tutorial_step: int = 0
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
	ui.play_pressed.connect(_start_game)
	ui.quit_pressed.connect(func(): get_tree().quit())
	ui.replay_tutorial_pressed.connect(_replay_tutorial)
	ui.skip_tutorial_pressed.connect(_skip_tutorial)
	ui.rewarded_ad_pressed.connect(MonetizationManager.show_rewarded_ad)
	ui.remove_ads_pressed.connect(MonetizationManager.purchase_remove_ads)
	MonetizationManager.rewarded_ad_completed.connect(_on_rewarded_ad_completed)
	MonetizationManager.ads_removed_purchased.connect(_on_ads_removed_purchased)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	_refresh_hud()


func _start_game() -> void:
	_is_started = true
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
	if not SaveManager.tutorial_done:
		_tutorial_step = 1
		ui.show_banner("STEP 1: Drag joystick (or WASD) to MOVE!")
		ui.set_skip_tutorial_visible(true)
	else:
		_tutorial_step = 0
		ui.hide_banner()
		ui.set_skip_tutorial_visible(false)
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

	if not _is_started or is_game_over:
		return

	if _tutorial_step == 1:
		if player.global_position.distance_to(ARENA_CENTER) > 60.0:
			_tutorial_step = 2
			ui.show_banner("STEP 2: Tap SLASH (or Space) to defeat the enemy!")
			var dummy := enemy_scene.instantiate()
			dummy.speed = 65.0
			dummy.global_position = ARENA_CENTER + Vector2(0, -220)
			dummy.died.connect(_on_tutorial_enemy_died)
			enemies_container.add_child(dummy)
		return
	elif _tutorial_step > 1:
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
	ui.show_banner("WAVE %d — ECHO SPAWNED!" % wave, 2.0)
	_spawn_wave(wave)
	_refresh_hud()


func _spawn_wave(wave_num: int) -> void:
	var count := 3 + wave_num * 2
	for i in count:
		var use_ranged := wave_num >= 2 and randf() < 0.3
		var enemy := ranged_enemy_scene.instantiate() if use_ranged else enemy_scene.instantiate()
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


func _on_tutorial_enemy_died(pos: Vector2) -> void:
	_on_enemy_died(pos)
	_tutorial_step = 3
	var recorded: Array[Dictionary] = player.get_recorded_frames()
	if recorded.size() > 0:
		var ghost := ghost_scene.instantiate()
		ghosts_container.add_child(ghost)
		ghost.setup(recorded)
	player.reset_for_new_loop(ARENA_CENTER)
	SfxManager.play_loop_reset()
	ui.show_banner("YOUR ECHO! Fight alongside it for 10s!", 10.0)
	for i in 2:
		var e := enemy_scene.instantiate()
		e.speed = 80.0
		e.global_position = _random_edge_position()
		e.died.connect(_on_enemy_died)
		enemies_container.add_child(e)
	_refresh_hud()
	get_tree().create_timer(10.0).timeout.connect(func():
		if _tutorial_step == 3:
			_tutorial_step = 4
			ui.show_banner("DODGE & SLASH! Orange enemies shoot bolts!")
			var ranged := ranged_enemy_scene.instantiate()
			ranged.global_position = ARENA_CENTER + Vector2(0, -260)
			ranged.died.connect(_on_tutorial_ranged_died)
			enemies_container.add_child(ranged)
	)


func _on_tutorial_ranged_died(pos: Vector2) -> void:
	_on_enemy_died(pos)
	if _tutorial_step == 4:
		_tutorial_step = 0
		_is_started = false
		SaveManager.set_tutorial_done(true)
		player.process_mode = Node.PROCESS_MODE_DISABLED
		ui.show_tutorial_complete()


func _skip_tutorial() -> void:
	_tutorial_step = 0
	_is_started = false
	SaveManager.set_tutorial_done(true)
	for child in ghosts_container.get_children():
		child.queue_free()
	for child in enemies_container.get_children():
		child.queue_free()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.reset_full(ARENA_CENTER)
	ui.show_home_screen()


func _replay_tutorial() -> void:
	SaveManager.set_tutorial_done(false)
	_start_game()


func _on_rewarded_ad_completed() -> void:
	_bonus_ghost_pending = true
	_start_game()


func _restart_game() -> void:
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
