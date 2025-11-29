extends Node

class_name EnemyManager

var minions: Dictionary = {}
var boss: Dictionary = {
	"health": 200,
	"max_health": 200,
	"phase": "Normal",
	"active": false
}

var next_minion_id: int = 1

func _ready() -> void:
	pass

func add_minion(health: int) -> int:
	var minion_id = next_minion_id
	next_minion_id += 1
	
	minions[minion_id] = {
		"health": health,
		"max_health": health
	}
	
	if SignalBus:
		SignalBus.minion_health_changed.emit(minion_id, health, health)
	
	return minion_id

func damage_minion(minion_id: int, damage: int) -> void:
	if minion_id not in minions:
		return
	
	var minion = minions[minion_id]
	minion.health = max(0, minion.health - damage)
	
	if SignalBus:
		SignalBus.minion_health_changed.emit(minion_id, minion.health, minion.max_health)
	
	if minion.health == 0:
		minions.erase(minion_id)

func activate_boss() -> void:
	boss.active = true
	if SignalBus:
		SignalBus.boss_health_changed.emit(boss.health, boss.max_health)

func damage_boss(damage: int) -> void:
	if not boss.active:
		return
	
	boss.health = max(0, boss.health - damage)
	
	if SignalBus:
		SignalBus.boss_health_changed.emit(boss.health, boss.max_health)
	
	if boss.health == 0:
		boss.active = false
		if SignalBus:
			SignalBus.battle_won.emit()

func set_boss_phase(phase: String) -> void:
	boss.phase = phase
	if SignalBus:
		SignalBus.boss_phase_changed.emit(phase)

func heal_boss(amount: int) -> void:
	if not boss.active:
		return
	
	boss.health = min(boss.max_health, boss.health + amount)
	if SignalBus:
		SignalBus.boss_health_changed.emit(boss.health, boss.max_health)

func reset() -> void:
	minions.clear()
	next_minion_id = 1
	boss.health = boss.max_health
	boss.phase = "Normal"
	boss.active = false
