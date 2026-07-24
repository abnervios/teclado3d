extends Node

@export var skeleton_path: NodePath

var particulas: Dictionary = {}

func _ready():
	var receptor = get_node("/root/Node3D")
	receptor.midi_packet.connect(_on_midi_packet)

	var skeleton: Skeleton3D = get_node(skeleton_path)

	for i in skeleton.get_bone_count():
		var nombre = skeleton.get_bone_name(i)
		var nota = int(nombre)

		if nota == 0 and nombre != "0":
			continue

		var att = BoneAttachment3D.new()
		att.name = "Attach_%s" % nombre
		att.bone_name = nombre
		skeleton.add_child(att)

		var gp = GPUParticles3D.new()
		gp.name = "Part_%s" % nombre
		gp.one_shot = false
		gp.emitting = false
		gp.lifetime = 0.8
		gp.amount = 8

		var mat = ParticleProcessMaterial.new()
		mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
		mat.scale_min = 0.03
		mat.scale_max = 0.08
		mat.gravity = Vector3(0, -0.3, 0)
		mat.direction = Vector3(0, 1, 0)
		mat.spread = 30.0
		mat.initial_velocity_min = 0.1
		mat.initial_velocity_max = 0.3
		gp.process_material = mat

		att.add_child(gp)
		particulas[nota] = gp


func _on_midi_packet(datos):
	var nota = datos[1]
	if not particulas.has(nota):
		return

	if datos[0] == 144:
		particulas[nota].emitting = true
	elif datos[0] == 128:
		particulas[nota].emitting = false
