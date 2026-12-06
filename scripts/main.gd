extends Node2D
## Тестовая арена: земля, платформы, мишень, шипы. Здесь проверяем управление.

const PLAYER := preload("res://scripts/player.gd")
const DUMMY := preload("res://scripts/dummy.gd")
const FLOOR_Y: float = 620.0
const INK := Color(0.102, 0.078, 0.110)

var player
var hazard: Area2D
var hp_label: Label
var message_label: Label


func _ready() -> void:
	$Version.text = BuildInfo.VERSION
	$Version.add_theme_color_override("font_color", INK)

	var bg := ColorRect.new()
	bg.color = Color(0.925, 0.863, 0.678)
	bg.position = Vector2(-3000, -2000)
	bg.size = Vector2(7000, 4000)
	bg.z_index = -10
	add_child(bg)

	_make_block(Rect2(-600, FLOOR_Y, 2480, 400), Color(0.33, 0.24, 0.2))
	_make_block(Rect2(-40, -600, 40, 1400), Color(0.33, 0.24, 0.2))
	_make_block(Rect2(1280, -600, 40, 1400), Color(0.33, 0.24, 0.2))
	_make_block(Rect2(380, 520, 200, 16), Color(0.62, 0.45, 0.32), true)
	_make_block(Rect2(700, 420, 220, 16), Color(0.62, 0.45, 0.32), true)

	hazard = Area2D.new()
	hazard.collision_layer = 0
	hazard.collision_mask = 2
	hazard.position = Vector2(960, FLOOR_Y - 15)
	var hs := CollisionShape2D.new()
	var hr := RectangleShape2D.new()
	hr.size = Vector2(120, 30)
	hs.shape = hr
	hazard.add_child(hs)
	var hv := ColorRect.new()
	hv.color = Color(0.9, 0.2, 0.2)
	hv.size = hr.size
	hv.position = -hr.size / 2.0
	hazard.add_child(hv)
	add_child(hazard)

	var dummy = DUMMY.new()
	dummy.position = Vector2(1120, FLOOR_Y - 60)
	add_child(dummy)

	player = PLAYER.new()
	player.position = Vector2(200, FLOOR_Y - 50)
	add_child(player)
	player.hp_changed.connect(_on_hp_changed)
	player.died.connect(_on_died)

	var hud := CanvasLayer.new()
	add_child(hud)
	hp_label = Label.new()
	hp_label.position = Vector2(16, 12)
	hp_label.add_theme_font_size_override("font_size", 28)
	hp_label.add_theme_color_override("font_color", INK)
	hud.add_child(hp_label)
	var help := Label.new()
	help.position = Vector2(16, 56)
	help.text = "A/D — ход, W/S — прицел (8 направлений), Пробел/K — прыжок, J/X/ЛКМ — огонь, Shift/L — рывок, C/I — зафиксировать прицел, R — заново"
	help.add_theme_color_override("font_color", INK)
	hud.add_child(help)
	message_label = Label.new()
	message_label.position = Vector2(480, 300)
	message_label.add_theme_font_size_override("font_size", 40)
	message_label.add_theme_color_override("font_color", INK)
	hud.add_child(message_label)
	_on_hp_changed(player.hp, player.MAX_HP)


func _physics_process(_delta: float) -> void:
	for b in hazard.get_overlapping_bodies():
		if b.has_method("take_damage"):
			b.take_damage(1)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		get_tree().reload_current_scene()


func _on_hp_changed(hp: int, max_hp: int) -> void:
	hp_label.text = "HP: %d / %d" % [hp, max_hp]


func _on_died() -> void:
	message_label.text = "Нокаут! Перезапуск..."
	await get_tree().create_timer(1.5).timeout
	get_tree().reload_current_scene()


func _make_block(rect: Rect2, color: Color, one_way: bool = false) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.position = rect.position + rect.size / 2.0
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = rect.size
	cs.shape = sh
	cs.one_way_collision = one_way
	body.add_child(cs)
	var vis := ColorRect.new()
	vis.color = color
	vis.size = rect.size
	vis.position = -rect.size / 2.0
	body.add_child(vis)
	var edge := ColorRect.new()
	edge.color = Color(0.102, 0.078, 0.110)
	edge.size = Vector2(rect.size.x, 5.0)
	edge.position = Vector2(-rect.size.x / 2.0, -rect.size.y / 2.0)
	body.add_child(edge)
	add_child(body)
	return body
