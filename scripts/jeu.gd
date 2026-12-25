extends Node3D
## Turbo Toupie : menus, courses, Grands Prix et podium. Fonctionne sur écran et dans un casque (OpenXR).

enum { MENU, COURSE }

var state := MENU
var ciel: Ciel
var hud: Hud
var menus: Menus
var audio: GameAudio
var camera: Camera3D
## La course en cours, ou null.
var race: Karts = null
## Le décor des menus, ou null pendant une course.
var vitrine: Vitrine = null
var _effets: Node3D

var kart_index := 0
## Manche du Grand Prix (0 = première), -1 en course libre.
var kart_manche := -1
## Ordre d'arrivée (numéros de pilotes) : de chaque manche, et de la dernière course.
var kart_manches: Array = []
var kart_arrivee: Array = []
var _cap := 0.0
var _fov := 68.0
var _shake := 0.0
var _roulette := -1
var _estrade := Transform3D()
var _feu := 0.0
var _objet_demande := false
var _epaule_demandee := false
## Le « haut » de la caméra : il suit la route dans les loopings et le tuyau.
var _haut := Vector3.UP
var _chargement := false

# Casque
var xr_active := false
var vr_sim := false
var _xr_origin: XROrigin3D
var _xr_head: Node3D
var _xr_left: XRController3D
var _xr_right: XRController3D
var _vignette: ShaderMaterial
var _vignette_amt := 0.0
var _eye_h := 1.2
var _menu_tenu := true
var _vue_tenue := true
var _objet_tenu := true
var _epaule_tenue := true

# Captures d'écran automatiques : -- --capture=DOSSIER [--kart=N | --menu=NOM] [--shots=3,7] [--skip=mètres] [--vr-sim]
var capture_dir := ""
var _cap_temps: Array[float] = []
var _cap_nom := "capture"
var _cap_kart := -1
var _cap_menu := ""
var _cap_skip := 0.0
var _cap_t := 0.0
var _cap_i := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture_dir = arg.substr(10)
	_touches()
	ciel = Ciel.new()
	add_child(ciel)
	_effets = Node3D.new()
	_effets.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_effets)
	audio = GameAudio.new()
	add_child(audio)
	hud = Hud.new()
	add_child(hud)
	menus = Menus.new()
	menus.jeu = self
	menus.hud = hud
	menus.audio = audio
	add_child(menus)
	hud.menu_clicked.connect(menus.click)
	hud.menu_hovered.connect(menus.choisir)
	_installer_vue()
	_arguments()
	apply_graphics()
	if _cap_menu in ["arrivee", "podium"]:
		_capture_fin()
	elif capture_dir != "" and _cap_kart >= 0 and _cap_menu == "":
		_demarrer(_cap_kart, -1)
	else:
		retour_menu(_cap_menu if _cap_menu != "" else "accueil")
		if OS.has_feature("vr") and not xr_active:
			hud.message("", "Casque non détecté : le jeu s'affiche sur l'écran.\nLance SteamVR ou Meta Quest Link, puis relance le jeu.", 9.0)


func _touches() -> void:
	var clavier := {
		"move_left": [KEY_LEFT, KEY_A], "move_right": [KEY_RIGHT, KEY_D], "move_up": [KEY_UP, KEY_W], "move_down": [KEY_DOWN, KEY_S],
		"derape": [KEY_SPACE, KEY_SHIFT], "objet": [KEY_E, KEY_CTRL], "frein": [KEY_DOWN, KEY_S], "gaz": [KEY_UP, KEY_W], "epaule": [KEY_F, KEY_ALT], "vue": [KEY_V], "pause": [KEY_ESCAPE, KEY_P],
		"valider": [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], "retour": [KEY_ESCAPE, KEY_BACKSPACE],
	}
	var manette := {
		"move_left": [JOY_BUTTON_DPAD_LEFT], "move_right": [JOY_BUTTON_DPAD_RIGHT], "move_up": [JOY_BUTTON_DPAD_UP], "move_down": [JOY_BUTTON_DPAD_DOWN],
		"derape": [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER], "objet": [JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER], "frein": [JOY_BUTTON_B], "gaz": [], "epaule": [JOY_BUTTON_X],
		"vue": [JOY_BUTTON_BACK], "pause": [JOY_BUTTON_START], "valider": [JOY_BUTTON_A], "retour": [JOY_BUTTON_B],
	}
	var axes := {
		"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0], "move_up": [JOY_AXIS_LEFT_Y, -1.0], "move_down": [JOY_AXIS_LEFT_Y, 1.0],
		"gaz": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "frein": [JOY_AXIS_TRIGGER_LEFT, 1.0],
	}
	for a in clavier:
		InputMap.add_action(a, 0.25)
		for k in clavier[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		for b in manette[a]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			InputMap.action_add_event(a, e)
		if axes.has(a):
			var e := InputEventJoypadMotion.new()
			e.axis = axes[a][0]
			e.axis_value = axes[a][1]
			InputMap.action_add_event(a, e)


func _arguments() -> void:
	for arg in OS.get_cmdline_user_args():
		var v := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--shots":
				for s in v.split(","):
					_cap_temps.append(float(s))
			"--prefix": _cap_nom = v
			"--kart": _cap_kart = clampi(int(v), 0, Karts.PISTES.size() - 1)
			"--menu": _cap_menu = v
			"--skip": _cap_skip = float(v)
			"--pilote": menus.kart_pilote = clampi(int(v), 0, Karts.PILOTES.size() - 1)
			"--gfx": menus.graphics = clampi(int(v), 0, Menus.GFX.size() - 1)
			"--jeu": menus.mode_jeu = v
			"--type": menus.r_type = int(v)
			"--coeurs": menus.r_coeurs = int(v)
			"--miroir": menus.r_miroir = true
			"--vr-mode": menus.vr_mode = clampi(int(v), 0, Menus.VR_MODES.size() - 1)
			"--dedans": menus.view_inside = true
			"--dehors": menus.view_inside = false
	if _cap_temps.is_empty():
		_cap_temps = [3.0]


# ------------------------------------------------------------------ écran ou casque
func _installer_vue() -> void:
	var xr := XRServer.find_interface("OpenXR")
	vr_sim = OS.get_cmdline_user_args().has("--vr-sim")
	if vr_sim or (xr != null and xr.is_initialized()):
		_installer_vr(not vr_sim)
		return
	camera = Camera3D.new()
	camera.near = 0.1
	camera.far = 6000.0
	add_child(camera)
	camera.make_current()


## La tête, les deux gants, le tableau de bord sur un panneau flottant et la vignette de confort.
## Avec --vr-sim, une caméra normale remplace le casque (vérification sans casque).
func _installer_vr(real: bool) -> void:
	xr_active = true
	menus.vue_par_defaut_vr()
	if real:
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		_watch_xr_session()
	_xr_origin = XROrigin3D.new()
	add_child(_xr_origin)
	var cam: Camera3D = XRCamera3D.new() if real else Camera3D.new()
	cam.far = 6000.0
	cam.near = 0.05
	_xr_origin.add_child(cam)
	if not real:
		cam.fov = 90.0
		cam.position = Vector3(0, 1.3, 0)
	cam.make_current()
	_xr_head = cam
	_xr_left = _main(&"left_hand")
	_xr_right = _main(&"right_hand")

	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	hud.reparent(vp)
	hud.vr_mode = true
	var panneau := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.6, 2.025)
	panneau.mesh = q
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.no_depth_test = true
	pm.render_priority = 10
	pm.albedo_texture = vp.get_texture()
	panneau.material_override = pm
	panneau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panneau.position = Vector3(0, 1.2, -2.8)
	panneau.rotation.x = deg_to_rad(-8.0)
	_xr_origin.add_child(panneau)

	var v := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.3
	sm.height = 0.6
	v.mesh = sm
	_vignette = ShaderMaterial.new()
	_vignette.shader = preload("res://shaders/vignette.gdshader")
	_vignette.render_priority = 5
	v.material_override = _vignette
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_xr_head.add_child(v)


## Une manette, vue comme un gros gant blanc de jouet.
func _main(suivi: StringName) -> XRController3D:
	var c := XRController3D.new()
	c.tracker = suivi
	c.show_when_tracked = true
	_xr_origin.add_child(c)
	var s := -1.0 if suivi == &"left_hand" else 1.0
	Jouet.pose(c, Jouet.forme([["boule", Vector3(0, 0, 0.03), Vector3(0.1, 0.09, 0.12), Color.WHITE], ["boule", Vector3(-s * 0.05, 0.025, 0.0), Vector3(0.04, 0.04, 0.07), Color.WHITE],
		["cyl", Vector3(0, 0, 0.1), Vector3(0.09, 0.035, 0.09), Hud.ORANGE, Vector3(90, 0, 0)]]), null, false)
	return c


func _watch_xr_session() -> void:
	var xr := XRServer.find_interface("OpenXR")
	if xr == null:
		return
	var watch := {
		"session_visible": "casque : image visible mais plus active (casque retiré ou menu Meta)",
		"session_focussed": "casque : de nouveau actif",
		"session_stopping": "casque : session VR arrêtée (Link coupé ?)",
		"session_loss_pending": "casque : connexion perdue",
		"instance_exiting": "casque : OpenXR ferme le jeu",
	}
	for sig in watch:
		if xr.has_signal(sig):
			xr.connect(sig, _on_xr_event.bind(sig, watch[sig]))


func _on_xr_event(sig: String, text: String) -> void:
	var perf := get_node_or_null("/root/PerfTest")
	if perf != null and perf.has_method("note"):
		perf.note(text)
	if sig != "session_focussed" and not get_tree().paused:
		pause()


## Recentre la vue du casque : on regarde droit devant.
func recentrer() -> void:
	if xr_active and not vr_sim:
		XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)


## Un bouton des manettes du casque, à droite ou à gauche.
func bouton_vr(nom: String) -> bool:
	for c in [_xr_right, _xr_left]:
		if _presse(c, nom):
			return true
	return false


func _presse(c: XRController3D, nom: String) -> bool:
	if c == null or not c.get_is_active():
		return false
	return c.get_float(nom) > 0.5 if nom in ["trigger", "grip"] else c.is_button_pressed(nom)


## Course de la gâchette, de 0 à 1.
func _gachette(c: XRController3D) -> float:
	return clampf(c.get_float("trigger") * 1.15 - 0.08, 0.0, 1.0) if c != null and c.get_is_active() else 0.0


func sticks_vr() -> Vector2:
	var v := Vector2.ZERO
	for c in [_xr_left, _xr_right]:
		if c != null and c.get_is_active():
			var s: Vector2 = c.get_vector2("primary")
			if s.length() > 0.15:
				v += s
	return v.limit_length(1.0)


## Vibration des manettes du casque (amplitude 0 à 1, durée en secondes), et de la manette de jeu.
func rumble(amp: float, dur: float) -> void:
	if not xr_active:
		for j in Input.get_connected_joypads():
			Input.start_joy_vibration(j, amp * 0.5, amp, dur)
		return
	for c in [_xr_left, _xr_right]:
		if c != null and c.get_is_active():
			c.trigger_haptic_pulse(&"haptic", 0.0, amp, dur, 0.0)


## Qualité graphique (Options > GRAPHISMES).
func apply_graphics() -> void:
	var q: int = menus.graphics
	var vp := get_viewport()
	var msaa: Array = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X]
	vp.msaa_3d = msaa[mini(q, 2)] if xr_active else msaa[q]
	# Au-dessus de 1 : l'image est calculée plus grande puis réduite (très net).
	var echelle: Array = [0.85, 1.0, 1.2, 1.3] if xr_active else [0.8, 1.0, 1.0, 1.5]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = echelle[q]
	gfx_max_scale = echelle[q]
	gfx_min_scale = 0.8 if q >= 2 else echelle[q]
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if q == 3 or OS.has_feature("quest") else Viewport.SCREEN_SPACE_AA_FXAA
	vp.mesh_lod_threshold = [2.0, 1.0, 0.5, 0.0][q]
	ciel.apply_quality(q, xr_active)


var gfx_max_scale := 1.0
var gfx_min_scale := 1.0
## Temps de calcul de la carte graphique par image (ms), mesuré chaque seconde.
var gpu_ms := 0.0
var _gfx_clock := 0.0
var _gfx_frames := 0
var _gfx_slow := 0


## Définition automatique (casque, HAUT et EXTRA) : baisse si la carte graphique n'a plus le temps, remonte ensuite.
func _update_dynamic_res(delta: float) -> void:
	var vp := get_viewport()
	var hz := 72.0
	var xr := XRServer.find_interface("OpenXR")
	if xr != null and xr.is_initialized() and xr.has_method("get_display_refresh_rate"):
		hz = maxf(xr.get_display_refresh_rate(), 30.0)
	var budget := 1000.0 / hz
	_gfx_clock += delta
	_gfx_frames += 1
	if delta * 1000.0 > budget * 1.4:
		_gfx_slow += 1
	if _gfx_clock < 1.0:
		return
	gpu_ms = RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
	var slow := float(_gfx_slow) / maxf(_gfx_frames, 1)
	_gfx_clock = 0.0
	_gfx_frames = 0
	_gfx_slow = 0
	if gfx_min_scale >= gfx_max_scale or not xr_active:
		return
	var s := vp.scaling_3d_scale
	if slow > 0.3 or gpu_ms > budget * 0.85:
		s -= 0.1 if slow > 0.3 else 0.05
	elif gpu_ms > 0.0 and gpu_ms < budget * 0.55 and slow < 0.02:
		s += 0.05
	vp.scaling_3d_scale = clampf(s, gfx_min_scale, gfx_max_scale)


# ------------------------------------------------------------------ menus
## Range la course et revient au décor des menus.
func retour_menu(id: String) -> void:
	get_tree().paused = false
	_ranger_course()
	state = MENU
	kart_manche = -1
	if vitrine == null:
		vitrine = Vitrine.new()
		vitrine.game = self
		vitrine.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(vitrine)
		# On revient sur le circuit qu'on vient de quitter ; au démarrage, un circuit de jour au hasard.
		var i: int = kart_index if not kart_arrivee.is_empty() or _cap_kart >= 0 else [0, 1, 4, 5, 6, 13].pick_random()
		if i > 13:
			i = 0  # Les circuits suspendus n'ont pas d'herbe où poser le plateau.
		if _cap_kart >= 0:
			i = _cap_kart
		ciel.appliquer(Karts.PISTES[i])
		vitrine.installer(i, menus.kart_pilote)
		if xr_active:
			_xr_origin.global_transform = vitrine.poste()
			_vignette.set_shader_parameter("intensity", 0.0)
			recentrer()
	audio.allure(1.0)
	audio.music("kart")
	menus.open(id, {"circuits": 1, "coupes": menus.kart_coupe}.get(id, 0))


func montrer_pilote(p: int) -> void:
	if vitrine != null:
		vitrine.montrer(p)


func _ranger_course() -> void:
	if camera != null:
		camera.h_offset = 0.0
	hud.montrer_course(PackedVector3Array())
	hud.message("", "", 0.01)
	if race != null:
		race.queue_free()
		race = null


func _maj_vitrine(delta: float) -> void:
	if vitrine == null:
		return
	vitrine.tourner(delta)
	if camera != null:
		var t := vitrine.poste()
		var a := sin(Time.get_ticks_msec() * 0.0003) * 0.35
		camera.fov = 50.0
		camera.global_position = t.origin + t.basis * Vector3(a, 2.15, 0)
		camera.look_at(t.origin + t.basis * Vector3(0, 1.75, -9.0), Vector3.UP)


# ------------------------------------------------------------------ courses
func start_grand_prix() -> void:
	kart_manches.clear()
	lancer(KartPistes.COUPES[menus.kart_coupe]["pistes"][0], 0)


## Construit le circuit derrière un écran d'attente (une à deux secondes), puis lance la course.
func lancer(index: int, manche: int = -1) -> void:
	if _chargement:
		return
	_chargement = true
	menus.close()
	hud.voile(true)
	for i in 3:
		await get_tree().process_frame
	_demarrer(index, manche)
	hud.voile(false)
	_chargement = false


func _demarrer(index: int, manche: int) -> void:
	get_tree().paused = false
	menus.close()
	_ranger_course()
	if vitrine != null:
		vitrine.queue_free()
		vitrine = null
	state = COURSE
	kart_index = index
	kart_manche = manche
	if manche >= 0:
		# Recommencer une manche efface son résultat : les points ne comptent jamais deux fois.
		kart_manches.resize(mini(kart_manches.size(), manche))
	var def: Dictionary = Karts.PISTES[index]
	ciel.appliquer(def)
	race = Karts.new()
	race.game = self
	race.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(race)
	var regles := menus.regles(index, manche)
	if regles["mode"] == "chrono":
		race.fantome = menus.charger_fantome(def["id"])
	race.preparer(index, menus.difficulty, menus.kart_pilote, manche, regles)
	race.auto = capture_dir != ""
	race.sons = KartSons.new()
	race.add_child(race.sons)
	race.sons.construire(race, audio)
	hud.montrer_course(race._pos.slice(0, int(race.sprint / race._step)) if race.sprint > 0.0 else race._pos, race.sprint <= 0.0)
	_cap = 0.0
	_haut = race.frame(race.moi["d"]).basis.y
	_epaule_demandee = false
	_fov = 68.0
	_shake = 0.0
	_objet_demande = false
	_menu_tenu = true
	_vue_tenue = true
	_objet_tenu = true
	_epaule_tenue = true
	if _cap_skip > 0.0:
		race.phase = "race"
		for q in race.karts:
			q["d"] += _cap_skip
			q["v"] = 35.0
	recentrer()
	var sous := ""
	match race.mode:
		"bagarre": sous = "BAGARRE : %d cœurs chacun, le dernier debout gagne !" % race.regles["coeurs"]
		"elimination": sous = "ÉLIMINATION : le dernier sort toutes les 15 secondes !"
		"chrono": sous = "CONTRE LA MONTRE" + ("" if race.fantome.is_empty() else " : bats ton fantôme !")
		_: sous = "Une seule descente" if race.sprint > 0.0 else "%d tour%s, %d pilotes" % [race.tours, "s" if race.tours > 1 else "", race.karts.size()]
	if manche >= 0:
		sous = "COURSE  %d / %d" % [manche + 1, KartPistes.COUPES[menus.kart_coupe]["pistes"].size()]
	if not menus.auto_gaz:
		sous += "\nAccélère avec " + ("la gâchette droite" if xr_active else "la flèche du haut, ou la gâchette droite de la manette")
	hud.message(def["name"], sous, 3.0)
	audio.music(def["track"], 0.8)
	audio.allure(1.0)
	audio.play_ui("k_klaxon", -8.0)


func points() -> Dictionary:
	var pts := {}
	for i in Karts.PILOTES.size():
		pts[i] = 0
	for m in kart_manches:
		for i in m.size():
			pts[m[i]] += Karts.POINTS[i]
	return pts


## Classement général ; à égalité, le meilleur de la dernière manche passe devant.
func general() -> Array:
	var pts := points()
	var fin: Array = kart_manches[-1] if not kart_manches.is_empty() else range(Karts.PILOTES.size())
	var r := fin.duplicate()
	r.sort_custom(func(a, b): return pts[a] > pts[b] or (pts[a] == pts[b] and fin.find(a) < fin.find(b)))
	return r


func podium() -> void:
	menus.close()
	var ordre := general()
	_estrade = race.podium(ordre)
	var pl := ordre.find(menus.kart_pilote) + 1
	menus.ranger_resultat(KartPistes.COUPES[menus.kart_coupe]["id"], 0.0, pl, 0.0)
	hud.montrer_course(PackedVector3Array())
	hud.message("PODIUM", "1. %s   2. %s   3. %s" % ordre.slice(0, 3).map(func(i): return Karts.PILOTES[i]["nom"]), 4.5)
	audio.duck(10.0, 5.0)
	audio.play_ui("k_gagne" if pl <= 3 else "k_perdu", 1.0)
	audio.play_ui("k_acclame", -3.0)
	_menu_dans(5.0, "podium")


## Ouvre un menu un peu plus tard, si on est toujours dans la même course.
func _menu_dans(t: float, id: String) -> void:
	var qui := race.get_instance_id()
	get_tree().create_timer(t, false).timeout.connect(func():
		if race != null and race.get_instance_id() == qui and menus.current == "" and not _chargement:
			menus.open(id))


func pause() -> void:
	if race == null or menus.current != "" or _chargement or not race.phase in ["countdown", "race"]:
		return
	get_tree().paused = true
	menus.open("pause")


func resume() -> void:
	get_tree().paused = false
	menus.close()
	_menu_tenu = true
	_vue_tenue = true
	_objet_tenu = true
	_epaule_tenue = true


func _basculer_vue() -> void:
	menus.changer_vue()
	hud.message("", "VUE DANS LE KART" if menus.view_inside else "VUE DERRIÈRE LE KART", 1.2)
	audio.play_ui("k_roulette", -5.0, 0.8)


func _unhandled_input(e: InputEvent) -> void:
	if menus.current != "" or state != COURSE:
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_M:
		hud.message("", "Musique : " + ("oui" if audio.toggle_music() else "non"), 1.2)
	elif e.is_action_pressed("pause"):
		pause()
	elif e.is_action_pressed("vue"):
		_basculer_vue()
	elif e.is_action_pressed("objet"):
		_objet_demande = true
	elif e.is_action_pressed("epaule"):
		_epaule_demandee = true


# ------------------------------------------------------------------ boucle
func _process(delta: float) -> void:
	if xr_active:
		_menu_du_casque()
	if not get_tree().paused and not _chargement:
		if state == COURSE and race != null:
			_maj_course(delta)
		else:
			_maj_vitrine(delta)
		_update_dynamic_res(delta)
	_maj_capture(delta)


func _menu_du_casque() -> void:
	var m := bouton_vr("menu_button")
	if m and not _menu_tenu:
		if menus.current == "pause":
			resume()
		else:
			pause()
	_menu_tenu = m


func _maj_course(delta: float) -> void:
	var k := race
	if k.phase == "podium":
		_vue_podium(delta)
		return
	var braq := 0.0
	var derape := false
	var frein := 0.0
	var gaz := 1.0
	if menus.current == "" and k.phase != "finished":
		var v := Input.get_vector("move_left", "move_right", "move_down", "move_up")
		gaz = Input.get_action_strength("gaz")
		frein = Input.get_action_strength("frein")
		if xr_active:
			v += sticks_vr()
			derape = _presse(_xr_right, "grip") or _presse(_xr_right, "ax_button")
			if menus.auto_gaz:
				derape = derape or _presse(_xr_right, "trigger")
			else:
				gaz = maxf(gaz, _gachette(_xr_right))
				frein = maxf(frein, _gachette(_xr_left))
			var vue := _presse(_xr_right, "by_button")
			if vue and not _vue_tenue:
				_basculer_vue()
			_vue_tenue = vue
			var ep := _presse(_xr_left, "by_button")
			if ep and not _epaule_tenue:
				_epaule_demandee = true
			_epaule_tenue = ep
			var o := _presse(_xr_left, "grip") or _presse(_xr_left, "ax_button") or (menus.auto_gaz and _presse(_xr_left, "trigger"))
			if o and not _objet_tenu:
				_objet_demande = true
			_objet_tenu = o
			if menus.vr_hand and absf(v.x) < 0.2 and _xr_left.get_is_active() and _xr_right.get_is_active():
				# Volant à deux mains : on penche la ligne entre les deux manettes.
				var l: Vector3 = _xr_right.position - _xr_left.position
				var a := atan2(l.y, Vector2(l.x, l.z).length())
				v.x = 0.0 if absf(a) < 0.05 or l.length() < 0.08 else -a / 0.75
		braq = clampf(v.x, -1.0, 1.0)
		if v.y < -0.75:
			frein = 1.0
		if menus.auto_gaz:
			gaz = 1.0
		derape = derape or Input.is_action_pressed("derape")
	var objet := _objet_demande
	_objet_demande = false
	var ep_dem := _epaule_demandee
	_epaule_demandee = false
	_evenements(k, k.avancer(delta, braq, derape, frein, objet, gaz, ep_dem))
	_camera_course(k, delta)
	_degager(k)
	hud.maj_course(_tableau(k))


func _tableau(k: Karts) -> Dictionary:
	var m := k.moi
	var n := Karts.palier(m)
	var o: String = m["obj"]
	var info: Dictionary = Karts.OBJETS.get(o, {})
	var texte := ""
	var coul := Color.WHITE
	var mesh: Mesh = k._mesh.get(o) if o != "" else null
	if o != "" and m["obj_t"] > 0.0 and not k.auto:
		var noms := Karts.OBJETS.keys()
		var i := int(k.time * 14.0) % noms.size()
		info = Karts.OBJETS[noms[i]]
		mesh = k._mesh[noms[i]]
		if i != _roulette:
			_roulette = i
			audio.play_ui("k_roulette", -9.0, 0.9 + 0.3 * (1.0 - m["obj_t"]))
		texte = info["name"] + " ?"
		coul = Color(1, 1, 1, 0.6)
	elif o != "":
		texte = info["name"] + (" x%d" % m["nb"] if m["nb"] > 1 else "")
		texte += ("   [gâchette gauche]" if menus.auto_gaz else "   [poignée gauche]") if xr_active else "   [E / bouton Y]"
		coul = info["color"]
	var carte := []
	for q in k.karts:
		if not q["moi"]:
			var p: Vector3 = q["n"].position
			carte.append([Vector2(p.x, p.z), Karts.PILOTES[q["p"]]["c"], false])
	var p0: Vector3 = m["n"].position
	carte.append([Vector2(p0.x, p0.z), Karts.PILOTES[m["p"]]["c"], true])
	var titre := "TOUR %d / %d" % [k.lap(), k.tours]
	var ligne := "MEILLEUR TOUR " + Piste.fmt_time(k.best_lap) if k.best_lap > 0.0 else ""
	if k.sprint > 0.0:
		titre = "DESCENTE  %d %%" % clampi(int(m["d"] / k.sprint * 100.0), 0, 100)
		ligne = ""
	if k.mode == "elimination":
		titre = "SORTIE DANS %d" % ceili(maxf(k.elim_t, 0.0))
		ligne = "%d karts en piste" % k.karts.size()
	elif k.mode == "bagarre":
		titre = "BAGARRE"
		ligne = "%d encore debout   -   %d touché%s" % [k.karts.size(), m["touches"], "s" if m["touches"] > 1 else ""]
	return {"place": m["place"], "total": k.karts.size() + k.sortis.size(), "titre": titre, "info": ligne, "coeurs": m["coeurs"] if k.mode == "bagarre" else 0, "coeurs_max": k.regles["coeurs"], "epaule": 1.0 - m["ep_t"] / Karts.EPAULE_ATTENTE, "temps": k.finish_time if k.phase == "finished" else k.time,
		"kmh": int(absf(m["v"]) * 3.6), "charge": minf(m["charge"] / Karts.PALIERS[2], 1.0) * 100.0, "attente": k.phase == "countdown",
		"jauge": "PIÈCES %d / 10     %s" % [m["pieces"], ["DÉRAPAGE", "MINI-TURBO PRÊT", "SUPER TURBO PRÊT", "ULTRA TURBO PRÊT !"][n]],
		"jauge_c": Karts.ETINCELLES[n - 1] if n > 0 else Color.WHITE, "objet": texte, "objet_c": coul, "mesh": mesh, "carte": carte}


func _camera_course(k: Karts, delta: float) -> void:
	var m := k.moi
	var inside := menus.view_inside and k.phase != "finished"
	var route := k.frame(m["d"])
	var av := route.basis.z * -1.0
	var pos: Vector3 = (m["n"] as Node3D).global_position
	(m["m"]["pilote"] as Node3D).visible = not inside
	k.dedans = inside
	var fast := clampf((m["v"] - Karts.VMAX) / (Karts.VMAX * 0.5), 0.0, 1.0)
	# La caméra tourne avec le kart, un peu en retard ; jamais avec les tête-à-queue.
	_cap = lerpf(_cap, m["cap"], clampf(delta * (9.0 if inside else 5.0), 0.0, 1.0))
	var plat := Vector3(av.x, 0.0, av.z).normalized()
	var surface := route.basis.y
	if k.def.has("aerien"):
		# Sur les routes suspendues, la caméra se penche avec la piste.
		surface = k._sur(m["d"], m["x"], 0.0).basis.y
		_haut = _haut.lerp(surface, clampf(delta * 7.0, 0.0, 1.0)).normalized()
		surface = _haut
		av = (av - surface * av.dot(surface)).normalized()
		plat = av
	if xr_active:
		var eye := Vector3(0, _eye_h, 0)
		_eye_h = lerpf(_eye_h, clampf(_xr_head.position.y, 0.4, 2.2), clampf(delta * 0.5, 0.0, 1.0))
		var haut := surface if k.def.has("aerien") else Vector3.UP
		# Horizon toujours droit (sauf sur les routes suspendues). Confort : on regarde la route ; Extrême : on tourne avec le kart.
		var b := Basis.looking_at(plat.rotated(haut, -_cap * (0.9 if menus.vr_mode == 1 else 0.0)), haut)
		var seat := b * (Vector3(0, 1.75, 0.25) if inside else Vector3(0, 2.5, 5.4))
		var head := pos + seat
		if _shake > 0.0 and menus.shake and menus.vr_mode == 1:
			head += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * _shake * 0.1
		_shake = maxf(0.0, _shake - delta * 1.5)
		_xr_origin.global_transform = Transform3D(b, head - b * eye)
		var cible := (0.3 + fast * 0.25 + minf(absf(k.courbe(m["d"]) * m["v"]) * 0.12, 0.25)) if menus.vr_mode == 0 else 0.0
		_vignette_amt = lerpf(_vignette_amt, cible, clampf(delta * 4.0, 0.0, 1.0))
		_vignette.set_shader_parameter("intensity", _vignette_amt)
		return
	if camera == null:
		return
	_shake = maxf(0.0, _shake - delta * 1.5)
	_fov = lerpf(_fov, (78.0 if inside else 66.0) + fast * 16.0, clampf(delta * 4.0, 0.0, 1.0))
	camera.fov = _fov
	if k.phase == "finished":
		var a := k.time * 0.5
		camera.global_position = camera.global_position.lerp(pos + Vector3(sin(a) * 6.5, 2.6, cos(a) * 6.5), clampf(delta * 4.0, 0.0, 1.0))
		camera.look_at(pos + Vector3.UP, Vector3.UP)
		return
	var dir := av.rotated(surface, -_cap * (1.0 if inside else 0.75))
	if inside:
		camera.global_transform = Transform3D(Basis.looking_at(dir, surface), pos + surface * 1.75 - dir * 0.25)
	else:
		camera.global_position = pos - dir * (5.6 + fast * 1.3) + surface * (2.7 - m["h"] * 0.25)
		camera.look_at(pos + dir * 7.0 + surface * 0.9, surface if k.def.has("aerien") else Vector3.UP)
	if _shake > 0.0 and menus.shake:
		camera.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * _shake * 0.3


## Un rival collé à la caméra cacherait toute la route : il s'efface tant qu'il est là.
func _degager(k: Karts) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var dehors: bool = not k.dedans
	for q in k.karts:
		if not q["moi"]:
			var p: Vector3 = (q["n"] as Node3D).global_position + Vector3.UP
			(q["n"] as Node3D).visible = not dehors or cam.global_position.distance_to(p) > 3.6


func _vue_podium(delta: float) -> void:
	var t := _estrade
	race.time += delta
	if xr_active:
		var b := Basis.looking_at(Vector3(-t.basis.z.x, 0, -t.basis.z.z), Vector3.UP)
		_xr_origin.global_transform = Transform3D(b, t.origin + b * Vector3(0, 0.6, 9.5))
		_vignette.set_shader_parameter("intensity", 0.0)
	else:
		var a := sin(race.time * 0.35) * 0.5
		camera.fov = 55.0
		camera.global_position = t.origin + t.basis * Vector3(sin(a) * 13.0, 4.2, cos(a) * 13.0)
		camera.look_at(t.origin + Vector3.UP * 3.9, Vector3.UP)
		# Le podium glisse à droite quand le menu s'ouvre à gauche.
		camera.h_offset = lerpf(camera.h_offset, -5.4 if menus.current == "podium" else 0.0, clampf(delta * 3.0, 0.0, 1.0))
	_feu -= delta
	if _feu <= 0.0:
		_feu = 0.45
		Fx.explosion(_effets, t.origin + t.basis * Vector3(randf_range(-9, 9), randf_range(6, 11), randf_range(-8, -2)), 0.7, Color.from_hsv(randf(), 0.75, 1.0))


## Bruit de chaque objet quand on s'en sert (les autres portent leur propre nom).
const SONS_OBJETS := {"fusees": "fusee", "ballons": "ballon", "retrecisseur": "", "klaxon": "", "nuage": "", "meteore": ""}


func _son_objet(o: String) -> String:
	var n: String = SONS_OBJETS.get(o, o)
	return "k_" + n if n != "" else ""


func _evenements(k: Karts, ev: Dictionary) -> void:
	var pos: Vector3 = (k.moi["n"] as Node3D).global_position
	var pil: int = k.moi["p"]
	if ev.has("count") and ev["count"] > 0:
		hud.message(str(ev["count"]), "", 0.9)
		audio.play_ui("k_bip", -2.0)
	if ev.has("go"):
		hud.message("GO !", "DÉPART CANON !" if ev.has("canon") else "", 1.0)
		audio.play_ui("k_partez", -1.0)
		audio.play_ui("k_acclame", -8.0)
		k.monde.joie = 1.0
		if ev.has("canon"):
			audio.play_ui("k_turbo", -2.0, 1.1)
			audio.play_ui("k_joie_%d" % pil, -3.0)
		rumble(0.6, 0.3)
	if ev.has("derape"):
		audio.play_ui("k_saut", -14.0, 1.5)
	if ev.has("palier"):
		audio.play_ui("k_palier", -5.0, 0.85 + 0.2 * ev["palier"])
		rumble(0.25, 0.1)
	if ev.has("turbo"):
		audio.play_ui("k_turbo", -5.0, 0.9 + 0.1 * ev["turbo"])
		if ev["turbo"] == 3:
			audio.play_ui("k_joie_%d" % pil, -5.0)
		rumble(0.5, 0.25)
	if ev.has("saut"):
		audio.play_ui("k_saut", -6.0)
	if ev.has("pose"):
		audio.play_ui("k_pose", -5.0)
		rumble(0.35, 0.1)
	if ev.has("figure"):
		hud.message("", "FIGURE !", 0.7)
		audio.play_ui("k_turbo", -5.0, 1.15)
		audio.play_ui("k_joie_%d" % pil, -4.0)
	if ev.has("mur") or ev.has("choc"):
		audio.play_at("k_choc", pos, -6.0, 1.0, 0.25)
		rumble(0.4, 0.12)
		if ev.has("mur"):
			_shake = maxf(_shake, 0.35)
	if ev.has("epaule"):
		audio.play_ui("k_saut", -8.0, 0.75)
		rumble(0.3, 0.1)
	for p in ev.get("coups", []):
		audio.play_at("k_choc", p, 0.0, 0.8, 0.1)
		Fx.sparks(_effets, p + Vector3.UP * 0.6, Color(3, 1.6, 0.6))
	if ev.has("choc_ep"):
		_shake = maxf(_shake, 0.45)
		rumble(0.7, 0.2)
		if ev["choc_ep"] != "" and not ev.has("bravo"):
			hud.message("", "BIM ! " + ev["choc_ep"], 0.7)
	if ev.has("alarme"):
		audio.play_ui("k_bip", -4.0, 1.4 if ev["alarme"] else 1.0)
		if ev["alarme"]:
			hud.message("", "TU ES DERNIER : DOUBLE VITE !", 0.9)
	if ev.has("sortie"):
		var so: Array = ev["sortie"]
		Fx.explosion(_effets, so[2] + Vector3.UP, 1.6, Color(1.0, 0.6, 0.25))
		audio.play_at("k_boum", so[2], 3.0)
		audio.play_ui("k_acclame", -9.0)
		k.monde.joie = 1.0
		if not so[1]:
			hud.message("", "%s EST ÉLIMINÉ !   Encore %d" % [so[0], so[3]], 1.6)
	if ev.has("piece"):
		audio.play_ui("k_piece", -8.0, 1.0 + 0.03 * k.moi["pieces"])
	if ev.has("cadeau"):
		audio.play_ui("k_cadeau", -4.0)
	if ev.has("obtenu"):
		audio.play_ui("k_objet", -5.0)
	if ev.has("use"):
		var n := _son_objet(ev["use"])
		if n != "":
			audio.play_ui(n, -2.0)
	for a in ev.get("autres", []):
		var n := _son_objet(a[0])
		if n != "":
			audio.play_at(n, a[1], -2.0, 1.0, 0.1)
	if ev.has("klaxon"):
		audio.play_at("k_klaxon", ev["klaxon"], 2.0)
		_shake = maxf(_shake, 0.4)
	if ev.has("rayon"):
		audio.play_ui("k_retrecir", -3.0)
	if ev.has("retreci"):
		hud.message("", "%s T'A RÉTRÉCI !" % ev["retreci"], 1.3)
	if ev.has("grandit"):
		audio.play_ui("k_grandir", -5.0)
	if ev.has("creme"):
		hud.creme(5.0)
		hud.message("", "TARTE DE %s !" % ev["creme"], 1.2)
		audio.play_ui("k_tarte", 0.0)
	if ev.has("alerte"):
		hud.message("MÉTÉORE !", "Freine ou accélère pour l'éviter", 1.8)
		rumble(0.4, 0.5)
	if ev.has("siffle"):
		audio.play_at("k_meteore", ev["siffle"], 2.0)
	if ev.has("impact"):
		audio.play_at("k_boum", ev["impact"], 5.0)
		Fx.explosion(_effets, ev["impact"], 2.2, Color(1.0, 0.55, 0.2))
		if pos.distance_to(ev["impact"]) < 45.0:
			_shake = maxf(_shake, 0.8)
			rumble(0.8, 0.4)
	if ev.has("nuage"):
		audio.play_ui("k_nuage", -2.0)
		if not ev.has("use"):
			hud.message("", "%s lance un NUAGE GRONDEUR !" % ev["nuage"], 1.3)
	if ev.has("pare"):
		hud.message("", "COUP PARÉ !", 0.9)
		audio.play_ui("k_pop", -2.0)
	if ev.has("touche"):
		if ev["touche"] != "" and k.moi["vrille"] > 0.0:
			hud.message("", "TOUCHÉ PAR " + ev["touche"] + " !", 1.2)
		if k.moi["vrille"] > 0.0:
			audio.play_ui("k_touche", -2.0)
			_shake = maxf(_shake, 0.7)
		rumble(1.0, 0.4)
	if ev.has("bravo"):
		hud.message("", ev["bravo"] + " touché !", 1.0)
		k.monde.joie = maxf(k.monde.joie, 0.8)
	for c in ev.get("cris", []):
		var son := "k_%s_%d" % [c[0], c[1]]
		audio.play_at(son, c[2], 0.0 if c[1] != pil else -3.0, 1.0, 1.2)
	for p in ev.get("boum", []):
		Fx.sparks(_effets, p, Color(3, 2.4, 1.0))
		if p.distance_to(pos) > 3.0:
			audio.play_at("k_touche", p, -4.0, 1.0, 0.1)
	if ev.has("tour"):
		var dernier: bool = ev["tour"] == k.tours
		hud.message("DERNIER TOUR !" if dernier else "TOUR %d / %d" % [ev["tour"], k.tours], "Tour en " + Piste.fmt_time(k.lap_times[-1]), 1.8)
		audio.play_ui("k_tour", -4.0)
		audio.play_ui("k_acclame", -10.0)
		k.monde.joie = 1.0
		if dernier:
			# La musique s'emballe : plus vite et un peu plus haut jusqu'à l'arrivée.
			audio.allure(1.1)
	if ev.has("fin"):
		var p: int = ev["fin"]
		kart_arrivee = k.classement().map(func(q): return q["p"])
		if kart_manche >= 0:
			kart_manches.resize(kart_manche)
			kart_manches.append(kart_arrivee)
		var bilan := "Temps " + Piste.fmt_time(k.finish_time)
		if k.mode == "bagarre" or k.mode == "elimination":
			bilan = "DERNIER EN PISTE, BRAVO !" if p == 1 else "Éliminé après " + Piste.fmt_time(k.finish_time)
		hud.message("TERMINÉ !" if k.mode == "chrono" else Piste.texte_place(p) + " !", bilan, 3.0)
		audio.allure(1.0)
		audio.duck(12.0, 4.0)
		audio.play_ui("k_gagne" if p <= 3 else "k_perdu", 0.0)
		audio.play_ui("k_acclame", -4.0)
		k.monde.joie = 1.0
		menus.nouveau_record = menus.ranger_course(k)
		_menu_dans(3.5, "arrivee")


# ------------------------------------------------------------------ captures
func _capture_fin() -> void:
	menus.kart_coupe = KartPistes.coupe_de(maxi(_cap_kart, 0))
	var pistes: Array = KartPistes.COUPES[menus.kart_coupe]["pistes"]
	_demarrer(pistes[-1], pistes.size() - 1)
	kart_arrivee = range(Karts.PILOTES.size())
	for i in pistes.size():
		kart_manches.append(kart_arrivee)
	race.phase = "finished"
	race.place = 1
	if _cap_menu == "podium":
		podium()
	else:
		menus.open("arrivee")


func _maj_capture(delta: float) -> void:
	if capture_dir == "" or _cap_i >= _cap_temps.size():
		return
	_cap_t += delta
	if _cap_t < _cap_temps[_cap_i]:
		return
	_cap_i += 1
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(capture_dir)
	get_viewport().get_texture().get_image().save_png(capture_dir.path_join("%s_%d.png" % [_cap_nom, _cap_i]))
	if _cap_i >= _cap_temps.size():
		get_tree().quit()
