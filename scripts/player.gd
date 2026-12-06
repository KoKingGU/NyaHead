extends CharacterBody2D
## Персонаж: бег, прыжок (переменная высота), рывок, стрельба в 8 направлениях.

signal hp_changed(hp: int, max_hp: int)
signal died

const BULLET := preload("res://scripts/bullet.gd")

const SPEED: float = 320.0
const GROUND_ACCEL: float = 3200.0
const AIR_ACCEL: float = 2200.0
const JUMP_VELOCITY: float = -800.0
const GRAVITY: float = 2200.0
const MAX_FALL: float = 1400.0
const COYOTE_TIME: float = 0.08
const JUMP_BUFFER: float = 0.10
const DASH_SPEED: float = 760.0
const DASH_TIME: float = 0.18
const DASH_COOLDOWN: float = 0.35
const SHOOT_INTERVAL: float = 0.12
const MAX_HP: int = 3
const INVULN_TIME: float = 1.2
const SIZE: Vector2 = Vector2(40, 70)

var hp: int = MAX_HP
var facing: float = 1.0
var aim: Vector2 = Vector2.RIGHT
var locked: bool = false

var coyote: float = 0.0
var jump_buffer: float = 0.0
var dashing: bool = false
var dash_timer: float = 0.0
var dash_cooldown: float = 0.0
var air_dash_used: bool = false
var shoot_timer: float = 0.0
var invuln: float = 0.0
var dead: bool = false


func _init() -> void:
	collision_layer = 2   # слой 2: игрок
	collision_mask = 1    # сталкивается только с миром
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = SIZE
	shape.shape = rect
	add_child(shape)


func _ready() -> void:
	hp_changed.emit(hp, MAX_HP)


func _physics_process(delta: float) -> void:
	if dead:
		return
	shoot_timer -= delta
	dash_cooldown -= delta
	invuln -= delta

	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dir_x: float = Input.get_axis("move_left", "move_right")
	var on_floor: bool = is_on_floor()
	locked = Input.is_action_pressed("aim_lock")

	if on_floor:
		coyote = COYOTE_TIME
		air_dash_used = false
	else:
		coyote -= delta
	if Input.is_action_just_pressed("jump"):
		jump_buffer = JUMP_BUFFER
	else:
		jump_buffer -= delta

	if absf(input_vec.x) > 0.3:
		facing = signf(input_vec.x)
	_update_aim(input_vec, on_floor)

	# Рывок
	if Input.is_action_just_pressed("dash") and not dashing and dash_cooldown <= 0.0 \
			and (on_floor or not air_dash_used):
		dashing = true
		dash_timer = DASH_TIME
		dash_cooldown = DASH_COOLDOWN
		if not on_floor:
			air_dash_used = true

	if dashing:
		velocity = Vector2(facing * DASH_SPEED, 0.0)
		dash_timer -= delta
		if dash_timer <= 0.0:
			dashing = false
	else:
		if not on_floor:
			velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
		var target: float = 0.0 if locked else dir_x * SPEED
		var accel: float = GROUND_ACCEL if on_floor else AIR_ACCEL
		velocity.x = move_toward(velocity.x, target, accel * delta)
		if jump_buffer > 0.0 and coyote > 0.0:
			velocity.y = JUMP_VELOCITY
			jump_buffer = 0.0
			coyote = 0.0
		if Input.is_action_just_released("jump") and velocity.y < 0.0:
			velocity.y *= 0.45

	move_and_slide()

	if Input.is_action_pressed("shoot") and shoot_timer <= 0.0:
		_shoot()

	modulate.a = 0.4 if (invuln > 0.0 and int(invuln * 20.0) % 2 == 0) else 1.0
	queue_redraw()


func _update_aim(input_vec: Vector2, on_floor: bool) -> void:
	var facing_dir := Vector2(facing, 0.0)
	if input_vec.length() < 0.3:
		aim = facing_dir
		return
	# Прямо вниз на земле = присесть, целимся вперёд.
	if on_floor and absf(input_vec.x) < 0.3 and input_vec.y > 0.3:
		aim = facing_dir
		return
	var step: float = PI / 4.0
	var snapped_angle: float = roundf(input_vec.angle() / step) * step
	aim = Vector2.from_angle(snapped_angle)


func _shoot() -> void:
	shoot_timer = SHOOT_INTERVAL
	var b = BULLET.new()
	b.direction = aim
	b.position = position + Vector2(0.0, -8.0) + aim * 40.0
	get_parent().add_child(b)


func take_damage(amount: int) -> void:
	if dead or dashing or invuln > 0.0:
		return
	hp -= amount
	invuln = INVULN_TIME
	velocity.y = -350.0
	hp_changed.emit(maxi(hp, 0), MAX_HP)
	if hp <= 0:
		dead = true
		died.emit()


func _draw() -> void:
	var body_color := Color(0.55, 0.85, 1.0) if not dashing else Color(0.85, 0.95, 1.0)
	var half: Vector2 = SIZE / 2.0
	draw_rect(Rect2(-half, SIZE), body_color)
	# Кошачьи ушки
	draw_colored_polygon(PackedVector2Array([Vector2(-19, -35), Vector2(-7, -35), Vector2(-17, -54)]), body_color)
	draw_colored_polygon(PackedVector2Array([Vector2(7, -35), Vector2(19, -35), Vector2(17, -54)]), body_color)
	# Глаз в сторону взгляда
	draw_circle(Vector2(facing * 9.0, -18.0), 4.0, Color(0.1, 0.1, 0.2))
	# Ствол в сторону прицела
	draw_line(Vector2(0.0, -8.0), Vector2(0.0, -8.0) + aim * 34.0, Color.WHITE, 6.0)
