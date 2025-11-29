extends CanvasLayer

# Exported settings for styles and thresholds
@export var player_hp_color: Color = Color.RED
@export var player_mp_color: Color = Color.BLUE
@export var player_hp_threshold_low: float = 0.25
@export var player_hp_threshold_critical: Color = Color.RED
@export var player_hp_threshold_normal: Color = Color.GREEN
@export var bar_height: float = 20.0
@export var bar_width: float = 200.0

# References to UI elements
@onready var player_hp_bar = $MarginContainer/VBoxContainer/PlayerStats/HPBar
@onready var player_mp_bar = $MarginContainer/VBoxContainer/PlayerStats/MPBar
@onready var player_hp_label = $MarginContainer/VBoxContainer/PlayerStats/HPLabel
@onready var player_mp_label = $MarginContainer/VBoxContainer/PlayerStats/MPLabel
@onready var dodge_status_label = $MarginContainer/VBoxContainer/DodgeStatus
@onready var skills_container = $MarginContainer/VBoxContainer/SkillsContainer
@onready var minions_container = $MinionsContainer
@onready var boss_hp_bar = $BossHealthBar

var current_hp: int = 100
var max_hp: int = 100
var current_mp: int = 50
var max_mp: int = 50
var can_dodge: bool = true

# Skill cooldown tracking
var skill_cooldowns: Dictionary = {}
var skill_buttons: Dictionary = {}

func _ready() -> void:
	setup_ui()
	connect_signals()

func setup_ui() -> void:
	# Initialize player HP bar
	player_hp_bar.custom_minimum_size = Vector2(bar_width, bar_height)
	player_hp_bar.color = player_hp_threshold_normal
	
	# Initialize player MP bar
	player_mp_bar.custom_minimum_size = Vector2(bar_width, bar_height)
	player_mp_bar.color = player_mp_color
	
	# Setup skill buttons
	setup_skill_buttons()
	
	# Update initial values
	update_player_hp(current_hp, max_hp)
	update_player_mp(current_mp, max_mp)
	update_dodge_status(can_dodge)

func setup_skill_buttons() -> void:
	# Create 4 skill buttons (can be extended)
	for i in range(1, 5):
		var skill_button = Button.new()
		skill_button.text = "Skill %d" % i
		skill_button.custom_minimum_size = Vector2(80, 40)
		skill_button.pressed.connect(_on_skill_button_pressed.bind(i))
		
		# Add cooldown label on top
		var cooldown_label = Label.new()
		cooldown_label.name = "CooldownLabel_%d" % i
		cooldown_label.text = ""
		cooldown_label.anchor_left = 0.5
		cooldown_label.anchor_top = 0.5
		cooldown_label.offset_left = -20
		cooldown_label.offset_top = -10
		
		var container = VBoxContainer.new()
		container.add_child(skill_button)
		container.add_child(cooldown_label)
		
		skills_container.add_child(container)
		skill_buttons[i] = skill_button
		skill_cooldowns[i] = 0.0

func connect_signals() -> void:
	if SignalBus:
		SignalBus.player_health_changed.connect(_on_player_health_changed)
		SignalBus.player_mp_changed.connect(_on_player_mp_changed)
		SignalBus.skill_cooldown_started.connect(_on_skill_cooldown_started)
		SignalBus.skill_cooldown_updated.connect(_on_skill_cooldown_updated)
		SignalBus.skill_cooldown_finished.connect(_on_skill_cooldown_finished)
		SignalBus.dodge_status_changed.connect(_on_dodge_status_changed)
		SignalBus.minion_health_changed.connect(_on_minion_health_changed)
		SignalBus.boss_health_changed.connect(_on_boss_health_changed)
		SignalBus.boss_phase_changed.connect(_on_boss_phase_changed)

func _on_player_health_changed(current: int, max_health: int) -> void:
	update_player_hp(current, max_health)

func _on_player_mp_changed(current: int, max_mp: int) -> void:
	update_player_mp(current, max_mp)

func update_player_hp(hp: int, max_hp_val: int) -> void:
	current_hp = hp
	max_hp = max_hp_val
	var health_ratio = float(hp) / float(max_hp_val)
	
	# Update bar visual
	player_hp_bar.custom_minimum_size.x = bar_width * health_ratio
	
	# Color based on health threshold
	if health_ratio <= player_hp_threshold_low:
		player_hp_bar.color = player_hp_threshold_critical
	else:
		player_hp_bar.color = player_hp_threshold_normal
	
	# Update label
	player_hp_label.text = "HP: %d/%d" % [hp, max_hp_val]

func update_player_mp(mp: int, max_mp_val: int) -> void:
	current_mp = mp
	max_mp = max_mp_val
	var mp_ratio = float(mp) / float(max_mp_val)
	
	# Update bar visual
	player_mp_bar.custom_minimum_size.x = bar_width * mp_ratio
	
	# Update label
	player_mp_label.text = "MP: %d/%d" % [mp, max_mp_val]

func update_dodge_status(can_dodge_val: bool) -> void:
	can_dodge = can_dodge_val
	dodge_status_label.text = "Dodge: %s" % ("Ready" if can_dodge_val else "Unavailable")
	dodge_status_label.add_theme_color_override("font_color", Color.GREEN if can_dodge_val else Color.RED)

func _on_skill_cooldown_started(skill_id: int, duration: float) -> void:
	skill_cooldowns[skill_id] = duration
	if skill_id in skill_buttons:
		skill_buttons[skill_id].disabled = true

func _on_skill_cooldown_updated(skill_id: int, remaining: float) -> void:
	skill_cooldowns[skill_id] = remaining
	if skill_id in skill_buttons:
		var skill_button = skill_buttons[skill_id]
		# Find the cooldown label (assuming it's a sibling or child)
		if skill_button.get_parent().has_node("CooldownLabel_%d" % skill_id):
			var cooldown_label = skill_button.get_parent().get_node("CooldownLabel_%d" % skill_id)
			cooldown_label.text = "%.1f" % remaining

func _on_skill_cooldown_finished(skill_id: int) -> void:
	skill_cooldowns[skill_id] = 0.0
	if skill_id in skill_buttons:
		skill_buttons[skill_id].disabled = false
		# Clear cooldown label
		if skill_buttons[skill_id].get_parent().has_node("CooldownLabel_%d" % skill_id):
			var cooldown_label = skill_buttons[skill_id].get_parent().get_node("CooldownLabel_%d" % skill_id)
			cooldown_label.text = ""

func _on_dodge_status_changed(is_available: bool) -> void:
	update_dodge_status(is_available)

func _on_minion_health_changed(minion_id: int, current: int, max_health: int) -> void:
	# Update or create minion health bar display
	var minion_hp_display = minions_container.get_node_or_null("Minion_%d" % minion_id)
	if not minion_hp_display:
		minion_hp_display = create_minion_health_display(minion_id)
	
	var health_ratio = float(current) / float(max_health)
	minion_hp_display.get_node("HPBar").custom_minimum_size.x = bar_width * health_ratio
	minion_hp_display.get_node("Label").text = "%d/%d" % [current, max_health]

func _on_boss_health_changed(current: int, max_health: int) -> void:
	if boss_hp_bar:
		var health_ratio = float(current) / float(max_health)
		boss_hp_bar.custom_minimum_size.x = bar_width * health_ratio
		boss_hp_bar.get_node_or_null("Label").text = "Boss: %d/%d" % [current, max_health]

func _on_boss_phase_changed(phase: String) -> void:
	# Display boss phase text (can be shown as a notification)
	if boss_hp_bar and boss_hp_bar.has_node("PhaseLabel"):
		boss_hp_bar.get_node("PhaseLabel").text = "Phase: %s" % phase

func create_minion_health_display(minion_id: int) -> VBoxContainer:
	var container = VBoxContainer.new()
	container.name = "Minion_%d" % minion_id
	
	var label = Label.new()
	label.text = "Minion %d" % minion_id
	label.name = "Label"
	container.add_child(label)
	
	var hp_bar = ColorRect.new()
	hp_bar.color = Color.RED
	hp_bar.custom_minimum_size = Vector2(bar_width, bar_height)
	hp_bar.name = "HPBar"
	container.add_child(hp_bar)
	
	minions_container.add_child(container)
	return container

func _on_skill_button_pressed(skill_id: int) -> void:
	# Emit signal when skill is used (can be handled by game logic)
	pass
