extends Node
## Example battle scene demonstrating HUD and Victory UI functionality

var player_stats: PlayerStats
var skill_manager: SkillManager
var enemy_manager: EnemyManager

func _ready() -> void:
	player_stats = PlayerStats.new()
	skill_manager = SkillManager.new()
	enemy_manager = EnemyManager.new()
	
	add_child(player_stats)
	add_child(skill_manager)
	add_child(enemy_manager)
	
	# Setup initial battle state
	setup_battle()

func setup_battle() -> void:
	# Create some minions
	enemy_manager.add_minion(50)
	enemy_manager.add_minion(50)
	enemy_manager.add_minion(50)
	
	# Activate boss
	enemy_manager.activate_boss()
	
	# Sync UI with initial state
	if SignalBus:
		SignalBus.player_health_changed.emit(player_stats.current_health, player_stats.max_health)
		SignalBus.player_mp_changed.emit(player_stats.current_mp, player_stats.max_mp)

func _process(delta: float) -> void:
	# Example: Simulate damage over time
	if Input.is_action_just_pressed("ui_space"):
		simulate_damage()
	
	# Example: Simulate healing
	if Input.is_action_just_pressed("ui_select"):
		player_stats.recover_health(20)
	
	# Example: Player uses skill
	if Input.is_action_just_pressed("ui_1"):
		use_skill(1)
	if Input.is_action_just_pressed("ui_2"):
		use_skill(2)
	if Input.is_action_just_pressed("ui_3"):
		use_skill(3)
	if Input.is_action_just_pressed("ui_4"):
		use_skill(4)

func simulate_damage() -> void:
	# Boss attacks player
	var damage = randi_range(5, 15)
	player_stats.take_damage(damage)
	
	# Player attacks boss
	var boss_damage = randi_range(20, 40)
	enemy_manager.damage_boss(boss_damage)

func use_skill(skill_id: int) -> void:
	if not skill_manager.use_skill(skill_id):
		print("Skill %d is on cooldown or invalid" % skill_id)
		return
	
	var skill = skill_manager.get_skill_info(skill_id)
	print("Used skill: %s" % skill.name)
	
	# Spend MP
	if not player_stats.spend_mp(skill.mp_cost):
		print("Not enough MP!")
		return
	
	# Apply skill effect based on ID
	match skill_id:
		1:  # Fireball - damage boss
			enemy_manager.damage_boss(30)
		2:  # Ice Spell - damage all minions
			for minion_id in enemy_manager.minions.keys():
				enemy_manager.damage_minion(minion_id, 25)
		3:  # Heal - recover health
			player_stats.recover_health(30)
		4:  # Shield - reduce next damage (simplified)
			print("Shield activated!")
