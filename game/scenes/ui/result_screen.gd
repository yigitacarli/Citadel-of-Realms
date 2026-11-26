class_name ResultScreen
extends Control

signal restart_requested

@onready var _title_label: Label = $CenterBox/Panel/VBox/TitleLabel
@onready var _stars_label: Label = $CenterBox/Panel/VBox/StarsLabel
@onready var _stats_label: Label = $CenterBox/Panel/VBox/StatsLabel
@onready var _restart_btn: Button = $CenterBox/Panel/VBox/RestartButton


func _ready() -> void:
	visible = false
	_restart_btn.pressed.connect(_on_restart_pressed)


func show_result(won: bool, stars: int, kills: int, gold: int) -> void:
	visible = true
	if won:
		_title_label.text = "ZAFER!"
		_title_label.modulate = Color(1.0, 0.86, 0.32, 1.0)
		var filled: int = clampi(stars, 1, 3)
		var star_text: String = ""
		for i in range(3):
			star_text += "★ " if i < filled else "☆ "
		_stars_label.text = star_text.strip_edges()
		_stars_label.visible = true
	else:
		_title_label.text = "YENİLGİ"
		_title_label.modulate = Color(0.95, 0.35, 0.32, 1.0)
		_stars_label.visible = false

	_stats_label.text = "Öldürülen Düşman: %d\nKazanılan Altın: %d" % [kills, gold]


func _on_restart_pressed() -> void:
	restart_requested.emit()
