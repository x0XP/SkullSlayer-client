extends Node





const MAX: = 1024
const SLOTS: = ["albedo_texture", "normal_texture", "orm_texture", "roughness_texture", "metallic_texture", "emission_texture", 
	"ao_texture", "detail_albedo", "detail_normal"]

var _done: = {}


func _ready() -> void :
	get_tree().node_added.connect( func(n: Node): if n is GeometryInstance3D: _check.call_deferred(n))


func _check(n: Node) -> void :
	if not is_instance_valid(n):
		return
	if n is MeshInstance3D:
		var mi: = n as MeshInstance3D
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				_material(mi.mesh.surface_get_material(i))
		for i in mi.get_surface_override_material_count():
			_material(mi.get_surface_override_material(i))
	_material((n as GeometryInstance3D).material_override)


func _material(m: Material) -> void :
	if not m is BaseMaterial3D:
		return
	for slot in SLOTS:
		var t = m.get(slot)
		if t is Texture2D:
			var small: = _smaller(t)
			if small != t:
				m.set(slot, small)


func _smaller(t: Texture2D) -> Texture2D:
	var rid: = t.get_rid()
	if _done.has(rid):
		if _done[rid] == null:
			return t
		var known: Texture2D = (_done[rid] as WeakRef).get_ref()
		if known != null:
			return known
	_done[rid] = null
	if maxi(t.get_width(), t.get_height()) <= MAX:
		return t
	var img: = t.get_image()
	if img == null or img.is_compressed():
		return t
	while maxi(img.get_width(), img.get_height()) > MAX:
		img.resize(maxi(1, img.get_width() / 2), maxi(1, img.get_height() / 2), Image.INTERPOLATE_BILINEAR)
	img.generate_mipmaps()
	var small: = ImageTexture.create_from_image(img)
	_done[rid] = weakref(small)
	return small
