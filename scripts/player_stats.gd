extends Node

class_name PlayerStats

@export var max_health: int = 100
@export var max_mp: int = 50
@export var dodge_cooldown: float = 3.0

var current_health: int
var current_mp: int
var last_dodge_time: float = 0.0

func _ready() -> void:
	current_health = max_health
	current_mp = max_mp

func take_damage(amount: int) -> void:
	current_health = max(0, current_health - amount)
	if SignalBus:
		SignalBus.player_health_changed.emit(current_health, max_health)
	
	if current_health == 0:
		if SignalBus:
			SignalBus.battle_lost.emit()

func recover_health(amount: int) -> void:
	current_health = min(max_health, current_health + amount)
	if SignalBus:
		SignalBus.player_health_changed.emit(current_health, max_health)

func spend_mp(amount: int) -> bool:
	if current_mp >= amount:
		current_mp -= amount
		if SignalBus:
			SignalBus.player_mp_changed.emit(current_mp, max_mp)
		return true
	return false

func recover_mp(amount: int) -> void:
	current_mp = min(max_mp, current_mp + amount)
	if SignalBus:
		SignalBus.player_mp_changed.emit(current_mp, max_mp)

func can_dodge_now() -> bool:
	return Time.get_ticks_msec() / 1000.0 - last_dodge_time >= dodge_cooldown

func use_dodge() -> bool:
	if can_dodge_now():
		last_dodge_time = Time.get_ticks_msec() / 1000.0
		if SignalBus:
			SignalBus.dodge_status_changed.emit(false)
		return true
	return false

func reset() -> void:
	current_health = max_health
	current_mp = max_mp
	last_dodge_time = 0.0
