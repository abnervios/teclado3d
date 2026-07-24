extends Node

@export var material_particula: ParticleProcessMaterial
@export var mesh_particula: Mesh

# ═══════════════════════════════════════
# Parámetros editables (inspector + MIDI)
# ═══════════════════════════════════════

@export_range(0.001, 0.5, 0.001) var particula_tamano_inicial := 0.04
@export_range(0.0, 1.0, 0.01) var particula_tamano_fluct := 0.3:
	set(valor):
		particula_tamano_fluct = valor
		actualizar_template_proceso()
@export_range(0.1, 30.0, 0.1) var particula_tamano_final_ratio := 20.0:
	set(valor):
		particula_tamano_final_ratio = valor
		actualizar_template_proceso()
@export_range(0.1, 60.0, 0.1) var particula_lifetime := 4.0
@export_range(0, 10, 1) var particula_lifetime_fluct := 4
@export_range(1, 200, 1) var particula_cantidad := 24
@export_range(0, 10, 0.01) var particula_velocidad_min := 0.02:
	set(valor):
		particula_velocidad_min = valor
		actualizar_template_proceso()
@export_range(0, 10, 0.01) var particula_velocidad_max := 0.04:
	set(valor):
		particula_velocidad_max = valor
		actualizar_template_proceso()
@export_range(0, 180, 1) var particula_spread := 0.0:
	set(valor):
		particula_spread = valor
		actualizar_template_proceso()
@export_range(16, 512, 16) var rampa_resolucion := 128
const NOTA_BASE := 21

# ═══════════════════════════════════════
# Mapeo velocity -> parÃ¡metros visuales
# EditÃ¡ estas funciones para cambiar cÃ³mo
# el velocity afecta a las partÃ­culas.
# ═══════════════════════════════════════

func color_desde_velocity(nota: int, velocity: int) -> Color:
	var hue = (nota % 12) / 12.0
	return Color.from_hsv(hue, 1.0, 1.0)

func alpha_inicial_desde_velocity(velocity: int) -> float:
	return velocity / 127.0

# ═══════════════════════════════════════
# Setup
# ═══════════════════════════════════════

var skeleton: Skeleton3D
var mesh_template: Mesh
var process_mat_template: ParticleProcessMaterial
var pool: Dictionary = {}
var sustain: bool = false

func _ready():
	skeleton = get_parent()

	var receptor = get_node("/root/Node3D")
	if not receptor or not receptor.has_signal("midi_packet"):
		return
	receptor.midi_packet.connect(_on_midi_packet)

	preparar_mesh_template()
	preparar_process_template()

func preparar_mesh_template():
	if mesh_particula:
		mesh_template = mesh_particula.duplicate(true)
	else:
		var q = QuadMesh.new()
		q.size = Vector2(1.0, 1.0)
		mesh_template = q

	var mesh_mat = mesh_template.material
	var tex = null
	if mesh_mat is StandardMaterial3D:
		tex = mesh_mat.albedo_texture

	var shader = preload("res://recursos/particula_vertex_color.gdshader")
	if shader:
		var new_mat = ShaderMaterial.new()
		new_mat.shader = shader
		if tex:
			new_mat.set_shader_parameter("albedo_texture", tex)
		mesh_template.material = new_mat
	else:
		if not mesh_mat:
			mesh_mat = StandardMaterial3D.new()
			mesh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mesh_template.material = mesh_mat

func preparar_process_template():
	if material_particula:
		process_mat_template = material_particula.duplicate()
	else:
		process_mat_template = ParticleProcessMaterial.new()

	process_mat_template.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
	process_mat_template.gravity = Vector3(0, 0, 0)
	process_mat_template.direction = Vector3(0, 1, 0)
	actualizar_template_proceso()

func actualizar_template_proceso():
	if not process_mat_template:
		return
	process_mat_template.spread = particula_spread
	process_mat_template.initial_velocity_min = particula_velocidad_min
	process_mat_template.initial_velocity_max = particula_velocidad_max
	process_mat_template.scale_min = 1.0 - particula_tamano_fluct
	process_mat_template.scale_max = 1.0 + particula_tamano_fluct
	process_mat_template.scale_curve = crear_textura_escala(particula_tamano_final_ratio)

# ═══════════════════════════════════════
# Pool de partÃ­culas
# ═══════════════════════════════════════

func obtener_gp(nota: int) -> GPUParticles3D:
	if not pool.has(nota):
		pool[nota] = []

	for gp in pool[nota]:
		if gp.get_meta("disponible", false):
			gp.set_meta("disponible", false)
			gp.lifetime = particula_lifetime + randf_range(-particula_lifetime_fluct, particula_lifetime_fluct)
			gp.finished.connect(_liberar.bind(gp), CONNECT_ONE_SHOT)
			return gp

	var gp = GPUParticles3D.new()
	gp.one_shot = false
	gp.lifetime = particula_lifetime + randf_range(-particula_lifetime_fluct, particula_lifetime_fluct)
	gp.amount = particula_cantidad
	gp.local_coords = false
	gp.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6))
	var mesh_dup = mesh_template.duplicate(true)
	if mesh_dup is QuadMesh:
		mesh_dup.size = Vector2(particula_tamano_inicial, particula_tamano_inicial)
	gp.draw_pass_1 = mesh_dup
	gp.process_material = process_mat_template.duplicate()
	gp.set_meta("sustained", false)
	gp.set_meta("disponible", false)

	add_child(gp)
	gp.finished.connect(_liberar.bind(gp), CONNECT_ONE_SHOT)

	pool[nota].append(gp)
	return gp

func _liberar(gp: GPUParticles3D):
	gp.emitting = false
	gp.set_meta("disponible", true)

func crear_textura_rampa(alpha_inicial: float) -> ImageTexture:
	var img = Image.create(rampa_resolucion, 1, false, Image.FORMAT_RGBA8)
	for x in range(rampa_resolucion):
		var t = float(x) / (rampa_resolucion - 1)
		var a = lerp(alpha_inicial, 0.0, t)
		img.set_pixel(x, 0, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)

func crear_textura_escala(ratio_final: float) -> ImageTexture:
	var img = Image.create(rampa_resolucion, 1, false, Image.FORMAT_RGBA8)
	for x in range(rampa_resolucion):
		var t = float(x) / (rampa_resolucion - 1)
		img.set_pixel(x, 0, Color(lerp(1.0, ratio_final, t), 0, 0, 0))
	return ImageTexture.create_from_image(img)

# ═══════════════════════════════════════
# MIDI
# ═══════════════════════════════════════

func _on_midi_packet(datos):
	match datos[0]:
		144:
			var nota = datos[1]
			var bone_idx = nota - NOTA_BASE
			if bone_idx < 0 or bone_idx >= skeleton.get_bone_count():
				return

			var gp = obtener_gp(nota)
			gp.set_meta("sustained", false)
			gp.set_meta("disponible", false)

			var bone_pose = skeleton.get_bone_global_pose(bone_idx)
			gp.set_global_position(skeleton.to_global(bone_pose.origin))

			var vel = datos[2]
			gp.process_material.color = color_desde_velocity(nota, vel)
			gp.process_material.color_ramp = crear_textura_rampa(
				alpha_inicial_desde_velocity(vel)
			)

			gp.emitting = true

		128:
			var nota = datos[1]
			if not pool.has(nota):
				return
			for gp in pool[nota]:
				if gp.emitting:
					if sustain:
						gp.set_meta("sustained", true)
					else:
						gp.emitting = false

		176:
			if datos[1] == 64:
				if datos[2] >= 64:
					sustain = true
				else:
					sustain = false
					for lista in pool.values():
						for gp in lista:
							if gp.get_meta("sustained", false) and gp.emitting:
								gp.emitting = false
