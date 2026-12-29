class_name BotNames
extends RefCounted

# 220+ generic Nepali & Indian names + climber usernames for lively fellow climbers!
const NAMES: Array[String] = [
	# Classic Nepali & Indian names (120)
	"Aarav", "Aashish", "Abhay", "Abhishek", "Aditi", "Aditya", "Ajay", "Akash",
	"Alisha", "Aman", "Amit", "Amrit", "Ananya", "Anil", "Anisha", "Anjali",
	"Ankit", "Ankita", "Anup", "Arjun", "Aryan", "Asmita", "Atul", "Ayush",
	"Basanta", "Bhabesh", "Bharat", "Bhaskar", "Bhawana", "Bibek", "Bijay", "Bikash",
	"Bimal", "Binod", "Bipana", "Bishal", "Bishnu", "Chandan", "Chirag", "Deepak",
	"Dev", "Devika", "Dhiraj", "Diksha", "Dinesh", "Dipesh", "Diya", "Durga",
	"Gaurav", "Geeta", "Gopal", "Govinda", "Hari", "Harish", "Hemant", "Hema",
	"Indra", "Isha", "Ishaan", "Jagat", "Janak", "Jaya", "Kabir", "Kajal",
	"Kamal", "Karan", "Karthik", "Kavita", "Kavya", "Keshav", "Kiran", "Kishore",
	"Komal", "Krishna", "Kriti", "Kunal", "Lakshmi", "Lalit", "Laxman", "Madhav",
	"Mahesh", "Manish", "Manisha", "Manoj", "Maya", "Meena", "Meera", "Milan",
	"Mohan", "Mukesh", "Nabin", "Nandini", "Narayan", "Neha", "Nikhil", "Nisha",
	"Nitesh", "Om", "Pankaj", "Parvati", "Pawan", "Pooja", "Prakash", "Pramesh",
	"Pranav", "Prashant", "Pratik", "Prem", "Prerna", "Priya", "Puja", "Rahul",
	"Raj", "Rajan", "Rajesh", "Raju", "Rakesh", "Ramesh", "Rashi", "Rashmi",
	"Ravi", "Rekha", "Renu", "Rishi", "Ritesh", "Riya", "Rohan", "Rohit",
	"Roshni", "Rupa", "Sabina", "Sachin", "Sagar", "Sahil", "Sajina", "Samir",
	"Sandeep", "Sanjay", "Sanjana", "Santosh", "Sarita", "Saurabh", "Seema", "Shankar",
	"Shikha", "Shiv", "Shiva", "Shraddha", "Shreya", "Siddharth", "Simran", "Sita",
	"Sneha", "Sohan", "Sonali", "Sonia", "Subash", "Sudip", "Sujata", "Suman",
	"Sumit", "Sunil", "Sunita", "Suraj", "Suresh", "Surya", "Swati", "Tanvi",
	"Tarun", "Umesh", "Usha", "Varun", "Vikas", "Vikram", "Vinod", "Vishal",
	"Vivek", "Yash", "Yogesh", "Yuvraj",
	# Fun climber usernames (50)
	"himal_rohan", "trek_suman", "peak_aarav", "snow_riya", "trail_bikash",
	"yeti_kabir", "summit_priya", "cloud_kiran", "ridge_pratik", "yak_dipesh",
	"nepal_arjun", "sherpa_bibek", "annapurna_dev", "everest_sagar", "mustang_raj",
	"pokhara_neha", "dharan_manish", "ilam_diya", "langtang_pooja", "dolpo_ravi",
	"solu_anjali", "jomsom_amit", "poon_kavya", "khola_gopal", "sidi_runner",
	"alpine_ananya", "glacier_amit", "mist_maya", "camp_sunil", "summit_isha",
	"trek_vikram", "peak_shraddha", "trail_rohit", "hill_nikhil", "pass_kriti",
	"climb_rahul", "sky_meera", "pine_suresh", "frost_tanya", "base_deepak",
	"namche_sita", "ulleri_prem", "bhedetar_raj", "lukla_hari", "gokyo_nisha",
	"chame_akash", "kagbeni_sonia", "kanyam_lalit", "thamel_yash", "patan_bimal",
]


static func resolve_unique_name(raw_name: String, player_username: String, used_names: Dictionary) -> String:
	var candidate: String = raw_name.strip_edges()
	if candidate.is_empty():
		candidate = "Climber"
	var p_key: String = player_username.strip_edges().to_lower()
	var c_key: String = candidate.to_lower()

	# If candidate matches the player's claimed username OR another bot, append 1, 2, ...
	if c_key == p_key or used_names.has(c_key):
		var num: int = 1
		while true:
			var next_name: String = "%s %d" % [candidate, num]
			var next_key: String = next_name.to_lower()
			if next_key != p_key and not used_names.has(next_key):
				candidate = next_name
				c_key = next_key
				break
			num += 1

	used_names[c_key] = true
	return candidate
