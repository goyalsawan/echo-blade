extends Node

const SAVE_PATH: String = "user://save.json"

var high_score: int = 0
var coins: int = 0
var ads_removed: bool = false
var tutorial_done: bool = false


func _ready() -> void:
	load_data()


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		high_score = int(parsed.get("high_score", 0))
		coins = int(parsed.get("coins", 0))
		ads_removed = bool(parsed.get("ads_removed", false))
		tutorial_done = bool(parsed.get("tutorial_done", false))


func save_data() -> void:
	var data := {
		"high_score": high_score,
		"coins": coins,
		"ads_removed": ads_removed,
		"tutorial_done": tutorial_done,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))


func update_high_score(score: int) -> bool:
	if score > high_score:
		high_score = score
		save_data()
		return true
	return false


func add_coins(amount: int) -> void:
	coins += amount
	save_data()


func set_ads_removed(removed: bool) -> void:
	ads_removed = removed
	save_data()


func set_tutorial_done(done: bool) -> void:
	tutorial_done = done
	save_data()
