class_name LeaderboardManager
extends RefCounted

# Global Ranking scoring weights:
#   score = (cleared_levels * 100) + (rudraksha * 10) + max(0, 120 - int(best_time))
# Speed bonus applies only when best_time > 0.0.
const POINTS_PER_LEVEL: int = 100
const POINTS_PER_RUDRAKSHA: int = 10
const SPEED_BONUS_CAP: int = 120

# Curated regional demo climbers (swappable with a live backend / CrazyGames API later).
# Flag IDs match FlagLibrary.FLAG_ORDER.
const DEMO_CLIMBERS: Array[Dictionary] = [
	{"name": "Tenzing Sherpa", "flag_id": "nepal", "levels": 18, "rudraksha": 42, "best_time": 26.4},
	{"name": "Kenji Sato", "flag_id": "japan", "levels": 15, "rudraksha": 34, "best_time": 31.8},
	{"name": "Ananya Rao", "flag_id": "india", "levels": 12, "rudraksha": 28, "best_time": 38.2},
	{"name": "Min-Jun Park", "flag_id": "south_korea", "levels": 10, "rudraksha": 22, "best_time": 44.6},
	{"name": "Karma Dorji", "flag_id": "bhutan", "levels": 8, "rudraksha": 18, "best_time": 52.0},
	{"name": "Lin Wei", "flag_id": "china", "levels": 6, "rudraksha": 14, "best_time": 61.5},
	{"name": "Nattapong", "flag_id": "thailand", "levels": 4, "rudraksha": 10, "best_time": 74.3},
	{"name": "Raka Pratama", "flag_id": "indonesia", "levels": 2, "rudraksha": 6, "best_time": 88.9},
]


static func compute_score(cleared_levels: int, rudraksha: int, best_time: float) -> int:
	var level_points: int = maxi(0, cleared_levels) * POINTS_PER_LEVEL
	var rudraksha_points: int = maxi(0, rudraksha) * POINTS_PER_RUDRAKSHA
	var speed_bonus: int = 0
	if best_time > 0.0:
		speed_bonus = maxi(0, SPEED_BONUS_CAP - int(best_time))
	return level_points + rudraksha_points + speed_bonus


static func get_rankings(
	player_name: String,
	player_flag: String,
	cleared_levels: int,
	rudraksha: int,
	best_time: float
) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []

	for climber in DEMO_CLIMBERS:
		var levels: int = int(climber["levels"])
		var beads: int = int(climber["rudraksha"])
		var time_sec: float = float(climber["best_time"])
		entries.append({
			"rank": 0,
			"name": String(climber["name"]),
			"flag_id": String(climber["flag_id"]),
			"score": compute_score(levels, beads, time_sec),
			"levels": levels,
			"is_player": false,
		})

	var safe_name: String = player_name.strip_edges()
	if safe_name.is_empty():
		safe_name = "Climber"
	var safe_flag: String = player_flag.strip_edges()
	if safe_flag.is_empty():
		safe_flag = "nepal"
	var safe_levels: int = maxi(0, cleared_levels)

	entries.append({
		"rank": 0,
		"name": safe_name,
		"flag_id": safe_flag,
		"score": compute_score(safe_levels, rudraksha, best_time),
		"levels": safe_levels,
		"is_player": true,
	})

	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var score_a: int = int(a["score"])
		var score_b: int = int(b["score"])
		if score_a != score_b:
			return score_a > score_b
		var levels_a: int = int(a["levels"])
		var levels_b: int = int(b["levels"])
		if levels_a != levels_b:
			return levels_a > levels_b
		if bool(a["is_player"]) != bool(b["is_player"]):
			return bool(a["is_player"])
		return String(a["name"]) < String(b["name"])
	)

	for i in range(entries.size()):
		entries[i]["rank"] = i + 1

	return entries
