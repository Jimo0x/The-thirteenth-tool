class_name FireSkull
extends Enemy
## The burning skull: hovers at a distance, bobbing, and spits fireballs at Ysolde after flaring
## up (the telegraph). Fireballs can be parried back.

const HOVER_DISTANCE := 110.0
const SPEED := 55.0
const SIGHT := 190.0
const FIRE_EVERY := 2.4
const FLARE := 0.45
const FIREBALL_SPEED := 170.0
const FIREBALL_DAMAGE := 12
const FIRE_COLOR := Color(2.4, 1.1, 0.35)
const DIR := "res://assets/gothicvania/fire_skull/"
static var ANIMS := [
	{name = &"fly", texture = load(DIR + "fly.png"), count = 8, fps = 12.0, loop = true, align = &"center"},
]
const SPRITE_SCALE := 0.5

var _fire_left := FIRE_EVERY
var _time := 0.0

@onready var _glow: PointLight2D = $Glow


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, 0.0)
	_sprite.scale = Vector2.ONE * SPRITE_SCALE
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"fly")


func _uses_gravity() -> bool:
	return false


func _think(delta: float) -> void:
	_time += delta
	var player := _player()
	velocity.y = sin(_time * 3.0) * 20.0
	if player == null:
		_glow.energy = 1.0
		return
	_sprite.flip_h = player.global_position.x < global_position.x
	velocity.y += clampf(player.global_position.y - 30.0 - global_position.y, -40.0, 40.0)
	_fire_left -= delta
	# The flare: the glow swells before every shot.
	_glow.energy = 1.0 + (2.0 * (1.0 - _fire_left / FLARE) if _fire_left < FLARE else 0.0)
	if _fire_left <= 0.0 and spot_player(Vector2(SIGHT, SIGHT)) == null:
		_fire_left = FLARE  # no shot through stone: it waits for a clear line
	elif _fire_left <= 0.0:
		_fire_left = FIRE_EVERY
		var aim := (player.global_position - global_position).normalized()
		Sound.play(&"fire", 0.1, -6.0)
		Projectile.shoot(get_parent(), global_position, aim * FIREBALL_SPEED, FIREBALL_DAMAGE, Combat.PLAYER, FIRE_COLOR, Projectile.Look.FIREBALL)


func _walk_velocity() -> float:
	var player := _player()
	if player == null:
		return 0.0
	var gap := global_position.x - player.global_position.x
	var off := signf(gap) * HOVER_DISTANCE - gap
	return 0.0 if absf(off) < TURN_DEADBAND else signf(off) * SPEED


func _on_stagger() -> void:
	_fire_left = FIRE_EVERY


func _player() -> Player:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead() or player.global_position.distance_to(global_position) > SIGHT:
		return null
	return player
