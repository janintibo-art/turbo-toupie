extends SceneTree
## Essai automatique : joue un Grand Prix entier par les menus, du choix de la coupe au podium.
## godot --headless --fixed-fps 60 --path . --script tools/essai.gd -- --capture=x --coupe=0 [--vr-sim]

func _initialize() -> void:
	_jouer.call_deferred()


func _attendre(j: Node, id: String, max_s: float) -> bool:
	for i in int(max_s * 60.0):
		await process_frame
		if j.menus.current == id:
			return true
	printerr("ESSAI ÉCHOUÉ : menu « %s » attendu, « %s » affiché" % [id, j.menus.current])
	return false


func _jouer() -> void:
	var coupe := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--coupe="):
			coupe = int(a.get_slice("=", 1))
	var j: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(j)
	j._cap_i = 99
	await process_frame
	for id in ["pilote", "options", "aide", "circuits"]:
		j.menus.open(id)
		for i in j.menus._lignes().size():
			j.menus.move(1)
			await process_frame
		j.menus.back()
	j.menus.open("coupes", coupe)
	j.menus.activate(0)
	var n: int = KartPistes.COUPES[coupe]["pistes"].size()
	for m in n:
		for i in 300:
			await process_frame
		j.pause()
		if j.menus.current != "pause" or not paused:
			printerr("ESSAI ÉCHOUÉ : pause")
		j.menus.open("options")
		j.menus.back()
		await process_frame
		j.menus.activate(0) if j.menus.sel == 0 else j.resume()
		if not await _attendre(j, "arrivee", 400.0):
			quit(1)
			return
		print("%s : %s, %s, tours %s" % [j.race.def["name"], Piste.texte_place(j.race.place), Piste.fmt_time(j.race.finish_time), j.race.lap_times.map(Piste.fmt_time)])
		j.menus.activate(0)
	if not await _attendre(j, "podium", 20.0):
		quit(1)
		return
	print("podium : ", j.general().map(func(p): return Karts.PILOTES[p]["nom"]), " ", j.points())
	j.menus.click(2)
	for i in 120:
		await process_frame
	print("ESSAI RÉUSSI, retour au menu : ", j.menus.current)
	quit(0 if j.menus.current == "accueil" else 1)
