extends CanvasLayer

signal slash_pressed
signal restart_pressed
signal rewarded_ad_pressed
signal remove_ads_pressed
signal joystick_moved(vec: Vector2)

@onready var timer_bar: ProgressBar = $TopHUD/TimerBar
@onready var wave_label: Label = $TopHUD/StatsRow/WaveLabel
@onready var hp_label: Label = $TopHUD/StatsRow/HPLabel
@onready var ghost_label: Label = $TopHUD/StatsRow/GhostLabel
@onready var score_label: Label = $TopHUD/StatsRow/ScoreLabel
@onready var coins_label: Label = $TopHUD/StatsRow/CoinsLabel
@onready var joystick: Control = $Controls/VirtualJoystick
@onready var slash_button: Button = $Controls/SlashButton
@onready var game_over_panel: PanelContainer = $GameOverPanel
@onready var final_stats_label: Label = $GameOverPanel/VBox/FinalStatsLabel
@onready var restart_button: Button = $GameOverPanel/VBox/RestartButton
@onready var rewarded_ad_button: Button = $GameOverPanel/VBox/RewardedAdButton
@onready var remove_ads_button: Button = $GameOverPanel/VBox/RemoveAdsButton


func _ready() -> void:
	game_over_panel.visible = false
	joystick.output_changed.connect(func(v: Vector2): joystick_moved.emit(v))
	slash_button.pressed.connect(func(): slash_pressed.emit())
	restart_button.pressed.connect(func(): restart_pressed.emit())
	rewarded_ad_button.pressed.connect(func(): rewarded_ad_pressed.emit())
	remove_ads_button.pressed.connect(func(): remove_ads_pressed.emit())


func update_timer(time_left: float, duration: float) -> void:
	timer_bar.max_value = duration
	timer_bar.value = time_left


func update_stats(wave: int, hp: int, max_hp: int, ghosts: int, score: int, coins: int) -> void:
	wave_label.text = "WAVE %d" % wave
	hp_label.text = "HP %d/%d" % [hp, max_hp]
	ghost_label.text = "ECHOES %d" % ghosts
	score_label.text = "SCORE %d" % score
	coins_label.text = "COINS %d" % coins


func show_game_over(wave: int, score: int, high_score: int, coins: int) -> void:
	final_stats_label.text = "Reached Wave %d\nScore: %d  |  Best: %d\nCoins: %d" % [wave, score, high_score, coins]
	remove_ads_button.visible = not SaveManager.ads_removed
	game_over_panel.visible = true


func hide_game_over() -> void:
	game_over_panel.visible = false
