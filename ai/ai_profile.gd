class_name AIProfile
extends Resource
## How good a fighter is. One script, many difficulties.

@export_range(0.05, 1.0, 0.01, "suffix:s") var reaction_time: float = 0.3
@export_range(0.0, 1.0, 0.05) var aggression: float = 0.5
@export_range(0.0, 1.0, 0.05) var block_chance: float = 0.45
@export_range(0.0, 1.0, 0.05) var parry_chance: float = 0.1
@export_range(1, 4) var max_combo: int = 3

