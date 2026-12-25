class_name Piste
extends Node3D
## Une route fermée et le chrono de la course : la base sur laquelle roulent les karts (karts.gd).

## Pas des échantillons de la route (mètres).
const STEP := 2.0

var game: Node
var index := 0
var def: Dictionary
var length := 0.0
var _pos := PackedVector3Array()
var _fwd := PackedVector3Array()
var _up := PackedVector3Array()
var _n := 0
var _step := STEP

var diff := 1
var dist := 0.0
var speed := 0.0
var time := 0.0
var lap_start := 0.0
var best_lap := 0.0
var lap_times: Array[float] = []
## "countdown", "race", "finished", "podium" ou "vitrine".
var phase := "countdown"
var countdown := 4.0
var finish_time := 0.0
var place := 0
var _last_count := 4


## Repère de la route à la distance d : x vers la droite, y vers le haut, -z vers l'avant.
func frame(d: float) -> Transform3D:
	var x := fposmod(d, length) / _step
	var i := int(x) % _n
	var j := (i + 1) % _n
	var t := x - floorf(x)
	var p := _pos[i].lerp(_pos[j], t)
	var f := _fwd[i].lerp(_fwd[j], t).normalized()
	var u := _up[i].lerp(_up[j], t)
	u = (u - f * u.dot(f)).normalized()
	return Transform3D(Basis(u.cross(-f), u, -f), p)


func _crossed(prev: float, cur: float, at: float) -> bool:
	if cur <= prev:
		return false  # Marche arrière.
	if cur - prev >= length:
		return true
	var a := fposmod(prev, length)
	var b := fposmod(cur, length)
	if b >= a:
		return at > a and at <= b
	return at > a or at <= b


static func fmt_time(t: float) -> String:
	if t <= 0.0:
		return "--:--.--"
	var m := int(t / 60.0)
	return "%d:%05.2f" % [m, t - m * 60.0]


static func texte_place(p: int) -> String:
	return "1ER" if p == 1 else "%dE" % p
