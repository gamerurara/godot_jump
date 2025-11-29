extends Node

@onready var hud = $HUD
@onready var victory_banner = $VictoryUI/VictoryBanner
@onready var player = $Player

func _ready() -> void:
    victory_banner.visible = false
    if SignalBus:
        SignalBus.battle_won.connect(_on_battle_won)

func _on_battle_won() -> void:
    show_victory_banner()

func show_victory_banner() -> void:
    victory_banner.visible = true
    var tween = create_tween()
    victory_banner.scale = Vector2(0, 0)
    tween.tween_property(victory_banner, "scale", Vector2(1.0, 1.0), 0.5)
