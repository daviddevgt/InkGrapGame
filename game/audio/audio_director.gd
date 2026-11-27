class_name AudioDirector
extends Node
## Todo lo que suena: mezcla, efectos, música y ambiente. No conoce las reglas del juego.
##
##   event(nombre, {variante, volumen, tono})  un efecto del catálogo
##   loop(nombre, volumen, tono)               un bucle continuo (0 lo apaga)
##   music(pista) / layers({capa: volumen})    música y su mezcla adaptativa
##   stinger(nombre)                           remate musical
##   ambience(region)                          paisaje sonoro
##   set_paused(sí) / silence_gameplay() / muffle(segundos)

const DATA := "res://audio/datos/"
const ASSETS := "res://audio/recursos/"
const BUS_SFX := "Efectos"
const BUS_MUSIC := "Musica"
const BUS_AMBIENCE := "Ambiente"
const VOICES := 16
const SILENT_DB := -80.0

var played := {}            # recuento por sonido (para pruebas)
var levels := {}            # volumen actual de cada bucle
var catalog := {}
var track := ""             # pista de música pedida
var region := ""
var paused := false
var clock := 0.0

var _music_data := {}
var _landscapes := {}
var _streams := {}
var _voices: Array = []     # {"player", "name", "priority", "since", "bus"}
var _last := {}             # evento -> instante de su último inicio
var _last_file := {}
var _loops := {}            # nombre -> {"player", "target", "pitch"}
var _tracks := {}           # pista -> {"player", "level", "layers", "targets", "current", "pending"}
var _beat := -1
var _stingers := {}
var _duck := 0.0
var _muffle := 0.0
var _beds: Array = []       # dos reproductores para fundir ambientes
var _bed := 0
var _due := {}              # índice de detalle -> instante en que suena
var _rng := RandomNumberGenerator.new()

static func ensure_buses() -> void:
	if AudioServer.get_bus_index(BUS_MUSIC) >= 0:
		return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)
	for bus_name in [BUS_SFX, BUS_MUSIC, BUS_AMBIENCE]:
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")
	var music_bus := AudioServer.get_bus_index(BUS_MUSIC)
	# Los efectos abren hueco en la música para que se oiga lo que informa.
	var duck := AudioEffectCompressor.new()
	duck.sidechain = BUS_SFX
	duck.threshold = -22.0
	duck.ratio = 2.5
	duck.attack_us = 8000.0
	duck.release_ms = 260.0
	AudioServer.add_bus_effect(music_bus, duck)
	var veil := AudioEffectLowPassFilter.new()
	veil.cutoff_hz = 900.0
	AudioServer.add_bus_effect(music_bus, veil)
	AudioServer.set_bus_effect_enabled(music_bus, 1, false)

static func read_data(file: String) -> Dictionary:
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA + file))
	if not data is Dictionary:
		push_error("audio: %s no es válido" % file)
		return {}
	return data

func _init() -> void:
	catalog = read_data("catalogo.json")
	_music_data = read_data("musica.json")
	_landscapes = read_data("paisajes.json")

func _ready() -> void:
	ensure_buses()
	for i in VOICES:
		_voices.append({"player": _player(BUS_SFX), "name": "", "priority": 0, "since": 0.0})
	for id in catalog.get("bucles", {}):
		var player := _player(BUS_SFX)
		player.stream = _stream(catalog.bucles[id].archivo, true)
		_loops[id] = {"player": player, "target": 0.0, "pitch": 1.0}
		levels[id] = 0.0
	for id in _music_data.get("pistas", {}):
		_build_track(id)
	for id in catalog.get("remates", {}):
		var player := _player(BUS_MUSIC)
		player.stream = _stream(catalog.remates[id].archivo, false)
		player.volume_db = catalog.remates[id].db
		_stingers[id] = player
	for i in 2:
		_beds.append({"player": _player(BUS_AMBIENCE), "level": 0.0})

func _player(bus: String) -> AudioStreamPlayer:
	var out := AudioStreamPlayer.new()
	out.bus = bus
	add_child(out)
	return out

func _stream(file: String, looped: bool) -> AudioStream:
	var path := ASSETS + file
	if not _streams.has(path):
		var stream := load(path) as AudioStream
		if stream == null:
			push_error("audio: falta %s" % path)
			return null
		if stream is AudioStreamOggVorbis:
			stream.loop = looped
		_streams[path] = stream
	return _streams[path]

func _build_track(id: String) -> void:
	var layers_data: Dictionary = _music_data.pistas[id].capas
	var mix := AudioStreamSynchronized.new()
	mix.stream_count = layers_data.size()
	var names: Array = layers_data.keys()
	for i in names.size():
		mix.set_sync_stream(i, _stream(layers_data[names[i]], true))
		mix.set_sync_stream_volume(i, SILENT_DB)
	var player := _player(BUS_MUSIC)
	player.stream = mix
	player.volume_db = SILENT_DB
	var targets := {}
	var current := {}
	for layer in names:
		# Una pista de una sola capa suena entera; las adaptativas arrancan por la base.
		targets[layer] = 1.0 if names.size() == 1 or layer == "base" else 0.0
		current[layer] = targets[layer]
	_tracks[id] = {"player": player, "level": 0.0, "layers": names, "targets": targets,
		"current": current, "pending": targets.duplicate()}

# --- Efectos ---------------------------------------------------------------

## Devuelve false si se descarta (desconocido, repetido demasiado pronto o sin voz libre).
func event(id: String, params := {}) -> bool:
	var entry: Dictionary = catalog.get("eventos", {}).get(id, {})
	if entry.is_empty():
		push_warning("audio: evento desconocido '%s'" % id)
		return false
	if clock - _last.get(id, -1000.0) < entry.espera:
		return false
	var files: Array = entry.variantes.get(str(params.get("variante", "")), []) if entry.has("variantes") else entry.archivos
	if files.is_empty():
		push_warning("audio: variante desconocida en '%s': %s" % [id, params.get("variante")])
		return false
	var voice := _voice(id, entry)
	if voice.is_empty():
		return false
	var key: String = id + str(params.get("variante", ""))
	var index := _rng.randi() % files.size()
	if files.size() > 1 and index == _last_file.get(key, -1):
		index = (index + 1) % files.size()
	_last_file[key] = index
	var player: AudioStreamPlayer = voice.player
	player.stop()
	player.bus = entry.bus
	player.stream = _stream(files[index], false)
	player.volume_db = entry.db + linear_to_db(clampf(params.get("volumen", 1.0), 0.02, 1.4)) + _rng.randf_range(-1.0, 1.0)
	player.pitch_scale = params.get("tono", 1.0) * _rng.randf_range(1.0 - entry.tono, 1.0 + entry.tono)
	player.play()
	voice.name = id
	voice.priority = int(entry.prioridad)
	voice.since = clock
	_last[id] = clock
	played[id] = played.get(id, 0) + 1
	return true

## Voz para un evento: respeta su máximo y nunca quita una más importante.
func _voice(id: String, entry: Dictionary) -> Dictionary:
	var same: Array = _voices.filter(func(v): return v.name == id and v.player.playing)
	if same.size() >= int(entry.max):
		same.sort_custom(func(a, b): return a.since < b.since)
		return same[0]
	var best := {}
	for v in _voices:
		if not v.player.playing:
			return v
		if v.priority <= int(entry.prioridad) and (best.is_empty() or v.priority < best.priority
				or v.priority == best.priority and v.since < best.since):
			best = v
	return best

func playing_count(id: String) -> int:
	return _voices.filter(func(v): return v.name == id and v.player.playing).size()

func loop(id: String, volume: float, pitch := 1.0) -> void:
	if _loops.has(id):
		_loops[id].target = clampf(volume, 0.0, 1.0)
		_loops[id].pitch = pitch

## Al reintentar: los bucles callan, pero la salpicadura termina de sonar.
func stop_loops() -> void:
	for id in _loops:
		_loops[id].target = 0.0
		levels[id] = 0.0
		_loops[id].player.stop()

## Al pausar o cambiar de página: calla la jugada. La música y el ambiente siguen.
func silence_gameplay() -> void:
	stop_loops()
	for v in _voices:
		if v.player.bus == BUS_SFX and not v.name.begins_with("ui_"):
			v.player.stop()

# --- Música ----------------------------------------------------------------

func music(id: String) -> void:
	if id == track:
		return
	track = id
	if _tracks.has(id) and not _tracks[id].player.playing:
		var t: Dictionary = _tracks[id]
		for layer in t.layers:
			var start := 1.0 if t.layers.size() == 1 or layer == "base" else 0.0
			t.targets[layer] = start
			t.current[layer] = start
			t.pending[layer] = start
		_beat = -1

## Volumen deseado de cada capa de la pista actual.
func layers(targets: Dictionary) -> void:
	if not _tracks.has(track):
		return
	for layer in targets:
		if _tracks[track].pending.has(layer):
			_tracks[track].pending[layer] = clampf(targets[layer], 0.0, 1.0)

func layer_level(layer: String) -> float:
	return _tracks.get(track, {}).get("current", {}).get(layer, 0.0)

func track_playing(id: String) -> bool:
	return _tracks.has(id) and _tracks[id].player.playing

func track_position(id: String) -> float:
	return _tracks[id].player.get_playback_position() if track_playing(id) else 0.0

func stinger(id: String) -> void:
	if not _stingers.has(id):
		push_warning("audio: remate desconocido '%s'" % id)
		return
	# Un remate largo no se apila con otro.
	if catalog.remates[id].atenua > 0.0:
		stop_stingers()
		_duck = catalog.remates[id].atenua
	_stingers[id].stream_paused = false
	_stingers[id].play()
	played[id] = played.get(id, 0) + 1

func stinger_playing(id: String) -> bool:
	return _stingers.has(id) and _stingers[id].playing

func stop_stingers() -> void:
	for id in _stingers:
		_stingers[id].stop()
	_duck = 0.0

## Vela la música un instante (caída).
func muffle(seconds: float) -> void:
	_muffle = maxf(_muffle, seconds)

# --- Ambiente --------------------------------------------------------------

func ambience(id: String) -> void:
	if id == region:
		return
	if not _landscapes.get("regiones", {}).has(id):
		push_warning("audio: región desconocida '%s'" % id)
		return
	region = id
	_bed = 1 - _bed
	var player: AudioStreamPlayer = _beds[_bed].player
	player.stream = _stream("ambiente/%s.ogg" % id, true)
	_beds[_bed].level = 0.0
	player.volume_db = SILENT_DB
	# Cada visita empieza en otro punto del bucle.
	player.play(_rng.randf() * player.stream.get_length())
	_due.clear()
	var details: Array = _landscapes.regiones[id].detalles
	for i in details.size():
		_due[i] = clock + _rng.randf_range(1.0, details[i].cada[1])

## Región de un tramo de una página.
func region_for(page: String, segment: int) -> String:
	var list: Array = _landscapes.get("paginas", {}).get(page, [])
	if list.is_empty():
		return _landscapes.get("defecto", "estudio")
	return list[clampi(segment, 0, list.size() - 1)]

func intensity_floor(page: String, segment: int) -> float:
	var list: Array = _music_data.get("tramos", {}).get(page, [])
	return 0.0 if list.is_empty() else list[clampi(segment, 0, list.size() - 1)]

func set_paused(value: bool) -> void:
	if value:
		silence_gameplay()
	paused = value
	for id in _stingers:
		_stingers[id].stream_paused = value
	var bus := AudioServer.get_bus_index(BUS_MUSIC)
	if bus >= 0:
		AudioServer.set_bus_effect_enabled(bus, 1, paused or _muffle > 0.0)

# --- Mezcla en el tiempo ---------------------------------------------------

func _process(delta: float) -> void:
	advance(delta)

func _exit_tree() -> void:
	shutdown()

## Antes de cerrar, suelta las reproducciones en curso.
func shutdown() -> void:
	set_process(false)
	for player in get_children():
		player.stop()
		player.stream = null
	_streams.clear()

func advance(delta: float) -> void:
	clock += delta
	_advance_loops(delta)
	_advance_music(delta)
	_advance_ambience(delta)

func _advance_loops(delta: float) -> void:
	for id in _loops:
		var l: Dictionary = _loops[id]
		var data: Dictionary = catalog.bucles[id]
		var rate: float = data.subida if l.target > levels[id] else data.bajada
		levels[id] = move_toward(levels[id], l.target, delta * rate)
		var player: AudioStreamPlayer = l.player
		if levels[id] > 0.005:
			player.volume_db = data.db + linear_to_db(levels[id])
			player.pitch_scale = l.pitch
			if not player.playing:
				player.play()
		elif player.playing:
			player.stop()

func _advance_music(delta: float) -> void:
	if not paused:
		_muffle = maxf(_muffle - delta, 0.0)
		_duck = maxf(_duck - delta, 0.0)
	var bus := AudioServer.get_bus_index(BUS_MUSIC)
	AudioServer.set_bus_effect_enabled(bus, 1, paused or _muffle > 0.0)
	var master := (0.5 if paused else 1.0) * (0.55 if _duck > 0.0 else 1.0)
	var cross: float = _music_data.fundido_pistas
	for id in _tracks:
		var t: Dictionary = _tracks[id]
		var wanted := 1.0 if id == track else 0.0
		t.level = move_toward(t.level, wanted, delta / cross)
		var player: AudioStreamPlayer = t.player
		if t.level <= 0.0:
			if player.playing:
				player.stop()
			continue
		if not player.playing:
			player.play()
		# Suavizado del conjunto, sin saltos al atenuar.
		var gain: float = db_to_linear(player.volume_db) if player.volume_db > SILENT_DB else 0.0
		gain = move_toward(gain, sin(t.level * PI / 2.0) * master, delta * 3.0)
		player.volume_db = linear_to_db(maxf(gain, 0.0001))
		var beat := int(player.get_playback_position() * _music_data.pistas[id].bpm / 60.0)
		var new_beat := beat != _beat
		if id == track:
			_beat = beat
		var mix: AudioStreamSynchronized = player.stream
		for i in t.layers.size():
			var layer: String = t.layers[i]
			var data: Dictionary = _music_data.capas.get(layer, {"subida": 1.0, "bajada": 1.0, "al_pulso": false})
			# La percusión solo cambia de rumbo al caer un pulso.
			if not data.al_pulso or new_beat:
				t.targets[layer] = t.pending[layer]
			var seconds: float = data.subida if t.targets[layer] > t.current[layer] else data.bajada
			t.current[layer] = move_toward(t.current[layer], t.targets[layer], delta / seconds)
			mix.set_sync_stream_volume(i, linear_to_db(maxf(t.current[layer], 0.0001)))

func _advance_ambience(delta: float) -> void:
	var fade: float = _landscapes.fundido
	var quiet := 0.4 if paused else 1.0
	for i in _beds.size():
		var b: Dictionary = _beds[i]
		b.level = move_toward(b.level, 1.0 if i == _bed and region != "" else 0.0, delta / fade)
		var player: AudioStreamPlayer = b.player
		if b.level > 0.0:
			# Potencia constante: el cruce no hunde el nivel.
			player.volume_db = linear_to_db(maxf(sin(b.level * PI / 2.0) * quiet, 0.0001))
		elif player.playing and i != _bed:
			player.stop()
	if paused or region == "":
		return
	var details: Array = _landscapes.regiones[region].detalles
	for i in _due:
		if clock >= _due[i]:
			var d: Dictionary = details[i]
			event(d.sonido, {"volumen": db_to_linear(_rng.randf_range(d.db[0], d.db[1])),
				"tono": _rng.randf_range(d.tono[0], d.tono[1])})
			_due[i] = clock + _rng.randf_range(d.cada[0], d.cada[1])
