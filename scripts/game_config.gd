extends Node
# Global config autoload (all tuning numbers)

# --- Match / Rounds ---
const TOTAL_CONTESTANTS := 20
const PLAYER_COUNT := 1
const NPC_COUNT := 19
const GREEN_DURATION := 10.0
const RED_DURATION_MIN := 3.0
const RED_DURATION_MAX := 5.0
const RED_DURATION_DEFAULT := 4.0
const LIGHT_CYCLES_PER_ROUND := 6
const COUNTDOWN_WARNINGS := [3, 2, 1]
const RED_GRACE_TIME := 0.25 # short grace window on red light
const RED_CHECK_START_DELAY := 0.35 # delay before movement/attack checks on red

# --- Arena / Movement ---
const START_Z := 2.0
const FINISH_Z := -130.0
const ARENA_HALF_WIDTH := 8.5
const TRACK_LENGTH := 132.0
const PLAYER_BASE_SPEED := 4.8
const PLAYER_SPRINT_SPEED := 7.2
const PLAYER_ACCEL := 18.0
const PLAYER_DECEL := 14.0
const NPC_BASE_SPEED := 4.6
const FINISH_SAFE_RADIUS := 1.2

# --- Combat ---
const MAX_HEALTH := 100.0
const MAX_STAMINA := 100.0
const LIGHT_ATTACK_DAMAGE := 10.0
const LIGHT_ATTACK_STAMINA := 12.0
const HEAVY_ATTACK_DAMAGE := 25.0
const HEAVY_ATTACK_STAMINA := 30.0
const BLOCK_DAMAGE_MULT := 0.25 # 75% reduction
const BLOCK_STAMINA_DRAIN_PER_HIT := 18.0
const BLOCK_BREAK_STAMINA_THRESHOLD := 20.0
const DODGE_STAMINA := 25.0
const DODGE_DURATION := 0.35
const DODGE_IFRAME_DURATION := 0.28
const DODGE_SPEED := 9.0
const STAMINA_REGEN_PER_SEC := 22.0
const STAMINA_REGEN_DELAY := 0.7
const SPRINT_STAMINA_DRAIN_PER_SEC := 14.0
const MIN_SPRINT_STAMINA := 5.0

# --- Attack timing (seconds) ---
const LIGHT_WINDUP := 0.18
const LIGHT_HIT_ACTIVE := 0.12
const LIGHT_RECOVERY := 0.28
const HEAVY_WINDUP := 0.45
const HEAVY_HIT_ACTIVE := 0.14
const HEAVY_RECOVERY := 0.42
const HIT_STAGGER_TIME := 0.35
const ATTACK_RANGE := 1.6
const HEAVY_ATTACK_RANGE := 1.9
const ATTACK_HIT_ANGLE_DEG := 70.0

# --- NPC / AI ---
const MAX_NPCS_ATTACKING_PLAYER := 2
const NPC_TARGET_REEVAL_MIN := 0.8
const NPC_TARGET_REEVAL_MAX := 1.8
const NPC_DECISION_MIN := 0.25
const NPC_DECISION_MAX := 0.6
const NPC_ATTACK_COOLDOWN_MIN := 0.6
const NPC_ATTACK_COOLDOWN_MAX := 1.4
const NPC_PERSONALITIES := ["Aggressive", "Cautious", "Opportunist", "Defender", "Strategist", "Bully"]

# --- Difficulty presets ---
# Values: reaction_delay, aggression, block_dodge_skill, coordination, mistake_rate
const DIFFICULTY_PRESETS := {
	"Easy": {
		"reaction_delay": 0.55,
		"aggression": 0.35,
		"block_dodge_skill": 0.25,
		"coordination": 0.25,
		"mistake_rate": 0.18,
		"label": "Easy"
	},
	"Nightmare": {
		"reaction_delay": 0.20,
		"aggression": 0.82,
		"block_dodge_skill": 0.72,
		"coordination": 0.78,
		"mistake_rate": 0.04,
		"label": "Nightmare"
	},
	"No Mercy": {
		"reaction_delay": 0.14,
		"aggression": 0.9,
		"block_dodge_skill": 0.85,
		"coordination": 0.9,
		"mistake_rate": 0.02,
		"label": "No Mercy"
	}
}
const DEFAULT_DIFFICULTY := "Nightmare"

# --- Camera / Feel ---
const CAMERA_SHAKE_HIT := 0.12
const HIT_PAUSE := 0.04

# --- Performance ---
const TARGET_FPS := 60
