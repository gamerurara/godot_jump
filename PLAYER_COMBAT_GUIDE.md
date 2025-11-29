# Player Combat System Guide

## Overview
The Player combat system provides a complete battle implementation with attacks, skills, dodge mechanics, and signal-based communication for UI updates and combat events.

## Architecture

### Player Scene (`scenes/player.tscn` and `scenes/player.gd`)
The Player is a CharacterBody2D with the following components:
- **Sprite**: A blue ColorRect placeholder for the player character
- **CollisionShape2D**: Capsule collision for the player body
- **AttackArea**: Area2D for attack hitbox generation

### Key Features

#### 1. Exported Stats (Inspector Configuration)
All combat parameters are exposed in the Godot Inspector for easy balancing:

**Health & Regeneration**
- `max_health` (int, default: 100): Maximum health points
- `max_mp` (int, default: 100): Maximum mana points
- `health_regen` (float, default: 1.0): Health points regenerated per second
- `mp_regen` (float, default: 2.0): Mana points regenerated per second

**Normal Attack**
- `normal_attack_damage` (int, default: 10): Damage per normal attack
- `normal_attack_cooldown` (float, default: 0.5): Cooldown in seconds between attacks
- `normal_attack_range` (float, default: 50.0): Range of normal attack hitbox

**Skills**
- `skill_configs` (Array[Dictionary]): 3 pre-configured skills with:
  - `name`: Skill name (e.g., "Fireball", "Ice Spell", "Lightning")
  - `damage` (int): Damage dealt by the skill
  - `cooldown` (float): Cooldown duration in seconds
  - `mp_cost` (int): Mana cost to cast the skill
  - `range` (float): Range of skill attack

**Dodge**
- `dodge_cooldown` (float, default: 3.0): Cooldown between dodges
- `dodge_duration` (float, default: 0.3): Duration of invincibility window
- `dodge_distance` (float, default: 100.0): Distance traveled during dodge

**Movement**
- `movement_speed` (float, default: 200.0): Player movement speed (reserved for future implementation)

#### 2. Combat State Machine
The player uses a simple state machine with four states:
- **IDLE**: Default state, ready for input
- **MOVING**: Reserved for future movement implementation
- **ATTACKING**: Brief state during attack animation (auto-transitions to IDLE)
- **DODGING**: Invulnerable state during dodge, cannot input attacks

#### 3. Input System

**Input Actions** (defined in `project.godot`)
- `ui_accept`: Trigger normal attack
- `ui_select`: Trigger dodge
- `ui_1`: Cast skill 1 (Fireball)
- `ui_2`: Cast skill 2 (Ice Spell)
- `ui_3`: Cast skill 3 (Lightning)

Inputs are mapped to keyboard keys:
- Normal attack: Space/Enter (ui_accept)
- Dodge: Shift (ui_select)
- Skill 1: 1 (ui_1)
- Skill 2: 2 (ui_2)
- Skill 3: 3 (ui_3)

#### 4. Attack System

**Normal Attack**
- Validates cooldown (0.5 seconds by default)
- Creates an Area2D hitbox at the attack position
- Emits damage events through signals
- Automatically despawns hitbox after 0.5 seconds

**Skill Attacks**
- Validates cooldown and MP cost
- Deducts MP from player
- Creates Area2D hitbox with skill-specific range
- Emits skill usage signals
- Emits cooldown signals to UI

**Hitbox Behavior**
- Collision layer: 0 (doesn't participate in physics)
- Collision mask: 2 (detects enemies on layer 2)
- Shape: Circle with radius based on attack range
- Lifetime: 0.5 seconds
- Auto-detects enemies in group "enemy" and calls `take_damage()`

#### 5. Dodge Mechanic
- **Cooldown**: 3 seconds by default between dodges
- **Duration**: 0.3 seconds of invincibility
- **Direction**: Follows player input if available, otherwise moves right
- **Invincibility**: Player cannot take damage during dodge
- **Distance**: 100 units traveled during dodge

The dodge:
1. Sets `is_dodging = true` and changes state to DODGING
2. Moves player in the specified direction
3. After duration expires, returns to IDLE and re-enables damage
4. Emits dodge status signals to update UI

#### 6. Health & MP System
- **Health Regeneration**: 1 HP per second (configurable)
- **MP Regeneration**: 2 MP per second (configurable)
- **Death Condition**: When health reaches 0, emits `battle_lost` signal
- **Damage**: Reduced by dodge invincibility window

#### 7. Signal System

**Local Signals** (defined on Player node)
- `player_attacked(damage: int, position: Vector2, attack_type: String)`
- `player_skill_used(skill_id: int, position: Vector2)`
- `player_dodged(position: Vector2)`
- `player_health_changed(current: int, max_health: int)`
- `player_mp_changed(current: int, max_mp: int)`

**SignalBus Signals** (global, for UI/other systems)
- `player_attacked(damage: int, position: Vector2, attack_type: String)`
- `player_skill_used(skill_id: int, position: Vector2)`
- `player_dodged(position: Vector2)`
- `skill_cooldown_started(skill_id: int, duration: float)`
- `skill_cooldown_updated(skill_id: int, remaining: float)`
- `skill_cooldown_finished(skill_id: int)`
- `player_health_changed(current: int, max_health: int)`
- `player_mp_changed(current: int, max_mp: int)`
- `dodge_status_changed(can_dodge: bool)`

## Usage

### Adding the Player to a Scene
1. Open your main scene in Godot
2. Instance the Player scene: `res://scenes/player.tscn`
3. Position the Player at desired location (e.g., Vector2(200, 400))
4. The Player automatically initializes health/MP and connects to SignalBus

### Creating Enemy Targets
Enemies must:
1. Be in collision layer 2
2. Have a `take_damage(int)` method
3. Be added to the "enemy" group
4. Implement health/death logic

Example enemy setup:
```gdscript
extends CharacterBody2D

var health: int = 50

func _ready():
    add_to_group("enemy")

func take_damage(damage: int):
    health -= damage
    if health <= 0:
        queue_free()
```

### Customizing Combat Parameters
1. Select the Player node in the Godot Editor
2. Modify exported variables in the Inspector:
   - Adjust health/MP values for difficulty
   - Change cooldowns for combat speed
   - Modify damage values for balance
   - Update skill configurations

### Integrating with UI
The HUD automatically listens to SignalBus signals for:
- Health/MP display updates
- Skill cooldown timers and button states
- Dodge availability indicator

No additional code needed - HUD updates automatically when signals are emitted.

## Technical Details

### Cooldown System
Uses `Time.get_ticks_msec()` for frame-independent cooldown tracking:
- Normal attack cooldown checked before each attack
- Skill cooldowns checked before each cast
- Dodge cooldown checked before each dodge attempt
- All cooldowns are resumable across scenes

### Hitbox Detection
Hitboxes are dynamically created and destroyed:
1. Created at attack position when attack triggered
2. Added to player's scene tree
3. Area2D connects to `area_entered` signal
4. When enemy detected, calls `take_damage()`
5. Automatically removed after 0.5 seconds via timer

### State Machine
Simple state transitions:
- Most actions transition to ATTACKING then back to IDLE
- Dodge overrides other states
- Input blocked during dodge
- State updated in `update_state()` method each frame

### Regeneration
Occurs every frame in `_process(delta)`:
- Health: `health_regen * delta` per frame
- MP: `mp_regen * delta` per frame
- Capped at max values
- Continuous regeneration (no interruption during combat)

## Debugging

### Check Player Stats
- Monitor health/MP via HUD bars
- Check Console signals output for attack events
- Verify enemy groups in Scene tree

### Verify Input Actions
- Press keys: 1, 2, 3, Space, Shift
- Watch for input validation warnings in Console

### Test Hitbox Detection
- Look for "enemy" group nodes on layer 2
- Verify collision shapes on enemies
- Check if `take_damage()` method exists on enemies

## Future Enhancements
- Movement with velocity handling
- Animation system integration
- Visual effects for attacks (particles, trails)
- Sound effects and feedback
- Combo system
- Status effects (poison, stun, etc.)
- Boss-specific mechanics
- Difficulty scaling
