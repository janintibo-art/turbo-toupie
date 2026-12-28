class_name Hud
extends CanvasLayer
## Tout ce qui s'affiche par-dessus le jeu : tableau de bord de la course, messages et menus.
## En VR, ce calque est dessiné dans une texture posée sur un panneau devant le joueur.

signal menu_clicked(index: int)
signal menu_hovered(index: int)

const ENCRE := Color("2B2350")
const CREME := Color("FFF6E3")
const JAUNE := Color("FFD23F")
const ORANGE := Color("FF7A3D")
const TURQUOISE := Color("2FC4C0")
const ROSE := Color("FF5A8F")

var vr_mode := false
var _root: Control
## La partie de l'écran de ce joueur (tout l'écran quand on est seul).
var _cadre: Control
var _titre: Label
var _sous: Label
var _msg_t := 0.0
var _voile: ColorRect

var _course: Control
var _place: Label
var _sur: Label
var _tour: Label
var _temps: Label
var _record: Label
var _vitesse: Label
var _jauge_nom: Label
var _jauge: ProgressBar
var _objet: Label
var _case: Panel
var _case_mesh: MeshInstance3D
var _case_vue: SubViewport
var _creme: Control
var _creme_t := 0.0
var _carte: Control
var _coeurs: Control
var _nb_coeurs := Vector2i(-1, -1)
var _epaule: ProgressBar
var _epaule_nom: Label
var _spe: ProgressBar
var _spe_nom: Label
var _carte_ligne := PackedVector2Array()
var _carte_t := Transform2D()
var _carte_karts: Array = []

var _menu: PanelContainer
var _logo: TextureRect
var _menu_titre: Label
var _menu_entete: Label
var _menu_liste: VBoxContainer
var _menu_table: GridContainer
var _menu_desc: Label
var _menu_aide: Label
var _lignes: Array[Button] = []
var _st_ligne: StyleBoxFlat
var _st_choix: StyleBoxFlat
var _st_panneau: StyleBoxFlat
var _st_vide: StyleBoxEmpty


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var police := FontVariation.new()
	police.base_font = ThemeDB.fallback_font
	police.variation_embolden = 1.1
	var th := Theme.new()
	th.default_font = police
	_root.theme = th
	add_child(_root)
	_cadre = Control.new()
	_cadre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_cadre)
	_faire_course()
	_titre = _texte(_cadre, 120, JAUNE, 26)
	_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ancre(_titre, Vector4(0, 0.5, 1, 0.5), Vector4(0, -330, 0, -170))
	_sous = _texte(_cadre, 44, Color.WHITE, 14)
	_sous.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ancre(_sous, Vector4(0, 0.5, 1, 0.5), Vector4(0, -160, 0, 100))
	_faire_menu()
	_voile = ColorRect.new()
	_voile.color = ENCRE
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile.visible = false
	_root.add_child(_voile)
	var c := _texte(_voile, 64, JAUNE, 0)
	c.text = "EN PISTE..."
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.set_anchors_preset(Control.PRESET_FULL_RECT)


## Écran partagé : ce tableau de bord n'occupe que la bande i sur n, dessiné plus petit.
func cadrer(i: int, n: int) -> void:
	if n <= 1:
		_cadre.scale = Vector2.ONE
		_cadre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return
	var t := _root.size
	_cadre.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_cadre.scale = Vector2.ONE * 0.62
	_cadre.position = Vector2(0, t.y * i / n)
	_cadre.size = Vector2(t.x, t.y / n) / 0.62


## Écran plein pendant que le circuit se construit.
func voile(on: bool) -> void:
	_voile.visible = on


# ------------------------------------------------------------------ course
func _faire_course() -> void:
	_course = Control.new()
	_course.set_anchors_preset(Control.PRESET_FULL_RECT)
	_course.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_course.visible = false
	_cadre.add_child(_course)
	_creme = Control.new()
	_creme.set_anchors_preset(Control.PRESET_FULL_RECT)
	_creme.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_creme.visible = false
	_creme.draw.connect(_dessine_creme)
	_course.add_child(_creme)
	_place = _texte(_course, 132, Color.WHITE, 26)
	_place.position = Vector2(40, 0)
	_sur = _texte(_course, 40, CREME, 12)
	_sur.position = Vector2(48, 158)
	_tour = _texte(_course, 48, Color.WHITE, 14)
	_temps = _texte(_course, 42, JAUNE, 12)
	_record = _texte(_course, 26, CREME, 9)
	var y := 22.0
	for l in [[_tour, 62.0], [_temps, 54.0], [_record, 36.0]]:
		_ancre(l[0], Vector4(1, 0, 1, 0), Vector4(-760, y, -40, y + l[1]))
		l[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		y += l[1]
	var bas := VBoxContainer.new()
	_ancre(bas, Vector4(0, 1, 0, 1), Vector4(40, -232, 560, -34))
	bas.add_theme_constant_override("separation", 6)
	_course.add_child(bas)
	_vitesse = _texte(bas, 58, Color.WHITE, 14)
	_jauge_nom = _texte(bas, 24, Color.WHITE, 9)
	_jauge = ProgressBar.new()
	_jauge.custom_minimum_size = Vector2(500, 26)
	_jauge.show_percentage = false
	_jauge.add_theme_stylebox_override("background", _boite(Color(ENCRE, 0.75), CREME, 4, 13))
	_jauge.add_theme_stylebox_override("fill", _boite(TURQUOISE, CREME, 4, 13))
	bas.add_child(_jauge)
	_epaule_nom = _texte(bas, 20, Color.WHITE, 8)
	_epaule = ProgressBar.new()
	_epaule.custom_minimum_size = Vector2(260, 16)
	_epaule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_epaule.show_percentage = false
	_epaule.add_theme_stylebox_override("background", _boite(Color(ENCRE, 0.75), CREME, 3, 8))
	_epaule.add_theme_stylebox_override("fill", _boite(ORANGE, CREME, 3, 8))
	bas.add_child(_epaule)
	# Coup spécial, en bas à droite.
	var spe := VBoxContainer.new()
	_ancre(spe, Vector4(1, 1, 1, 1), Vector4(-540, -110, -40, -34))
	spe.add_theme_constant_override("separation", 6)
	_course.add_child(spe)
	_spe_nom = _texte(spe, 28, Color.WHITE, 10)
	_spe_nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_spe = ProgressBar.new()
	_spe.custom_minimum_size = Vector2(420, 28)
	_spe.size_flags_horizontal = Control.SIZE_SHRINK_END
	_spe.show_percentage = false
	_spe.add_theme_stylebox_override("background", _boite(Color(ENCRE, 0.75), CREME, 4, 14))
	_spe.add_theme_stylebox_override("fill", _boite(ROSE, CREME, 4, 14))
	spe.add_child(_spe)
	_coeurs = Control.new()
	_coeurs.position = Vector2(48, 218)
	_coeurs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coeurs.draw.connect(_dessine_coeurs)
	_course.add_child(_coeurs)
	_objet = _texte(_course, 38, Color.WHITE, 12)
	_ancre(_objet, Vector4(0.5, 0, 0.5, 0), Vector4(-600, 184, 600, 236))
	_objet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_faire_case()
	_carte = Control.new()
	_ancre(_carte, Vector4(1, 0, 1, 0), Vector4(-300, 200, -40, 460))
	_carte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carte.draw.connect(_dessine_carte)
	_course.add_child(_carte)


## Case de l'objet tenu : il tourne en 3D dans sa propre petite scène.
func _faire_case() -> void:
	_case = Panel.new()
	_ancre(_case, Vector4(0.5, 0, 0.5, 0), Vector4(-82, 14, 82, 178))
	_case.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_case.add_theme_stylebox_override("panel", _boite(Color(ENCRE, 0.6), Color.WHITE, 6, 38))
	_case.visible = false
	_course.add_child(_case)
	_case_vue = SubViewport.new()
	_case_vue.size = Vector2i(224, 224)
	_case_vue.own_world_3d = true
	_case_vue.transparent_bg = true
	_case_vue.msaa_3d = Viewport.MSAA_4X
	_case_vue.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_case.add_child(_case_vue)
	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.position = Vector3(0, 0.75, 3.3)
	cam.rotation.x = -0.21
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.9, 1.0)
	e.ambient_light_energy = 0.55
	cam.environment = e
	_case_vue.add_child(cam)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.8, 0.6, 0)
	l.light_energy = 1.1
	_case_vue.add_child(l)
	_case_mesh = MeshInstance3D.new()
	_case_mesh.material_override = Jouet.mat()
	_case_vue.add_child(_case_mesh)
	var img := TextureRect.new()
	img.set_anchors_preset(Control.PRESET_FULL_RECT)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.texture = _case_vue.get_texture()
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_case.add_child(img)


## Tarte reçue : de la crème sur l'écran, qui glisse et s'efface.
func creme(duree: float) -> void:
	_creme_t = duree
	_creme.visible = true


func _dessine_creme() -> void:
	var t := _creme.size
	var u := 5.0 - _creme_t
	var a := clampf(_creme_t / 1.2, 0.0, 1.0) * (0.85 if not vr_mode else 0.6)
	var r := RandomNumberGenerator.new()
	for passe in 2:
		r.seed = 4
		for i in 8:
			# Le milieu bas reste dégagé : on devine toujours la route.
			var cx := r.randf_range(0.08, 0.92)
			var cy := r.randf_range(0.06, 0.42) if absf(cx - 0.5) < 0.22 else r.randf_range(0.08, 0.8)
			var ray := r.randf_range(0.04, 0.075) * t.x
			var p := Vector2(cx * t.x, cy * t.y + u * u * r.randf_range(2.0, 7.0))
			var c := Color(1.0, 0.93, 0.84, a) if passe == 0 else Color(1.0, 0.985, 0.95, a)
			var e := 1.0 if passe == 0 else 0.82
			_creme.draw_circle(p, ray * e, c)
			for j in 6:
				var an := TAU * j / 6.0 + i
				_creme.draw_circle(p + Vector2(cos(an), sin(an)) * ray * 0.85, ray * r.randf_range(0.3, 0.5) * e, c)


## Affiche le tableau de bord avec le plan du circuit ; un plan vide le range.
func montrer_course(plan: PackedVector3Array, ferme := true) -> void:
	_course.visible = not plan.is_empty()
	_case.visible = false
	_creme.visible = false
	_creme_t = 0.0
	if plan.is_empty():
		return
	var r := Rect2(plan[0].x, plan[0].z, 0, 0)
	for p in plan:
		r = r.expand(Vector2(p.x, p.z))
	var e := 250.0 / maxf(r.size.x, r.size.y)
	_carte_t = Transform2D(0.0, Vector2(e, e), 0.0, Vector2(255, 5) - Vector2(r.end.x, r.position.y) * e)
	_carte_ligne.clear()
	for i in range(0, plan.size(), 4):
		_carte_ligne.append(_carte_t * Vector2(plan[i].x, plan[i].z))
	if ferme:
		_carte_ligne.append(_carte_ligne[0])


func _dessine_coeurs() -> void:
	for i in _nb_coeurs.y:
		for passe in 2:
			var p := PackedVector2Array()
			for j in 28:
				var a := TAU * j / 28.0
				p.append(Vector2(26 + i * 60, 26) + Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * (1.75 if passe == 0 else 1.35))
			_coeurs.draw_colored_polygon(p, CREME if passe == 0 else (Color("FF3B5C") if i < _nb_coeurs.x else ENCRE))


func _dessine_carte() -> void:
	if _carte_ligne.size() < 3:
		return
	_carte.draw_polyline(_carte_ligne, Color(ENCRE, 0.85), 16.0, true)
	_carte.draw_polyline(_carte_ligne, CREME, 8.0, true)
	for k in _carte_karts:
		var p: Vector2 = _carte_t * k[0]
		_carte.draw_circle(p, 13.0 if k[2] else 9.0, Color.WHITE if k[2] else ENCRE)
		_carte.draw_circle(p, 9.5 if k[2] else 6.5, k[1])


func maj_course(t: Dictionary) -> void:
	_place.text = Piste.texte_place(t["place"]).to_lower()
	_place.modulate = JAUNE if t["place"] == 1 else Color.WHITE
	_sur.text = "sur %d" % t["total"]
	_tour.text = t["titre"]
	_temps.text = "0:00.00" if t["attente"] else Piste.fmt_time(t["temps"])
	_record.text = t["info"]
	_place.visible = t["total"] > 1
	_sur.visible = t["total"] > 1
	_coeurs.visible = t["coeurs_max"] > 0
	_spe.visible = t["special"] >= 0.0
	_spe_nom.visible = _spe.visible
	_spe.value = t["special"]
	_spe_nom.text = t["special_nom"]
	_spe_nom.modulate = JAUNE if t["special"] >= 100.0 and fmod(Time.get_ticks_msec() * 0.001, 0.5) < 0.35 else CREME
	if _nb_coeurs != Vector2i(t["coeurs"], t["coeurs_max"]):
		_nb_coeurs = Vector2i(t["coeurs"], t["coeurs_max"])
		_coeurs.queue_redraw()
	_epaule.value = t["epaule"] * 100.0
	_epaule_nom.text = "COUP D'ÉPAULE" + (" PRÊT" if t["epaule"] >= 1.0 else "")
	_epaule_nom.modulate = ORANGE.lightened(0.3) if t["epaule"] >= 1.0 else Color(1, 1, 1, 0.6)
	_vitesse.text = "%d km/h" % t["kmh"]
	_jauge.value = t["charge"]
	_jauge_nom.text = t["jauge"]
	_jauge_nom.modulate = t["jauge_c"]
	_objet.text = t["objet"]
	_objet.modulate = t["objet_c"]
	var m: Mesh = t["mesh"]
	_case.visible = m != null
	if m != null:
		_case_mesh.mesh = m
		_case_mesh.rotation = Vector3(0.12, Time.get_ticks_msec() * 0.0022, 0)
		_case_mesh.scale = Vector3.ONE * (2.05 / maxf(m.get_aabb().size.length(), 0.1))
		_case_mesh.position = -(_case_mesh.basis * m.get_aabb().get_center())
		(_case.get_theme_stylebox("panel") as StyleBoxFlat).border_color = t["objet_c"]
	if _creme_t > 0.0:
		_creme_t -= get_process_delta_time()
		_creme.visible = _creme_t > 0.0
		_creme.queue_redraw()
	_carte_karts = t["carte"]
	_carte.queue_redraw()


func message(titre: String, sous: String = "", duree: float = 2.5) -> void:
	_titre.text = titre
	_sous.text = sous
	_titre.modulate.a = 1.0
	_sous.modulate.a = 1.0
	_msg_t = duree


func _process(delta: float) -> void:
	if _msg_t > 0.0:
		_msg_t -= delta
		if _msg_t < 0.5:
			_titre.modulate.a = maxf(0.0, _msg_t / 0.5)
			_sous.modulate.a = _titre.modulate.a


# ------------------------------------------------------------------ menus
func _faire_menu() -> void:
	_logo = TextureRect.new()
	_logo.texture = load("res://assets/marque/logo.png")
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ancre(_logo, Vector4(0, 0, 0, 0), Vector4(50, 14, 890, 448))
	_logo.visible = false
	_root.add_child(_logo)
	_menu = PanelContainer.new()
	_st_panneau = _boite(Color(ENCRE, 0.88), JAUNE, 6, 36)
	_st_panneau.set_content_margin_all(30)
	_st_vide = StyleBoxEmpty.new()
	_menu.visible = false
	_root.add_child(_menu)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_menu.add_child(col)
	_menu_titre = _texte(col, 56, JAUNE, 16)
	_menu_entete = _texte(col, 28, CREME, 10)
	_menu_table = GridContainer.new()
	_menu_table.columns = 2
	_menu_table.add_theme_constant_override("h_separation", 40)
	_menu_table.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_menu_table)
	_menu_liste = VBoxContainer.new()
	_menu_liste.add_theme_constant_override("separation", 9)
	col.add_child(_menu_liste)
	_menu_desc = _texte(col, 25, CREME, 9)
	_menu_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_aide = _texte(_root, 22, CREME, 9)
	_menu_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ancre(_menu_aide, Vector4(0, 1, 1, 1), Vector4(0, -46, 0, -10))
	_menu_aide.visible = false
	_st_ligne = _boite(CREME, ENCRE, 5, 30)
	_st_choix = _boite(JAUNE, ENCRE, 6, 30)
	_st_choix.shadow_color = Color(ENCRE, 0.45)
	_st_choix.shadow_size = 1
	_st_choix.shadow_offset = Vector2(0, 7)


## disposition : "accueil" (grand logo, liste à gauche), "cote" (liste à gauche, le pilote reste visible), "podium" ou "centre" (panneau).
func ouvrir_menu(titre: String, aide: String, disposition: String) -> void:
	_menu_titre.text = titre
	_menu_titre.visible = titre != ""
	_menu_aide.text = aide
	_menu_aide.add_theme_font_size_override("font_size", 30 if vr_mode else 22)
	_menu_aide.visible = true
	_logo.visible = disposition == "accueil"
	var centre := disposition == "centre"
	_menu.add_theme_stylebox_override("panel", _st_vide if disposition == "accueil" else _st_panneau)
	for l in [_menu_titre, _menu_entete, _menu_desc]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if centre:
		_menu.custom_minimum_size = Vector2(1120, 0)
		_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
		_ancre(_menu, Vector4(0.5, 0.5, 0.5, 0.5), Vector4.ZERO)
	elif disposition in ["cote", "podium"]:
		_menu.custom_minimum_size = Vector2(960, 0)
		_menu.grow_horizontal = Control.GROW_DIRECTION_END
		_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
		_ancre(_menu, Vector4(0, 0.5, 0, 0.5), Vector4(60, -20, 60, -20))
	else:
		_menu.custom_minimum_size = Vector2(640, 0)
		_menu.grow_horizontal = Control.GROW_DIRECTION_END
		_menu.grow_vertical = Control.GROW_DIRECTION_END
		_ancre(_menu, Vector4(0, 0, 0, 0), Vector4(150, 462, 150, 462))
	# Dans le casque, le menu est droit devant ; le décor est tourné pour rester visible à côté (jeu.gd, VR_COTE).
	# Le podium, lui, reste en face, avec son classement sur le côté.
	if vr_mode and disposition in ["cote", "accueil"]:
		_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_menu.anchor_left = 0.5
		_menu.anchor_right = 0.5
		_menu.offset_left = 0
		_menu.offset_right = 0
		_ancre(_logo, Vector4(0.5, 0, 0.5, 0), Vector4(-420, 14, 420, 448))
	_menu_desc.custom_minimum_size = Vector2(_menu.custom_minimum_size.x - 72, 0)
	_menu.visible = true
	_course.modulate.a = 0.0
	message("", "", 0.01)


func fermer_menu() -> void:
	_menu.visible = false
	_logo.visible = false
	_menu_aide.visible = false
	_course.modulate.a = 1.0


## lignes : [{nom, milieu, droite}] ; table : [[texte, couleur, moi]] pour les classements.
func remplir_menu(lignes: Array, choix: int, entete: String, desc: String, table: Array) -> void:
	_menu_entete.text = entete
	_menu_entete.visible = entete != ""
	_menu_desc.text = desc
	_menu_desc.visible = desc != ""
	_menu_table.visible = not table.is_empty()
	for c in _menu_table.get_children():
		_menu_table.remove_child(c)
		c.queue_free()
	# Deux colonnes lues de haut en bas.
	var moitie := ceili(table.size() / 2.0)
	for i in table.size():
		var t: Array = table[(i / 2) + (moitie if i % 2 == 1 else 0)]
		var l := _texte(_menu_table, 30, t[1], 11)
		l.text = t[0]
		l.custom_minimum_size = Vector2(440, 0)
		if t[2]:
			l.add_theme_font_size_override("font_size", 34)
	while _lignes.size() < lignes.size():
		_ajouter_ligne()
	# Plus il y a de lignes, plus elles sont fines : tout tient à l'écran.
	var nb := lignes.size()
	var haut := 62 if nb <= 7 else (54 if nb <= 9 else (49 if nb <= 11 else 44))
	_menu_liste.add_theme_constant_override("separation", 9 if nb <= 7 else 6)
	for i in _lignes.size():
		var b := _lignes[i]
		b.custom_minimum_size.y = haut
		b.visible = i < lignes.size()
		if not b.visible:
			continue
		var h := b.get_child(0)
		(h.get_child(0) as Label).text = lignes[i]["nom"]
		(h.get_child(1) as Label).text = lignes[i]["milieu"]
		(h.get_child(2) as Label).text = lignes[i]["droite"]
		for c in 3:
			(h.get_child(c) as Label).visible = c == 0 or (h.get_child(c) as Label).text != ""
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, _st_choix if i == choix else _st_ligne)
	_menu.reset_size()


func _ajouter_ligne() -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 62)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 30
	h.offset_right = -30
	h.add_theme_constant_override("separation", 24)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	for c in [[32, ENCRE], [22, Color("7A6FA8")], [28, Color("C4410F")]]:
		var l := _texte(h, c[0], c[1], 0)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	(h.get_child(0) as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var idx := _lignes.size()
	b.pressed.connect(func(): menu_clicked.emit(idx))
	b.mouse_entered.connect(func(): menu_hovered.emit(idx))
	_menu_liste.add_child(b)
	_lignes.append(b)


# ------------------------------------------------------------------ outils
## Ancre un contrôle : ancres et marges = (gauche, haut, droite, bas).
func _ancre(c: Control, a: Vector4, m: Vector4) -> void:
	c.anchor_left = a.x
	c.anchor_top = a.y
	c.anchor_right = a.z
	c.anchor_bottom = a.w
	c.offset_left = m.x
	c.offset_top = m.y
	c.offset_right = m.z
	c.offset_bottom = m.w


func _texte(parent: Control, taille: int, c: Color, contour: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", ENCRE)
	l.add_theme_constant_override("outline_size", contour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _boite(fond: Color, bord: Color, epais: int, rond: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(epais)
	s.set_corner_radius_all(rond)
	return s
