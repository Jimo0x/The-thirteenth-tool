class_name Champion
extends Node2D
## A champion: one Redite grown huge on the thing it keeps repeating, the warden of a stretch of
## the night. It fights as its kind does, only bigger, harder and slower to fall, under its name on
## the HUD; at half its life it rages, and from then on its stamp throws a ring along the ground.
## Felled, it stays down for good and leaves what it was guarding. Placed with a digit glyph.

const RAGE_PULSE := 3.5
const RING_RADIUS := 84.0
const RING_DAMAGE := 10
const RAGE_SPEED := 1.35
## Within this distance of Ysolde its name and bar show on the HUD.
const NOTICE := 260.0

const ALL := {
	"1": {base = "z", name = "Le Fossoyeur", epithet = "Qui creusait la fosse avant qu'on ait le corps", hp = 260, scale = 1.8, tint = Color(1.25, 1.15, 0.95), reward = &"coeur"},
	"2": {base = "i", name = "La Fileuse", epithet = "Qui tend ses filets sous l'eau noire", hp = 220, scale = 2.4, tint = Color(1.1, 1.4, 1.1), reward = &"tear"},
	"3": {base = "j", name = "Le Brûlé de la Chapelle", epithet = "Qui chantait encore quand le toit tomba", hp = 300, scale = 1.7, tint = Color(1.6, 1.0, 0.7), reward = &"cire"},
	"4": {base = "w", name = "Le Chien du Guet", epithet = "Qui n'a pas aboyé cette nuit-là", hp = 300, scale = 1.9, tint = Color(0.9, 0.95, 1.4), reward = &"coeur"},
	"5": {base = "s", name = "La Tête du Bailli", epithet = "Qui signa l'ordre de fermer les portes", hp = 240, scale = 2.0, tint = Color(1.5, 1.2, 0.8), reward = &"tear"},
	"6": {base = "M", name = "Le Grand Chantre", epithet = "Qui tient la note depuis neuf heures", hp = 320, scale = 1.6, tint = Color(1.3, 1.2, 1.6), reward = &"cire"},
	"7": {base = "h", name = "Le Limier du Gouffre", epithet = "Qui flaire encore la trace d'Aubin", hp = 240, scale = 1.8, tint = Color(1.4, 0.9, 0.9), reward = &"coeur"},
}

var data: Dictionary
## "champion:glyph" (each stands in one place only), kept in Arsenal.found once felled.
var id := ""
var enraged := false
var _pulse_left := RAGE_PULSE


## Makes `glyph`'s champion out of a fresh Redite of its kind, before it enters the tree.
static func make(glyph: String) -> Enemy:
	var champion := Champion.new()
	champion.data = ALL[glyph]
	champion.id = "champion:%s" % glyph
	var enemy: Enemy = Room.ENTITIES[champion.data.base].instantiate()
	enemy.max_hp = champion.data.hp
	enemy.contact_damage = roundi(enemy.contact_damage * 1.3)
	enemy.bronze = 40
	enemy.heavy = true
	enemy.scale = Vector2.ONE * champion.data.scale
	enemy.add_to_group(&"champion")
	enemy.add_child(champion)
	return enemy


## Felled once, a champion never stands again.
static func felled(glyph: String, tree: SceneTree) -> bool:
	var player := tree.get_first_node_in_group(&"player") as Player
	return player != null and "champion:%s" % glyph in player.arsenal.found


func _ready() -> void:
	var enemy := get_parent() as Enemy
	enemy.base_tint = data.tint
	enemy.died.connect(_on_died)
	# The layout stands Redites on a cell's middle: lift the bigger body clear of the floor.
	var shape := enemy.get_node(^"Shape") as CollisionShape2D
	enemy.position.y -= (shape.shape as RectangleShape2D).size.y * (data.scale - 1.0) / 2.0


func title() -> String:
	return data.name


func _physics_process(delta: float) -> void:
	var enemy := get_parent() as Enemy
	if enemy.is_dead():
		return
	if not enraged and enemy.health.hp <= enemy.max_hp / 2:
		_enrage(enemy)
	if not enraged or enemy.is_stunned():
		return
	_pulse_left -= delta
	if _pulse_left <= 0.0:
		_pulse_left = RAGE_PULSE
		_stamp(enemy)


func _enrage(enemy: Enemy) -> void:
	enraged = true
	(enemy.get_node(^"Sprite") as AnimatedSprite2D).speed_scale = RAGE_SPEED
	enemy.base_tint = data.tint * 1.3
	FloatingText.spawn(enemy.get_parent(), enemy.global_position + Vector2(0, -50), "%s enrage !" % data.name, Color(2.0, 0.8, 0.5), 11)
	GameFeel.shake(5.0, 0.35)
	_stamp(enemy)


## A ring along the ground from its feet: jump it or roll through it.
func _stamp(enemy: Enemy) -> void:
	Shockwave.spawn(enemy.get_parent(), enemy.global_position, data.tint, RING_RADIUS, RING_DAMAGE, Combat.PLAYER)
	Sound.play(&"slam", 0.1, -4.0)


func _on_died(_mercy: bool) -> void:
	var enemy := get_parent() as Enemy
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		player.arsenal.found.append(id)
		FloatingText.spawn(enemy.get_parent(), enemy.global_position + Vector2(0, -36), player.arsenal.reward_gigan(), Relic.GIGAN_COLOR, 10)
	var prize := Pickup.new()
	prize.kind = data.reward
	prize.id = "%s:%s" % [data.reward, id]
	prize.position = enemy.position + Vector2(0, -8)
	enemy.get_parent().add_child.call_deferred(prize)
	FloatingText.spawn(enemy.get_parent(), enemy.global_position + Vector2(0, -50), "%s est tombé" % data.name, Color(1.8, 1.5, 1.0), 12)
	GameFeel.shake(7.0, 0.4)
