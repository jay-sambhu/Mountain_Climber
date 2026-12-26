class_name ThemeManager
extends RefCounted

# Automatically picks the seasonal theme & Nepal Ritu weather based on the real system date!
# Special Winter Events:
# - Christmas Winter Theme: Dec 1 to Dec 28
# - New Year Theme: Dec 29 to Jan 15
# Nepal 6 Ritu (Seasons) for the rest of the year:
# - Shishir (Winter): Jan 16 - Feb 29
# - Basanta (Spring): Mar - Apr
# - Grishma (Summer): May - Jun
# - Varsha (Monsoon): Jul - Aug
# - Sharad (Autumn): Sep - Oct
# - Hemanta (Pre-Winter): Nov


static func get_current_theme() -> Dictionary:
	var dt: Dictionary = Time.get_date_dict_from_system()
	var month: int = int(dt.get("month", 12))
	var day: int = int(dt.get("day", 26))

	# 1. Special Event: Christmas Winter (Dec 1 – Dec 28)
	if month == 12 and day <= 28:
		return {
			"id": "christmas",
			"badge": "Christmas Winter Event",
			"sky": Color(0.56, 0.72, 0.92),
			"fog": Color(0.76, 0.85, 0.95),
			"ambient": Color(0.92, 0.90, 0.96),
			"sun": Color(1.0, 0.92, 0.80),
			"accent": Color(1.0, 0.36, 0.36),
			"weather": "snow",
		}

	# 2. Special Event: New Year Winter (Dec 29 – Jan 15)
	if (month == 12 and day >= 29) or (month == 1 and day <= 15):
		return {
			"id": "new_year",
			"badge": "Happy New Year! Winter",
			"sky": Color(0.32, 0.46, 0.74),
			"fog": Color(0.56, 0.68, 0.86),
			"ambient": Color(0.84, 0.88, 1.0),
			"sun": Color(1.0, 0.94, 0.76),
			"accent": Color(1.0, 0.86, 0.24),
			"weather": "snow_gold",
		}

	# 3. Nepal's 6 Ritu (Seasons) by Month
	if (month == 1 and day >= 16) or month == 2:
		return {
			"id": "shishir",
			"badge": "Shishir Ritu  •  Winter",
			"sky": Color(0.58, 0.78, 0.95),
			"fog": Color(0.74, 0.86, 0.96),
			"ambient": Color(0.88, 0.93, 1.0),
			"sun": Color(0.98, 0.96, 0.92),
			"accent": Color(0.60, 0.88, 1.0),
			"weather": "snow",
		}
	elif month == 3 or month == 4:
		return {
			"id": "basanta",
			"badge": "Basanta Ritu  •  Spring",
			"sky": Color(0.52, 0.78, 0.98),
			"fog": Color(0.72, 0.86, 0.98),
			"ambient": Color(0.92, 0.95, 0.98),
			"sun": Color(1.0, 0.96, 0.84),
			"accent": Color(1.0, 0.68, 0.80),
			"weather": "none",
		}
	elif month == 5 or month == 6:
		return {
			"id": "grishma",
			"badge": "Grishma Ritu  •  Summer",
			"sky": Color(0.46, 0.74, 0.96),
			"fog": Color(0.70, 0.84, 0.95),
			"ambient": Color(0.96, 0.95, 0.88),
			"sun": Color(1.0, 0.94, 0.76),
			"accent": Color(1.0, 0.82, 0.25),
			"weather": "none",
		}
	elif month == 7 or month == 8:
		return {
			"id": "varsha",
			"badge": "Varsha Ritu  •  Monsoon",
			"sky": Color(0.46, 0.54, 0.64),
			"fog": Color(0.58, 0.64, 0.72),
			"ambient": Color(0.78, 0.82, 0.88),
			"sun": Color(0.86, 0.90, 0.95),
			"accent": Color(0.48, 0.80, 1.0),
			"weather": "rain",
		}
	elif month == 9 or month == 10:
		return {
			"id": "sharad",
			"badge": "Sharad Ritu  •  Autumn",
			"sky": Color(0.42, 0.72, 0.98),
			"fog": Color(0.66, 0.82, 0.96),
			"ambient": Color(0.90, 0.93, 1.0),
			"sun": Color(1.0, 0.95, 0.82),
			"accent": Color(1.0, 0.72, 0.24),
			"weather": "none",
		}
	else: # November (Hemanta)
		return {
			"id": "hemanta",
			"badge": "Hemanta Ritu  •  Pre-Winter",
			"sky": Color(0.52, 0.72, 0.90),
			"fog": Color(0.70, 0.80, 0.92),
			"ambient": Color(0.86, 0.90, 0.96),
			"sun": Color(1.0, 0.92, 0.80),
			"accent": Color(0.96, 0.82, 0.45),
			"weather": "none",
		}
