class_name BladeTrail
extends Node2D
## The smear a swung weapon leaves: a ribbon from the blade's root to its tip over its last
## positions, bright at the edge and fading to nothing, bent along the arc the blade really took
## (a fast cut covers half a turn in a frame; straight chords would read as a fan of spokes).
## Drawn in Ysolde's space, unrotated, beside the weapon it follows.

const LIFE := 0.16
## Arc steps drawn between two samples.
const STEPS := 4
## The ribbon covers only this outer share of the blade: a crescent off the edge, not a fan.
const BAND := 0.45

## [position, rotation, scale, root, tip, age] per frame the weapon was live.
var _samples: Array = []
var _color := Color.WHITE


## Called each frame by the weapon's own Fx with where the blade is and how long it is.
func sample(weapon: Node2D, live: bool, root: float, tip: float, color: Color) -> void:
	var delta := get_process_delta_time()
	for entry: Array in _samples:
		entry[5] += delta
	_samples = _samples.filter(func(entry: Array) -> bool: return entry[5] < LIFE)
	if live:
		_samples.append([weapon.position, weapon.rotation, weapon.scale, lerpf(tip, root, BAND), tip, 0.0])
	_color = Color(Color(color.r, color.g, color.b).clamp(), 1.0)  # an over-bright level colour would blow the ribbon out to white
	queue_redraw()


func _draw() -> void:
	for i in range(1, _samples.size()):
		var a: Array = _samples[i - 1]
		var b: Array = _samples[i]
		var fade: float = 1.0 - b[5] / LIFE
		for step in STEPS:
			var from := _edge(a, b, float(step) / STEPS)
			var to := _edge(a, b, float(step + 1) / STEPS)
			draw_colored_polygon(PackedVector2Array([from[0], from[1], to[1], to[0]]), Color(_color, 0.3 * fade * fade))
			draw_line(from[1], to[1], Color(Color.WHITE, 0.6 * fade), 1.0)


## The blade's root and tip, `weight` of the way from sample `a` to sample `b`.
func _edge(a: Array, b: Array, weight: float) -> Array:
	var at := Transform2D(lerpf(a[1], b[1], weight), (a[2] as Vector2).lerp(b[2], weight), 0.0, (a[0] as Vector2).lerp(b[0], weight))
	return [at * Vector2(lerpf(a[3], b[3], weight), 0), at * Vector2(lerpf(a[4], b[4], weight), 0)]
