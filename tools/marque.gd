extends SceneTree
## Fabrique les images de la marque : logo, icônes (Windows, Android, Quest) et écran de démarrage. Voir marque.py.

const D := "res://assets/marque/"


func _svg(nom: String, echelle: float) -> Image:
	var i := Image.new()
	i.load_svg_from_string(FileAccess.get_file_as_string(D + nom + ".svg"), echelle)
	return i


func _initialize() -> void:
	_faire.call_deferred()


func _ecrire(i: Image, nom: String, t: int) -> void:
	var c: Image = i.duplicate()
	c.resize(t, t, Image.INTERPOLATE_LANCZOS)
	c.save_png(ProjectSettings.globalize_path(D + nom))


## Pose devant sur fond (mêmes couleurs, transparence comprise).
func _poser(fond: Image, devant: Image, ou: Vector2i) -> void:
	devant.convert(Image.FORMAT_RGBA8)
	fond.convert(Image.FORMAT_RGBA8)
	fond.blend_rect(devant, Rect2i(Vector2i.ZERO, devant.get_size()), ou)


func _faire() -> void:
	var logo := _svg("logo", 1.5)
	logo.save_png(ProjectSettings.globalize_path(D + "logo.png"))
	var vp := SubViewport.new()
	vp.size = Vector2i(2048, 2048)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 30.0
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("DCE6FF")
	e.ambient_light_energy = 0.65
	cam.environment = e
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(-2.7, 2.3, -5.4), Vector3(0, 0.83, -0.12))
	cam.make_current()
	var l := DirectionalLight3D.new()
	l.light_energy = 1.15
	l.shadow_enabled = true
	vp.add_child(l)
	l.look_at_from_position(Vector3(-3, 6, -4), Vector3.ZERO)
	var n := Node3D.new()
	vp.add_child(n)
	var m := Jouet.kart(n, Karts.PILOTES[0], 1)
	for i in 2:
		m["roues"][i].rotation.y = 0.35
	m["pilote"].rotation.y = 0.2
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var kart := vp.get_texture().get_image()
	kart.convert(Image.FORMAT_RGBA8)
	kart = kart.get_region(kart.get_used_rect())
	# Contour épais, façon autocollant.
	kart.resize(900, int(900.0 * kart.get_height() / kart.get_width()), Image.INTERPOLATE_LANCZOS)
	var g := Image.create(kart.get_width() + 60, kart.get_height() + 60, false, Image.FORMAT_RGBA8)
	var ombre := Image.create(kart.get_width(), kart.get_height(), false, Image.FORMAT_RGBA8)
	ombre.fill(Color("2B2350"))
	for i in 40:
		var a := TAU * i / 40.0
		g.blend_rect_mask(ombre, kart, Rect2i(Vector2i.ZERO, kart.get_size()), Vector2i(30, 30) + Vector2i(roundi(cos(a) * 17.0), roundi(sin(a) * 17.0)))
	_poser(g, kart, Vector2i(30, 30))
	var icone := _svg("fond", 1.0)
	_poser(icone, _svg("cadre", 1.0), Vector2i.ZERO)
	_poser(icone, g, Vector2i(512 - g.get_width() / 2, 540 - g.get_height() / 2))
	_ecrire(icone, "icone.png", 512)
	_ecrire(icone, "android_192.png", 192)
	for t in [256, 128, 64, 48, 32, 16]:
		_ecrire(icone, "ico_%d.png" % t, t)
	# Icône adaptative d'Android : le sujet reste dans le cercle central.
	_ecrire(_svg("fond_plein", 1.0), "android_fond.png", 432)
	var av := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
	var petit: Image = g.duplicate()
	petit.resize(620, int(620.0 * g.get_height() / g.get_width()), Image.INTERPOLATE_LANCZOS)
	_poser(av, petit, Vector2i(512 - petit.get_width() / 2, 520 - petit.get_height() / 2))
	_ecrire(av, "android_devant.png", 432)
	var dem := Image.create(1920, 1080, false, Image.FORMAT_RGBA8)
	dem.fill(Color("149FB5"))
	var lg := _svg("logo", 1.1)
	_poser(dem, lg, Vector2i(960 - lg.get_width() / 2, 540 - lg.get_height() / 2))
	dem.save_png(ProjectSettings.globalize_path(D + "demarrage.png"))
	quit()
