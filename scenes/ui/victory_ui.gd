extends CanvasLayer

# Exported settings
@export var banner_color: Color = Color.GOLD
@export var banner_text_color: Color = Color.WHITE
@export var banner_scale: float = 1.0
@export var animation_duration: float = 0.5

@onready var victory_banner = $VictoryBanner
@onready var victory_label = $VictoryBanner/Label

var is_visible_flag: bool = false

func _ready() -> void:
	# Initially hidden
	victory_banner.visible = false
	setup_banner()
	connect_signals()

func setup_banner() -> void:
	victory_banner.custom_minimum_size = Vector2(400, 100)
	victory_banner.color = banner_color
	
	victory_label.text = "VICTORY!"
	victory_label.add_theme_font_size_override("font_size", 48)
	victory_label.add_theme_color_override("font_color", banner_text_color)

func connect_signals() -> void:
	if SignalBus:
		SignalBus.battle_won.connect(_on_battle_won)

func _on_battle_won() -> void:
	show_victory_banner()

func show_victory_banner() -> void:
	if is_visible_flag:
		return
	
	is_visible_flag = true
	victory_banner.visible = true
	
	# Animate the banner entrance
	var tween = create_tween()
	victory_banner.scale = Vector2(0, 0)
	tween.tween_property(victory_banner, "scale", Vector2(banner_scale, banner_scale), animation_duration)
	tween.tween_callback(on_animation_complete)

func on_animation_complete() -> void:
	# Banner is now fully displayed
	pass

func hide_victory_banner() -> void:
	if not is_visible_flag:
		return
	
	is_visible_flag = false
	
	# Animate the banner exit
	var tween = create_tween()
	tween.tween_property(victory_banner, "scale", Vector2(0, 0), animation_duration)
	tween.tween_callback(func(): victory_banner.visible = false)

func reset() -> void:
	hide_victory_banner()
