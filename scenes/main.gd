extends Node

@onready var hud = $HUD
@onready var victory_banner = $VictoryUI/VictoryBanner

# For testing purposes
var player_hp: int = 100
var max_player_hp: int = 100
var player_mp: int = 50
var max_player_mp: int = 50
var can_dodge: bool = true

func _ready() -> void:
    victory_banner.visible = false
    if SignalBus:
        # Initialize player stats
        SignalBus.player_health_changed.emit(player_hp, max_player_hp)
        SignalBus.player_mp_changed.emit(player_mp, max_player_mp)
        SignalBus.dodge_status_changed.emit(can_dodge)
        SignalBus.battle_won.connect(_on_battle_won)

func _process(_delta: float) -> void:
    # Example: Demo controls for testing
    if Input.is_action_just_pressed("ui_up"):
        player_hp = min(player_hp + 10, max_player_hp)
        if SignalBus:
            SignalBus.player_health_changed.emit(player_hp, max_player_hp)
    
    if Input.is_action_just_pressed("ui_down"):
        player_hp = max(player_hp - 10, 0)
        if SignalBus:
            SignalBus.player_health_changed.emit(player_hp, max_player_hp)
    
    if Input.is_action_just_pressed("ui_left"):
        player_mp = max(player_mp - 10, 0)
        if SignalBus:
            SignalBus.player_mp_changed.emit(player_mp, max_player_mp)
    
    if Input.is_action_just_pressed("ui_right"):
        player_mp = min(player_mp + 10, max_player_mp)
        if SignalBus:
            SignalBus.player_mp_changed.emit(player_mp, max_player_mp)
    
    # Test victory banner (press V)
    if Input.is_action_just_pressed("ui_accept"):
        if SignalBus:
            SignalBus.battle_won.emit()
    
    # Test dodge status (press D)
    if Input.is_action_just_pressed("ui_select"):
        can_dodge = not can_dodge
        if SignalBus:
            SignalBus.dodge_status_changed.emit(can_dodge)

func _on_battle_won() -> void:
    show_victory_banner()

func show_victory_banner() -> void:
    victory_banner.visible = true
    var tween = create_tween()
    victory_banner.scale = Vector2(0, 0)
    tween.tween_property(victory_banner, "scale", Vector2(1.0, 1.0), 0.5)
