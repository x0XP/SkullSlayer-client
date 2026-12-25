extends RefCounted







const HAND: = Vector3(-31.0, -96.5, 0.5)


const LABEL: = 8





const PLACES: = {
	"hip_l": {"at": Vector3(17, -110, 3), "dir": Vector3(0.12, 0.9, 0.3), "mid": false, "pull": 0.0}, 
	"hip_r": {"at": Vector3(-17, -110, 3), "dir": Vector3(-0.12, 0.9, 0.3), "mid": false, "pull": 0.0}, 
	"back_diag": {"at": Vector3(0, -125, 14), "dir": Vector3(0.5, 0.85, 0.0), "mid": true, "pull": 14.0}, 
	"back_up": {"at": Vector3(-4, -130, 14), "dir": Vector3(0.2, -0.95, 0.0), "mid": true, "pull": 14.0}, 
	"back_across": {"at": Vector3(0, -135, 14), "dir": Vector3(1.0, -0.25, 0.0), "mid": true, "pull": 14.0}, 
}
const ORDER: = ["hip_l", "hip_r", "back_diag", "back_up", "back_across"]

static var _geoms: = {}




static func geom(path: String, text: String) -> Dictionary:
	if _geoms.has(path):
		return _geoms[path]
	var out: = {"axis": Vector3(0, 0, -1), "flat": Vector3(1, 0, 0), "centre": HAND}
	var data = JSON.parse_string(text)
	if typeof(data) == TYPE_DICTIONARY and data.has("pos"):
		var pos: Array = data["pos"]
		var n: = pos.size() / 3
		if n > 0:
			var c: = Vector3.ZERO
			for i in n:
				c += Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2])
			c /= float(n)
			var xx: = 0.0
			var xy: = 0.0
			var xz: = 0.0
			var yy: = 0.0
			var yz: = 0.0
			var zz: = 0.0
			for i in n:
				var d: = Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]) - c
				xx += d.x * d.x
				xy += d.x * d.y
				xz += d.x * d.z
				yy += d.y * d.y
				yz += d.y * d.z
				zz += d.z * d.z
			var a: = Vector3(0.3, 0.5, 1.0).normalized()
			for _k in 24:
				var b: = Vector3(xx * a.x + xy * a.y + xz * a.z, xy * a.x + yy * a.y + yz * a.z, xz * a.x + yz * a.y + zz * a.z)
				if b.length() < 1e-06:
					break
				a = b.normalized()
			var b2: = a.cross(Vector3(0.0, 1.0, 0.0) if absf(a.y) < 0.9 else Vector3(1.0, 0.0, 0.0)).normalized()
			for _k in 24:
				var w: = Vector3(xx * b2.x + xy * b2.y + xz * b2.z, xy * b2.x + yy * b2.y + yz * b2.z, xz * b2.x + yz * b2.y + zz * b2.z)
				w -= a * w.dot(a)
				if w.length() < 1e-06:
					break
				b2 = w.normalized()
			var flat: = a.cross(b2).normalized()
			var tmin: = 1000000000.0
			var tmax: = -1000000000.0
			for i in n:
				var t: = (Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]) - HAND).dot(a)
				tmin = minf(tmin, t)
				tmax = maxf(tmax, t)
			if absf(tmin) > absf(tmax):
				a = - a
				var swap: = tmin
				tmin = - tmax
				tmax = - swap

			out = {"axis": a, "flat": flat, "centre": c + a * ((tmin + tmax) * 0.5 - (c - HAND).dot(a))}
	_geoms[path] = out
	return out



static func xf(g: Dictionary, place: String) -> Transform3D:
	if not PLACES.has(place):
		return Transform3D.IDENTITY
	var p: Dictionary = PLACES[place]
	var a: Vector3 = g["axis"]
	var d: Vector3 = (p["dir"] as Vector3).normalized()
	var q: Quaternion
	if a.dot(d) < -0.9999:
		q = Quaternion(a.cross(Vector3.RIGHT if absf(a.x) < 0.9 else Vector3.UP).normalized(), PI)
	else:
		q = Quaternion(a, d)

	var flat: Vector3 = q * (g["flat"] as Vector3)
	var want: = Vector3(0, 0, 1) if bool(p["mid"]) else Vector3(1, 0, 0)
	if flat.dot(want) < 0.0:
		want = - want
	var fp: = (flat - d * flat.dot(d))
	var wp: = (want - d * want.dot(d))
	if fp.length() > 0.001 and wp.length() > 0.001:
		fp = fp.normalized()
		wp = wp.normalized()
		var roll: = atan2(d.dot(fp.cross(wp)), fp.dot(wp))
		q = Quaternion(d, roll) * q
	var basis: = Basis(q)
	var pivot: Vector3 = g["centre"] if bool(p["mid"]) else HAND
	return Transform3D(basis, (p["at"] as Vector3) - basis * pivot)
