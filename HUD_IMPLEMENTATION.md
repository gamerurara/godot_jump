# HUD and Victory UI Implementation Guide

## Quick Start

### 1. Load the Main Scene
In your Godot project settings, set `run/main_scene` to `res://scenes/main.tscn`

### 2. Basic Usage

The HUD system consists of:

1. **SignalBus** (Autoload) - Central communication hub
2. **HUD Scene** - Main UI display with health, MP, skills, dodge status
3. **Victory UI** - Banner displayed on battle win
4. **Manager Scripts** - Game logic helpers (PlayerStats, SkillManager, EnemyManager)

## File Structure

```
project/
├── autoloads/
│   └── signal_bus.gd              # Singleton for all UI signals
├── scenes/
│   ├── main.gd                    # Main scene logic
│   ├── main.tscn                  # Main scene with HUD and Victory UI
│   └── ui/
│       ├── hud.gd                 # HUD logic
│       ├── hud.tscn               # HUD scene (CanvasLayer)
│       ├── victory_ui.gd          # Victory UI logic
│       └── victory_ui.tscn        # Victory UI scene (optional)
├── scripts/
│   ├── player_stats.gd            # Player health/MP management
│   ├── skill_manager.gd           # Skill cooldown management
│   └── enemy_manager.gd           # Enemy/boss management
├── examples/
│   └── battle_example.gd          # Example battle implementation
└── project.godot                  # Godot project file
```

## Core Components

### SignalBus

The SignalBus is automatically available as an autoload. Use it like:

```gdscript
# Emit signals to update UI
SignalBus.player_health_changed.emit(current_hp, max_hp)
SignalBus.player_mp_changed.emit(current_mp, max_mp)

# Listen to signals
SignalBus.battle_won.connect(_on_battle_won)
```

**Available Signals:**
- `player_health_changed(current, max)`
- `player_mp_changed(current, max)`
- `skill_cooldown_started(skill_id, duration)`
- `skill_cooldown_updated(skill_id, remaining)`
- `skill_cooldown_finished(skill_id)`
- `minion_health_changed(minion_id, current, max)`
- `boss_health_changed(current, max)`
- `boss_phase_changed(phase)`
- `battle_won()`
- `battle_lost()`
- `dodge_status_changed(can_dodge)`

### HUD

The HUD is a CanvasLayer displaying:

- **Player HP Bar** (top-left)
  - Green when healthy
  - Red when health is low (< 25%)
  - Scales based on health percentage
  
- **Player MP Bar** (top-left)
  - Blue bar showing current mana
  - Scales based on MP percentage

- **Skill Buttons** (bottom-center)
  - 4 buttons representing different skills
  - Displays cooldown timer when on cooldown
  - Disabled during cooldown

- **Dodge Status** (top-left below HP/MP)
  - Green "Ready" when available
  - Red "Unavailable" when on cooldown

- **Minion HP Bars** (left side)
  - Auto-generated when minions take damage
  - Shows minion ID and current health

- **Boss HP Bar** (right side)
  - Persistent display of boss health
  - Shows current phase

#### HUD Export Settings

In the Godot Editor, you can customize:

```gdscript
@export var player_hp_color: Color = Color.RED
@export var player_mp_color: Color = Color.BLUE
@export var player_hp_threshold_low: float = 0.25
@export var player_hp_threshold_critical: Color = Color.RED
@export var player_hp_threshold_normal: Color = Color.GREEN
@export var bar_height: float = 20.0
@export var bar_width: float = 200.0
```

### Victory Banner

Automatically displays when `SignalBus.battle_won()` is emitted:

```gdscript
# Trigger victory
SignalBus.battle_won.emit()
# Banner scales up with animation
```

#### Victory Banner Export Settings

```gdscript
@export var banner_color: Color = Color.GOLD
@export var banner_text_color: Color = Color.WHITE
@export var banner_scale: float = 1.0
@export var animation_duration: float = 0.5
```

## Manager Scripts

### PlayerStats

Manages player health and mana:

```gdscript
var player = PlayerStats.new()
add_child(player)

# Use methods
player.take_damage(10)           # Reduces health, emits signal
player.recover_health(20)        # Increases health
player.spend_mp(15)              # Returns true if successful
player.recover_mp(10)
player.can_dodge_now()           # Check if dodge available
player.use_dodge()               # Attempts dodge
player.reset()                   # Reset to max health/MP
```

### SkillManager

Manages skill cooldowns:

```gdscript
var skills = SkillManager.new()
add_child(skills)

# Use a skill
if skills.use_skill(1):  # Fireball
    print("Skill used!")
    # Cooldown automatically started and emitted

# Get skill info
var skill_info = skills.get_skill_info(1)
print(skill_info.name)        # "Fireball"
print(skill_info.cooldown)    # 2.0
print(skill_info.mp_cost)     # 20
```

**Predefined Skills:**
- Skill 1: Fireball (2.0s cooldown, 20 MP)
- Skill 2: Ice Spell (2.5s cooldown, 25 MP)
- Skill 3: Heal (3.0s cooldown, 30 MP)
- Skill 4: Shield (4.0s cooldown, 35 MP)

### EnemyManager

Manages enemies and boss:

```gdscript
var enemies = EnemyManager.new()
add_child(enemies)

# Add minions
var minion_1 = enemies.add_minion(50)  # Returns ID
var minion_2 = enemies.add_minion(75)

# Damage minion
enemies.damage_minion(minion_1, 15)

# Activate boss
enemies.activate_boss()

# Damage boss
enemies.damage_boss(25)

# Update boss phase
enemies.set_boss_phase("Phase 2")

# Heal boss
enemies.heal_boss(10)
```

## Complete Example

```gdscript
extends Node

var player_stats: PlayerStats
var skill_manager: SkillManager
var enemy_manager: EnemyManager

func _ready() -> void:
    # Create managers
    player_stats = PlayerStats.new()
    skill_manager = SkillManager.new()
    enemy_manager = EnemyManager.new()
    
    add_child(player_stats)
    add_child(skill_manager)
    add_child(enemy_manager)
    
    # Setup battle
    enemy_manager.add_minion(50)
    enemy_manager.add_minion(50)
    enemy_manager.activate_boss()

func _process(delta: float) -> void:
    # Handle input
    if Input.is_action_just_pressed("ui_accept"):
        # Player uses skill
        if skill_manager.use_skill(1):
            if player_stats.spend_mp(20):
                enemy_manager.damage_boss(30)
    
    if Input.is_action_just_pressed("ui_up"):
        # Simulate damage to player
        player_stats.take_damage(10)
    
    if Input.is_action_just_pressed("ui_down"):
        # Simulate damage to boss
        enemy_manager.damage_boss(20)
```

## Resolution Scaling

The UI automatically scales to different resolutions through:

- **Anchors and Margins**: UI elements use anchors to position relative to viewport
- **Custom Minimum Sizes**: Bars scale dynamically based on available space
- **VBox/HBox Containers**: Automatic layout management

All elements will adapt to:
- Different viewport sizes
- Different aspect ratios
- Window resizing (if windowed mode)

## Customization

### Add Custom Skill Buttons

Modify `hud.gd` `setup_skill_buttons()`:

```gdscript
func setup_skill_buttons() -> void:
    for i in range(1, 7):  # Create 6 buttons instead of 4
        # ... existing code ...
```

### Change Bar Colors

Set in Godot editor or code:

```gdscript
# Low health color
hud.player_hp_threshold_critical = Color.MAROON

# High health color
hud.player_hp_threshold_normal = Color.LIME
```

### Add Custom Skills

Extend `skill_manager.gd`:

```gdscript
var skills: Dictionary = {
    1: {"name": "Fireball", "cooldown": 2.0, "mp_cost": 20},
    2: {"name": "Ice Spell", "cooldown": 2.5, "mp_cost": 25},
    # Add more...
    5: {"name": "Lightning", "cooldown": 1.5, "mp_cost": 15}
}
```

## Testing Controls

In `main.gd`, these controls are available:

- **Up Arrow**: Increase player HP
- **Down Arrow**: Decrease player HP
- **Left Arrow**: Decrease player MP
- **Right Arrow**: Increase player MP
- **Space**: Show victory banner
- **Shift**: Toggle dodge status

## Troubleshooting

### UI not updating
- Check that SignalBus signals are being emitted
- Verify @onready references match scene structure
- Check console for error messages

### Victory banner not showing
- Verify `SignalBus.battle_won.emit()` is called
- Check that VictoryUI layer is higher than HUD (layer 2 vs 1)

### Skills not on cooldown
- Verify SkillManager is added to scene
- Check that update timer is running
- Verify signal connections are correct

## Performance Notes

- HUD updates only when signals are emitted (event-driven)
- Cooldown timer uses 0.1s update intervals for accuracy
- Memory usage is minimal (single instances only)
- Suitable for mobile and desktop platforms

## Future Enhancements

- Status effects display (buffs/debuffs)
- Combo counter
- Damage numbers floating text
- Particle effects on hit
- Sound effect integration
- Character portraits
- Equipment display
- Inventory interface
