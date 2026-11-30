extends Node
## V2.5 original procedural station audio. Generated at launch, no downloaded assets.
## All clips use mono, signed little-endian 16-bit PCM.
const RATE := 22050
var enabled := true
var alarm_active := false
var alarm_critical := false
var repeat_timer := 0.0
var ambience: AudioStreamPlayer
var machinery: AudioStreamPlayer
var ventilation: AudioStreamPlayer
var effects: AudioStreamPlayer
var alarm: AudioStreamPlayer
var samples: Dictionary = {}
var dynamic_ambience := true
var operating_reactor: int = 6
var operating_battery := false
var operating_pump: int = 1
var ambience_clock := 0.0

func _ready() -> void:
    ambience = _player(-29.0)
    machinery = _player(-33.0)
    ventilation = _player(-35.0)
    effects = _player(-9.0)
    alarm = _player(-13.0)
    samples["click"] = _tone(620.0, 0.075, 0.19, "click")
    samples["breaker"] = _tone(170.0, 0.22, 0.42, "click")
    samples["warning"] = _tone(660.0, 0.28, 0.24, "pulse")
    samples["critical"] = _tone(900.0, 0.50, 0.31, "dual")
    samples["success"] = _tone(520.0, 0.32, 0.20, "success")
    samples["relay"] = _tone(285.0, 0.18, 0.23, "relay")
    samples["scan"] = _tone(410.0, 0.42, 0.17, "scan")
    samples["repair"] = _tone(340.0, 0.39, 0.22, "repair")
    samples["seal"] = _tone(225.0, 0.45, 0.26, "seal")
    samples["power_sag"] = _tone(180.0, 0.43, 0.23, "sag")
    samples["incident"] = _tone(780.0, 0.56, 0.24, "incident")
    samples["complete"] = _tone(530.0, 0.73, 0.22, "complete")
    var low_hum := _tone(55.0, 2.0, 0.12, "hum")
    _make_loop(low_hum, 2.0)
    ambience.stream = low_hum
    var engine_hum := _tone(45.0, 2.0, 0.13, "machine")
    _make_loop(engine_hum, 2.0)
    machinery.stream = engine_hum
    var air_loop := _ventilation_loop(2.0)
    _make_loop(air_loop, 2.0)
    ventilation.stream = air_loop
    ambience.play()
    machinery.play()
    ventilation.play()

func _player(volume: float) -> AudioStreamPlayer:
    var player := AudioStreamPlayer.new()
    player.volume_db = volume
    add_child(player)
    return player

func _make_loop(clip: AudioStreamWAV, seconds: float) -> void:
    clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
    clip.loop_begin = 0
    clip.loop_end = int(seconds * RATE)

func _process(delta: float) -> void:
    if not enabled:
        return
    ambience_clock += delta
    if dynamic_ambience:
        # Audible but subtle changes: higher reactor output raises machinery pitch;
        # BOOST cooling increases the ventilation layer. No gameplay consequences.
        machinery.pitch_scale = 0.92 + float(operating_reactor) * 0.018
        ventilation.pitch_scale = 0.95 + float(operating_pump) * 0.045
    else:
        machinery.pitch_scale = 1.0
        ventilation.pitch_scale = 1.0
    if not alarm_active:
        return
    repeat_timer -= delta
    if repeat_timer <= 0.0:
        alarm.stream = samples["critical"] if alarm_critical else samples["warning"]
        alarm.play()
        repeat_timer = 2.4 if alarm_critical else 4.0

func set_operating_state(reactor_units: int, battery_online: bool, pump_mode: int) -> void:
    operating_reactor = clampi(reactor_units, 0, 6)
    operating_battery = battery_online
    operating_pump = clampi(pump_mode, 0, 2)

func set_dynamic_ambience(active: bool) -> void:
    dynamic_ambience = active
    machinery.stream_paused = not active
    ventilation.stream_paused = not active

func set_alarm(active: bool, critical: bool = false) -> void:
    if active != alarm_active or critical != alarm_critical:
        alarm_active = active
        alarm_critical = critical
        repeat_timer = 0.0
        if not active:
            alarm.stop()

func effect(kind: String) -> void:
    if enabled and samples.has(kind):
        effects.stream = samples[kind]
        effects.play()

func preview(kind: String) -> void:
    # Audio previews are invoked only from the Settings screen.
    if enabled and samples.has(kind):
        effects.stream = samples[kind]
        effects.play()

func toggle_audio() -> bool:
    enabled = not enabled
    if enabled:
        ambience.play()
        machinery.play()
        ventilation.play()
        repeat_timer = 0.0
    else:
        ambience.stop()
        machinery.stop()
        ventilation.stop()
        effects.stop()
        alarm.stop()
    return enabled

func _pcm_clip(data: PackedByteArray) -> AudioStreamWAV:
    var clip := AudioStreamWAV.new()
    clip.format = AudioStreamWAV.FORMAT_16_BITS
    clip.mix_rate = RATE
    clip.stereo = false
    clip.data = data
    return clip

func _store_sample(data: PackedByteArray, index: int, sample_value: float) -> void:
    var value := int(clampf(sample_value, -1.0, 1.0) * 32767.0)
    if value < 0:
        value += 65536
    data[index * 2] = value & 255
    data[index * 2 + 1] = (value >> 8) & 255

func _tone(frequency: float, seconds: float, amplitude: float, shape: String) -> AudioStreamWAV:
    var frames := int(seconds * RATE)
    var bytes := PackedByteArray()
    bytes.resize(frames * 2)
    for n in range(frames):
        var t := float(n) / float(RATE)
        var phase := TAU * frequency * t
        var wave := sin(phase)
        match shape:
            "click":
                wave = (sin(phase) + 0.3 * sin(phase * 2.7)) * exp(-t * 22.0)
            "pulse":
                wave *= 0.65 + 0.35 * sin(TAU * 7.0 * t)
            "dual":
                wave = 0.5 * sin(phase) + 0.5 * sin(phase * 1.38)
            "success":
                wave = sin(TAU * (frequency + 550.0 * t) * t)
            "hum":
                wave = 0.75 * sin(phase) + 0.25 * sin(phase * 2.0)
            "machine":
                wave = 0.70 * sin(phase) + 0.20 * sin(phase * 2.0) + 0.10 * sin(phase * 3.0)
            "relay":
                wave = (sin(phase) + 0.45 * sin(phase * 3.0)) * (1.0 if t < 0.065 else 0.45)
            "scan":
                wave = sin(TAU * (frequency * t + 140.0 * t * t)) * (0.7 + 0.3 * sin(TAU * 5.0 * t))
            "repair":
                wave = sin(phase) + 0.4 * sin(phase * 1.51)
            "seal":
                wave = (sin(phase) + 0.18 * sin(phase * 4.0)) * (1.0 - 0.65 * t / seconds)
            "sag":
                wave = sin(TAU * (frequency * t - 92.0 * t * t))
            "incident":
                wave = 0.55 * sin(phase) + 0.45 * sin(phase * 1.44)
                wave *= 0.65 + 0.35 * sin(TAU * 8.0 * t)
            "complete":
                wave = sin(TAU * (frequency * t + 200.0 * t * t))
        var edge := 1.0
        if shape != "hum" and shape != "machine":
            edge = clampf(minf(t / 0.009, (seconds - t) / 0.040), 0.0, 1.0)
        _store_sample(bytes, n, wave * amplitude * edge)
    return _pcm_clip(bytes)

func _ventilation_loop(seconds: float) -> AudioStreamWAV:
    var frames := int(seconds * RATE)
    var bytes := PackedByteArray()
    bytes.resize(frames * 2)
    # Deterministic, band-limited synthetic airflow. Smoothly wrap the signal
    # so the loop does not produce harsh transition clicks.
    var rng := RandomNumberGenerator.new()
    rng.seed = 24819
    var filtered: float = 0.0
    var values := PackedFloat32Array()
    values.resize(frames)
    for i in range(frames):
        filtered = filtered * 0.93 + rng.randf_range(-1.0, 1.0) * 0.07
        values[i] = filtered
    var blend_count := int(0.09 * RATE)
    for i in range(frames):
        var level: float = 1.0
        if i >= frames - blend_count:
            var alpha: float = float(i - (frames - blend_count)) / float(blend_count)
            level = (1.0 - alpha) * values[i] + alpha * values[i - (frames - blend_count)]
        else:
            level = values[i]
        var breathing: float = 0.84 + 0.16 * sin(TAU * 0.5 * float(i) / float(RATE))
        _store_sample(bytes, i, level * breathing * 0.35)
    return _pcm_clip(bytes)
