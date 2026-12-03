class_name Skeleton
extends Enemy
## The buried one: lies under the earth of the cemetery, only a mound showing, and cannot be hurt
## there. When Ysolde comes near it claws its way up (the telegraph), then shambles after her and,
## at arm's length, rears back (stops, leaning) and rakes the air in front of it.

const WAKE_RANGE := Vector2(70.0, 32.0)
const WALK_SPEED := 38.0
const SWIPE_RANGE := 28.0
const SWIPE_WINDUP := 0.45
const SWIPE_BOX := Vector2(30.0, 30.0)
const SWIPE_DAMAGE := 14
const SWIPE_COOLDOWN := 1.2
const BONE := Color(1.6, 1.5, 1.3)
const LEDGE_PROBE := 14.0
const DIR := "res://assets/gothicvania/skeleton/"
## The strips face left.
static var ANIMS := [
	{name = &"buried", texture = load(DIR + "rise.png"), count = 6, take = 1, fps = 1.0, loop = false},
	{name = &"rise", texture = load(DIR + "rise.png"), count = 6, fps = 9.0, loop = false},
	{name = &"walk", texture = load(DIR + "walk.png"), count = 8, fps = 9.0, loop = true},
]
const BODY_HEIGHT := 40.0

var state := &"buried"
var direction := -1.0
var _layer := 0
var _swipe_left := 0.0
var _swipe_cooldown := 0.0


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"buried")
	_sprite.animation_finished.connect(_on_risen)
	# Under the earth, no blade or arrow finds it.
	_layer = collision_layer
	collision_layer = 0


## Out of the earth at once, by another's doing (a champion's arena): walking, and open to blows.
func wake() -> void:
	state = &"rise"
	_on_risen()


func _on_risen() -> void:
	if state != &"rise":
		return
	state = &"walk"
	collision_layer = _layer
	_sprite.play(&"walk")


func _hurt_overlapping_player() -> void:
	if state in [&"walk", &"windup"]:
		super()


func _on_stagger() -> void:
	if state == &"windup":
		_rear(false)


func _think(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		return
	var to_player := player.global_position - global_position
	match state:
		&"buried":
			if absf(to_player.x) < WAKE_RANGE.x and absf(to_player.y) < WAKE_RANGE.y:
				state = &"rise"
				_sprite.play(&"rise")
				Sound.play(&"punch", 0.2, -8.0)
		&"walk":
			direction = heading_to(player.global_position.x, direction)
			_swipe_cooldown -= delta
			if _swipe_cooldown <= 0.0 and absf(to_player.x) < SWIPE_RANGE * scale.x and absf(to_player.y) < 24.0 * scale.y:
				_rear(true)
		&"windup":
			_swipe_left -= delta
			if _swipe_left <= 0.0:
				_swipe()
	_sprite.flip_h = direction > 0.0


## Leaning back before the swipe, or standing up again.
func _rear(back: bool) -> void:
	state = &"windup" if back else &"walk"
	_swipe_left = SWIPE_WINDUP
	_sprite.rotation = -0.18 * direction if back else 0.0
	if back:
		_sprite.pause()
		Sound.play(&"punch", 0.2, -10.0)
	else:
		_sprite.play(&"walk")


func _swipe() -> void:
	_rear(false)
	_swipe_cooldown = SWIPE_COOLDOWN
	# A champion's arm is as big as the rest of it.
	var box := SWIPE_BOX * scale
	var reach := Rect2(global_position + Vector2(direction * box.x / 2.0, -4.0 * scale.y) - box / 2.0, box)
	SlashFx.spawn(get_parent(), global_position + Vector2(direction * 10.0, -6.0) * scale, int(direction), 18.0 * scale.x, -1.4, 0.9, BONE, 5.0)
	Sound.play(&"swing", 0.15)
	for body in Combat.overlapping(self, reach, Combat.PLAYER):
		if body is Player:
			body.hurt(SWIPE_DAMAGE, global_position.x, self)


func _walk_velocity() -> float:
	if state != &"walk" or not _ground_ahead():
		return 0.0
	hop_step(direction)
	return direction * WALK_SPEED


func _ground_ahead() -> bool:
	return safe_ground_ahead(direction, LEDGE_PROBE, BODY_HEIGHT)
