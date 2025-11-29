# Godot Battle HUD and Victory UI System

A complete, production-ready HUD system for Godot 4 games with health/MP bars, skill buttons with cooldowns, dodge status, enemy HP displays, and victory announcements.

## 🎮 Features

### Core HUD Elements
- **Player Health Bar** - Real-time HP display with color-coded thresholds
- **Player MP Bar** - Mana/resource display
- **Skill Buttons** - 4 skills (extendable) with cooldown timers
- **Dodge Status** - Availability indicator for dodge/special abilities
- **Minion HP Bars** - Overhead displays for enemy minions (auto-generated)
- **Boss HP Bar** - Persistent boss health display with phase tracking

### Victory System
- **Victory Banner** - Displays when battle is won
- **Smooth Animations** - Scale-up entrance animation
- **Customizable Appearance** - Color, text, and animation duration

### Technical Features
- **Event-Driven Updates** - SignalBus for clean architecture
- **Responsive Design** - Scales to multiple resolutions
- **Exported Settings** - Customize colors, sizes, and thresholds in editor
- **Modular Architecture** - Easy to extend and customize
- **No Polling** - Efficient signal-based updates
- **Placeholder Graphics** - Ready for art/sprite replacement

## 📁 Project Structure

```
project/
├── autoloads/
│   └── signal_bus.gd                 # Event bus (auto-loaded)
├── scenes/
│   ├── main.gd                       # Main game scene logic
│   ├── main.tscn                     # Main scene file
│   └── ui/
│       ├── hud.gd / hud.tscn         # Main HUD display
│       └── victory_ui.gd / victory_ui.tscn  # Victory banner
├── scripts/
│   ├── player_stats.gd               # Player state management
│   ├── skill_manager.gd              # Skill/cooldown system
│   ├── enemy_manager.gd              # Enemy/boss management
│   └── ui_utils.gd                   # UI utility functions
├── examples/
│   └── battle_example.gd             # Example implementation
├── project.godot                     # Godot project config
└── README files
    ├── QUICK_START.md                # Fast setup guide
    ├── HUD_IMPLEMENTATION.md         # Detailed API docs
    ├── GAME_HUD_GUIDE.md             # Architecture overview
    └── README_GODOT_HUD.md           # This file
```

## 🚀 Quick Start

### 1. Open the Project
```bash
# Open in Godot 4
godot project.godot
```

### 2. Run the Demo
- Open `scenes/main.tscn`
- Press F5 to play
- Use arrow keys to test UI updates

### 3. Test Controls
- **↑/↓** - Change HP
- **←/→** - Change MP
- **Space** - Show victory banner
- **Shift** - Toggle dodge status

### 4. Integrate Into Your Game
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
    
    # UI auto-updates! Just emit signals
    enemies.activate_boss()
```

## 🔌 SignalBus API

Central event hub for all UI updates:

```gdscript
# Health & MP
SignalBus.player_health_changed.emit(current, max)
SignalBus.player_mp_changed.emit(current, max)

# Skills
SignalBus.skill_cooldown_started.emit(skill_id, duration)
SignalBus.skill_cooldown_updated.emit(skill_id, remaining)
SignalBus.skill_cooldown_finished.emit(skill_id)

# Enemies
SignalBus.minion_health_changed.emit(minion_id, current, max)
SignalBus.boss_health_changed.emit(current, max)
SignalBus.boss_phase_changed.emit(phase_name)

# Battle
SignalBus.battle_won.emit()
SignalBus.battle_lost.emit()
SignalBus.dodge_status_changed.emit(available)
```

## 📊 Manager Classes

### PlayerStats
```gdscript
var player = PlayerStats.new()
player.take_damage(10)
player.recover_health(20)
player.spend_mp(15)
player.can_dodge_now()
player.use_dodge()
```

### SkillManager
```gdscript
var skills = SkillManager.new()
if skills.use_skill(1):  # Returns true if successful
    var info = skills.get_skill_info(1)
    print(info.name, info.cooldown, info.mp_cost)
```

**Built-in Skills:**
- 1: Fireball (2.0s, 20 MP)
- 2: Ice Spell (2.5s, 25 MP)
- 3: Heal (3.0s, 30 MP)
- 4: Shield (4.0s, 35 MP)

### EnemyManager
```gdscript
var enemies = EnemyManager.new()
var minion_id = enemies.add_minion(50)
enemies.activate_boss()
enemies.damage_boss(25)
enemies.set_boss_phase("Phase 2")
```

## 🎨 Customization

### Change UI Colors (in Godot Editor)
- Select HUD scene
- Adjust exported properties:
  - `player_hp_color`
  - `player_mp_color`
  - `player_hp_threshold_normal`
  - `player_hp_threshold_critical`

### Add More Skills
Edit `scripts/skill_manager.gd`:
```gdscript
var skills: Dictionary = {
    1: {"name": "Fireball", "cooldown": 2.0, "mp_cost": 20},
    2: {"name": "Ice Spell", "cooldown": 2.5, "mp_cost": 25},
    5: {"name": "Lightning", "cooldown": 1.5, "mp_cost": 15}
}
```

### Adjust Bar Sizes
Edit exported variables in HUD:
```gdscript
@export var bar_width: float = 200.0
@export var bar_height: float = 20.0
```

## 📱 Resolution Handling

UI automatically scales via:
- **Anchors** - Relative positioning
- **Margins** - Responsive spacing
- **Container Layouts** - VBox/HBox for automatic arrangement
- **Custom Minimum Sizes** - Flexible scaling

Works on:
- Desktop (1920x1080, 1280x720, etc.)
- Mobile (landscape/portrait)
- Ultrawide monitors
- Any aspect ratio

## 🎯 Example Battle Loop

```gdscript
func _process(delta: float) -> void:
    # Player action
    if Input.is_action_just_pressed("attack"):
        var damage = 30
        enemy_manager.damage_boss(damage)
        # UI updates automatically!
    
    # Boss attacks
    if should_boss_attack():
        player_stats.take_damage(15)
        # HUD updates instantly!
        
        # Check win condition
        if enemy_manager.boss.health <= 0:
            SignalBus.battle_won.emit()
            # Victory banner shows!
```

## 🔧 Technical Details

### Event-Driven Architecture
- UI listens to signals via SignalBus
- No polling or constant checking
- Efficient and scalable

### Performance Optimizations
- Cooldown timer at 0.1s intervals (configurable)
- UI updates only when data changes
- Minimal memory footprint
- Suitable for all platforms

### Godot 4 Features Used
- GDScript 2.0 syntax
- @export for editor customization
- @onready for node references
- Tween for smooth animations
- Signal/emit pattern
- Class_name for type hints

## 📚 Documentation Files

- **QUICK_START.md** - 5-minute setup guide
- **HUD_IMPLEMENTATION.md** - Complete API reference
- **GAME_HUD_GUIDE.md** - Architecture deep dive
- **examples/battle_example.gd** - Working example

## ✅ Checklist for Integration

- [ ] Load main.tscn in your project
- [ ] Create PlayerStats, SkillManager, EnemyManager instances
- [ ] Add them as children: `add_child(player)`
- [ ] Emit SignalBus signals from game logic
- [ ] Customize colors in editor (optional)
- [ ] Replace placeholder sprites (optional)
- [ ] Test with your game mechanics

## 🐛 Troubleshooting

**UI not updating?**
→ Check that managers are added as children and signals are emitted

**Cooldown timer not showing?**
→ Verify SkillManager is added and update timer is running

**Victory banner not visible?**
→ Call `SignalBus.battle_won.emit()` to test

**Performance issues?**
→ System is optimized and efficient; check other game logic

## 🎓 Learning Path

1. Start with **QUICK_START.md**
2. Run demo in **scenes/main.tscn**
3. Study **examples/battle_example.gd**
4. Read **HUD_IMPLEMENTATION.md** for details
5. Customize for your game
6. Refer to **GAME_HUD_GUIDE.md** for architecture

## 📝 Credits

This HUD system provides:
- Complete, production-ready code
- Clean architecture with SignalBus pattern
- Extensible manager system
- Responsive UI design
- Comprehensive documentation

Ready to integrate into your Godot 4 game!

## 📄 License

Include appropriate license information for your project.

---

**Need help?** Check the documentation files or review the example implementation.

**Ready to customize?** Start with exported properties, then dive into the scripts.

**Want to extend?** The modular architecture makes it easy to add new features!

Enjoy building your battle system! 🎮
