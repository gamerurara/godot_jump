extends Node

class_name SkillManager

# Skill definitions
var skills: Dictionary = {
	1: {"name": "Fireball", "cooldown": 2.0, "mp_cost": 20},
	2: {"name": "Ice Spell", "cooldown": 2.5, "mp_cost": 25},
	3: {"name": "Heal", "cooldown": 3.0, "mp_cost": 30},
	4: {"name": "Shield", "cooldown": 4.0, "mp_cost": 35}
}

var skill_cooldowns: Dictionary = {}
var update_timer: Timer

func _ready() -> void:
	# Initialize cooldowns
	for skill_id in skills.keys():
		skill_cooldowns[skill_id] = 0.0
	
	# Setup update timer
	update_timer = Timer.new()
	add_child(update_timer)
	update_timer.timeout.connect(_on_cooldown_update_tick)
	update_timer.wait_time = 0.1
	update_timer.start()

func use_skill(skill_id: int) -> bool:
	if skill_id not in skills:
		return false
	
	var skill = skills[skill_id]
	
	# Check if skill is on cooldown
	if skill_cooldowns[skill_id] > 0.0:
		return false
	
	# Start cooldown
	start_cooldown(skill_id, skill.cooldown)
	return true

func start_cooldown(skill_id: int, duration: float) -> void:
	skill_cooldowns[skill_id] = duration
	if SignalBus:
		SignalBus.skill_cooldown_started.emit(skill_id, duration)

func _on_cooldown_update_tick() -> void:
	for skill_id in skill_cooldowns.keys():
		if skill_cooldowns[skill_id] > 0.0:
			skill_cooldowns[skill_id] -= 0.1
			if SignalBus:
				SignalBus.skill_cooldown_updated.emit(skill_id, max(0.0, skill_cooldowns[skill_id]))
			
			# Check if cooldown finished
			if skill_cooldowns[skill_id] <= 0.0:
				skill_cooldowns[skill_id] = 0.0
				if SignalBus:
					SignalBus.skill_cooldown_finished.emit(skill_id)

func get_skill_info(skill_id: int) -> Dictionary:
	if skill_id in skills:
		return skills[skill_id].duplicate()
	return {}

func reset() -> void:
	for skill_id in skill_cooldowns.keys():
		skill_cooldowns[skill_id] = 0.0
