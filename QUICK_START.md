# Quick Start Guide - HUD and Victory UI

## Files Overview

### Core Files
- **project.godot** - Godot project configuration
- **autoloads/signal_bus.gd** - Central signal hub (automatically loaded)

### UI Scenes
- **scenes/main.tscn** - Main scene (start here!)
- **scenes/ui/hud.tscn** - HUD CanvasLayer with all UI elements
- **scenes/ui/victory_ui.tscn** - Victory banner scene (optional standalone)

### Game Logic
- **scripts/player_stats.gd** - Player health/MP management
- **scripts/skill_manager.gd** - Skill cooldown system
- **scripts/enemy_manager.gd** - Enemy/minion/boss management
- **scripts/ui_utils.gd** - Utility functions for UI operations

### Examples
- **examples/battle_example.gd** - Complete battle example

### Documentation
- **QUICK_START.md** - This file
- **HUD_IMPLEMENTATION.md** - Detailed implementation guide
- **GAME_HUD_GUIDE.md** - Architecture overview

## Running the Game

1. Open `scenes/main.tscn` in Godot
2. Press F5 or click "Play" to run
3. Use demo controls to test

### Demo Controls
- **↑** - Increase HP
- **↓** - Decrease HP  
- **←** - Decrease MP
- **→** - Increase MP
- **Space** - Show victory banner
- **Shift** - Toggle dodge status

## Basic Integration

```gdscript
extends Node

var player: PlayerStats
var skills: SkillManager
var enemies: EnemyManager

func _ready():
    # Create managers
    player = PlayerStats.new()
    skills = SkillManager.new()
    enemies = EnemyManager.new()
    
    add_child(player)
    add_child(skills)
    add_child(enemies)
    
    # Setup battle
    enemies.activate_boss()
    
    # UI auto-updates via SignalBus!

func player_attacks():
    var damage = 30
    enemies.damage_boss(damage)
    # SignalBus.boss_health_changed emitted automatically
    # HUD updates automatically!

func player_uses_skill(skill_id: int):
    if skills.use_skill(skill_id):
        if player.spend_mp(skills.get_skill_info(skill_id).mp_cost):
            # Apply skill effect
            pass
        # Cooldown display updates automatically!

func boss_attacks():
    var damage = 15
    player.take_damage(damage)
    # SignalBus.player_health_changed emitted automatically
    # HUD updates automatically!
```

## Key Features

✅ **Player Health/MP Bars** - Real-time updates with color coding
✅ **Skill Buttons with Cooldowns** - 4 skills (extensible to more)
✅ **Dodge Status Display** - Shows availability
✅ **Minion HP Bars** - Auto-generated overhead displays
✅ **Boss HP Bar** - Persistent with phase display
✅ **Victory Banner** - Shows on battle win with animation
✅ **Responsive Design** - Scales to multiple resolutions
✅ **Exported Settings** - Customize colors, sizes, thresholds
✅ **SignalBus Integration** - Event-driven UI updates
✅ **Modular Architecture** - Easy to extend and customize

## Signal Quick Reference

```gdscript
# Player stats
SignalBus.player_health_changed.emit(current, max)
SignalBus.player_mp_changed.emit(current, max)
SignalBus.dodge_status_changed.emit(available)

# Skills
SignalBus.skill_cooldown_started.emit(skill_id, duration)
SignalBus.skill_cooldown_updated.emit(skill_id, remaining)
SignalBus.skill_cooldown_finished.emit(skill_id)

# Enemies
SignalBus.minion_health_changed.emit(minion_id, current, max)
SignalBus.boss_health_changed.emit(current, max)
SignalBus.boss_phase_changed.emit(phase_string)

# Battle
SignalBus.battle_won.emit()
SignalBus.battle_lost.emit()
```

## Customization Examples

### Change Bar Colors
```gdscript
# In HUD properties (Godot Editor)
Player HP Threshold Normal = Color.LIME
Player HP Threshold Critical = Color.DARK_RED
Player MP Color = Color.CYAN
```

### Add More Skills
```gdscript
# In skill_manager.gd, expand skills dict:
5: {"name": "Lightning", "cooldown": 1.5, "mp_cost": 15},
6: {"name": "Meteor", "cooldown": 4.0, "mp_cost": 40}
```

### Custom UI Elements
```gdscript
# Extend HUD class
extends CanvasLayer

@export var show_combo_counter = true
@export var show_status_effects = true
@export var show_damage_numbers = true
```

## Troubleshooting

**UI not updating?**
- Check SignalBus signals are emitted correctly
- Verify managers are added as children: `add_child(player)`

**Cooldown timer not showing?**
- Verify SkillManager is added to scene
- Check HUD skill button references

**Victory banner not appearing?**
- Call `SignalBus.battle_won.emit()` to test
- Verify layer ordering (Victory UI should be layer 2)

**Performance issues?**
- Cooldown updates tick at 0.1s intervals (configurable)
- UI only updates when signals fire (event-driven)
- Should be suitable for all platforms

## Next Steps

1. ✅ Load main.tscn and test demo controls
2. ✅ Integrate managers into your game logic
3. ✅ Emit SignalBus signals from your game code
4. ✅ Customize colors and sizes in Godot Editor
5. ✅ Add more skills or UI elements as needed

## Files to Modify for Your Game

1. **scenes/main.gd** - Your main game loop
2. **scripts/player_stats.gd** - Adjust max_health, max_mp, dodge_cooldown
3. **scripts/skill_manager.gd** - Add/modify skills
4. **scenes/ui/hud.gd** - Customize bar colors and sizes

## Support

For detailed information, see:
- HUD_IMPLEMENTATION.md - Complete API reference
- GAME_HUD_GUIDE.md - Architecture deep dive
- Examples/battle_example.gd - Working example

Enjoy building your battle system! 🎮
