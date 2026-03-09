@tool
class_name XRAvatarHumanBase
extends XRAvatarBase


@export var height_pelvis : float = 1.0

@export var height_head : float = 1.6

@export var face_meshes : Array[MeshInstance3D] = []

@export var hand_meshes : Array[MeshInstance3D] = []

@export var rig : Node3D

@export var spine_ik : SkeletonIK3D

@export var left_arm_ik : SkeletonIK3D

@export var right_arm_ik : SkeletonIK3D

@export var left_leg_ik : SkeletonIK3D

@export var right_leg_ik : SkeletonIK3D

@export var left_foot_target : Marker3D

@export var right_foot_target : Marker3D

## True if this avatar is being "worn"
@export var worn : bool = false : set = _set_worn


# Called when the node enters the scene tree for the first time.
func _ready():
	spine_ik.start()
	left_arm_ik.start()
	right_arm_ik.start()
	left_leg_ik.start()
	right_leg_ik.start()


func _process(_delta : float) -> void:
	if not rig:
		return

	# Solve the back angle (law of cosines)
	var head : float = min(height_head, head_target.position.y)
	var p2h := height_head - height_pelvis
	var back_angle := acos((head**2 + p2h**2 - height_pelvis**2) / (2*head*p2h))
	back_angle = min(back_angle, 0.4)

	# Position the armature to handle bending
	rig.position = Vector3.UP * head + (Vector3.DOWN * p2h).rotated(Vector3.LEFT, back_angle) + (Vector3.DOWN * height_pelvis)


# Handle setting worn avatar
func _set_worn(p_worn : bool) -> void:
	worn = p_worn
	if is_inside_tree():
		for m in face_meshes:
			m.layers = 2 if p_worn else 1
		for m in hand_meshes:
			m.visible = false if p_worn else true
		
		# Configurar cámara local
		var camera = _get_local_camera()
		if camera:
			if p_worn:
				camera.cull_mask = camera.cull_mask & ~(1 << 1)  # Quitar capa 2
			else:
				camera.cull_mask = camera.cull_mask | (1 << 1)   # Restaurar capa 2

func _get_local_camera() -> XRCamera3D:
	var root = get_tree().root
	return _find_camera(root)

func _find_camera(node: Node) -> XRCamera3D:
	if node is XRCamera3D:
		return node
	for child in node.get_children():
		var result = _find_camera(child)
		if result:
			return result
	return null
