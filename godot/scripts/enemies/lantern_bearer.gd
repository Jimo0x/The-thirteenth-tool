class_name LanternBearer
extends Enemy

const PATROL_SPEED := 30.0
const LEDGE_PROBE := 8.0
const SHEET := preload("res://assets/sprites/lantern_bearer.png")
const FRAME := Vector2i(32, 32)
## Row order of lantern_bearer.png; see assets/sprites/README.md.
const ANIMS := [[&"walk", 6, 8.0, true], [&"stunned", 3, 6.0, true], [&"death", 5, 8.0, false]]

var _direction := 1.0

@onready var _light: LightSource = $Light
@onready var _sprite: AnimatedSprite2D = $Sprite


func _init() -> void:
	super()
	health.max_hp = 3
	health.hp = 3
	stolen_power = &"flash"


func _ready() -> void:
	_sprite.sprite_frames = SpriteSheet.build(SHEET, FRAME, ANIMS)
	_sprite.play(&"walk")


func _process(_delta: float) -> void:
	_sprite.flip_h = _direction < 0.0
	var animation := &"walk"
	if _dying:
		animation = &"death"
	elif state == &"stunned":
		animation = &"stunned"
	if _sprite.animation != animation:
		_sprite.play(animation)


func _walk_velocity() -> float:
	if is_on_wall() or (is_on_floor() and _ledge_ahead()):
		_direction = -_direction
	return _direction * PATROL_SPEED


func _stunned_changed(stunned: bool) -> void:
	_light.enabled = not stunned


func _ledge_ahead() -> bool:
	var ahead := global_transform.translated(Vector2(_direction * LEDGE_PROBE, 0.0))
	return not test_move(ahead, Vector2(0.0, LEDGE_PROBE))
