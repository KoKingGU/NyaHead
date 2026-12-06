extends StaticBody2D
## Мишень для проверки стрельбы. После «смерти» возрождается.

const MAX_HP: int = 30
const SIZE: Vector2 = Vector2(80, 120)

var hp: int = MAX_HP
var flash: float = 0.0


func _init() -> void:
	collision_layer = 4   # слой 3: враги
	collision_mask = 0
	add_to_group("enemy")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = SIZE
	shape.shape = rect
	add_child(shape)


func take_damage(amount: int) -> void:
	hp -= amount
	flash = 0.08
	if hp <= 0:
		hp = MAX_HP


func _process(delta: float) -> void:
	flash = maxf(flash - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var color := Color.WHITE if flash > 0.0 else Color(0.85, 0.3, 0.35)
	draw_rect(Rect2(-SIZE / 2.0, SIZE), color)
	draw_rect(Rect2(-SIZE / 2.0, SIZE), Color(0.102, 0.078, 0.110), false, 4.0)
	var w: float = SIZE.x * float(hp) / float(MAX_HP)
	draw_rect(Rect2(-SIZE.x / 2.0, -SIZE.y / 2.0 - 16.0, SIZE.x, 8.0), Color(0.2, 0.2, 0.2))
	draw_rect(Rect2(-SIZE.x / 2.0, -SIZE.y / 2.0 - 16.0, w, 8.0), Color(0.3, 0.9, 0.4))
