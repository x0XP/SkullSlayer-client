extends Node


const CAPACITY: = 1024
var image: Image
var texture: ImageTexture
var free_slots: Array[int] = []
var next_slot: = 0
var dirty: = false
var owners: = {}

static func for_actor(actor: Node) -> Node:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return null
	var root: = actor.get_tree().root
	var buffer: = root.get_node_or_null("RemoteActorPoses")
	if buffer == null:
		buffer = load("res://character_pose_buffer.gd").new()
		buffer.name = "RemoteActorPoses"
		root.add_child(buffer)
	return buffer

func _ready() -> void :
	image = Image.create(2, CAPACITY, false, Image.FORMAT_RGBAF)
	image.fill(Color(0, 0, 0, 0))
	texture = ImageTexture.create_from_image(image)
	RenderingServer.frame_pre_draw.connect(flush)
	var equipment = load("res://character_equipment_batch.gd").new()
	equipment.buffer = self
	add_child(equipment)

func acquire(actor: Node = null) -> int:
	var slot: = -1
	if not free_slots.is_empty(): slot = free_slots.pop_back()
	elif next_slot < CAPACITY:
		slot = next_slot
		next_slot += 1
	if slot < 0: return -1
	if actor != null: owners[slot] = weakref(actor)
	return slot

func release(slot: int) -> void :
	owners.erase(slot)
	free_slots.append(slot)
	write(slot, Vector4.ZERO, Vector4.ZERO)

func write(slot: int, a: Vector4, b: Vector4) -> void :
	image.set_pixel(0, slot, Color(a.x, a.y, a.z, a.w))
	image.set_pixel(1, slot, Color(b.x, b.y, b.z, b.w))
	dirty = true

func flush() -> void :
	if dirty:
		texture.update(image)
		dirty = false
