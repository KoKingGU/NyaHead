extends Node2D
## Процедурная анимация персонажа в стиле мультфильмов 30-х: резиновые конечности,
## сквош и стретч, чёрная обводка. Рисуется кодом, поэтому чёткая при любом масштабе.
## Начало координат — точка между ступнями (низ коллизии).

const INK := Color(0.102, 0.078, 0.110)
const CREAM := Color(0.98, 0.941, 0.839)
const GLOVE := Color(1.0, 0.988, 0.961)
const ACCENT := Color(0.878, 0.271, 0.302)
const FLASH_COLOR := Color(1.0, 0.863, 0.251)
const BLUSH := Color(1.0, 0.667, 0.627)

var p  # игрок (родитель): facing, aim, velocity, dashing, shoot_timer
var t: float = 0.0
var run_phase: float = 0.0
var run_amt: float = 0.0
var squash: float = 0.0
var was_on_floor: bool = true
var blink_timer: float = 2.0
var blink: float = 0.0
var lean: float = 0.0
var on_floor: bool = true
var vy: float = 0.0
var dashing: bool = false
var sx: float = 1.0
var sy: float = 1.0
var flash_on: bool = false
var head_c: Vector2 = Vector2.ZERO
var head_tilt: float = 0.0


func _ready() -> void:
	p = get_parent()


func _process(delta: float) -> void:
	t += delta
	on_floor = p.is_on_floor()
	dashing = p.dashing
	vy = p.velocity.y
	var vx: float = p.velocity.x
	if on_floor and not was_on_floor:
		squash = 1.0
	was_on_floor = on_floor
	squash = maxf(squash - delta * 6.0, 0.0)
	var running: bool = on_floor and not dashing and absf(vx) > 30.0
	run_amt = move_toward(run_amt, 1.0 if running else 0.0, delta * 9.0)
	if running:
		run_phase = fposmod(run_phase + delta * 2.3 * clampf(absf(vx) / 320.0, 0.45, 1.3), 1.0)
	blink_timer -= delta
	if blink_timer <= 0.0:
		blink = 0.12
		blink_timer = randf_range(2.0, 4.5)
	blink = maxf(blink - delta, 0.0)
	flash_on = p.shoot_timer > 0.06

	var lean_target: float = 0.0
	sx = 1.0
	sy = 1.0
	if dashing:
		lean_target = 0.55
		sx = 1.22
		sy = 0.84
	elif not on_floor:
		var k: float = clampf(absf(vy) / 900.0, 0.0, 0.14)
		sy = 1.0 + k
		sx = 1.0 - k * 0.7
		lean_target = 0.12
	else:
		sy = 1.0 - 0.2 * squash + sin(t * 3.0) * 0.015 * (1.0 - run_amt)
		sx = 1.0 + 0.22 * squash
		lean_target = 0.14 * run_amt
	lean = lerpf(lean, lean_target, minf(delta * 14.0, 1.0))
	queue_redraw()


# ---------- примитивы ----------

func _ellipse_pts(c: Vector2, rx: float, ry: float, rot: float = 0.0, n: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a: float = TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts


func _blob(c: Vector2, rx: float, ry: float, fill: Color, rot: float = 0.0, ow: float = 3.0) -> void:
	var pts: PackedVector2Array = _ellipse_pts(c, rx, ry, rot)
	draw_colored_polygon(pts, fill)
	var closed: PackedVector2Array = pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, INK, ow, true)


func _tube(a: Vector2, c: Vector2, b: Vector2, w: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var u: float = float(i) / 12.0
		pts.append(a.lerp(c, u).lerp(c.lerp(b, u), u))
	draw_polyline(pts, col, w, true)
	draw_circle(a, w * 0.5, col)
	draw_circle(b, w * 0.5, col)


func _hp(off: Vector2) -> Vector2:
	return head_c + off.rotated(head_tilt)


# ---------- части тела ----------

func _foot(idx: int) -> Vector2:
	if dashing:
		return Vector2(-17.0, -14.0) if idx == 0 else Vector2(-28.0, -8.0)
	if not on_floor:
		var k: float = clampf(vy / 500.0 + 0.5, 0.0, 1.0)
		var up: Vector2 = Vector2(10.0, -17.0) if idx == 0 else Vector2(-8.0, -10.0)
		var down: Vector2 = Vector2(8.0, -5.0) if idx == 0 else Vector2(-6.0, -2.0)
		return up.lerp(down, k)
	var ph: float = run_phase + (0.5 if idx == 1 else 0.0)
	var idle: Vector2 = Vector2(8.0, 0.0) if idx == 0 else Vector2(-8.0, 0.0)
	var stride: Vector2 = Vector2(
		sin(ph * TAU) * 15.0 + (2.0 if idx == 0 else -2.0),
		-maxf(cos(ph * TAU), 0.0) * 12.0)
	return idle.lerp(stride, run_amt)


func _leg(hip: Vector2, foot: Vector2) -> void:
	var mid: Vector2 = hip.lerp(foot, 0.5)
	var ctrl: Vector2 = mid + Vector2(5.0, -2.0)
	if dashing:
		ctrl = mid + Vector2(0.0, -7.0)
	_tube(hip, ctrl, foot, 6.5, INK)
	var r: float = clampf(foot.y * 0.03, -0.45, 0.0)
	_blob(foot + Vector2(4.0, -3.5), 10.5, 5.5, CREAM, r, 2.5)


func _arm(sh: Vector2, hand: Vector2) -> void:
	var mid: Vector2 = sh.lerp(hand, 0.5)
	_tube(sh, mid + Vector2(0.0, 5.0), hand, 5.0, INK)
	_blob(hand, 6.2, 6.2, GLOVE, 0.0, 2.5)


func _tail(root: Vector2) -> void:
	var sw: float = sin(t * 5.0)
	var tip: Vector2 = root + Vector2(
		-27.0 + sw * 4.0 * (1.0 - run_amt),
		-6.0 + cos(t * 4.0) * 6.0 - run_amt * 7.0)
	var ctrl: Vector2 = root + Vector2(-15.0, 11.0 + sin(t * 5.0 + 1.0) * 5.0)
	if dashing:
		tip = root + Vector2(-36.0, -2.0)
		ctrl = root + Vector2(-18.0, 2.0)
	elif not on_floor:
		tip.y -= clampf(vy / 80.0, -6.0, 10.0)
	var pts := PackedVector2Array()
	for i in 15:
		var u: float = float(i) / 14.0
		pts.append(root.lerp(ctrl, u).lerp(ctrl.lerp(tip, u), u))
	for i in 15:
		draw_circle(pts[i], lerpf(5.0, 1.8, float(i) / 14.0) + 2.4, INK)
	for i in 15:
		var u: float = float(i) / 14.0
		draw_circle(pts[i], lerpf(5.0, 1.8, u), CREAM if u < 0.62 else INK)


# ---------- рисование ----------

func _draw() -> void:
	var f: float = p.facing
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx * f, sy))
	var aim_l: Vector2 = Vector2(p.aim.x * f, p.aim.y)
	var bob: float = -absf(cos(run_phase * TAU)) * 5.0 * run_amt
	var lx: float = lean * 22.0
	var hip_y: float = -36.0 + bob

	# тень и пыль при приземлении
	if on_floor:
		draw_colored_polygon(_ellipse_pts(Vector2(0.0, 1.0), 24.0, 4.5), Color(0, 0, 0, 0.22))
	if squash > 0.0:
		for sgn in [-1.0, 1.0]:
			var dc := Vector2(sgn * (10.0 + 22.0 * (1.0 - squash)), -3.0)
			draw_circle(dc, 5.5 * squash + 1.0, CREAM)
			draw_circle(dc, 3.5 * squash, Color(0.92, 0.87, 0.745))
	# линии скорости при рывке
	if dashing:
		for yy in [-74.0, -52.0, -30.0]:
			var a := Vector2(-34.0, yy)
			var b := Vector2(-34.0 - 42.0 - sin(t * 30.0 + yy) * 10.0, yy)
			draw_line(a, b, INK, 3.0, true)

	_tail(Vector2(-10.0 + lx * 0.5, -44.0 + bob))

	# задняя рука
	var sh_b: Vector2 = Vector2(-5.0 + lx * 0.75, -56.0 + bob)
	var hand_b: Vector2
	if dashing:
		hand_b = sh_b + Vector2(-22.0, 6.0)
	elif not on_floor:
		hand_b = sh_b + Vector2(-14.0, -10.0 if vy < 0.0 else 8.0)
	else:
		var swing: float = sin((run_phase + 0.5) * TAU)
		var idle_h: Vector2 = Vector2(-11.0, 17.0 + sin(t * 2.0) * 1.2)
		var run_h: Vector2 = Vector2(swing * 15.0 - 3.0, 14.0 - absf(swing) * 3.0)
		hand_b = sh_b + idle_h.lerp(run_h, run_amt)
	_arm(sh_b, hand_b)

	# ноги
	_leg(Vector2(-5.0 + lx * 0.2, hip_y), _foot(1))
	_leg(Vector2(5.0 + lx * 0.2, hip_y), _foot(0))

	# туловище, воротник, бант
	_blob(Vector2(lx * 0.55, -51.0 + bob), 14.5, 16.5, CREAM, lean * 0.35, 3.0)
	_blob(Vector2(1.0 + lx * 0.7, -64.0 + bob), 19.0, 7.0, CREAM, lean * 0.3, 3.0)
	var bc: Vector2 = Vector2(8.0 + lx * 0.8, -60.0 + bob)
	_blob(bc + Vector2(-4.0, -1.0), 5.5, 3.6, ACCENT, -0.5, 2.2)
	_blob(bc + Vector2(4.0, -1.0), 5.5, 3.6, ACCENT, 0.5, 2.2)
	_blob(bc, 3.0, 3.0, ACCENT, 0.0, 2.2)

	# голова
	head_tilt = lean * 0.45
	head_c = Vector2(2.0 + lx * 0.9, -82.0 + bob * 1.1 + sin(t * 3.0 + 0.6) * 1.2 * (1.0 - run_amt))
	_blob(_hp(Vector2(-13.0, -11.0)), 13.0, 11.0, CREAM, head_tilt - 0.5, 3.0)   # капюшон
	_blob(head_c, 24.0, 22.0, CREAM, head_tilt, 3.0)
	_blob(_hp(Vector2(22.0, 6.0)), 6.5, 5.0, CREAM, head_tilt, 2.8)               # носик
	draw_circle(_hp(Vector2(11.0, 9.0)), 4.5, BLUSH)
	draw_circle(_hp(Vector2(25.0, 3.5)), 1.9, INK)
	draw_polyline(PackedVector2Array([_hp(Vector2(16.0, 13.0)), _hp(Vector2(21.0, 15.0)), _hp(Vector2(26.0, 12.0))]), INK, 2.0, true)
	var ec: Vector2 = _hp(Vector2(10.0, -3.0))
	_blob(ec, 10.5, 10.5, GLOVE, 0.0, 3.0)
	var pc: Vector2 = ec + aim_l * 2.2 + Vector2(1.5, 0.0)
	draw_circle(pc, 5.4, INK)
	draw_circle(pc + Vector2(-1.8, -2.0), 1.7, GLOVE)
	if blink > 0.0:
		_blob(ec, 10.5, 10.5, CREAM, 0.0, 3.0)
		draw_line(ec + Vector2(-8.0, 1.0), ec + Vector2(8.0, 1.0), INK, 3.0, true)

	# передняя рука с «пальцем-пистолетом» в сторону прицела
	var sh_f: Vector2 = Vector2(7.0 + lx * 0.9, -56.0 + bob)
	var reach: float = 24.0 - (3.0 if flash_on else 0.0)
	var hand_f: Vector2 = sh_f + aim_l * reach
	hand_f.y += sin(run_phase * TAU * 2.0) * 1.5 * run_amt
	var mid: Vector2 = sh_f.lerp(hand_f, 0.5)
	_tube(sh_f, mid + Vector2(0.0, 5.0), hand_f, 5.0, INK)
	_blob(hand_f + aim_l * 7.0, 6.5, 3.2, GLOVE, aim_l.angle(), 2.2)
	_blob(hand_f, 6.5, 6.5, GLOVE, 0.0, 2.5)
	if flash_on:
		var tip: Vector2 = hand_f + aim_l * 19.0
		var star := PackedVector2Array()
		for i in 8:
			var r: float = 11.0 if i % 2 == 0 else 4.5
			var a: float = float(i) * TAU / 8.0 + t * 40.0
			star.append(tip + Vector2(cos(a) * r, sin(a) * r))
		draw_colored_polygon(star, FLASH_COLOR)
		draw_circle(tip, 4.0, GLOVE)
