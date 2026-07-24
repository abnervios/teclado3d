extends MeshInstance3D

func _ready():
	var receptor = get_node("/root/Node3D")
	receptor.midi_packet.connect(_on_midi_packet)


func _on_midi_packet(datos):
	print(datos)
	if datos[0] == 144:
		var index = find_blend_shape_by_name(str(datos[1]))
		set_blend_shape_value(index,1)
	if datos[0] == 128:
		var index = find_blend_shape_by_name(str(datos[1]))
		set_blend_shape_value(index,0)
