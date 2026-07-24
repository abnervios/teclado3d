extends Node


signal midi_packet(datos)
var udp := PacketPeerUDP.new()

func _ready():

	var err = udp.bind(9000, "127.0.0.1")

	if err != OK:
		print("Error al abrir UDP")
		return

	print("Escuchando UDP...")
	

func _process(_delta):

	while udp.get_available_packet_count() > 0:

		var datos: PackedByteArray = udp.get_packet()
		midi_packet.emit(datos)
		print(str(datos))
		print("node3dscript")
