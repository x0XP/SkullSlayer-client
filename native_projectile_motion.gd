extends RefCounted

var source: Vector3
var target: Vector3
var position: Vector3
var velocity: = Vector3.ZERO
var acceleration: = 0.0
var cycle: = 0.0
var duration: float
var slope: int
var moved: = false

static func start(from: Vector3, to: Vector3, progress: int) -> Vector3:
	var horizontal: = Vector2(to.x - from.x, to.z - from.z)
	if horizontal.length() <= 1e-09:
		return from
	var shift: = horizontal.normalized() * float(clampi(progress, 0, 255)) / 128.0
	return from + Vector3(shift.x, 0.0, shift.y)

func _init(from: Vector3, to: Vector3, seconds: float, angle: int, progress: int) -> void :
	source = from
	target = to
	duration = seconds / 0.02
	slope = angle
	position = start(from, to, progress)
	_solve(true)

func _solve(first: bool) -> void :
	var remaining: = maxf(1e-06, duration - cycle)
	velocity.x = (target.x - position.x) / remaining
	velocity.z = (target.z - position.z) / remaining
	if first:
		velocity.y = Vector2(velocity.x, velocity.z).length() * tan(float(slope) * PI / 128.0)
	acceleration = 2.0 * (target.y - position.y - velocity.y * remaining) / (remaining * remaining)

func advance(seconds: float, destination: Vector3) -> Vector3:
	if cycle >= duration:
		position = destination
		return position
	if destination != target:
		target = destination
		_solve( not moved)
	moved = true
	var step: = minf(maxf(seconds / 0.02, 0.0), duration - cycle)
	position.x += velocity.x * step
	position.z += velocity.z * step
	position.y += velocity.y * step + 0.5 * acceleration * step * step
	velocity.y += acceleration * step
	cycle += step
	var line: = Vector2(target.x - source.x, target.z - source.z)

	if line.length_squared() > 1e-06 / (128.0 * 128.0) and Vector2(position.x - source.x, position.z - source.z).dot(line) / line.length_squared() >= 1.0:
		position = target
		velocity = Vector3.ZERO
		acceleration = 0.0
	if cycle >= duration:
		position = target
	return position
