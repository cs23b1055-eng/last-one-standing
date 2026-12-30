extends RefCounted
class_name NpcAI

static func personality_defaults(personality: String) -> Dictionary:
	match personality:
		"Aggressive":
			return {"speed":5.2,"reaction":0.32,"mistake":0.10,"aggression":0.85,"caution":0.2,"block":0.25,"dodge":0.2}
		"Cautious":
			return {"speed":4.1,"reaction":0.18,"mistake":0.04,"aggression":0.25,"caution":0.9,"block":0.55,"dodge":0.35}
		"Opportunist":
			return {"speed":4.8,"reaction":0.24,"mistake":0.07,"aggression":0.55,"caution":0.45,"block":0.35,"dodge":0.4}
		"Defender":
			return {"speed":4.3,"reaction":0.22,"mistake":0.05,"aggression":0.35,"caution":0.7,"block":0.7,"dodge":0.3}
		"Strategist":
			return {"speed":4.6,"reaction":0.16,"mistake":0.03,"aggression":0.5,"caution":0.6,"block":0.5,"dodge":0.45}
		"Bully":
			return {"speed":5.0,"reaction":0.3,"mistake":0.09,"aggression":0.9,"caution":0.15,"block":0.2,"dodge":0.15}
		_:
			return {"speed":4.6,"reaction":0.25,"mistake":0.06,"aggression":0.5,"caution":0.5,"block":0.35,"dodge":0.3}
