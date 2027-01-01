class_name WeaponSpec
extends Resource

# Shared tuning only. Each equipped copy owns its own WeaponState.
enum FireMode { SEMI_AUTO, AUTOMATIC, BURST }

@export var display_name := "Weapon"
@export var view_scene: PackedScene
@export var accent := Color("ff9c42")
@export var shot_sound: AudioStream
@export_range(0.25, 2.0, 0.01) var sound_pitch := 1.0

@export_group("Trigger")
## Optional subclass of weapon_state.gd for custom trigger and reload rules.
@export var state_script: GDScript
@export var fire_mode := FireMode.SEMI_AUTO
@export_range(1.0, 3600.0, 0.1, "suffix:RPM") var rounds_per_minute := 600.0
@export_range(2, 20) var burst_size := 3
@export_range(0.0, 3.0, 0.01, "suffix:s") var burst_pause := 0.25
@export_range(1, 999) var capacity := 30
@export_range(0.05, 10.0, 0.01, "suffix:s") var reload_seconds := 1.5

@export_group("Shot")
## Leave empty for instant ray hits. A custom scene can simulate travel or special effects.
@export var projectile_scene: PackedScene
@export_range(1, 64) var pellets := 1
@export_range(0.0, 1000.0, 0.1, "or_greater") var damage := 10.0
@export_range(0.1, 1000.0, 0.1, "or_greater", "suffix:m") var range_m := 250.0
@export_range(0.0, 60.0, 0.01, "degrees") var spread_degrees := 0.0

@export_group("Aim")
@export_range(0.0, 1.0, 0.01) var aimed_spread_scale := 0.5
@export_range(5.0, 76.0, 1.0, "degrees") var aim_fov := 49.0
@export_range(0.0, 20.0, 0.05, "degrees") var recoil_degrees := 1.0
@export_range(0.01, 2.0, 0.01, "suffix:s") var recovery_seconds := 0.15
