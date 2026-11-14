class_name ShadowProjection
## Shadow-puppet screen model: the screen is the plane z = 0, lights and casters
## sit in front of it, and a shadow is the caster scaled around the light.

const PLAYER_Z := 1.0
const MAX_SCALE := 4.0


## 0.0 means the depths cannot project a shadow (caster not strictly between screen and light).
static func scale_factor(light_z: float, caster_z: float) -> float:
	if caster_z <= 0.0 or caster_z >= light_z:
		return 0.0
	return minf(light_z / (light_z - caster_z), MAX_SCALE)


static func project(caster: PackedVector2Array, light_pos: Vector2, light_z: float, caster_z: float) -> PackedVector2Array:
	var s := scale_factor(light_z, caster_z)
	if s == 0.0:
		return PackedVector2Array()
	var shadow := PackedVector2Array()
	for p in caster:
		shadow.append(light_pos + (p - light_pos) * s)
	return shadow
