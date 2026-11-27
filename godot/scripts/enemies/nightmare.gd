class_name Nightmare
extends Enemy
## Boss — la Jument de Minuit, the hearse mare of the lower town. She rears (the telegraph), then
## gallops straight across the street until she hits a wall and staggers, open to blows. Below
## half health she gallops faster and fire rises in her wake.

signal defeated

const REST := 1.0
const REAR := 0.7
const GALLOP := 250.0
const ENRAGED_GALLOP := 320.0
const CRASH := 0.9
const TRAIL_GAP := 48.0
const TRAIL_WARNING := 0.45
const DIR := "res://assets/gothicvania/nightmare/"
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 4, fps = 6.0, loop = true},
	{name = &"rear", texture = load(DIR + "idle.png"), count = 4, fps = 10.0, loop = true},
	{name = &"gallop", texture = load(DIR + "gallop.png"), count = 4, fps = 12.0, loop = true},
]
const BODY_HEIGHT := 56.0
const TITLE := "La Jument de Minuit"

var state := &"rest"
var direction := -1.0
var _state_left := REST
var _last_trail_x := INF


func _ready() -> void:
	super()
	add_to_group(&"boss")
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"idle")
	Sound.play(&"roar", 0.0)


func title() -> String:
	return TITLE


func epithet() -> String:
	return "Jument du corbillard"


func intro_lines() -> Array:
	return [
		[BossIntro.YSOLDE, "La jument du corbillard… C'est toi qui as tiré Aubin hors du marais."],
		[TITLE, "Cent fois je l'ai ramené. Cent fois tu as pleuré sur la paille."],
		[TITLE, "Laisse-moi courir, sonneuse. La nuit est à moi."],
		[BossIntro.YSOLDE, "Pas celle-ci."],
	]


func enraged() -> bool:
	return health.hp * 2 < health.max_hp


func _think(delta: float) -> void:
	_state_left -= delta
	match state:
		&"rest":
			_face_player()
			if _state_left <= 0.0:
				_enter(&"rear", REAR)
		&"rear":
			if _state_left <= 0.0:
				_enter(&"gallop", 0.0)
				_last_trail_x = global_position.x
		&"gallop":
			if enraged() and absf(global_position.x - _last_trail_x) >= TRAIL_GAP:
				_last_trail_x = global_position.x
				FirePillar.raise(get_parent(), global_position + Vector2(0, BODY_HEIGHT / 2.0), TRAIL_WARNING)
			if is_on_wall():
				_enter(&"crash", CRASH)
				GameFeel.shake(5.0, 0.3)
				Sound.play(&"slam", 0.0)
		&"crash":
			if _state_left <= 0.0:
				_enter(&"rest", REST * (0.6 if enraged() else 1.0))
	# The strips face left.
	_sprite.flip_h = direction > 0.0
	var animation: StringName = {&"rest": &"idle", &"rear": &"rear", &"gallop": &"gallop", &"crash": &"idle"}[state]
	if _sprite.animation != animation:
		_sprite.play(animation)


func _walk_velocity() -> float:
	if state != &"gallop":
		return 0.0
	return direction * (ENRAGED_GALLOP if enraged() else GALLOP)


## A parry or a stunning blow stops the gallop where she stands.
func _on_stagger() -> void:
	_enter(&"crash", CRASH)


func _enter(next: StringName, seconds: float) -> void:
	state = next
	_state_left = seconds


func _face_player() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.x != global_position.x:
		direction = signf(player.global_position.x - global_position.x)


func _die() -> void:
	defeated.emit()
	GameFeel.hit_stop(0.25)
	GameFeel.shake(6.0, 0.5)
	super()
