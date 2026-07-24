# Teclado3D – Resumen del proyecto

## Objetivo

Sistema de partículas 3D para un piano MIDI en Godot 4.4.1. Cada nota produce
partículas de colores que emanan del hueso correspondiente del esqueleto 3D,
con control de opacidad por velocity y soporte de pedal sustain.

## Arquitectura

### Script principal
`particulas_esqueleto.gd` — adjunto como hijo de Skeleton3D.

- Pool dinámico: por cada nota (21–108) se crean tantos GPUParticles3D como
  sean necesarios. Al soltar la nota o terminar el lifetime, la partícula se
  marca como "disponible" y se reusa. No hay límite de emisiones simultáneas.
- Cada NoteOn crea un nuevo sistema con su propio lifetime, color, textura de
  rampa alfa, y posición en el hueso.
- NoteOff detiene la emisión pero las partículas ya emitidas completan su
  ciclo de vida y se desvanecen.
- Sustain (MIDI CC 64): cuando está activo, los NoteOff marcan el sistema como
  "sustained". Al soltar el pedal, todos los sistemas sustained dejan de
  emitir.

### Shader de partícula
`recursos/particula_vertex_color.gdshader`

- Billboard hecho en vertex shader (anula MODELVIEW_MATRIX para que el quad
  siempre mire a la cámara).
- Multiplica `ALBEDO = tex.rgb * COLOR.rgb` y `ALPHA = tex.a * COLOR.a`.
  Esto permite que el color y el alfa asignados por script (COLOR) se
  combinen con la textura de humo (tex).

### Escena
`node_3d.tscn` — Node3D raíz que contiene:
- Un script `node_3d.gd` que abre un socket UDP (puerto 6666) y emite la
  señal `midi_packet(datos)`.
- El Skeleton3D con 88 huesos (notas 21–108).
- Un script `piano_21_108.gd` para colorear/pulsar teclas.
- `particulas_esqueleto.gd` como hijo del Skeleton3D.

## Parámetros exportados (editables en inspector)

| Variable                       | Default | Rango       | Descripción                              |
|-------------------------------|---------|-------------|------------------------------------------|
| particula_tamano_inicial      | 0.04    | 0.001–0.5   | Tamaño del quad al nacer                 |
| particula_tamano_fluct        | 0.3     | 0.0–1.0     | Fluctuación aleatoria del tamaño inicial |
| particula_tamano_final_ratio  | 20.0    | 0.1–30.0    | Multiplicador de tamaño al morir         |
| particula_lifetime            | 4.0     | 0.1–60.0    | Vida media en segundos                   |
| particula_lifetime_fluct      | 4       | 0–10        | Fluctuación aleatoria del lifetime       |
| particula_cantidad            | 24      | 1–200       | Partículas por ciclo de emisión          |
| particula_velocidad_min       | 0.02    | 0–10        | Velocidad inicial mínima                 |
| particula_velocidad_max       | 0.04    | 0–10        | Velocidad inicial máxima                 |
| particula_spread              | 0       | 0–180       | Ángulo de dispersión (grados)            |
| rampa_resolucion              | 128     | 16–512      | Pixeles de las texturas de rampa         |

Los que afectan al template de proceso (fluct, final_ratio, velocidades,
spread) regeneran el template automáticamente al cambiar, para que los nuevos
sistemas usen los valores actualizados.

## Mapeo velocity → visual

- **Color**: puro tono (hue = nota % 12 / 12), saturación y brillo al máximo.
  El velocity NO afecta al color.
- **Alfa inicial**: `velocity / 127.0`. Se desvanece linealmente a 0.0 durante
  el lifetime, usando una ImageTexture de rampa generada por NoteOn.
- **Escala**: textura ramp de 1.0 → `particula_tamano_final_ratio` aplicada
  como scale_curve, para que las partículas crezcan o se encojan durante su
  vida.

## Cambios importantes durante el desarrollo

1. Se empezó con 88 GPUParticles3D fijos (uno por hueso). Se cambió a pool
   dinámico porque no hay límite de notas simultáneas y es más eficiente.

2. Se usó StandardMaterial3D al principio. Se reemplazó por ShaderMaterial
   con vertex shader porque StandardMaterial3D rompía el alfa de la rampa y
   era más pesado.

3. GradientTexture1D no funcionaba para la rampa alfa. Se reemplazó por
   ImageTexture creada por script, que funciona correctamente.

4. El parámetro `particula_tamano_final_ratio` empezó en 1.5. El usuario lo
   subió a 20 para que las partículas crezcan mucho durante su vida.

5. El lifetime empezó en 16s con fluctuación ±4s. El usuario lo bajó a 4s
   (sigue con fluctuación ±4s, dando rango 0–8s).

6. El spread empezó en 18°. El usuario lo puso en 0° para emisión vertical
   recta.

## Próximo paso posible (no implementado)

Opción 2: control de parámetros vía MIDI CC. Las variables @export ya están
preparadas para recibir asignaciones desde código. Solo falta agregar entradas
en el match de `_on_midi_packet` para CC 21–30 que mapeen el valor 0–127 al
rango de cada parámetro.

## Formato MIDI

- NoteOn:  `[144, nota, velocity]`
- NoteOff: `[128, nota, 0]`
- Sustain: `[176, 64, valor]` (≥64 = activo, <64 = suelto)
- Notas válidas: 21 a 108 (88 teclas)