extends CanvasLayer

signal slash_pressed
signal restart_pressed
signal play_pressed
signal quit_pressed
signal replay_tutorial_pressed
signal skip_tutorial_pressed
signal rewarded_ad_pressed
signal remove_ads_pressed
signal joystick_moved(vec: Vector2)

const WALKTHROUGH_CARDS: Array[Dictionary] = [
	{
		"title": "1. MOVE & SLASH",
		"body": "Use WASD / Arrows + Space (or the touch joystick + SLASH button) to fight neon enemies."
	},
	{
		"title": "2. 10-SECOND LOOP",
		"body": "Every 10 seconds the arena resets and spawns an Echo clone of your past self."
	},
	{
		"title": "3. BUILD YOUR SQUAD",
		"body": "Echoes replay your exact moves and slashes—stack them to clear waves!"
	}
]

var _card_idx: int = 0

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
@onready var start_screen: ColorRect = $StartScreen
@onready var quit_button: Button = $StartScreen/QuitButton
@onready var home_stats_label: Label = $StartScreen/HomeStatsLabel
@onready var play_button: Button = $StartScreen/CenterVBox/PlayButton
@onready var tutorial_button: Button = $StartScreen/CenterVBox/TutorialButton
@onready var home_remove_ads_button: Button = $StartScreen/CenterVBox/HomeRemoveAdsButton
@onready var banner_label: Label = $BannerLabel
@onready var skip_tutorial_button: Button = $TopHUD/StatsRow/SkipTutorialButton
@onready var pause_panel: PanelContainer = $PausePanel
@onready var resume_button: Button = $PausePanel/VBox/ResumeButton
@onready var replay_tut_button: Button = $PausePanel/VBox/ReplayTutButton
@onready var pause_quit_button: Button = $PausePanel/VBox/PauseQuitButton
@onready var tutorial_complete_panel: PanelContainer = $TutorialCompletePanel
@onready var tutorial_home_button: Button = $TutorialCompletePanel/VBox/HomeButton


func _ready() -> void:
	game_over_panel.visible = false
	start_screen.visible = true
	refresh_home_screen()
	joystick.output_changed.connect(func(v: Vector2): joystick_moved.emit(v))
	slash_button.pressed.connect(func(): slash_pressed.emit())
	restart_button.pressed.connect(func(): restart_pressed.emit())
	rewarded_ad_button.pressed.connect(func(): rewarded_ad_pressed.emit())
	remove_ads_button.pressed.connect(func(): remove_ads_pressed.emit())
	play_button.pressed.connect(func():
		start_screen.visible = false
		play_pressed.emit()
	)
	tutorial_button.pressed.connect(func():
		start_screen.visible = false
		replay_tutorial_pressed.emit()
	)
	home_remove_ads_button.pressed.connect(func(): remove_ads_pressed.emit())
	quit_button.pressed.connect(func(): quit_pressed.emit())
	resume_button.pressed.connect(func():
		pause_panel.visible = false
		get_tree().paused = false
	)
	replay_tut_button.pressed.connect(func():
		pause_panel.visible = false
		get_tree().paused = false
		replay_tutorial_pressed.emit()
	)
	pause_quit_button.pressed.connect(func():
		get_tree().paused = false
		quit_pressed.emit()
	)
	skip_tutorial_button.pressed.connect(func():
		skip_tutorial_pressed.emit()
	)
	tutorial_home_button.pressed.connect(func():
		tutorial_complete_panel.visible = false
		skip_tutorial_pressed.emit()
	)


func show_banner(msg: String, duration: float = 0.0) -> void:
	banner_label.text = msg
	banner_label.visible = true
	if duration > 0.0:
		get_tree().create_timer(duration).timeout.connect(func():
			if banner_label.text == msg:
				banner_label.visible = false
		)


func hide_banner() -> void:
	banner_label.visible = false


func set_skip_tutorial_visible(show_skip: bool) -> void:
	skip_tutorial_button.visible = show_skip


func show_tutorial_complete() -> void:
	hide_banner()
	skip_tutorial_button.visible = false
	tutorial_complete_panel.visible = true


func show_home_screen() -> void:
	hide_banner()
	skip_tutorial_button.visible = false
	refresh_home_screen()
	start_screen.visible = true


func refresh_home_screen() -> void:
	home_stats_label.text = "BEST: %d  |  COINS: %d" % [SaveManager.high_score, SaveManager.coins]
	home_remove_ads_button.visible = not SaveManager.ads_removed


func update_timer(time_left: float, duration: float) -> void:
	timer_bar.max_value = duration
	timer_bar.value = time_left


func update_stats(wave: int, hp: int, max_hp: int, ghosts: int, score: int, coins: int) -> void:
	wave_label.text = "WAVE %d" % wave
	hp_label.text = "HP ∞"
	ghost_label.text = "ECHOES %d" % ghosts
	score_label.text = "SCORE %d" % score
	coins_label.text = "COINS %d" % coins


func show_game_over(wave: int, score: int, high_score: int, coins: int) -> void:
	final_stats_label.text = "Reached Wave %d\nScore: %d  |  Best: %d\nCoins: %d" % [wave, score, high_score, coins]
	remove_ads_button.visible = not SaveManager.ads_removed
	game_over_panel.visible = true


func hide_game_over() -> void:
	game_over_panel.visible = false
