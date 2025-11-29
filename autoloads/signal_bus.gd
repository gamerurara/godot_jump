extends Node

# Health and MP signals
signal player_health_changed(current: int, max_health: int)
signal player_mp_changed(current: int, max_mp: int)

# Cooldown signals
signal skill_cooldown_started(skill_id: int, duration: float)
signal skill_cooldown_updated(skill_id: int, remaining: float)
signal skill_cooldown_finished(skill_id: int)

# Enemy signals
signal minion_health_changed(minion_id: int, current: int, max_health: int)
signal boss_health_changed(current: int, max_health: int)
signal boss_phase_changed(phase: String)

# Battle status signals
signal battle_won()
signal battle_lost()
signal dodge_status_changed(can_dodge: bool)

# Player combat signals
signal player_attacked(damage: int, position: Vector2, attack_type: String)
signal player_skill_used(skill_id: int, position: Vector2)
signal player_dodged(position: Vector2)

# Initialize or reset signals
func reset_battle() -> void:
    pass
