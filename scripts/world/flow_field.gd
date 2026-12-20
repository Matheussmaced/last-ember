## Campo de fluxo em janela ao redor de uma vila, compartilhado pelos invasores.
## Construções têm custo em vez de bloquear: se o desvio for longo, o caminho atravessa a muralha.
## O cálculo (fila por baldes) roda em uma thread do WorkerThreadPool.
class_name FlowField
extends RefCounted

const W := 88
const FAR := 1 << 29
const BUCKETS := 2048
const DX: PackedInt32Array = [1, -1, 0, 0, 1, -1, 1, -1]
const DY: PackedInt32Array = [0, 0, 1, -1, 1, 1, -1, -1]

var origin := Vector2i.ZERO
var cost := PackedInt32Array() # custo por célula; 0 = intransponível
var dist := PackedInt32Array()
var ready := false
var _task := -1
var _cost := PackedInt32Array()
var _dist := PackedInt32Array()
var _goals := PackedInt32Array()

func local(c: Vector2i) -> int:
	var q := c - origin
	return q.y * W + q.x if q.x >= 0 and q.y >= 0 and q.x < W and q.y < W else -1

func reaches(c: Vector2i) -> bool:
	var i := local(c)
	return ready and i >= 0 and dist[i] < FAR

func request(new_cost: PackedInt32Array, goals: PackedInt32Array, now := false) -> void:
	finish()
	_cost = new_cost
	_goals = goals
	if now:
		_compute()
		_swap()
	else:
		_task = WorkerThreadPool.add_task(_compute)

func busy() -> bool:
	return _task != -1

func poll() -> void:
	if _task != -1 and WorkerThreadPool.is_task_completed(_task):
		finish()

func finish() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_swap()

func _swap() -> void:
	cost = _cost
	dist = _dist
	ready = true

func _compute() -> void:
	var d := PackedInt32Array()
	d.resize(W * W)
	d.fill(FAR)
	var buckets: Array[PackedInt32Array] = []
	buckets.resize(BUCKETS)
	var pending := _goals.size()
	for g in _goals:
		d[g] = 0
	buckets[0] = _goals.duplicate()
	var cur := 0
	while pending > 0:
		var list := buckets[cur % BUCKETS]
		if list.is_empty():
			cur += 1
			continue
		buckets[cur % BUCKETS] = PackedInt32Array()
		for i in list:
			pending -= 1
			if d[i] != cur:
				continue
			var x := i % W
			var y := i / W
			var here := maxi(1, _cost[i])
			for k in 8:
				var nx := x + DX[k]
				var ny := y + DY[k]
				if nx < 0 or ny < 0 or nx >= W or ny >= W:
					continue
				var j := ny * W + nx
				if _cost[j] == 0:
					continue
				var step := 10
				if k > 3:
					if _cost[y * W + nx] != 1 or _cost[ny * W + x] != 1:
						continue
					step = 14
				var nd := cur + step * here
				if nd < d[j]:
					d[j] = nd
					var b := nd % BUCKETS
					var t := buckets[b]
					t.append(j)
					buckets[b] = t
					pending += 1
		# Reprocessa o mesmo balde se algo caiu nele.
		if buckets[cur % BUCKETS].is_empty():
			cur += 1
	_dist = d

func next_cell(c: Vector2i) -> Vector2i:
	var i := local(c)
	if i < 0:
		return c
	var best := c
	var bd := dist[i]
	var x := i % W
	var y := i / W
	for k in 8:
		var nx := x + DX[k]
		var ny := y + DY[k]
		if nx < 0 or ny < 0 or nx >= W or ny >= W:
			continue
		if k > 3 and (cost[y * W + nx] != 1 or cost[ny * W + x] != 1):
			continue
		var v := dist[ny * W + nx]
		if v < bd:
			bd = v
			best = origin + Vector2i(nx, ny)
	return best
