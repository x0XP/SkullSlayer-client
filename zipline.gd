extends RefCounted





const SLIDE: = "a11649"
const GRIP: = 2.1
const SAG: = 0.015
const NEAR: = 1.2

static var on: = false
static var a: = Vector2.ZERO
static var b: = Vector2.ZERO
static var ha: = 0.0
static var hb: = 0.0
static var post_a: = Vector3.INF
static var post_b: = Vector3.INF
const POST_OUT: = 1.6
const POST_UP: = 0.9



static func post_at(top: bool) -> Vector2:
	var d: = (b - a).normalized()
	return a - d * POST_OUT if top else b + d * POST_OUT



static func along(east: float, north: float) -> float:
	var d: = b - a
	var ll: = d.length_squared()
	return 0.0 if ll < 0.0001 else clampf((Vector2(east, north) - a).dot(d) / ll, 0.0, 1.0)



static func rope_y(u: float) -> float:
	return lerpf(ha, hb, u) + GRIP - SAG * a.distance_to(b) * 4.0 * u * (1.0 - u)



static func feet_at(east: float, north: float) -> float:
	return rope_y(along(east, north)) - GRIP



static func over(east: float, north: float) -> bool:
	if not on:
		return false
	var p: = a.lerp(b, along(east, north))
	return p.distance_to(Vector2(east, north)) <= NEAR



static func rope_mesh(sides: = 6, steps: = 32, radius: = 0.035) -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	if post_a != Vector3.INF:
		pts.append(post_a)
	for i in steps + 1:
		var u: = float(i) / steps
		var q: = a.lerp(b, u)
		pts.append(Vector3(q.x, rope_y(u), - q.y))
	if post_b != Vector3.INF:
		pts.append(post_b)
	steps = pts.size() - 1
	var fwd: = (pts[steps] - pts[0]).normalized()
	var side: = fwd.cross(Vector3.UP).normalized()
	var up: = side.cross(fwd).normalized()
	for i in steps:
		for k in sides:
			var t0: = TAU * k / sides
			var t1: = TAU * (k + 1) / sides
			var o0: = (side * cos(t0) + up * sin(t0)) * radius
			var o1: = (side * cos(t1) + up * sin(t1)) * radius
			var v: = [pts[i] + o0, pts[i] + o1, pts[i + 1] + o1, pts[i + 1] + o0]
			st.add_vertex(v[0])
			st.add_vertex(v[1])
			st.add_vertex(v[2])
			st.add_vertex(v[0])
			st.add_vertex(v[2])
			st.add_vertex(v[3])
	st.generate_normals()
	return st.commit()
