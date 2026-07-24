import jack
import socket

UDP_IP = "127.0.0.1"
UDP_PORT = 9000

sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)

client = jack.Client("midi_bridge")
midi_in = client.midi_inports.register("input")


@client.set_process_callback
def process(frames):

    for frame, midi_data in midi_in.incoming_midi_events():

        raw = bytes(midi_data)

        if raw == b'\xfe':
            continue

        sock.sendto(raw, (UDP_IP, UDP_PORT))

client.activate()

print("Bridge MIDI activo")

try:
    while True:
        input()

except KeyboardInterrupt:
    client.close()