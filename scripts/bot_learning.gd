class_name BotLearning
extends RefCounted

# Lightweight local adaptive memory so fellow AI climbers gradually learn from players!
const SAVE_PATH: String = "user://bot_learning.cfg"


static func load_stats() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		return {
			"runs": int(cfg.get_value("learn", "runs", 0)),
			"avg_speed": float(cfg.get_value("learn", "avg_speed", 4.2)),
			"jump_rate": float(cfg.get_value("learn", "jump_rate", 0.25)),
			"skill": clampf(float(cfg.get_value("learn", "skill", 0.56)), 0.50, 0.90),
		}
	return {
		"runs": 0,
		"avg_speed": 4.2,
		"jump_rate": 0.25,
		"skill": 0.56,
	}


static func record_player_run(level_length: float, run_time: float, jump_count: int) -> Dictionary:
	var stats: Dictionary = load_stats()
	var runs: int = int(stats["runs"]) + 1
	var observed_speed: float = clampf(level_length / maxf(run_time, 6.0), 2.5, 8.2)
	var observed_jump_rate: float = clampf(float(jump_count) / maxf(run_time, 5.0), 0.08, 1.1)

	# Smooth exponential moving average so bots gradually adapt without wild swings
	var avg_speed: float = lerpf(float(stats["avg_speed"]), observed_speed, 0.25)
	var jump_rate: float = lerpf(float(stats["jump_rate"]), observed_jump_rate, 0.25)
	# Skill gently improves with each player run, capped at 0.90 so players still win!
	var skill: float = clampf(0.56 + float(runs) * 0.025, 0.56, 0.90)

	var cfg := ConfigFile.new()
	cfg.set_value("learn", "runs", runs)
	cfg.set_value("learn", "avg_speed", avg_speed)
	cfg.set_value("learn", "jump_rate", jump_rate)
	cfg.set_value("learn", "skill", skill)
	cfg.save(SAVE_PATH)

	return {"runs": runs, "avg_speed": avg_speed, "jump_rate": jump_rate, "skill": skill}
