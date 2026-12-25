extends RefCounted


const CYCLE: = 0.02
const UNITS: = 128.0
const MAX_PENDING: = 9
var at: = Vector2i.ZERO
var previous: = Vector2i.ZERO
var target: = Vector2i.ZERO
var last_received: = Vector2i.ZERO
var pending: Array[Vector2i] = []
var active: = false
var walking: = false
var rotation: = 0
var previous_rotation: = 0
var step_rotation: = 0
var turn_speed: = 32
var elapsed: = 0.0
var frozen: = false
var crawling: = true

func _init(point: = Vector2.ZERO, yaw: = 0.0, turning: = 32, crawl_mode: = true):
	crawling = crawl_mode
	at = Vector2i(roundi(point.x * UNITS), roundi(point.y * UNITS))
	previous = at;target = at;last_received = at
	rotation = posmod(roundi( - yaw * 2048.0 / TAU), 2048)
	if turning == 0: rotation = 0
	previous_rotation = rotation;turn_speed = turning

func push(point: Vector2) -> void :
	var next: = Vector2i(roundi(point.x * UNITS), roundi(point.y * UNITS))
	if next == last_received: return
	last_received = next
	if pending.size() >= MAX_PENDING: pending.pop_front()
	pending.append(next)
	_start()

func _start() -> void :
	if active or pending.is_empty(): return
	target = pending.pop_front();active = true
	var direction: = target - at
	step_rotation = posmod(roundi(atan2( - direction.x, - direction.y) * 2048.0 / TAU), 2048)

func _complete() -> void :
	active = false
	_start()

static func turn(current: int, wanted: int, speed: int) -> int:
	var difference: = (wanted - current) & 2047
	if difference == 0 or speed <= 0: return current
	var next: = (current + ( - speed if difference >= 1024 else speed)) & 2047
	if ((wanted - next) & 2047) > 2048 - speed or mini(difference, 2048 - difference) <= speed:
		next = wanted
	return next

func cycle(idle_yaw: float) -> void :
	previous = at;previous_rotation = rotation
	_start()
	if active:
		var difference: = target - at
		if difference == Vector2i.ZERO:
			_complete()
		elif maxi(absi(difference.x), absi(difference.y)) > 288:
			at = target;_complete()
		else:
			var length: = pending.size() + 1
			var speed: = 2 if step_rotation != rotation and turn_speed != 0 else 4
			if length > 2: speed = 6
			if length > 3: speed = 8
			if crawling: speed = maxi(1, speed >> 1)
			at.x = mini(target.x, at.x + speed) if at.x < target.x else maxi(target.x, at.x - speed)
			at.y = mini(target.y, at.y + speed) if at.y < target.y else maxi(target.y, at.y - speed)
			if at == target: _complete()
	walking = active
	var wanted: = step_rotation if walking else posmod(roundi( - idle_yaw * 2048.0 / TAU), 2048)
	rotation = turn(rotation, wanted, turn_speed)

func advance(delta: float, idle_yaw: float) -> void :
	if frozen: return
	elapsed += delta
	while elapsed >= CYCLE:
		cycle(idle_yaw)
		elapsed -= CYCLE

func freeze(point_at: Vector2, facing: float) -> void :
	at = Vector2i(roundi(point_at.x * UNITS), roundi(point_at.y * UNITS))
	previous = at;target = at;last_received = at
	rotation = posmod(roundi( - facing * 2048.0 / TAU), 2048)
	previous_rotation = rotation;elapsed = 0.0
	pending.clear();active = false;walking = false;frozen = true

func point() -> Vector2:
	return Vector2(previous).lerp(Vector2(at), elapsed / CYCLE) / UNITS

func yaw() -> float:
	return lerp_angle( - previous_rotation * TAU / 2048.0, - rotation * TAU / 2048.0, elapsed / CYCLE)
