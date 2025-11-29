extends CharacterBody2D

class_name Player

@export var max_health: int = 100
@export var max_mp: int = 100
@export var health_regen: float = 1.0
@export var mp_regen: float = 2.0

@export var normal_attack_damage: int = 10
@export var normal_attack_cooldown: float = 0.5
@export var normal_attack_range: float = 50.0

@export var skill_configs: Array[Dictionary] = [
    {"name": "Fireball", "damage": 25, "cooldown": 2.0, "mp_cost": 20, "range": 200.0},
    {"name": "Ice Spell", "damage": 20, "cooldown": 2.5, "mp_cost": 25, "range": 180.0},
    {"name": "Lightning", "damage": 30, "cooldown": 3.0, "mp_cost": 30, "range": 220.0},
]

@export var dodge_cooldown: float = 3.0
@export var dodge_duration: float = 0.3
@export var dodge_distance: float = 100.0

@export var movement_speed: float = 200.0

var current_health: int
var current_mp: int
var last_attack_time: float = 0.0
var skill_last_cast_time: Array[float] = []
var last_dodge_time: float = 0.0
var is_dodging: bool = false
var dodge_direction: Vector2 = Vector2.ZERO
var dodge_start_time: float = 0.0

enum State { IDLE, MOVING, ATTACKING, DODGING }
var current_state: State = State.IDLE

var active_hitboxes: Array[Area2D] = []

signal player_attacked(damage: int, position: Vector2, attack_type: String)
signal player_skill_used(skill_id: int, position: Vector2)
signal player_dodged(position: Vector2)
signal player_health_changed(current: int, max_health: int)
signal player_mp_changed(current: int, max_mp: int)

func _ready() -> void:
    current_health = max_health
    current_mp = max_mp
    
    for _i in range(skill_configs.size()):
        skill_last_cast_time.append(0.0)
    
    emit_player_health_changed()
    emit_player_mp_changed()
    
    if SignalBus:
        SignalBus.player_health_changed.emit(current_health, max_health)
        SignalBus.player_mp_changed.emit(current_mp, max_mp)

func _process(delta: float) -> void:
    if current_health <= 0:
        return
    
    handle_input()
    handle_regen(delta)
    update_state()
    update_dodge(delta)

func handle_input() -> void:
    if current_state == State.DODGING:
        return
    
    if Input.is_action_just_pressed("ui_accept"):
        attempt_normal_attack()
    
    if Input.is_action_just_pressed("ui_1"):
        attempt_skill(0)
    
    if Input.is_action_just_pressed("ui_2"):
        attempt_skill(1)
    
    if Input.is_action_just_pressed("ui_3"):
        attempt_skill(2)
    
    if Input.is_action_just_pressed("ui_select"):
        attempt_dodge()

func attempt_normal_attack() -> void:
    var current_time = Time.get_ticks_msec() / 1000.0
    if current_time - last_attack_time < normal_attack_cooldown:
        return
    
    perform_normal_attack()
    last_attack_time = current_time

func perform_normal_attack() -> void:
    var damage = normal_attack_damage
    var attack_position = global_position + Vector2.RIGHT.rotated(global_rotation) * normal_attack_range
    
    spawn_hitbox(attack_position, normal_attack_range * 0.5, damage, "normal_attack")
    
    current_state = State.ATTACKING
    emit_player_attacked(damage, attack_position, "normal_attack")
    
    if SignalBus:
        SignalBus.player_health_changed.emit(current_health, max_health)

func attempt_skill(skill_id: int) -> void:
    if skill_id < 0 or skill_id >= skill_configs.size():
        return
    
    var skill_config = skill_configs[skill_id]
    var current_time = Time.get_ticks_msec() / 1000.0
    
    if current_time - skill_last_cast_time[skill_id] < skill_config.cooldown:
        return
    
    if not spend_mp(skill_config.mp_cost):
        return
    
    perform_skill(skill_id)
    skill_last_cast_time[skill_id] = current_time

func perform_skill(skill_id: int) -> void:
    var skill_config = skill_configs[skill_id]
    var damage = skill_config.damage
    var skill_position = global_position + Vector2.RIGHT.rotated(global_rotation) * skill_config.range
    
    spawn_hitbox(skill_position, skill_config.range * 0.3, damage, "skill_%d" % skill_id)
    
    current_state = State.ATTACKING
    emit_player_skill_used(skill_id, skill_position)
    
    if SignalBus:
        SignalBus.skill_cooldown_started.emit(skill_id, skill_config.cooldown)
        SignalBus.player_mp_changed.emit(current_mp, max_mp)

func attempt_dodge() -> void:
    var current_time = Time.get_ticks_msec() / 1000.0
    if current_time - last_dodge_time < dodge_cooldown:
        return
    
    if is_dodging:
        return
    
    perform_dodge()
    last_dodge_time = current_time

func perform_dodge() -> void:
    is_dodging = true
    dodge_start_time = Time.get_ticks_msec() / 1000.0
    current_state = State.DODGING
    
    var input_direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    if input_direction != Vector2.ZERO:
        dodge_direction = input_direction.normalized()
    else:
        dodge_direction = Vector2.RIGHT
    
    emit_player_dodged(global_position)
    
    if SignalBus:
        SignalBus.dodge_status_changed.emit(false)

func update_dodge(delta: float) -> void:
    if not is_dodging:
        return
    
    var current_time = Time.get_ticks_msec() / 1000.0
    var dodge_elapsed = current_time - dodge_start_time
    
    if dodge_elapsed < dodge_duration:
        global_position += dodge_direction * dodge_distance / dodge_duration * delta
    else:
        is_dodging = false
        current_state = State.IDLE
        if SignalBus:
            SignalBus.dodge_status_changed.emit(true)

func update_state() -> void:
    if current_state == State.ATTACKING:
        current_state = State.IDLE
    elif current_state == State.DODGING:
        pass
    else:
        current_state = State.IDLE

func handle_regen(delta: float) -> void:
    if current_health < max_health:
        current_health = min(current_health + int(health_regen * delta), max_health)
        emit_player_health_changed()
    
    if current_mp < max_mp:
        current_mp = min(current_mp + int(mp_regen * delta), max_mp)
        emit_player_mp_changed()

func spawn_hitbox(position: Vector2, radius: float, damage: int, attack_type: String) -> void:
    var hitbox = Area2D.new()
    hitbox.global_position = position
    hitbox.name = "Hitbox_%s" % attack_type
    hitbox.collision_layer = 0
    hitbox.collision_mask = 2
    
    var collision_shape = CollisionShape2D.new()
    var circle_shape = CircleShape2D.new()
    circle_shape.radius = radius
    collision_shape.shape = circle_shape
    
    hitbox.add_child(collision_shape)
    add_child(hitbox)
    
    hitbox.area_entered.connect(func(area):
        if area.is_in_group("enemy"):
            if area.has_method("take_damage"):
                area.take_damage(damage)
    )
    
    active_hitboxes.append(hitbox)
    
    var cleanup_timer = get_tree().create_timer(0.5)
    await cleanup_timer.timeout
    
    if hitbox and not hitbox.is_queued_for_deletion():
        hitbox.queue_free()
    active_hitboxes.erase(hitbox)

func take_damage(damage: int) -> void:
    if is_dodging:
        return
    
    current_health = max(0, current_health - damage)
    emit_player_health_changed()
    
    if SignalBus:
        SignalBus.player_health_changed.emit(current_health, max_health)
    
    if current_health == 0:
        if SignalBus:
            SignalBus.battle_lost.emit()

func spend_mp(amount: int) -> bool:
    if current_mp >= amount:
        current_mp -= amount
        emit_player_mp_changed()
        return true
    return false

func recover_mp(amount: int) -> void:
    current_mp = min(max_mp, current_mp + amount)
    emit_player_mp_changed()

func recover_health(amount: int) -> void:
    current_health = min(max_health, current_health + amount)
    emit_player_health_changed()

func emit_player_attacked(damage: int, position: Vector2, attack_type: String) -> void:
    player_attacked.emit(damage, position, attack_type)
    if SignalBus:
        SignalBus.player_attacked.emit(damage, position, attack_type)

func emit_player_skill_used(skill_id: int, position: Vector2) -> void:
    player_skill_used.emit(skill_id, position)
    if SignalBus:
        SignalBus.player_skill_used.emit(skill_id, position)

func emit_player_dodged(position: Vector2) -> void:
    player_dodged.emit(position)
    if SignalBus:
        SignalBus.player_dodged.emit(position)

func emit_player_health_changed() -> void:
    player_health_changed.emit(current_health, max_health)

func emit_player_mp_changed() -> void:
    player_mp_changed.emit(current_mp, max_mp)

func reset() -> void:
    current_health = max_health
    current_mp = max_mp
    last_attack_time = 0.0
    last_dodge_time = 0.0
    is_dodging = false
    current_state = State.IDLE
    
    for i in range(skill_last_cast_time.size()):
        skill_last_cast_time[i] = 0.0
    
    for hitbox in active_hitboxes:
        if hitbox and not hitbox.is_queued_for_deletion():
            hitbox.queue_free()
    active_hitboxes.clear()
    
    emit_player_health_changed()
    emit_player_mp_changed()
