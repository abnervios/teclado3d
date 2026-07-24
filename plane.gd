extends MeshInstance3D

func _ready():
	var receptor = get_node("/root/Node3D")
	receptor.midi_packet.connect(_on_midi_packet)


func _on_midi_packet(datos):
	if datos[0] == 176:
		if datos[2] == 127:
			var index = find_blend_shape_by_name("pedalder")
			set_blend_shape_value(index,1)
		if datos[2] == 0:
			var index = find_blend_shape_by_name("pedalder")
			set_blend_shape_value(index,0)
