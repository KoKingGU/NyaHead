extends Area2D
## Пуля игрока. Летит по прямой, исчезает при попадании или по таймеру.

var direction: Vector2 = Vector2.RIGHT
var speed: float = 1100.0
var life: float = 1.2
var damage: int = 1


func _init() -> void:
	collision_layer = 8   # слой 4: пули игрока
	collision_mask = 5    # слой 1 (мир) + слой 3 (враги)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 8.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	life -= delta
	if life <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.has_method("take_damage"):
		body.take_damage(damage)
	queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 9.5, Color(0.102, 0.078, 0.110))
	draw_circle(Vector2.ZERO, 6.5, Color(1.0, 0.93, 0.55))
	draw_circle(Vector2(-1.5, -1.5), 2.5, Color(1.0, 1.0, 0.95))
