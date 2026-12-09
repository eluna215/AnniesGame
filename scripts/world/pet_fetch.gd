extends RefCounted

enum Phase { IDLE, AIM, THROW, CHASE, RETURN }

const FLIGHT_TIME := 0.5
const RUN_SPEED := 380.0

var phase := Phase.IDLE
var pet: Dictionary = {}
var origin := 0.0
var landing := 0.0
var flight := 0.0


func active() -> bool:
	return phase != Phase.IDLE


func start(active_pet: Dictionary) -> void:
	pet = active_pet
	phase = Phase.AIM


func cancel() -> void:
	phase = Phase.IDLE
	pet = {}


func throw_ball(from_x: float, to_x: float) -> void:
	origin = from_x
	landing = to_x
	flight = 0.0
	phase = Phase.THROW


func advance(dt: float, pet_x: float, player_x: float) -> float:
	match phase:
		Phase.THROW:
			flight = minf(1.0, flight + dt / FLIGHT_TIME)
			if flight == 1.0:
				phase = Phase.CHASE
		Phase.CHASE:
			pet_x = move_toward(pet_x, landing, RUN_SPEED * dt)
			if pet_x == landing:
				phase = Phase.RETURN
		Phase.RETURN:
			pet_x = move_toward(pet_x, player_x, RUN_SPEED * dt)
			if pet_x == player_x:
				phase = Phase.IDLE
	return pet_x


func ball_position(pet_x: float, floor_y: float, reduced_motion: bool) -> Vector2:
	match phase:
		Phase.THROW:
			var lift := 0.0 if reduced_motion else 60.0 * sin(flight * PI)
			return Vector2(lerpf(origin, landing, flight), floor_y - lerpf(36.0, 0.0, flight) - lift)
		Phase.RETURN:
			return Vector2(pet_x, floor_y - 17.0)
	return Vector2(landing, floor_y)
