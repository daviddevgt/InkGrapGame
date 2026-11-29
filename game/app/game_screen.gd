class_name GameScreen
extends Node2D
## Una página en juego: entrada, simulación, vista, sonido, guardado y registro.

signal finished_page      # acierto, cuando la obra ya se ha mostrado

const FAIL_DELAY := 0.45
const RESULT_DELAY := 1.7
const JOURNEY_RESULT_DELAY := 4.4   # incluye el alejamiento para ver la obra

var sim := Sim.new()
var view := LevelView.new()
var audio: AudioDirector      # lo comparte main para que la música no se corte
var sound: SimAudio
var input := InputSource.new()
var save: SaveGame
var settings: Settings
var telemetry: Telemetry
var level := {}
var id := ""
var paused := false
## Para pruebas: Callable(sim) -> [agarre, puntero].
var input_provider := Callable()

var _timer := 0.0
var _announced := false
var _inputs: Array = []
var _first_event := 0     # eventos del tramo en curso

func _ready() -> void:
	add_child(input)
	add_child(view)
	if audio == null:
		audio = AudioDirector.new()
		add_child(audio)
	sound = SimAudio.new(audio)

## resume: continuar desde el último descanso guardado.
func open(page: String, data: Dictionary, resume := true) -> void:
	id = page
	level = data
	apply_settings()
	sim.setup(level.mode, level)
	var entry := save.entry(id)
	var from: int = entry.segment if resume and entry.segment <= level.rests.size() else 0
	var painted := SaveGame.unpack(entry.partial) if from > 0 else {}
	sim.start_segment(from)
	view.page_id = id
	view.setup(sim, level)
	if not painted.is_empty():
		view.restore_work(painted)
	if from == 0:
		view.start_intro()
	paused = false
	restart()
	sound.open(id, from, view.in_intro())

## Vuelve al principio de la página, olvidando los descansos.
func restart_page() -> void:
	save.checkpoint(id, 0, {})
	open(id, level, false)

func apply_settings() -> void:
	view.reduce_effects = settings.values.reduce_effects
	view.high_contrast = settings.values.high_contrast
	input.toggle = settings.values.toggle_grip
	input.sensitivity = settings.values.sensitivity
	telemetry.enabled = settings.values.records

func hint() -> Dictionary:
	if level.is_empty():
		return {"es": "", "en": ""}
	return level.hint if sim.segment == 0 else level.rests[sim.segment - 1].hint

## Reinicia el tramo en curso.
func restart() -> void:
	abandon()
	sim.reset()
	view.restart()
	sound.reset()
	input.reset()
	_inputs = []
	_first_event = 0
	_timer = 0.0
	_announced = false

## Deja constancia de un intento que se interrumpe.
func abandon() -> void:
	if id != "" and sim.state in [Sim.State.FLYING, Sim.State.RIDING, Sim.State.ANCHORED]:
		_record("reinicio")
		sim.state = Sim.State.FAILED

func set_paused(value: bool) -> void:
	paused = value
	view.frozen = value
	if paused:
		audio.silence_gameplay()

func _record(result: String) -> void:
	telemetry.attempt(id, sim.segment, result, {"ticks": sim.tick, "touched": sim.touched,
		"launches": sim.launches, "releases": sim.releases, "positioned": sim.positioned,
		"closest": snappedf(sim.closest_target, 0.1)}, sim.events.slice(_first_event), _inputs,
		"mando" if input.using_pad else "ratón", input.toggle, input.sensitivity)
	save.record(id, result == "meta", sim.tick, view.last_work if result == "meta" else {})

## Se ha llegado a un descanso: se guarda el punto y lo pintado.
func _rested() -> void:
	var rest: Dictionary = sim.events[-1]
	telemetry.attempt(id, rest.tramo, "descanso", {"ticks": rest.ticks, "touched": rest.trazos,
		"launches": rest.disparos, "releases": rest.sueltas, "positioned": rest.colocados, "closest": 0.0},
		sim.events.slice(_first_event), _inputs, "mando" if input.using_pad else "ratón",
		input.toggle, input.sensitivity)
	_first_event = sim.events.size()
	_inputs = []
	input.reset()
	save.checkpoint(id, sim.segment, view.progress_work())

## El zoom solo cambia lo que se ve: el tirón se sigue midiendo en píxeles de pantalla.
func _unhandled_input(event: InputEvent) -> void:
	if paused or id == "":
		return
	for pair in [["zoom_out", -1], ["zoom_in", 1]]:
		if event.is_action_pressed(pair[0]):
			view.camera.zoom_by(pair[1])
			get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	if paused or id == "":
		return
	if view.in_intro():
		# Cualquier pulsación salta la presentación; no cuenta como jugada.
		if input_provider.is_valid() or Input.is_action_just_pressed("grip"):
			view.skip_intro()
		return
	if sim.is_over():
		_timer += delta
		sound.tick_after(sim, delta)
		var wait := JOURNEY_RESULT_DELAY if view.journey else RESULT_DELAY
		if sim.state == Sim.State.FAILED and _timer >= FAIL_DELAY:
			restart()
		elif sim.state == Sim.State.SUCCESS and _timer >= wait and not _announced:
			_announced = true
			finished_page.emit()
		return
	var sample: Array = input_provider.call(sim) if input_provider.is_valid() else input.sample(self)
	view.holding = sample[0]
	view.pointer = sample[1]
	var segment := sim.segment
	sim.step(sample[0], sample[1])
	if sim.state != Sim.State.WAITING or sim.segment != segment:
		var entry := [sim.tick, sample[0], sample[1].x, sample[1].y]
		if _inputs.is_empty() or _inputs[-1].slice(1) != entry.slice(1):
			_inputs.append(entry)
	view.advance()
	sound.update(sim, delta)
	if sim.segment != segment:
		_rested()
	elif sim.is_over():
		_record(sim.cause)
