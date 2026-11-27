class_name BurningGhoul
extends Enemy
## The burning ghoul: a parishioner still alight from the chapel fire. Once it has seen Ysolde it
## never stops coming, faster the longer it runs, until a blow knocks the breath out of it.

const SIGHT := Vector2(200.0, 40.0)
const START_SPEED := 50.0
const TOP_SPEED := 165.0
const SPEED_UP := 70.0
const LEDGE_PROBE := 16.0
const DIR := "res://assets/gothicvania/burning_ghoul/"
## The strip faces left.
static var ANIMS := [
	{name = &"walk", texture = load(DIR + "walk.png"), count = 8, fps = 10.0, loop = true},
]
const BODY_HEIGHT := 40.0

var direction := -1.0
var speed := 0.0


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"walk")


func _think(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if speed == 0.0 and player != null and not player.is_dead():
		var to_player := player.global_position - global_position
		if absf(to_player.x) < SIGHT.x and absf(to_player.y) < SIGHT.y:
			speed = START_SPEED
	if speed > 0.0:
		speed = minf(TOP_SPEED, speed + SPEED_UP * delta)
		if player != null and player.global_position.x != global_position.x:
			direction = signf(player.global_position.x - global_position.x)
	_sprite.flip_h = direction > 0.0
	_sprite.speed_scale = 1.0 + speed / TOP_SPEED


func _walk_velocity() -> float:
	if not _ground_ahead():
		return 0.0
	return direction * speed


func _on_hit() -> void:
	speed = minf(speed, START_SPEED)


func _ground_ahead() -> bool:
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(direction * LEDGE_PROBE, 0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, BODY_HEIGHT))
	query.collision_mask = collision_mask
	return not space.intersect_ray(query).is_empty()
