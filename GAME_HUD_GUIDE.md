# Game HUD and Victory UI Guide

## Overview

This document describes the HUD (Heads-Up Display) and Victory UI system for the battle game.

## Architecture

### SignalBus (Autoload)

Located at: `autoloads/signal_bus.gd`

The SignalBus is a singleton that handles all communication between game systems and UI. It emits signals for:

- **Health/MP**: `player_health_changed`, `player_mp_changed`
- **Cooldowns**: `skill_cooldown_started`, `skill_cooldown_updated`, `skill_cooldown_finished`
- **Enemies**: `minion_health_changed`, `boss_health_changed`, `boss_phase_changed`
- **Battle Status**: `battle_won`, `battle_lost`, `dodge_status_changed`

### HUD System

Located at: `scenes/ui/hud.gd` and `scenes/ui/hud.tscn`

The HUD is a CanvasLayer that displays:

- **Player HP Bar**: Green bar that shows current health, turns red when low
- **Player MP Bar**: Blue bar that shows current mana
- **Skill Buttons**: 4 buttons (extensible) with cooldown timers
- **Dodge Status**: Shows if player can dodge
- **Minion HP Bars**: Overhead displays for enemy minions
- **Boss HP Bar**: Persistent display for boss health and phase

#### Exported Settings

- `player_hp_color`: Color of HP indicators
- `player_mp_color`: Color of MP indicators
- `player_hp_threshold_low`: Health percentage threshold for low health warning
- `player_hp_threshold_critical`: Color to display when health is critical
- `player_hp_threshold_normal`: Normal health bar color
- `bar_height`: Height of HP/MP bars
- `bar_width`: Width of HP/MP bars

#### Features

- Responsive design that scales to different resolutions
- Dynamic skill button creation with cooldown displays
- Minion health bar generation
- Boss health and phase tracking
- Color-coded health warnings

### Victory UI

Located at: `scenes/ui/victory_ui.gd` and `scenes/ui/victory_ui.tscn`

Displays a victory banner when `battle_won` signal is emitted.

#### Exported Settings

- `banner_color`: Color of the victory banner
- `banner_text_color`: Color of the text
- `banner_scale`: Scale of the banner animation
- `animation_duration`: Duration of the entrance animation

### Manager Scripts

#### PlayerStats (`scripts/player_stats.gd`)

Manages player health and MP.

Methods:
- `take_damage(amount)`: Reduce health
- `recover_health(amount)`: Increase health
- `spend_mp(amount)`: Spend mana (returns true if successful)
- `recover_mp(amount)`: Increase mana
- `can_dodge_now()`: Check if dodge is available
- `use_dodge()`: Use dodge ability
- `reset()`: Reset to initial state

#### SkillManager (`scripts/skill_manager.gd`)

Manages skill cooldowns and usage.

Methods:
- `use_skill(skill_id)`: Use a skill (returns true if successful)
- `start_cooldown(skill_id, duration)`: Start a cooldown timer
- `get_skill_info(skill_id)`: Get skill details

Predefined Skills:
- Skill 1: Fireball (2s cooldown, 20 MP)
- Skill 2: Ice Spell (2.5s cooldown, 25 MP)
- Skill 3: Heal (3s cooldown, 30 MP)
- Skill 4: Shield (4s cooldown, 35 MP)

#### EnemyManager (`scripts/enemy_manager.gd`)

Manages minions and boss enemies.

Methods:
- `add_minion(health)`: Add a minion and get its ID
- `damage_minion(minion_id, damage)`: Damage a minion
- `activate_boss()`: Activate the boss battle
- `damage_boss(damage)`: Damage the boss
- `set_boss_phase(phase)`: Change boss phase
- `heal_boss(amount)`: Heal the boss
- `reset()`: Reset all enemies

## Integration Example

```gdscript
# In your game logic script
extends Node

@onready var player_stats = PlayerStats.new()
@onready var skill_manager = SkillManager.new()
@onready var enemy_manager = EnemyManager.new()

func _ready():
    add_child(player_stats)
    add_child(skill_manager)
    add_child(enemy_manager)
    
    # Initialize battle
    enemy_manager.add_minion(50)
    enemy_manager.add_minion(50)
    enemy_manager.activate_boss()
    
    # Player takes damage
    player_stats.take_damage(10)
    # Emits: SignalBus.player_health_changed(90, 100)
    # HUD updates automatically!
    
    # Boss takes damage
    enemy_manager.damage_boss(20)
    # Emits: SignalBus.boss_health_changed(180, 200)
    # Boss bar updates automatically!
    
    # Player wins
    enemy_manager.damage_boss(180)  # Boss health reaches 0
    # Emits: SignalBus.battle_won()
    # Victory banner displays!
```

## Testing

The main scene includes demo controls:

- **Up Arrow**: Increase player HP
- **Down Arrow**: Decrease player HP
- **Left Arrow**: Decrease player MP
- **Right Arrow**: Increase player MP
- **Space**: Trigger victory banner
- **Shift**: Toggle dodge status

## Responsive Design

The UI uses Godot's anchor system to scale automatically:

- Player stats displayed in top-left
- Skill buttons centered at bottom
- Minion health bars displayed on the left side
- Boss health bar displayed on the right side
- Victory banner centered on screen

All bars and elements scale proportionally based on viewport size through the use of:
- `custom_minimum_size` for flexible sizing
- Anchors and margins for positioning
- Scale animations for smooth transitions

## Future Enhancements

- Add visual effects (particles, shaders) for damage indicators
- Implement damage numbers that float up from enemies
- Add sound effects for skill usage and damage
- Create animated skill icons
- Add character portraits
- Implement status effects display (buffs/debuffs)
- Add combo counter
- Implement experience/level up notifications
