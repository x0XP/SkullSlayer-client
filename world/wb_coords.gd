@tool
extends RefCounted





const SQUARE: = 64
const MODEL_UNITS: = 128.0



static func tile_to_world(tx: float, ty: float, h: = 0.0) -> Vector3:
	return Vector3(tx, h, - ty)



static func tile_centre(tx: int, ty: int, h: = 0.0) -> Vector3:
	return Vector3(tx + 0.5, h, - (ty + 0.5))



static func world_to_tile(v: Vector3) -> Vector2i:
	return Vector2i(floori(v.x), floori( - v.z))



static func world_to_osrs(v: Vector3) -> Vector2:
	return Vector2(v.x, - v.z)



static func rot_basis(rot: int) -> Basis:
	return Basis(Vector3.UP, - wrapi(rot, 0, 4) * PI * 0.5)



static func footprint(w: int, l: int, rot: int) -> Vector2i:
	return Vector2i(l, w) if wrapi(rot, 0, 4) & 1 else Vector2i(w, l)



static func occupied(tx: int, ty: int, w: int, l: int, rot: int) -> Array[Vector2i]:
	var fp: = footprint(w, l, rot)
	var out: Array[Vector2i] = []
	for dx in maxi(fp.x, 1):
		for dy in maxi(fp.y, 1):
			out.append(Vector2i(tx + dx, ty + dy))
	return out



static func footprint_centre(tx: int, ty: int, w: int, l: int, rot: int, h: = 0.0) -> Vector3:
	var fp: = footprint(w, l, rot)
	return Vector3(tx + fp.x * 0.5, h, - (ty + fp.y * 0.5))



static func placement_transform(tx: int, ty: int, w: int, l: int, rot: int, h: = 0.0, yaw_deg: = 0.0, scale: = 1.0) -> Transform3D:
	var b: = rot_basis(rot)
	if yaw_deg != 0.0:
		b = Basis(Vector3.UP, - deg_to_rad(yaw_deg)) * b
	return Transform3D(b.scaled(Vector3.ONE * scale), footprint_centre(tx, ty, w, l, rot, h))



static func square_of(tx: int, ty: int) -> Vector2i:
	return Vector2i(floori(tx / float(SQUARE)), floori(ty / float(SQUARE)))




static func bilinear(hs: PackedFloat32Array, cw: int, x: float, y: float) -> float:
	var ch: = hs.size() / cw
	var lx: = clampf(x, 0.0, cw - 1.0)
	var ly: = clampf(y, 0.0, ch - 1.0)
	var x0: = mini(int(lx), cw - 2)
	var y0: = mini(int(ly), ch - 2)
	var fx: = lx - x0
	var fy: = ly - y0
	var h00: = hs[y0 * cw + x0]
	var h10: = hs[y0 * cw + x0 + 1]
	var h01: = hs[(y0 + 1) * cw + x0]
	var h11: = hs[(y0 + 1) * cw + x0 + 1]
	return (h00 * (1.0 - fx) + h10 * fx) * (1.0 - fy) + (h01 * (1.0 - fx) + h11 * fx) * fy
