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
const SIZE: Vector2 = Vector2(44, 100)
const SPRITE_SCALE: float = 0.45
const RUN_FPS: float = 12.0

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

var sprite: AnimatedSprite2D


func _init() -> void:
	collision_layer = 2   # слой 2: игрок
	collision_mask = 1    # сталкивается только с миром
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = SIZE
	shape.shape = rect
	add_child(shape)


func _ready() -> void:
	_build_sprite()
	hp_changed.emit(hp, MAX_HP)


func _build_sprite() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("run")
	frames.set_animation_speed("run", RUN_FPS)
	frames.set_animation_loop("run", true)
	for i in range(1, 9):
		frames.add_frame("run", load("res://assets/player/run_%02d.png" % i))
	# Пока нарисован только бег: остальные состояния используют его кадры.
	_single_frame_anim(frames, "idle", "res://assets/player/run_01.png")
	_single_frame_anim(frames, "jump", "res://assets/player/run_04.png")
	_single_frame_anim(frames, "dash", "res://assets/player/run_08.png")
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	var tex: Texture2D = frames.get_frame_texture("run", 0)
	# Низ рисунка совпадает с низом коллизии (ноги стоят на земле).
	sprite.position = Vector2(0.0, SIZE.y / 2.0 - tex.get_height() * SPRITE_SCALE / 2.0)
	add_child(sprite)
	sprite.play("idle")


func _single_frame_anim(frames: SpriteFrames, anim: String, path: String) -> void:
	frames.add_animation(anim)
	frames.set_animation_loop(anim, false)
	frames.add_frame(anim, load(path))


func _update_animation(on_floor: bool) -> void:
	var anim: String = "idle"
	if dashing:
		anim = "dash"
	elif not on_floor:
		anim = "jump"
	elif absf(velocity.x) > 30.0:
		anim = "run"
	if sprite.animation != anim:
		sprite.play(anim)
	sprite.flip_h = facing < 0.0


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

	_update_animation(is_on_floor())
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
	b.position = position + Vector2(0.0, -20.0) + aim * 56.0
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
	# Указатель прицела (потом заменим на нарисованное оружие).
	draw_line(Vector2(0.0, -20.0) + aim * 30.0, Vector2(0.0, -20.0) + aim * 44.0, Color(1, 1, 1, 0.85), 4.0)
