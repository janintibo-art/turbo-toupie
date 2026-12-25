class_name Reseau
extends Node
## Jouer à plusieurs appareils sur le même wifi (PC, PC VR, Quest 3). Un appareil crée la partie et calcule la course ;
## les autres envoient leurs commandes et reçoivent des photos de la course (voir kart_reflet.gd).
## Rien ne sort de la maison : on ne cherche et on n'accepte que des adresses du réseau local.

const VERSION := "TT12"
const MAX := 4

signal change

var jeu
## {id, p, look} ; l'hôte en premier.
var joueurs: Array = []
var hote := false
var actif := false
## Parties trouvées : {adresse: {p, nb, vu}}
var trouvees := {}
var cherche := false
## Course annoncée par l'hôte : ses règles.
var regles := {}
## Texte d'attente du salon.
var note := ""
## Deux ports qui se suivent ; --port=N pour essayer plusieurs parties à la fois sur un PC.
var port := 47800

var _ecoute: PacketPeerUDP
var _voix: PacketPeerUDP
var _voix_t := 0.0
var _ordres := {}
var _prets := {}
var _attente := 0.0
var _t := 0.0
var _envoi := 0.0
var _photos: Array = []
var _decalage := 0.0
var _evs: Array = []
var _evs_moi: Array = []
var _numero := 0


func _ready() -> void:
	name = "Reseau"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = clampi(int(a.get_slice("=", 1)), 1025, 65000)
	multiplayer.peer_disconnected.connect(_parti)
	multiplayer.connected_to_server.connect(func(): _bonjour.rpc_id(1, VERSION, jeu.menus.kart_pilote, jeu.menus.garage.porte))
	multiplayer.connection_failed.connect(func(): _perdu("Connexion impossible. Vérifie que les deux appareils sont sur le même wifi."))
	multiplayer.server_disconnected.connect(func(): _perdu("La partie est terminée : l'autre joueur est parti."))


# ------------------------------------------------------------------ créer, chercher, rejoindre
func heberger() -> bool:
	quitter()
	var p := ENetMultiplayerPeer.new()
	if p.create_server(port, MAX - 1) != OK:
		return false
	multiplayer.multiplayer_peer = p
	actif = true
	hote = true
	joueurs = [{"id": 1, "p": jeu.menus.kart_pilote, "look": jeu.menus.garage.porte.duplicate()}]
	_ecoute = PacketPeerUDP.new()
	if _ecoute.bind(port + 1) != OK:
		_ecoute = null
	return true


func chercher() -> void:
	quitter()
	cherche = true
	_voix = PacketPeerUDP.new()
	_voix.set_broadcast_enabled(true)
	_voix.bind(0)
	_voix_t = 0.0


func rejoindre(adresse: String) -> bool:
	quitter()
	var p := ENetMultiplayerPeer.new()
	if p.create_client(adresse, port) != OK:
		return false
	multiplayer.multiplayer_peer = p
	actif = true
	note = "Connexion..."
	return true


func quitter() -> void:
	cherche = false
	trouvees.clear()
	_voix = null
	_ecoute = null
	joueurs.clear()
	regles = {}
	note = ""
	_photos.clear()
	_evs.clear()
	_evs_moi.clear()
	_ordres.clear()
	if actif:
		if multiplayer.multiplayer_peer != null:
			multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	actif = false
	hote = false


func _perdu(texte: String) -> void:
	if not actif:
		return
	quitter()
	jeu.retour_menu("accueil")
	jeu.hud.message("", texte, 5.0)


static func locale(a: String) -> bool:
	return a == "127.0.0.1" or a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32))


func _process(delta: float) -> void:
	if _ecoute != null:
		while _ecoute.get_available_packet_count() > 0:
			var m := _ecoute.get_packet()
			if m.size() < 32 and m.get_string_from_ascii() == VERSION + "?" and locale(_ecoute.get_packet_ip()):
				_ecoute.set_dest_address(_ecoute.get_packet_ip(), _ecoute.get_packet_port())
				_ecoute.put_packet(("%s!%d,%d" % [VERSION, joueurs[0]["p"], joueurs.size()]).to_ascii_buffer())
	if _voix == null:
		return
	_voix_t -= delta
	if _voix_t <= 0.0:
		_voix_t = 1.5
		var q := (VERSION + "?").to_ascii_buffer()
		var cibles := {"127.0.0.1": true, "255.255.255.255": true}
		for a in IP.get_local_addresses():
			if a.count(".") == 3 and locale(a) and a != "127.0.0.1":
				# Certains wifi ne transmettent pas les annonces : on demande aussi à chaque voisin.
				for i in range(1, 255):
					cibles[a.substr(0, a.rfind(".")) + "." + str(i)] = true
		for c in cibles:
			_voix.set_dest_address(c, port + 1)
			_voix.put_packet(q)
		var avant := trouvees.size()
		for a in trouvees.keys():
			if Time.get_ticks_msec() - trouvees[a]["vu"] > 5000:
				trouvees.erase(a)
		if trouvees.size() != avant:
			change.emit()
	while _voix != null and _voix.get_available_packet_count() > 0:
		var m := _voix.get_packet()
		var a := _voix.get_packet_ip()
		if m.size() > 32 or not locale(a):
			continue
		var s := m.get_string_from_ascii()
		if not s.begins_with(VERSION + "!") or trouvees.size() > 20:
			continue
		var c := s.substr(VERSION.length() + 1).split(",")
		if c.size() != 2:
			continue
		if a != "127.0.0.1" and a in IP.get_local_addresses():
			a = "127.0.0.1"
		var neuf := not trouvees.has(a)
		trouvees[a] = {"p": clampi(int(c[0]), 0, Karts.PILOTES.size() - 1), "nb": clampi(int(c[1]), 1, MAX), "vu": Time.get_ticks_msec()}
		if neuf:
			change.emit()


# ------------------------------------------------------------------ salon
@rpc("any_peer", "reliable")
func _bonjour(version: String, p: int, look: Dictionary) -> void:
	if not hote:
		return
	var id := multiplayer.get_remote_sender_id()
	if version != VERSION or joueurs.size() >= MAX or joueurs.any(func(j): return j["id"] == id):
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	p = clampi(p, 0, Karts.PILOTES.size() - 1)
	while joueurs.any(func(j): return j["p"] == p):
		p = (p + 1) % Karts.PILOTES.size()
	joueurs.append({"id": id, "p": p, "look": Garage.verifier(look)})
	jeu.audio.play_ui("k_joie_%d" % p, -4.0)
	_dire_salon()


func _dire_salon() -> void:
	_salon.rpc(joueurs, jeu.state == jeu.COURSE)
	change.emit()


@rpc("authority", "reliable")
func _salon(l: Array, en_course: bool) -> void:
	joueurs = l.filter(func(j): return j is Dictionary and j.get("id") is int and j.get("p") is int and j["p"] >= 0 and j["p"] < Karts.PILOTES.size())
	for j in joueurs:
		j["look"] = Garage.verifier(j.get("look"))
	note = "Une course est en cours, tu joueras la prochaine." if en_course else "L'autre joueur choisit la course..."
	change.emit()


func mon_pilote() -> int:
	for j in joueurs:
		if j["id"] == multiplayer.get_unique_id():
			return j["p"]
	return jeu.menus.kart_pilote


func _parti(id: int) -> void:
	if not hote:
		return
	_prets.erase(id)
	_ordres.erase(id)
	for j in joueurs.duplicate():
		if j["id"] == id:
			joueurs.erase(j)
			jeu.hud.message("", "%s est parti" % Karts.PILOTES[j["p"]]["nom"], 2.5)
	if jeu.race != null and jeu.state == jeu.COURSE:
		jeu.race.rendre_a_l_ordi(id)
	_dire_salon()


## L'hôte revient au salon : tout le monde aussi.
func rappeler() -> void:
	if hote:
		regles = {}
		_rappel.rpc()


@rpc("authority", "reliable")
func _rappel() -> void:
	regles = {}
	note = "L'autre joueur choisit la course..."
	if jeu.state == jeu.COURSE:
		jeu.retour_menu("salon")


# ------------------------------------------------------------------ course
## L'hôte tire la grille et envoie les règles à tous.
func annoncer(index: int) -> void:
	var r: Dictionary = jeu.menus.regles(index, -1)
	r["humains"] = joueurs.map(func(j): return {"p": j["p"], "look": j["look"], "id": j["id"], "ecran": j["id"] == 1})
	var pris := joueurs.map(func(j): return j["p"])
	var ordre := range(Karts.PILOTES.size()).filter(func(i): return not i in pris)
	ordre.shuffle()
	ordre.resize(clampi(r["rivaux"], 0, ordre.size()))
	r["ordre"] = ordre + pris
	r["reseau"] = true
	regles = r
	_numero = (_numero + 1) % 200
	_prets.clear()
	_ordres.clear()
	_attente = 25.0
	for j in joueurs:
		if j["id"] != 1:
			_ordres[j["id"]] = Karts.RIEN.duplicate()
	_course.rpc(index, r, _numero)


@rpc("authority", "reliable")
func _course(index: int, r: Dictionary, numero: int) -> void:
	if index < 0 or index >= Karts.PISTES.size() or joueurs.is_empty():
		return
	var moi := multiplayer.get_unique_id()
	if not r.get("humains", []).any(func(h): return h["id"] == moi):
		note = "Une course est en cours, tu joueras la prochaine."
		change.emit()
		return
	# Mon kart en premier ; les autres personnes sont dessinées, pas conduites ici.
	for h in r["humains"]:
		h["ici"] = h["id"] == moi
		h["ecran"] = h["ici"]
		h["look"] = Garage.verifier(h.get("look"))
	regles = r
	_numero = numero
	_photos.clear()
	_evs.clear()
	_evs_moi.clear()
	jeu.lancer(index)


## Le circuit est construit sur cet appareil.
func pret() -> void:
	if not hote:
		_pret.rpc_id(1)


@rpc("any_peer", "reliable")
func _pret() -> void:
	_prets[multiplayer.get_remote_sender_id()] = true


func tous_prets(delta: float) -> bool:
	_attente -= delta
	return _attente <= 0.0 or joueurs.all(func(j): return j["id"] == 1 or _prets.has(j["id"]) or not _ordres.has(j["id"]))


## Commandes d'un joueur éloigné ; les boutons pressés ne servent qu'une fois.
func ordre_de(id: int) -> Dictionary:
	if not _ordres.has(id):
		return Karts.RIEN
	var o: Dictionary = _ordres[id].duplicate()
	for q in ["objet", "epaule", "special", "klaxon"]:
		_ordres[id][q] = false
	return o


func envoyer(o: Dictionary) -> void:
	if multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	_ordre.rpc_id(1, _numero, o["braq"], o["gaz"], o["frein"], o["derape"])
	for q in ["objet", "epaule", "special", "klaxon"]:
		if o[q]:
			_bouton.rpc_id(1, q)


@rpc("any_peer", "unreliable_ordered", "call_remote", 1)
func _ordre(numero: int, braq: float, gaz: float, frein: float, derape: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hote and numero == _numero and _ordres.has(id) and is_finite(braq) and is_finite(gaz) and is_finite(frein):
		_ordres[id].merge({"braq": clampf(braq, -1.0, 1.0), "gaz": clampf(gaz, 0.0, 1.0), "frein": clampf(frein, 0.0, 1.0), "derape": derape}, true)


@rpc("any_peer", "reliable")
func _bouton(q: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hote and _ordres.has(id) and q in ["objet", "epaule", "special", "klaxon"]:
		_ordres[id][q] = true


## L'hôte, à chaque image : la photo de la course, puis ce qui vient d'arriver.
func diffuser(k: Karts, ev: Dictionary, delta: float) -> void:
	_t += delta
	_envoi += delta
	if _envoi >= 0.0155:
		_envoi = 0.0
		var b := KartReflet.encoder(k, _t)
		for id in _prets:
			if _ordres.has(id):
				_photo.rpc_id(id, _numero, b)
	var commun := ev.duplicate()
	commun.erase("pont")
	for j in k.joueurs:
		if j["id"] != 1 and _prets.has(j["id"]) and (not commun.is_empty() or not j["ev"].is_empty()):
			_faits.rpc_id(j["id"], _numero, commun, j["ev"])


@rpc("authority", "unreliable", "call_remote", 2)
func _photo(numero: int, b: PackedByteArray) -> void:
	if numero != _numero or b.size() < 40:
		return
	var p := KartReflet.decoder(b)
	if not is_finite(p["t"]) or (not _photos.is_empty() and p["t"] <= _photos[-1]["t"]):
		return
	var o: float = p["t"] - Time.get_ticks_usec() / 1e6
	_decalage = o if _photos.is_empty() or absf(o - _decalage) > 0.4 else lerpf(_decalage, o, 0.05)
	_photos.append(p)
	if _photos.size() > 40:
		_photos.pop_front()


@rpc("authority", "reliable")
func _faits(numero: int, commun: Dictionary, a_moi: Dictionary) -> void:
	if numero == _numero:
		_evs.append(commun)
		_evs_moi.append(a_moi)


## Sur les autres appareils : avance la course affichée et rend les événements arrivés.
func suivre(k: Karts, ordre: Dictionary, delta: float) -> Dictionary:
	var commun := {}
	for e in _evs:
		for c in e:
			if commun.get(c) is Array and e[c] is Array and not c in ["couronne", "sortie"]:
				commun[c] = commun[c] + e[c]
			else:
				commun[c] = e[c]
	var a_moi := {}
	for e in _evs_moi:
		a_moi.merge(e, true)
	_evs.clear()
	_evs_moi.clear()
	var t := Time.get_ticks_usec() / 1e6 + _decalage - KartReflet.RETARD
	while _photos.size() > 2 and _photos[1]["t"] <= t:
		_photos.pop_front()
	if not _photos.is_empty():
		var a: Dictionary = _photos[0]
		var b: Dictionary = _photos[mini(1, _photos.size() - 1)]
		var f := 1.0
		if b["t"] > a["t"]:
			f = clampf((t - a["t"]) / (b["t"] - a["t"]), 0.0, 1.0 + 0.1 / (b["t"] - a["t"]))
		KartReflet.appliquer(k, a, b, f)
	return k.suivre(delta, commun, a_moi, ordre["braq"])
