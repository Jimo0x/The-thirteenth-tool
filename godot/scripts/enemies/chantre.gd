class_name Chantre
extends Enemy
## The cantor: sang the nine o'clock mass while the chapel burned, and sings it still. He stands
## his ground and lobs a ball of fire over obstacles at Ysolde (the flame grows in his hand first);
## when she comes too close he vanishes and stands again further off.

const SIGHT := Vector2(220.0, 90.0)
const COOLDOWN := 1.6
const RELEASE_FRAME := 9
const FLIGHT_TIME := 0.9
const LOB_GRAVITY := 420.0
const FIRE_DAMAGE := 12
const FIRE_COLOR := Color(2.4, 1.2, 0.4)
const TOO_CLOSE := 48.0
const BLINK_DISTANCE := 110.0
const BLINK_TIME := 0.35
const DIR := "res://assets/gothicvania/wizard/"
## The strips face right.
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 5, fps = 7.0, loop = true},
	{name = &"cast", texture = load(DIR + "cast.png"), count = 10, fps = 10.0, loop = false},
]
const BODY_HEIGHT := 40.0

var state := &"idle"
var _state_left := COOLDOWN
var _released := false


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"idle")


func _think(delta: float) -> void:
	_state_left -= delta
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		return
	var to_player := player.global_position - global_position
	if state != &"blink":
		_sprite.flip_h = to_player.x < 0.0
	match state:
		&"idle":
			if absf(to_player.x) < TOO_CLOSE and absf(to_player.y) < SIGHT.y:
				_blink(-signf(to_player.x) if to_player.x != 0.0 else 1.0)
			elif _state_left <= 0.0 and absf(to_player.x) < SIGHT.x and absf(to_player.y) < SIGHT.y:
				state = &"cast"
				_released = false
				_sprite.play(&"cast")
		&"cast":
			if not _released and _sprite.frame >= RELEASE_FRAME:
				_released = true
				_lob(player)
			if not _sprite.is_playing():
				_settle()
		&"blink":
			if _state_left <= 0.0:
				_settle()


## A ball of fire thrown up and over, landing where she stands.
func _lob(player: Player) -> void:
	var hand := global_position + Vector2((-1.0 if _sprite.flip_h else 1.0) * 14.0, -14.0)
	var to := player.global_position - hand
	var throw := Vector2(to.x / FLIGHT_TIME, to.y / FLIGHT_TIME - LOB_GRAVITY * FLIGHT_TIME / 2.0)
	var shot := Projectile.shoot(get_parent(), hand, throw, FIRE_DAMAGE, Combat.PLAYER, FIRE_COLOR, Projectile.Look.FIREBALL)
	shot.gravity = LOB_GRAVITY
	Sound.play(&"fire", 0.15, -6.0)


## Gone in a puff, and back on its feet further off (where there is floor to stand on).
func _blink(away: float) -> void:
	state = &"blink"
	_state_left = BLINK_TIME
	ImpactFx.spawn(get_parent(), global_position, FIRE_COLOR, 18.0)
	for distance in [BLINK_DISTANCE, BLINK_DISTANCE / 2.0, -BLINK_DISTANCE]:
		var spot := global_position + Vector2(away * distance, 0)
		if _floor_under(spot):
			global_position = spot
			break
	create_tween().tween_property(self, "modulate:a", 1.0, BLINK_TIME).from(0.0)


func _floor_under(spot: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	var clear := PhysicsRayQueryParameters2D.create(global_position, spot, collision_mask)
	var down := PhysicsRayQueryParameters2D.create(spot, spot + Vector2(0, BODY_HEIGHT), collision_mask)
	return space.intersect_ray(clear).is_empty() and not space.intersect_ray(down).is_empty()


func _settle() -> void:
	state = &"idle"
	_state_left = COOLDOWN
	_sprite.play(&"idle")


func _on_stagger() -> void:
	_settle()
