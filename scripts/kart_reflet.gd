class_name KartReflet
extends RefCounted
## Course à plusieurs appareils : l'hôte calcule tout et envoie des photos de la course ; les autres les affichent en douceur.

const RETARD := 0.055
const PHASES := ["countdown", "race", "finished"]
const TIRS := ["ballon", "abeille", "boomerang"]
## Nombres courts, dans l'ordre d'envoi. Les ENTIERS sont arrondis à l'arrivée.
const CHAMPS := ["cap", "h", "v", "der", "charge", "elan", "vrille", "colle", "bul_t", "com", "pieces", "obj_t", "nb", "place", "braq", "figure", "petit",
	"ep", "ep_s", "ep_t", "coeurs", "touches", "jauge", "pouv", "chute", "or", "creme", "butin"]
const ENTIERS := ["pieces", "nb", "place", "coeurs", "touches", "butin"]
const DOUX := ["h", "v", "braq"]


# ------------------------------------------------------------------ hôte
static func encoder(k: Karts, t: float) -> PackedByteArray:
	var s := StreamPeerBuffer.new()
	s.put_double(t)
	s.put_u8(maxi(PHASES.find(k.phase), 0))
	s.put_float(k.countdown)
	s.put_float(k.time)
	s.put_float(k.bob)
	s.put_half(k.elim_t)
	s.put_8(k.porteur["p"] if k.porteur != null else -1)
	s.put_float(k.couronne_d)
	s.put_half(k.couronne_x)
	s.put_8(k.gagnants)
	var tous := k.karts + k.sortis
	s.put_u8(tous.size())
	for q in tous:
		s.put_u8(q["p"])
		s.put_u8(int(not q in k.sortis) + 2 * int(q["vol"] != null))
		s.put_u8(Karts.OBJETS.keys().find(q["obj"]) + 1)
		s.put_float(q["d"])
		s.put_float(q["x"])
		s.put_float(q["fin"])
		for c in CHAMPS:
			s.put_half(q[c])
		if q["vol"] != null:
			var v: Dictionary = q["vol"]
			for c in [v["d1"], v["d2"], v["x1"], v["t"], v["duree"], v["p1"].x, v["p1"].y, v["p1"].z, v["p2"].x, v["p2"].y, v["p2"].z]:
				s.put_float(c)
	for l in [k._cadeaux, k._pieces]:
		var o := PackedByteArray()
		o.resize((l.size() + 7) / 8)
		for i in l.size():
			if l[i]["att"] <= 0.0:
				o[i / 8] |= 1 << (i % 8)
		s.put_u8(o.size())
		s.put_data(o)
	s.put_u8(k._betes.size())
	for e in k._betes:
		s.put_half(e["fuite"])
	s.put_u8(k.vivant.trous.size())
	for e in k.vivant.trous:
		s.put_u8(e["etat"])
	for l in [k._tirs, k._pieges, k._meteores]:
		s.put_u8(mini(l.size(), 255))
		for e in l.slice(0, 255):
			if not e.has("id"):
				k._dernier_id = (k._dernier_id + 1) % 65000
				e["id"] = k._dernier_id
			s.put_u16(e["id"])
			s.put_u8(maxi(TIRS.find(e.get("type", "")), 0))
			s.put_float(e["d"])
			s.put_half(e["x"])
			s.put_half(e["t"] if l == k._meteores else 0.0)
	return s.data_array


# ------------------------------------------------------------------ les autres
static func decoder(b: PackedByteArray) -> Dictionary:
	var s := StreamPeerBuffer.new()
	s.data_array = b
	var r := {"t": s.get_double(), "phase": PHASES[mini(s.get_u8(), 2)], "countdown": s.get_float(), "time": s.get_float(), "bob": s.get_float(), "elim_t": s.get_half(),
		"porteur": s.get_8(), "cd": s.get_float(), "cx": s.get_half(), "gagnants": clampi(s.get_8(), -1, 1), "karts": {}, "la": [], "fuites": [], "trous": [], "choses": []}
	for i in mini(s.get_u8(), Karts.PILOTES.size()):
		var q := {"p": s.get_u8()}
		var f := s.get_u8()
		q["ici"] = f & 1 == 1
		var o := s.get_u8()
		q["obj"] = Karts.OBJETS.keys()[o - 1] if o > 0 and o <= Karts.OBJETS.size() else ""
		q["d"] = s.get_float()
		q["x"] = s.get_float()
		q["fin"] = s.get_float()
		for c in CHAMPS:
			q[c] = s.get_half()
			if c in ENTIERS:
				q[c] = roundi(q[c])
		q["vol"] = null
		if f & 2 == 2:
			var v := []
			for j in 11:
				v.append(s.get_float())
			q["vol"] = {"d1": v[0], "d2": v[1], "x1": v[2], "t": v[3], "duree": maxf(v[4], 0.1), "p1": Vector3(v[5], v[6], v[7]), "p2": Vector3(v[8], v[9], v[10])}
		r["karts"][q["p"]] = q
	for i in 2:
		r["la"].append(s.get_data(s.get_u8())[1])
	for i in s.get_u8():
		r["fuites"].append(s.get_half())
	for i in s.get_u8():
		r["trous"].append(s.get_u8())
	for i in 3:
		var l := {}
		for j in s.get_u8():
			var id := s.get_u16()
			l[id] = {"type": TIRS[mini(s.get_u8(), 2)], "d": s.get_float(), "x": s.get_half(), "t": s.get_half()}
		r["choses"].append(l)
	return r


## Place la course entre deux photos (f de 0 à 1 ; un peu plus de 1 si la suivante tarde).
static func appliquer(k: Karts, a: Dictionary, b: Dictionary, f: float) -> void:
	k.phase = b["phase"]
	k.countdown = lerpf(a["countdown"], b["countdown"], f)
	k.time = lerpf(a["time"], b["time"], f)
	k.bob = lerpf(a["bob"], b["bob"], f)
	k.elim_t = b["elim_t"]
	k.gagnants = b["gagnants"]
	k.couronne_d = b["cd"]
	k.couronne_x = b["cx"]
	k.porteur = null
	for q in k.karts + k.sortis:
		var y = b["karts"].get(q["p"])
		if y == null:
			continue
		var w: Dictionary = a["karts"].get(q["p"], y)
		for c in CHAMPS:
			q[c] = y[c]
		for c in DOUX:
			q[c] = lerpf(w[c], y[c], f)
		q["cap"] = lerp_angle(w["cap"], y["cap"], f)
		q["fin"] = y["fin"]
		q["obj"] = y["obj"]
		q["vol"] = y["vol"].duplicate() if y["vol"] != null else null
		if y["vol"] != null and w["vol"] != null:
			q["vol"]["t"] = lerpf(w["vol"]["t"], y["vol"]["t"], f)
		if absf(y["d"] - w["d"]) > 14.0:
			# Reposé après une chute : on y va d'un coup.
			q["d"] = y["d"]
			q["x"] = y["x"]
		else:
			q["d"] = lerpf(w["d"], y["d"], f)
			q["x"] = w["x"] + k._dx(y["x"], w["x"]) * f
		if q["p"] == b["porteur"]:
			k.porteur = q
		if not y["ici"] and not q in k.sortis:
			k.karts.erase(q)
			k.sortis.append(q)
			q["fum"].emitting = false
			(q["n"] as Node3D).visible = false
	for i in 2:
		var l: Array = [k._cadeaux, k._pieces][i]
		var o: PackedByteArray = b["la"][i]
		for j in l.size():
			var la: bool = j / 8 < o.size() and o[j / 8] & (1 << (j % 8)) != 0
			l[j]["att"] = 0.0 if la else 1.0
			l[j]["n"].visible = la
	for i in mini(k._betes.size(), b["fuites"].size()):
		k._betes[i]["fuite"] = b["fuites"][i]
	for i in mini(k.vivant.trous.size(), b["trous"].size()):
		if b["trous"][i] > k.vivant.trous[i]["etat"]:
			k.vivant.ouvrir(i, mini(b["trous"][i], 2))
	for i in 3:
		_choses(k, i, a["choses"][i], b["choses"][i], f)


## Projectiles, gelées et météores : on fait apparaître, bouger et disparaître ceux de l'hôte.
static func _choses(k: Karts, i: int, a: Dictionary, b: Dictionary, f: float) -> void:
	var vus: Dictionary = k._reflets[i]
	for id in vus.keys():
		if not b.has(id):
			for n in vus[id]:
				n.queue_free()
			vus.erase(id)
	for id in b:
		var e: Dictionary = b[id]
		if not vus.has(id):
			match i:
				0: vus[id] = [Jouet.pose(k, k._mesh[e["type"]], null, false)]
				1: vus[id] = [Jouet.pose(k, k._mesh["gelee"], null, false)]
				2: vus[id] = [Jouet.pose(k, k._mesh["cible"], Jouet.mat_lueur(), false), Jouet.pose(k, k._mesh["meteore"], null, false)]
		var w: Dictionary = a.get(id, e)
		var d := lerpf(w["d"], e["d"], f)
		var x: float = w["x"] + k._dx(e["x"], w["x"]) * f
		match i:
			0: vus[id][0].transform = k._pose_tir(e["type"], d, x)
			1: vus[id][0].transform = k._sur(d, x, 0.0)
			2: k._pose_meteore(vus[id][0], vus[id][1], d, x, lerpf(w["t"], e["t"], f))
