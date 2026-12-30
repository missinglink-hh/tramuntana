extends Node
# Klickt die Rundfahrt wie ein Mensch durch. Nur im Teststand, nie in spiel/.
var start := Time.get_ticks_msec()
var naechstes := 4.0
var bild := 8.0
var nr := 0
var fps := []
var ziel := ""
var alt: Object
var seit := 0.0
var hand := 0.0
var grenze := 280.0
var hundzahl := 0
var takt := 8.0
var schnell := 6.0
var dauer := -9999.0
var bilder := 0
var hundzeit := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	ziel = a[a.find("--ausgabe") + 1]
	for x in a:
		if x == "--echtzeit":
			schnell = 1.0
			dauer = 0.0
		if x.begins_with("--takt="): takt = float(x.get_slice("=", 1))
		if x.begins_with("--bis="): grenze = float(x.get_slice("=", 1))

func _process(_d: float) -> void:
	var t := (Time.get_ticks_msec() - start) / 1000.0
	namen()
	var lauf := faehrt()
	Engine.time_scale = schnell if lauf else 1.0
	if lauf and seit < 0.0:
		dauer += _d / Engine.time_scale
		bilder += 1
		if dauer > 45.0:
			print("MITTEL %.1f Bilder/s" % (bilder / dauer))
			get_tree().quit()
	if lauf: steuern()
	if t > bild:
		bild = t + takt
		nr += 1
		var s := get_tree().current_scene
		print("T %.0f Szene %s faehrt %s fps %.0f" % [t, s.scene_file_path if s else "-", lauf, Engine.get_frames_per_second()])
		get_viewport().get_texture().get_image().save_jpg(ziel + "/d%02d.jpg" % nr, 0.85)
	if t > naechstes:
		naechstes = t + 5.0
		if not lauf: druecken()
	if t > grenze: get_tree().quit()
	hundebild()

func faehrt() -> bool:
	if get_tree().paused: return false
	for n in get_tree().root.find_children("Rennen", "", true, false):
		return true
	return false

func schreiben() -> bool:
	var l = get_tree().root.find_children("Rundfahrt", "", true, false)
	if l.is_empty() or not l[0].menue.tippt or l[0].menue.eingetippt != "": return false
	for c in "Jörg":
		var e := InputEventKey.new()
		e.unicode = c.unicode_at(0)
		e.keycode = KEY_J
		e.pressed = true
		Input.parse_input_event(e)
	return true

func druecken() -> void:
	if schreiben(): return
	for an in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ENTER
		e.physical_keycode = KEY_ENTER
		e.pressed = an
		Input.parse_input_event(e)

func steuern() -> void:
	var l = get_tree().root.find_children("Rennen", "", true, false)[0]
	if l.rennen != alt:
		alt = l.rennen
		seit = 0.0
		taste(KEY_W, true)
	if l.rennen.takt <= 0 or seit < 0.0: return
	seit += get_process_delta_time()
	if seit > 9.0:
		print("Taste W allein: %.0f m, %.1f km/h" % [l.rennen.feld[0].weg, l.fahrt.tempo * 3.6])
		taste(KEY_W, false)
		l.rennen.umschalten(0, true)
		l.profilkarte.offen = true
		seit = -1.0

func taste(k: int, an: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = an
	Input.parse_input_event(e)

func hundebild() -> void:
	var l = get_tree().root.find_children("Rennen", "", true, false)
	if l.is_empty() or not ("jagd" in l[0].rennen) or not l[0].rennen.jagd: return
	var j = l[0].rennen.jagd
	hundzeit -= get_process_delta_time() / Engine.time_scale
	if j.phase >= 1 and j.phase <= 5 and hundzahl < 12 and hundzeit <= 0.0:
		hundzeit = 0.7
		hundzahl += 1
		print("Hund Phase %d bei %.0f m, Ziel Fahrer %d, ich bei %.0f m" % [j.phase, j.m, j.ziel, l[0].fahrt.meter])
		get_viewport().get_texture().get_image().save_jpg(ziel + "/h%02d.jpg" % hundzahl, 0.88)

var benannt := false
func namen() -> void:
	if benannt: return
	for n in get_tree().root.find_children("*", "", true, false):
		if "stand" in n and n.stand is Object and n.stand.has_method("benennen"):
			n.stand.benennen("Serra")
			benannt = true
