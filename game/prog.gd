class_name Prog
# Levels, achievements and what is kept when the game is closed.
static func earn(k: String) -> void:
	if k in G.prog.ach: return
	G.prog.ach.append(k)
	if G.b and G.b.hud: G.b.hud.trophy(Data.ACH[k][0], Data.ACH[k][1])
	G.save_all()
static func xp(s: Soldier, n: int) -> void:
	var l0 := G.level(G.prog.xp)
	G.prog.xp += n
	var d: Dictionary = G.prog.hero if s.hero != "" else G.prog.cls
	var k := s.hero if s.hero != "" else s.cls
	if s.veh: G.prog.veh += n
	else:
		var c0 := G.level(d.get(k, 0))
		d[k] = d.get(k, 0) + n
		if G.level(d[k]) > c0 and G.b.hud: G.b.hud.trophy("%s level %d" % [Data.HEROES[k].n if s.hero != "" else Data.CLASSES[k].n, G.level(d[k])], "New things may be open now")
	if G.level(G.prog.xp) > l0:
		if G.b.hud: G.b.hud.trophy("Level %d" % G.level(G.prog.xp), "You rise in rank")
		if G.level(G.prog.xp) >= 10: earn("lv10")
static func killed(s: Soldier, head: bool) -> void:
	G.prog.kills += 1
	G.prog.best = maxi(G.prog.best, G.b.me.streak)
	if head: G.prog.heads += 1
	earn("first")
	if G.prog.kills >= 50: earn("k50")
	if G.prog.kills >= 500: earn("k500")
	if G.prog.heads >= 25: earn("head25")
	if s.hero != "":
		G.prog.hkills += 1
		if G.prog.hkills >= 10: earn("hero10")
static func finished(b: Battle) -> void:
	if b.me == null: return
	G.prog.played += 1
	var maps: Array = G.prog.get("maps", [])
	if not b.rules.ground_map in maps: maps.append(b.rules.ground_map)
	G.prog["maps"] = maps
	if maps.size() >= 10: earn("all")
	if b.won == b.my_side:
		G.prog.wins += 1
		earn("win1")
		if G.prog.wins >= 10: earn("win10")
		xp(b.me, 500)
		var i := int(b.cfg.get("mission", -1))
		if i >= 0:
			G.prog.camp = maxi(G.prog.camp, i + 1)
			if i == Data.CAMP.size() - 1: earn("camp")
	else: xp(b.me, 200)
	G.save_all()
