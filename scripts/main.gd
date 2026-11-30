extends Control
## NIGHT SHIFT: STATION ZERO — V2.2 optional operator briefing and live action hints.
## Self-contained UI: no downloaded artwork, plugins, or fonts required.

const SHIFT_SECONDS := 120.0
const REACTOR_NOMINAL := 6
const MAX_SYSTEM_POWER := 3
# Arcade balance parameters; tweak after playtesting.
const BATTERY_DRAIN_PER_UNIT := 1.0 # charge % per second per covered unit
const BATTERY_CHARGE_PER_SPARE_UNIT := 4.0 # charge % per second
const INTEGRITY_DAMAGE_PER_DEFICIT := 1.5
const INTEGRITY_RECOVERY_PER_SECOND := 2.5
const EVENT_INTERVAL := 15.0
const REACTOR_SAG_SECONDS := 6.0
const BREAKER_RESET_DELAY := 3.0 # time after trip before operator can reset
# Difficulty 0 Relaxed, 1 Standard, 2 Challenge. Standard = original tuning.
const DIFFICULTY_NAMES := ["RELAXED", "STANDARD", "CHALLENGE"]
const SYSTEMS := ["LIFE SUPPORT", "REACTOR COOLING", "COMMUNICATIONS"]
const SHORT_KEYS := ["Q / A", "W / S", "E / D"]
const BG := Color("#070e18")
const PANEL := Color("#102335")
const PANEL_DARK := Color("#091824")
const BORDER := Color("#28546a")
const CYAN := Color("#65e2e8")
const TEXT := Color("#e7f3f7")
const MUTED := Color("#8ba6b7")
const GREEN := Color("#77e3ae")
const AMBER := Color("#ffc56e")
const RED := Color("#ff7187")
const COOL_BLUE := Color("#69aafa")
const LIFE_TEAL := Color("#72e2ad")
const COMMS_VIOLET := Color("#bd97ff")
const REACTOR_ORANGE := Color("#ffa96b")
const BATTERY_GOLD := Color("#f4d374")

var difficulty_mode: int = 1
var action_feedback_seconds: float = 0.0
var power: Array[int] = [2, 2, 2]
var demand: Array[int] = [2, 2, 2]
var integrity: Array[float] = [100.0, 100.0, 100.0]
var remaining := SHIFT_SECONDS
var event_timer := EVENT_INTERVAL
var reactor_output := REACTOR_NOMINAL
var sag_timer := 0.0
var battery_charge := 100.0
var battery_enabled := false
var finished := false
var event_count := 0
var log_lines: Array[String] = []
var rng := RandomNumberGenerator.new()
var clock_label: Label
var status_label: Label
var budget_label: Label
var reactor_label: Label
var reactor_bar: ProgressBar
var battery_label: Label
var battery_bar: ProgressBar
var battery_button: Button
var bus_label: Label
var log_label: RichTextLabel
var power_labels: Array[Label] = []
var demand_labels: Array[Label] = []
var integrity_labels: Array[Label] = []
var integrity_bars: Array[ProgressBar] = []
var line_labels: Array[Label] = []
var plus_buttons: Array[Button] = []
var minus_buttons: Array[Button] = []
var restart_button: Button
var alarm_label: Label
var alarm_button: Button
var alarm_summary: Label
var alarm_list_buttons: Array[Button] = []
var jump_fault_button: Button
var current_alarms: Array[Dictionary] = []
var acknowledged_alarm_ids: Array[String] = []
var prior_alarm_ids: Array[String] = []
var alarm_snapshot_ready: bool = false
var bus_diagram: Control
var subsystem_leds: Array[Label] = []
var alarm_acknowledged := false
var alarm_signature := ""
var log_count := 0
var breakers_tripped: Array[bool] = [false, false, false]
var breaker_cooldowns: Array[float] = [0.0, 0.0, 0.0]
var breaker_labels: Array[Label] = []
var breaker_buttons: Array[Button] = []
var station_audio
var audio_button: Button
var game_menu
var shift_number: int = 1
var shift_duration: float = 90.0
var maintenance_integrity: float = 100.0
var maintenance_cooldown: float = 0.0
var maintenance_label: Label
var maintenance_button: Button
var shift_label: Label
var total_faults: int = 0
var reactor_temp_c: float = 62.0
var cooling_pump_mode: int = 1 # 0 OFF, 1 AUTO, 2 BOOST
var cooling_pump_fault_seconds: float = 0.0
var temperature_label: Label
var temperature_bar: ProgressBar
var cooling_pump_button: Button
var cooling_tip_label: Label
var temp_alert_state: int = 0
var oxygen_pct: float = 96.0
var cabin_pressure_kpa: float = 101.0
var oxygen_mode: int = 1 # 0 OFF, 1 AUTO, 2 BOOST
var pressure_leak_seconds: float = 0.0
var seal_cooldown: float = 0.0
var oxygen_label: Label
var oxygen_bar: ProgressBar
var pressure_label: Label
var pressure_bar: ProgressBar
var oxygen_mode_button: Button
var seal_button: Button
var atmosphere_hint: Label
var atmosphere_alert: int = 0
var incident_type: int = 0 # 0 NONE, 1 COOLANT, 2 HULL, 3 BUS ARC
var incident_timer: float = 0.0
var containment_cooldown: float = 0.0
var incidents_contained: int = 0
var incidents_total: int = 0
var incident_label: Label
var incident_button: Button
var incident_progress: ProgressBar
var detail_pages: Array[Control] = []
var detail_buttons: Array[Button] = []
var detail_tab_styles: Array[StyleBoxFlat] = []
var ui_high_contrast: bool = false
var ui_steady_alerts: bool = false
var active_detail_tab: int = 0
var tab_alarm_flags: Array[bool] = [false, false, false, false, false, false]
var tab_flash_clock: float = 0.0
var selected_diagnostic: int = 0
var diagnostic_buttons: Array[Button] = []
var diagnostic_status: Label
var diagnostic_readings: Label
var diagnostic_cause: Label
var diagnostic_action: Label
# V1.6: non-random diagnostic self-tests and resource-limited maintenance.
var diagnostic_test_button: Button
var diagnostic_repair_button: Button
var diagnostic_test_label: Label
var diagnostic_test_progress: ProgressBar
var diagnostic_test_remaining: float = 0.0
var diagnostic_test_cooldown: float = 0.0
var diagnostic_test_target: int = -1
var diagnostic_test_valid: int = -1
var diagnostic_test_report: String = "NO COMPLETED SELF-TEST"
var spare_parts: int = 2
var repair_cooldown: float = 0.0
var tests_completed: int = 0
var repairs_completed: int = 0
# Wear is a separate condition monitor. The original allocation balance is unchanged.
const INSPECTION_INTERVAL := 55.0
const WEAR_WARNING := 55.0
const WEAR_CRITICAL := 80.0
var equipment_wear: Array[float] = [0.0, 0.0, 0.0]
var inspection_remaining: float = INSPECTION_INTERVAL
var inspections_completed: int = 0
var preventive_services: int = 0
var selected_maintenance_system: int = 0
var inspection_was_overdue: bool = false
# V1.9 shift telemetry: additive monitoring only, no effect on gameplay balance.
# These counters follow elapsed in-game (unpaused) time.
var shift_measured_s: float = 0.0
var shift_supply_deficit_s: float = 0.0
var shift_bus_overload_s: float = 0.0
var shift_unacknowledged_s: float = 0.0
var shift_inspection_overdue_s: float = 0.0
var shift_critical_s: float = 0.0
var shift_integrity_sum: float = 0.0
var shift_battery_assist_s: float = 0.0
var shift_successful_resets: int = 0
var shift_emergency_seals: int = 0
# V2.0: campaign operations history lives in the chosen save slot, never
# in a shared account-wide leaderboard. Practice attempts do not enter it.
var campaign_history: Array[Dictionary] = []
const MAX_CAMPAIGN_HISTORY := 50
# Achievements are permanent *within a campaign save*, earned from recorded
# campaign outcomes only. Practice shifts never unlock them.
const ACHIEVEMENT_CATALOG := [
    {"id": "first_watch", "title": "FIRST WATCH", "description": "Successfully complete your first campaign shift."},
    {"id": "ace_operator", "title": "ACE OPERATOR", "description": "Complete a campaign shift with a score of 90 or more."},
    {"id": "steady_grid", "title": "STEADY GRID", "description": "Complete a shift with no more than one second of overload."},
    {"id": "load_balancer", "title": "LOAD BALANCER", "description": "Complete a shift with no more than two seconds of undersupply."},
    {"id": "composed", "title": "COMPOSED UNDER PRESSURE", "description": "Finish a Shift 3+ with no more than five seconds of unacknowledged alarms and at least one breaker trip."},
    {"id": "maintenance_pro", "title": "MAINTENANCE PROFESSIONAL", "description": "Complete a Shift 7+ with an inspection and at most one second overdue."},
    {"id": "incident_commander", "title": "INCIDENT COMMANDER", "description": "Contain all compound incidents in a completed Shift 13+ (at least one incident)."},
    {"id": "second_chance", "title": "SECOND CHANCE", "description": "Complete a campaign shift after previously failing the same shift."},
    {"id": "veteran", "title": "VETERAN ENGINEER", "description": "Complete 10 campaign shifts in one campaign."}
]
var achievements_earned: Array[String] = []
var achievements_new_this_shift: Array[String] = []
var practice_mode: bool = false
var inspection_action_cooldown: float = 0.0
var maintenance_readings: Array[Label] = []
var maintenance_bars: Array[ProgressBar] = []
var maintenance_select_buttons: Array[Button] = []
var inspection_status_label: Label
var inspect_button: Button
var preventive_button: Button
var maintenance_help: Label

func _ready() -> void:
    rng.randomize()
    station_audio = Node.new()
    station_audio.set_script(load("res://scripts/station_audio.gd"))
    add_child(station_audio)
    _build_ui()
    game_menu = CanvasLayer.new()
    game_menu.set_script(load("res://scripts/game_menu.gd"))
    add_child(game_menu)
    remaining = get_shift_duration()
    shift_duration = remaining
    event_timer = get_event_interval()
    _add_log("NIGHT SHIFT INITIALIZED. ALL SYSTEMS NOMINAL.")
    _add_log("SHIFT POWER TO MATCH CHANGING DEMAND.")
    _add_log("BATTERY LASTS LONGER; FREE REACTOR UNITS TO RECHARGE.")
    _add_log("PROGRESSION: SHIFT 3 BREAKERS / SHIFT 5 REACTOR / SHIFT 7 AUXILIARY.")
    _refresh()

func _process(delta: float) -> void:
    if finished or (game_menu != null and game_menu.is_blocking()):
        return
    tab_flash_clock += delta
    if action_feedback_seconds > 0.0:
        action_feedback_seconds = maxf(0.0, action_feedback_seconds - delta)
        if action_feedback_seconds <= 0.0:
            status_label.text = "ON DUTY"
            status_label.add_theme_color_override("font_color", GREEN)
    _update_diagnostic_maintenance(delta)
    inspection_action_cooldown = maxf(0.0, inspection_action_cooldown - delta)
    _update_preventive_maintenance(delta)
    _record_shift_telemetry(minf(delta, remaining))
    remaining = maxf(0.0, remaining - delta)
    if shift_number >= 13:
        _update_incident(delta)
    if shift_number >= 7:
        maintenance_cooldown = maxf(0.0, maintenance_cooldown - delta)
        maintenance_integrity = maxf(0.0, maintenance_integrity - delta * (0.85 + float(shift_number - 7) * 0.07))
        if maintenance_integrity <= 0.0:
            _finish(false, "AUXILIARY STABILISER FAILED.")
            _refresh()
            return
    if shift_number >= 11:
        _update_atmosphere(delta)
        if finished:
            _refresh()
            return
    if shift_number >= 9:
        _update_thermal(delta)
        if finished:
            _refresh()
            return
    event_timer -= delta
    if sag_timer > 0.0:
        sag_timer -= delta
        if sag_timer <= 0.0:
            reactor_output = REACTOR_NOMINAL
            _add_log("REACTOR OUTPUT RESTORED TO 6 UNITS.")
    if event_timer <= 0.0:
        event_timer += get_event_interval()
        _trigger_event()
    for i in range(3):
        if breaker_cooldowns[i] > 0.0:
            breaker_cooldowns[i] = maxf(0.0, breaker_cooldowns[i] - delta)
    var extra_draw: int = maxi(0, _total_power() - reactor_output)
    if extra_draw > 0 and battery_enabled and battery_charge > 0.0:
        battery_charge = maxf(0.0, battery_charge - float(extra_draw) * BATTERY_DRAIN_PER_UNIT * delta)
        if battery_charge <= 0.0:
            battery_enabled = false
            _add_log("CRITICAL: BATTERY DEPLETED. BACKUP OFFLINE.")
    elif extra_draw == 0 and battery_charge < 100.0:
        # Recharge is deliberately slow; spare reactor capacity helps recharge.
        var spare: int = maxi(0, reactor_output - _total_power())
        battery_charge = minf(100.0, battery_charge + float(spare) * BATTERY_CHARGE_PER_SPARE_UNIT * delta)
    var covered: int = reactor_output
    if battery_enabled and battery_charge > 0.0:
        covered += 2
    var shortfall: int = maxi(0, _total_power() - covered)
    # Any bus deficit is shared across the three systems (electrical brownout).
    for i in range(3):
        var delivered: int = 0 if breakers_tripped[i] else power[i]
        var deficit: float = float(maxi(0, demand[i] - delivered)) + float(shortfall) / 3.0
        if incident_type == 3 and i == 2:
            deficit += 0.40
        # Excessive equipment wear adds a small effective circuit deficit.
        # The original power-deficit damage and healthy recovery rates remain intact.
        if shift_number >= 7 and equipment_wear[i] >= 85.0:
            deficit += 0.35
        if deficit > 0.0:
            integrity[i] = maxf(0.0, integrity[i] - deficit * INTEGRITY_DAMAGE_PER_DEFICIT * _difficulty_damage_multiplier() * delta)
        else:
            integrity[i] = minf(100.0, integrity[i] + INTEGRITY_RECOVERY_PER_SECOND * delta)
        if integrity[i] <= 0.0:
            _finish(false, SYSTEMS[i] + " HAS FAILED.")
            break
    if remaining <= 0.0 and not finished:
        _finish(true, "SHIFT COMPLETE. STATION ZERO SURVIVED.")
    _refresh()

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    if game_menu == null or game_menu.is_blocking() or finished:
        return
    var action: String = game_menu.action_for_key(event.keycode)
    match action:
        "life_up": _shift_power(0, 1)
        "life_down": _shift_power(0, -1)
        "cool_up": _shift_power(1, 1)
        "cool_down": _shift_power(1, -1)
        "comms_up": _shift_power(2, 1)
        "comms_down": _shift_power(2, -1)
        "battery": _toggle_battery()
        "ack": _acknowledge_alarm()
        "breaker_1": _reset_breaker(0)
        "breaker_2": _reset_breaker(1)
        "breaker_3": _reset_breaker(2)
        "mute": _toggle_audio()
        "service": _service_auxiliary()
        "pump": _cycle_cooling_pump()
        "oxygen": _cycle_oxygen_generator()
        "seal": _seal_cabin()
        "contain": _contain_incident()
        "jump_fault": _jump_to_priority_fault()

func _total_power() -> int:
    var result := 0
    for n in power:
        result += n
    return result

func _available_capacity() -> int:
    return reactor_output + (2 if battery_enabled and battery_charge > 0.0 else 0)

func difficulty_name() -> String:
    return DIFFICULTY_NAMES[clampi(difficulty_mode, 0, 2)]

func _difficulty_damage_multiplier() -> float:
    match difficulty_mode:
        0:
            return 0.8
        2:
            return 1.2
        _:
            return 1.0

func _difficulty_event_multiplier() -> float:
    match difficulty_mode:
        0:
            return 1.25
        2:
            return 0.8
        _:
            return 1.0

func _action_feedback(message: String, success: bool = true) -> void:
    # Uses the existing top-row operator status; no additional vertical space.
    if status_label == null or finished:
        return
    status_label.text = message
    status_label.add_theme_color_override("font_color", GREEN if success else AMBER)
    action_feedback_seconds = 2.25

func _shift_power(index: int, change: int) -> void:
    if finished or (game_menu != null and game_menu.is_blocking()):
        return
    var updated: int = power[index] + change
    if updated < 0 or updated > MAX_SYSTEM_POWER:
        _action_feedback("ALLOCATION LIMIT", false)
        return
    if change > 0 and _total_power() >= _available_capacity():
        _action_feedback("NO BUS CAPACITY", false)
        _add_log("POWER SHIFT BLOCKED: NO BUS CAPACITY. FREE A UNIT OR ENABLE BATTERY.")
        _refresh()
        return
    power[index] = updated
    _action_feedback("%s %dU" % [SYSTEMS[index], updated])
    station_audio.effect("click")
    _add_log("%s ALLOCATION -> %d UNITS." % [SYSTEMS[index], updated])
    _refresh()

func _toggle_battery() -> void:
    if finished or (game_menu != null and game_menu.is_blocking()):
        return
    if not battery_enabled and battery_charge <= 0.0:
        _action_feedback("BATTERY EMPTY", false)
        _add_log("BATTERY IS EMPTY. REDUCE LOAD TO RECHARGE.")
        return
    battery_enabled = not battery_enabled
    _action_feedback("BATTERY ONLINE" if battery_enabled else "BATTERY OFFLINE")
    station_audio.effect("relay")
    _add_log("BACKUP BUS %s." % ("CONNECTED" if battery_enabled else "DISCONNECTED"))
    _refresh()

func _trigger_event() -> void:
    event_count += 1
    if shift_number >= 13 and event_count % 4 == 0 and incident_type == 0:
        _start_compound_incident()
    var stressed: int = rng.randi_range(0, 2)
    demand = [2, 2, 2]
    demand[stressed] = 3
    # One trip at a time; no trip on the first demand event.
    # Alternating events keep faults recoverable and preserve a clear power puzzle.
    if shift_number >= 3 and event_count % 2 == 0 and not breakers_tripped.has(true):
        _trip_breaker(stressed)
    if shift_number >= 12 and event_count % 5 == 0 and pressure_leak_seconds <= 0.0:
        pressure_leak_seconds = 14.0
        station_audio.effect("incident")
        _add_log("FAULT: CABIN PRESSURE LEAK DETECTED. ENGAGE EMERGENCY SEAL [H].")
    if shift_number >= 10 and event_count % 4 == 0:
        cooling_pump_fault_seconds = 8.0
        station_audio.effect("power_sag")
        _add_log("FAULT: COOLING PUMP TEMPORARILY OFFLINE FOR 8 SECONDS.")
    if shift_number >= 5 and event_count % 3 == 0:
        reactor_output = 5
        sag_timer = REACTOR_SAG_SECONDS
        station_audio.effect("power_sag")
        _add_log("FAULT %02d: REACTOR DERATED TO 5 UNITS FOR 6 SECONDS." % event_count)
    elif event_count % 2 == 0:
        _add_log("ALERT %02d: %s DEMAND SURGE. 7 UNITS REQUIRED." % [event_count, SYSTEMS[stressed]])
    else:
        var relaxed: int = (stressed + rng.randi_range(1, 2)) % 3
        demand[relaxed] = 1
        _add_log("ALERT %02d: %s SPIKE, %s LOAD REDUCED." % [event_count, SYSTEMS[stressed], SYSTEMS[relaxed]])

func _trip_breaker(index: int) -> void:
    breakers_tripped[index] = true
    total_faults += 1
    station_audio.effect("breaker")
    breaker_cooldowns[index] = BREAKER_RESET_DELAY
    _add_log("FAULT: %s BREAKER TRIPPED. RESET WITH KEY %d AFTER COOLDOWN." % [SYSTEMS[index], index + 1])

func _reset_breaker(index: int) -> void:
    if finished or shift_number < 3 or (game_menu != null and game_menu.is_blocking()):
        return
    if not breakers_tripped[index]:
        _add_log("BREAKER %d IS ALREADY CLOSED." % (index + 1))
    elif breaker_cooldowns[index] > 0.0:
        _action_feedback("BREAKER %d COOLDOWN" % (index + 1), false)
        _add_log("BREAKER %d RESET BLOCKED: COOLING FOR %dS." % [index + 1, int(ceil(breaker_cooldowns[index]))])
    else:
        breakers_tripped[index] = false
        _action_feedback("BREAKER %d RESET" % (index + 1))
        shift_successful_resets += 1
        station_audio.effect("relay")
        _add_log("BREAKER %d RESET. %s POWER RESTORED." % [index + 1, SYSTEMS[index]])
    _refresh()

func _record_shift_telemetry(delta: float) -> void:
    if delta <= 0.0:
        return
    shift_measured_s += delta
    var integrated_integrity: float = (integrity[0] + integrity[1] + integrity[2]) / 3.0
    shift_integrity_sum += integrated_integrity * delta
    var deficit_found: bool = false
    for i in range(3):
        if power[i] < demand[i] or breakers_tripped[i]:
            deficit_found = true
            break
    if deficit_found:
        shift_supply_deficit_s += delta
    if _total_power() > _available_capacity():
        shift_bus_overload_s += delta
    if battery_enabled and _total_power() > reactor_output:
        shift_battery_assist_s += delta
    # Only active, *unacknowledged* alarms count toward alarm response time.
    var unacknowledged: bool = false
    for alarm in _gather_alarms():
        if not acknowledged_alarm_ids.has(str(alarm["id"])):
            unacknowledged = true
            break
    if unacknowledged:
        shift_unacknowledged_s += delta
    if shift_number >= 7 and inspection_remaining <= 0.0:
        shift_inspection_overdue_s += delta
    var critical: bool = (shift_number >= 9 and reactor_temp_c >= 105.0)
    critical = critical or (shift_number >= 11 and (oxygen_pct <= 25.0 or cabin_pressure_kpa <= 65.0))
    critical = critical or (shift_number >= 13 and incident_type != 0)
    if critical:
        shift_critical_s += delta


func get_shift_debrief() -> Dictionary:
    # Operational score: transparent arcade rubric; not a safety certification.
    # A full shift scored 100 requires sound power allocation, preserved system
    # integrity, no sustained bus overload and timely alarm acknowledgement.
    var sample_s: float = maxf(0.001, shift_measured_s)
    var avg_integrity: float = (shift_integrity_sum / sample_s) if shift_measured_s > 0.001 else (integrity[0] + integrity[1] + integrity[2]) / 3.0
    var integrity_pts: int = clampi(int(round(avg_integrity * 0.35)), 0, 35)
    var supply_pts: int = clampi(int(round(30.0 * (1.0 - shift_supply_deficit_s / sample_s))), 0, 30)
    var bus_pts: int = clampi(int(round(15.0 * (1.0 - shift_bus_overload_s / sample_s))), 0, 15)
    var alarm_pts: int = clampi(int(round(10.0 * (1.0 - shift_unacknowledged_s / sample_s))), 0, 10)
    var maintenance_pts: int = clampi(int(round(10.0 * (1.0 - shift_inspection_overdue_s / sample_s))), 0, 10)
    var score: int = integrity_pts + supply_pts + bus_pts + alarm_pts + maintenance_pts
    var grade: String = "A" if score >= 90 else ("B" if score >= 75 else ("C" if score >= 60 else ("D" if score >= 45 else "E")))
    var focus: String = "Good control-room discipline. Keep monitoring emerging faults."
    var largest_loss: float = -1.0
    var losses := [
        35 - integrity_pts,
        30 - supply_pts,
        15 - bus_pts,
        10 - alarm_pts,
        10 - maintenance_pts
    ]
    var tips := [
        "PROTECT INTEGRITY: match subsystem demand and reset tripped breakers.",
        "RESTORE SUPPLY: use Q/A, W/S and E/D before deficits accumulate.",
        "PREVENT OVERLOAD: balance assigned units against reactor and battery capacity.",
        "ACKNOWLEDGE NEW ALARMS [C], THEN RESOLVE THE UNDERLYING FAULT.",
        "KEEP INSPECTIONS CURRENT IN THE MAINT TAB (SHIFT 7+)."
    ]
    for i in range(losses.size()):
        if float(losses[i]) > largest_loss:
            largest_loss = float(losses[i])
            focus = tips[i]
    if largest_loss <= 0.0:
        focus = "ALL FIVE PERFORMANCE CATEGORIES AT FULL MARKS."
    return {
        "score": score,
        "grade": grade,
        "integrity_pts": integrity_pts,
        "supply_pts": supply_pts,
        "bus_pts": bus_pts,
        "alarm_pts": alarm_pts,
        "maintenance_pts": maintenance_pts,
        "avg_integrity": avg_integrity,
        "tracked_s": shift_measured_s,
        "deficit_s": shift_supply_deficit_s,
        "overload_s": shift_bus_overload_s,
        "unack_s": shift_unacknowledged_s,
        "overdue_s": shift_inspection_overdue_s,
        "critical_s": shift_critical_s,
        "battery_assist_s": shift_battery_assist_s,
        "reset_count": shift_successful_resets,
        "seal_count": shift_emergency_seals,
        "focus": focus
    }


func _archive_shift_result(won: bool, reason: String) -> void:
    var report: Dictionary = get_shift_debrief()
    campaign_history.append({
        "shift": shift_number,
        "difficulty": difficulty_name(),
        "result": "COMPLETE" if won else "FAILED",
        "score": int(report["score"]),
        "grade": str(report["grade"]),
        "date": Time.get_datetime_string_from_system(),
        "tracked_s": float(report["tracked_s"]),
        "deficit_s": float(report["deficit_s"]),
        "overload_s": float(report["overload_s"]),
        "unack_s": float(report["unack_s"]),
        "critical_s": float(report["critical_s"]),
        "overdue_s": float(report["overdue_s"]),
        "faults": total_faults,
        "incidents": incidents_total,
        "contained": incidents_contained,
        "inspections": inspections_completed,
        "field_repairs": repairs_completed,
        "focus": str(report["focus"]),
        "reason": reason.substr(0, 160)
    })
    if campaign_history.size() > MAX_CAMPAIGN_HISTORY:
        campaign_history.remove_at(0)
    _check_campaign_achievements()

func _achievement_ids_for_history() -> Array[String]:
    var found: Array[String] = []
    var previous_failures: Array[int] = []
    var completed_count: int = 0
    for record in campaign_history:
        var shift: int = int(record.get("shift", 0))
        var won: bool = str(record.get("result", "")) == "COMPLETE"
        if not won:
            if not previous_failures.has(shift):
                previous_failures.append(shift)
            continue
        completed_count += 1
        if not found.has("first_watch"):
            found.append("first_watch")
        if int(record.get("score", 0)) >= 90 and not found.has("ace_operator"):
            found.append("ace_operator")
        if float(record.get("overload_s", 9999.0)) <= 1.0 and not found.has("steady_grid"):
            found.append("steady_grid")
        if float(record.get("deficit_s", 9999.0)) <= 2.0 and not found.has("load_balancer"):
            found.append("load_balancer")
        if shift >= 3 and int(record.get("faults", 0)) >= 1 and float(record.get("unack_s", 9999.0)) <= 5.0 and not found.has("composed"):
            found.append("composed")
        if shift >= 7 and int(record.get("inspections", 0)) >= 1 and float(record.get("overdue_s", 9999.0)) <= 1.0 and not found.has("maintenance_pro"):
            found.append("maintenance_pro")
        if shift >= 13 and int(record.get("incidents", 0)) >= 1 and int(record.get("contained", -1)) >= int(record.get("incidents", 0)) and not found.has("incident_commander"):
            found.append("incident_commander")
        if previous_failures.has(shift) and not found.has("second_chance"):
            found.append("second_chance")
    if completed_count >= 10:
        found.append("veteran")
    return found

func _check_campaign_achievements() -> void:
    if practice_mode:
        return
    for achievement_id in _achievement_ids_for_history():
        if not achievements_earned.has(achievement_id):
            achievements_earned.append(achievement_id)
            achievements_new_this_shift.append(achievement_id)

func get_achievement_catalog() -> Array:
    return ACHIEVEMENT_CATALOG

func restore_achievement_awards(data: Dictionary) -> void:
    achievements_earned.clear()
    achievements_new_this_shift.clear()
    var raw: Variant = data.get("achievements_earned", [])
    if typeof(raw) == TYPE_ARRAY:
        for item in raw:
            var candidate: String = str(item)
            for award in ACHIEVEMENT_CATALOG:
                if candidate == str(award["id"]) and not achievements_earned.has(candidate):
                    achievements_earned.append(candidate)
    _check_campaign_achievements()
    achievements_new_this_shift.clear()

func get_operator_rank() -> String:
    var count: int = achievements_earned.size()
    if count >= 8:
        return "CHIEF ENGINEER"
    if count >= 6:
        return "SENIOR ENGINEER"
    if count >= 4:
        return "SYSTEMS SPECIALIST"
    if count >= 2:
        return "STATION OPERATOR"
    if count >= 1:
        return "JUNIOR OPERATOR"
    return "TRAINEE"

func load_campaign_history(data: Dictionary) -> void:
    campaign_history.clear()
    var raw: Variant = data.get("campaign_history", [])
    if typeof(raw) != TYPE_ARRAY:
        return
    for item in raw:
        if typeof(item) != TYPE_DICTIONARY:
            continue
        var entry: Dictionary = item
        if not entry.has("shift") or not entry.has("score") or not entry.has("result"):
            continue
        campaign_history.append({
            "shift": clampi(int(entry.get("shift", 1)), 1, 99),
            "difficulty": str(entry.get("difficulty", "STANDARD")).substr(0, 16),
            "result": "COMPLETE" if str(entry.get("result", "")) == "COMPLETE" else "FAILED",
            "score": clampi(int(entry.get("score", 0)), 0, 100),
            "grade": str(entry.get("grade", "E")).substr(0, 1),
            "date": str(entry.get("date", "")).substr(0, 25),
            "tracked_s": clampf(float(entry.get("tracked_s", 0.0)), 0.0, 3600.0),
            "deficit_s": clampf(float(entry.get("deficit_s", 0.0)), 0.0, 3600.0),
            "overload_s": clampf(float(entry.get("overload_s", 0.0)), 0.0, 3600.0),
            "unack_s": clampf(float(entry.get("unack_s", 0.0)), 0.0, 3600.0),
            "critical_s": clampf(float(entry.get("critical_s", 0.0)), 0.0, 3600.0),
            "overdue_s": clampf(float(entry.get("overdue_s", 0.0)), 0.0, 3600.0),
            "faults": maxi(0, int(entry.get("faults", 0))),
            "incidents": maxi(0, int(entry.get("incidents", 0))),
            "contained": maxi(0, int(entry.get("contained", 0))),
            "inspections": maxi(0, int(entry.get("inspections", 0))),
            "field_repairs": maxi(0, int(entry.get("field_repairs", 0))),
            "focus": str(entry.get("focus", "")).substr(0, 220),
            "reason": str(entry.get("reason", "")).substr(0, 160)
        })
        if campaign_history.size() > MAX_CAMPAIGN_HISTORY:
            campaign_history.remove_at(0)

func _finish(won: bool, reason: String) -> void:
    finished = true
    if not practice_mode:
        _archive_shift_result(won, reason)
    station_audio.set_alarm(false)
    station_audio.effect("complete" if won else "critical")
    status_label.text = "SHIFT COMPLETE" if won else "STATION LOST"
    status_label.add_theme_color_override("font_color", GREEN if won else RED)
    _add_log(reason)
    restart_button.visible = false
    game_menu.show_result(won, reason)

func _reset() -> void:
    achievements_new_this_shift.clear()
    power = [2, 2, 2]
    demand = [2, 2, 2]
    integrity = [100.0, 100.0, 100.0]
    shift_duration = get_shift_duration()
    remaining = shift_duration
    event_timer = get_event_interval()
    reactor_output = REACTOR_NOMINAL
    sag_timer = 0.0
    battery_charge = 100.0
    battery_enabled = false
    finished = false
    event_count = 0
    log_lines.clear()
    total_faults = 0
    shift_measured_s = 0.0
    shift_supply_deficit_s = 0.0
    shift_bus_overload_s = 0.0
    shift_unacknowledged_s = 0.0
    shift_inspection_overdue_s = 0.0
    shift_critical_s = 0.0
    shift_integrity_sum = 0.0
    shift_battery_assist_s = 0.0
    shift_successful_resets = 0
    shift_emergency_seals = 0
    diagnostic_test_remaining = 0.0
    diagnostic_test_cooldown = 0.0
    diagnostic_test_target = -1
    diagnostic_test_valid = -1
    diagnostic_test_report = "NO COMPLETED SELF-TEST"
    spare_parts = 2
    repair_cooldown = 0.0
    tests_completed = 0
    repairs_completed = 0
    equipment_wear = [0.0, 0.0, 0.0]
    inspection_remaining = INSPECTION_INTERVAL
    inspections_completed = 0
    preventive_services = 0
    selected_maintenance_system = 0
    inspection_was_overdue = false
    inspection_action_cooldown = 0.0
    incident_type = 0
    incident_timer = 0.0
    containment_cooldown = 0.0
    incidents_contained = 0
    incidents_total = 0
    reactor_temp_c = 62.0
    cooling_pump_mode = 1
    cooling_pump_fault_seconds = 0.0
    temp_alert_state = 0
    oxygen_pct = 96.0
    cabin_pressure_kpa = 101.0
    oxygen_mode = 1
    pressure_leak_seconds = 0.0
    seal_cooldown = 0.0
    atmosphere_alert = 0
    maintenance_integrity = 100.0
    maintenance_cooldown = 0.0
    breakers_tripped = [false, false, false]
    breaker_cooldowns = [0.0, 0.0, 0.0]
    alarm_acknowledged = false
    alarm_signature = ""
    acknowledged_alarm_ids.clear()
    prior_alarm_ids.clear()
    alarm_snapshot_ready = false
    current_alarms.clear()
    station_audio.set_alarm(false)
    log_count = 0
    status_label.text = "ON DUTY"
    status_label.add_theme_color_override("font_color", GREEN)
    action_feedback_seconds = 0.0
    restart_button.visible = false
    _add_log("SHIFT %d STARTED. %s." % [shift_number, get_shift_phase()])
    _refresh()

func _add_log(message: String) -> void:
    var elapsed: int = int(shift_duration - remaining)
    var severity := "INFO"
    if "CRITICAL" in message or "FAILED" in message or "LOST" in message:
        severity = "CRIT"
    elif "FAULT" in message or "ALERT" in message or "BLOCKED" in message:
        severity = "WARN"
    var stamp := "%02d:%02d" % [int(elapsed / 60), elapsed % 60]
    log_lines.push_front("[%s] [%s] %s" % [stamp, severity, message])
    if log_lines.size() > 150:
        log_lines.resize(150)
    _render_log()

func _render_log() -> void:
    if log_label == null:
        return
    log_label.clear()
    for i in range(mini(6, log_lines.size())):
        var entry: String = log_lines[i]
        var ink := MUTED
        if "[CRIT]" in entry:
            ink = RED
        elif "[WARN]" in entry:
            ink = AMBER
        elif "[INFO]" in entry:
            ink = CYAN
        log_label.push_color(ink)
        log_label.add_text(entry + "\n")
        log_label.pop()
    # Newest records are inserted first; keep the viewer anchored at the top.
    # Fixed six-line view intentionally has no scrollbar.

func _alarm(id: String, message: String, level: int, tab: int) -> Dictionary:
    return {"id": id, "message": message, "level": level, "tab": tab}

func _gather_alarms() -> Array[Dictionary]:
    # Level 2: critical (red); level 1: warning (amber).
    # Every alarm ID is stable across repeated frames, so acknowledgements
    # persist until that condition actually clears.
    var active: Array[Dictionary] = []
    if shift_number >= 13 and incident_type != 0:
        active.append(_alarm("incident_%d" % incident_type, "COMPOUND: %s [J]" % _incident_name(), 2, 3))
    if shift_number >= 11:
        if oxygen_pct <= 25.0:
            active.append(_alarm("oxygen_critical", "OXYGEN CRITICAL: %.0f%% [G]" % oxygen_pct, 2, 2))
        elif oxygen_pct <= 50.0:
            active.append(_alarm("oxygen_low", "OXYGEN RESERVE LOW: %.0f%% [G]" % oxygen_pct, 1, 2))
        if cabin_pressure_kpa <= 65.0:
            active.append(_alarm("pressure_critical", "CABIN PRESSURE CRITICAL: %.0f kPa [H]" % cabin_pressure_kpa, 2, 2))
        elif cabin_pressure_kpa <= 80.0:
            active.append(_alarm("pressure_low", "CABIN PRESSURE LOW: %.0f kPa" % cabin_pressure_kpa, 1, 2))
    if shift_number >= 12 and pressure_leak_seconds > 0.0:
        active.append(_alarm("hull_leak", "CABIN LEAK DETECTED [H]", 2, 2))
    if shift_number >= 9:
        if reactor_temp_c >= 105.0:
            active.append(_alarm("temp_critical", "REACTOR CORE CRITICAL: %.0f C [P]" % reactor_temp_c, 2, 1))
        elif reactor_temp_c >= 85.0:
            active.append(_alarm("temp_high", "REACTOR CORE HOT: %.0f C [P]" % reactor_temp_c, 1, 1))
        if cooling_pump_fault_seconds > 0.0:
            active.append(_alarm("pump_fault", "COOLING PUMP OFFLINE", 2, 1))
    if shift_number >= 7 and inspection_remaining <= 0.0:
        active.append(_alarm("inspection_overdue", "SCHEDULED INSPECTION OVERDUE [MAINT]", 1, 7))
    if shift_number >= 7:
        for i in range(3):
            if equipment_wear[i] >= WEAR_CRITICAL:
                active.append(_alarm("wear_%d" % i, "%s WEAR CRITICAL: %.0f%% [MAINT]" % [SYSTEMS[i], equipment_wear[i]], 2 if equipment_wear[i] >= 85.0 else 1, 7))
    if shift_number >= 7 and maintenance_integrity < 35.0:
        active.append(_alarm("aux_low", "AUXILIARY STABILISER LOW [T]", 1, 0))
    for i in range(3):
        if breakers_tripped[i]:
            active.append(_alarm("breaker_%d" % i, "%s BREAKER OPEN [%d]" % [SYSTEMS[i], i+1], 2, 0))
    if _total_power() > _available_capacity():
        active.append(_alarm("bus_overload", "MAIN BUS OVERLOAD [B]", 2, 0))
    if reactor_output < REACTOR_NOMINAL:
        active.append(_alarm("reactor_sag", "REACTOR OUTPUT DERATED", 1, 0))
    if battery_charge <= 20.0 and battery_enabled:
        active.append(_alarm("battery_low", "BATTERY RESERVE LOW: %.0f%%" % battery_charge, 1, 0))
    for i in range(3):
        if power[i] < demand[i] and not breakers_tripped[i]:
            active.append(_alarm("deficit_%d" % i, "%s UNDERSUPPLIED (%d/%dU)" % [SYSTEMS[i], power[i], demand[i]], 1, 0))
        if integrity[i] < 40.0:
            active.append(_alarm("integrity_%d" % i, "%s INTEGRITY: %.0f%%" % [SYSTEMS[i], integrity[i]], 2 if integrity[i] <= 20.0 else 1, 0))
    active.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return int(a["level"]) > int(b["level"])
    )
    return active

func _sync_alarm_transitions(next_alarms: Array[Dictionary]) -> void:
    var next_ids: Array[String] = []
    for entry in next_alarms:
        next_ids.append(str(entry["id"]))
    if alarm_snapshot_ready:
        for entry in next_alarms:
            var id: String = str(entry["id"])
            if not prior_alarm_ids.has(id):
                _add_log(("CRITICAL: " if int(entry["level"]) >= 2 else "ALERT: ") + str(entry["message"]))
        for old_id in prior_alarm_ids:
            if not next_ids.has(old_id):
                _add_log("ALARM CLEARED: " + old_id.replace("_", " ").to_upper())
                acknowledged_alarm_ids.erase(old_id)
    else:
        # Do not generate synthetic 'new fault' events when loading a save.
        alarm_snapshot_ready = true
    prior_alarm_ids = next_ids

func _open_alarm(index: int) -> void:
    if finished or (game_menu != null and game_menu.is_blocking()):
        return
    if index < 0 or index >= current_alarms.size():
        return
    var entry: Dictionary = current_alarms[index]
    _set_detail_tab(clampi(int(entry.get("tab", 0)), 0, detail_pages.size() - 1))
    station_audio.effect("click")

func _jump_to_priority_fault() -> void:
    if finished or current_alarms.is_empty() or (game_menu != null and game_menu.is_blocking()):
        return
    # Prefer an unacknowledged critical fault; then any unacknowledged fault.
    # If all alarms are acknowledged, retain access to the highest severity fault.
    var target: int = 0
    for i in range(current_alarms.size()):
        var entry: Dictionary = current_alarms[i]
        if not acknowledged_alarm_ids.has(str(entry["id"])):
            target = i
            break
    _open_alarm(target)

func _acknowledge_alarm() -> void:
    if finished or (game_menu != null and game_menu.is_blocking()):
        return
    if current_alarms.is_empty():
        _action_feedback("NO ACTIVE ALARMS", false)
        _add_log("ALARM ACKNOWLEDGEMENT: NOTHING ACTIVE.")
        return
    var new_ack: int = 0
    for entry in current_alarms:
        var id: String = str(entry["id"])
        if not acknowledged_alarm_ids.has(id):
            acknowledged_alarm_ids.append(id)
            new_ack += 1
    if new_ack > 0:
        _action_feedback("%d ALARM(S) ACKNOWLEDGED" % new_ack)
        station_audio.set_alarm(false)
        station_audio.effect("click")
        _add_log("OPERATOR ACKNOWLEDGED %d ACTIVE ALARM(S); FAULTS REMAIN." % new_ack)
    _refresh()

func _operator_action_for_alarm(alarm_id: String) -> String:
    if alarm_id.begins_with("incident_"):
        return "CONTAIN INCIDENT [J] WHEN READY."
    if alarm_id == "hull_leak":
        return "SEAL CABIN [H]."
    if alarm_id.begins_with("oxygen_"):
        return "RESTORE LIFE SUPPORT AND CYCLE O2 GENERATOR [G]."
    if alarm_id.begins_with("pressure_"):
        return "CHECK LIFE SUPPORT POWER AND LEAKS [H]."
    if alarm_id.begins_with("temp_"):
        return "POWER COOLING AND USE PUMP BOOST [P]."
    if alarm_id == "pump_fault":
        return "PUMP TEMPORARILY OFFLINE; MONITOR THERMAL TAB."
    if alarm_id == "aux_low":
        return "SERVICE AUX STABILISER [T]."
    if alarm_id.begins_with("breaker_"):
        return "RESET OPEN BREAKER [1/2/3] AFTER COOLDOWN."
    if alarm_id == "bus_overload":
        return "REDUCE POWER ALLOCATION OR CONNECT BATTERY [B]."
    if alarm_id == "reactor_sag":
        return "LOW REACTOR OUTPUT: REDUCE LOAD OR USE [B]."
    if alarm_id == "battery_low":
        return "REDUCE LOAD; KEEP BATTERY RESERVE AVAILABLE."
    if alarm_id.begins_with("deficit_"):
        return "MATCH DEMAND WITH Q/A, W/S, E/D."
    if alarm_id.begins_with("integrity_"):
        return "RESTORE POWER AND CHECK DIAGNOSTICS."
    if alarm_id.begins_with("inspection_"):
        return "OPEN MAINT AND COMPLETE THE INSPECTION."
    if alarm_id.begins_with("wear_"):
        return "OPEN MAINT AND SERVICE THE WORN CIRCUIT."
    return "PRESS [F] TO VIEW FAULT; [C] TO ACKNOWLEDGE."

func _normal_operator_hint() -> String:
    if shift_number <= 2:
        return "MATCH ALL POWER DEMANDS WITH Q/A, W/S, E/D."
    if shift_number <= 4:
        return "WATCH DEMAND AND RESET TRIPPED BREAKERS [1/2/3]."
    if shift_number <= 6:
        return "WATCH REACTOR OUTPUT; USE BATTERY [B] WHEN NEEDED."
    if shift_number <= 8:
        return "KEEP AUX STABILISED [T]; CHECK MAINT INSPECTIONS."
    if shift_number <= 10:
        return "MONITOR CORE TEMPERATURE AND PUMP [P]."
    if shift_number <= 12:
        return "MONITOR OXYGEN [G], PRESSURE AND LEAKS [H]."
    return "WATCH COMPOUND INCIDENTS [J] AND ACTIVE ALARMS [F]."

func _refresh() -> void:
    var secs: int = int(ceil(remaining))
    clock_label.text = "%02d:%02d" % [int(secs / 60), secs % 60]
    if shift_label != null:
        shift_label.text = "PRACTICE / SHIFT %02d  /  %s" % [shift_number, get_shift_phase()] if practice_mode else "SHIFT %02d  /  %s" % [shift_number, get_shift_phase()]
    if maintenance_label != null:
        maintenance_label.text = "AUX STABILISER  %d%%  •  %s" % [int(ceil(maintenance_integrity)), ("READY [T]" if maintenance_cooldown <= 0.0 else "REPAIR COOLDOWN %dS" % int(ceil(maintenance_cooldown)))] if shift_number >= 7 else "AUX STABILISER  /  UNLOCKS SHIFT 07"
        maintenance_label.add_theme_color_override("font_color", RED if shift_number >= 7 and maintenance_integrity < 35.0 else CYAN)
    if maintenance_button != null:
        maintenance_button.disabled = shift_number < 7 or maintenance_cooldown > 0.0 or finished
    if temperature_label != null:
        temperature_label.text = "REACTOR CORE  %.1f°C  /  %s" % [reactor_temp_c, _thermal_status()] if shift_number >= 9 else "REACTOR THERMAL CONTROLS  /  UNLOCK SHIFT 09"
        temperature_label.add_theme_color_override("font_color", RED if reactor_temp_c >= 105.0 and shift_number >= 9 else (AMBER if reactor_temp_c >= 85.0 and shift_number >= 9 else CYAN))
    if temperature_bar != null:
        temperature_bar.value = reactor_temp_c
    if cooling_pump_button != null:
        cooling_pump_button.text = "PUMP: %s [P]" % _pump_mode_name() if shift_number >= 9 else "PUMP LOCKED"
        cooling_pump_button.disabled = finished or shift_number < 9
    if cooling_tip_label != null:
        cooling_tip_label.text = "TEMP WARNING 85°C  /  CRITICAL 105°C  /  SHUTDOWN 130°C" if shift_number >= 9 else "AUTO / BOOST COOLING CONTROL UNLOCKS AT SHIFT 09"
    if oxygen_label != null:
        oxygen_label.text = "OXYGEN RESERVE  %.0f%%" % oxygen_pct if shift_number >= 11 else "OXYGEN GENERATOR / UNLOCKS SHIFT 11"
        oxygen_label.add_theme_color_override("font_color", RED if shift_number >= 11 and oxygen_pct <= 25.0 else (AMBER if shift_number >= 11 and oxygen_pct <= 50.0 else CYAN))
    if pressure_label != null:
        pressure_label.text = "CABIN PRESSURE  %.1f kPa" % cabin_pressure_kpa if shift_number >= 11 else "PRESSURE MONITOR / UNLOCKS SHIFT 11"
        pressure_label.add_theme_color_override("font_color", RED if shift_number >= 11 and cabin_pressure_kpa <= 65.0 else (AMBER if shift_number >= 11 and cabin_pressure_kpa <= 80.0 else CYAN))
    if oxygen_bar != null:
        oxygen_bar.value = oxygen_pct
    if pressure_bar != null:
        pressure_bar.value = cabin_pressure_kpa
    if oxygen_mode_button != null:
        oxygen_mode_button.text = "OXYGEN: %s [G]" % _oxygen_mode_name() if shift_number >= 11 else "OXYGEN LOCKED"
        oxygen_mode_button.disabled = finished or shift_number < 11
    if seal_button != null:
        seal_button.text = "SEAL CABIN [H]" if pressure_leak_seconds > 0.0 else "CABIN SEALED"
        seal_button.disabled = finished or shift_number < 12 or pressure_leak_seconds <= 0.0 or seal_cooldown > 0.0
    if atmosphere_hint != null:
        atmosphere_hint.text = "KEEP OXYGEN > 0% / PRESSURE > 50 kPa  •  SEAL LEAKS WITH [H]" if shift_number >= 11 else "ATMOSPHERIC SYSTEMS UNLOCK AT SHIFT 11"
    if incident_label != null:
        incident_label.text = "ACTIVE INCIDENT  /  %s  /  %.0fS REMAINING" % [_incident_name(), incident_timer] if incident_type != 0 else ("COMPOUND INCIDENT PROTOCOL / STANDBY" if shift_number >= 13 else "COMPOUND INCIDENT PROTOCOL / UNLOCK SHIFT 13")
        incident_label.add_theme_color_override("font_color", RED if incident_type != 0 else CYAN)
    if incident_progress != null:
        incident_progress.value = incident_timer
    if incident_button != null:
        incident_button.text = "CONTAIN [J]" if incident_type != 0 else "NO ACTIVE INCIDENT"
        incident_button.disabled = finished or shift_number < 13 or incident_type == 0 or containment_cooldown > 0.0
    var allocated: int = _total_power()
    var capacity: int = _available_capacity()
    budget_label.text = "%d / %d UNITS ASSIGNED    •    %d FREE" % [allocated, capacity, maxi(0, capacity - allocated)]
    reactor_label.text = "%d / 6 UNITS" % reactor_output
    station_audio.set_operating_state(reactor_output, battery_enabled and battery_charge > 0.0, cooling_pump_mode)
    reactor_bar.value = reactor_output
    _set_bar_accent(reactor_bar, AMBER if reactor_output < REACTOR_NOMINAL else REACTOR_ORANGE)
    battery_label.text = "%d%% CHARGE" % int(ceil(battery_charge))
    battery_bar.value = battery_charge
    _set_bar_accent(battery_bar, RED if battery_charge <= 20.0 else BATTERY_GOLD)
    battery_button.text = "DISCONNECT BACKUP [B]" if battery_enabled else "CONNECT BACKUP [B]"
    battery_button.disabled = finished or (battery_charge <= 0.0 and not battery_enabled)
    bus_label.text = "REACTOR  %dU   > > >   MAIN BUS  %dU   > > >   LOAD  %dU" % [reactor_output, capacity, allocated]
    bus_label.add_theme_color_override("font_color", GREEN if allocated <= capacity else RED)
    if bus_diagram != null:
        bus_diagram.set("reactor_units", reactor_output)
        bus_diagram.set("load_units", power.duplicate())
        bus_diagram.set("demand_units", demand.duplicate())
        bus_diagram.set("battery_online", battery_enabled and battery_charge > 0.0)
        bus_diagram.set("brownout", allocated > capacity)
        bus_diagram.set("breakers_tripped", breakers_tripped.duplicate())
    current_alarms = _gather_alarms()
    _sync_alarm_transitions(current_alarms)
    _update_detail_tabs()
    _refresh_diagnostics()
    _refresh_maintenance_panel()
    var unacked: int = 0
    var critical: int = 0
    for entry in current_alarms:
        if int(entry["level"]) == 2:
            critical += 1
        if not acknowledged_alarm_ids.has(str(entry["id"])):
            unacked += 1
    alarm_acknowledged = unacked == 0
    alarm_signature = str(current_alarms[0]["id"]) if not current_alarms.is_empty() else ""
    if current_alarms.is_empty():
        alarm_label.text = "●  ALL SYSTEMS NOMINAL"
        alarm_label.add_theme_color_override("font_color", GREEN)
        alarm_summary.text = "NO ACTIVE FAULTS  /  " + _normal_operator_hint()
        alarm_summary.add_theme_color_override("font_color", GREEN)
    else:
        var top_alarm: Dictionary = current_alarms[0]
        var prefix: String = "◆  ACKNOWLEDGED" if unacked == 0 else ("▲  CRITICAL" if critical > 0 else "▲  WARNING")
        alarm_label.text = "%s  /  %d ACTIVE  /  %d NEW" % [prefix, current_alarms.size(), unacked]
        alarm_label.add_theme_color_override("font_color", MUTED if unacked == 0 else (RED if critical > 0 else AMBER))
        var extra_alarms: String = "  (+%d OTHER)" % (current_alarms.size()-1) if current_alarms.size() > 1 else ""
        alarm_summary.text = "ACTION: " + _operator_action_for_alarm(str(top_alarm["id"])) + extra_alarms
        alarm_summary.add_theme_color_override("font_color", RED if int(top_alarm["level"]) == 2 and unacked > 0 else AMBER)
    alarm_button.text = "ACK ALL [%s]" % "C"
    alarm_button.disabled = unacked == 0 or finished
    if station_audio != null:
        station_audio.set_alarm(unacked > 0 and not finished, critical > 0)
    jump_fault_button.disabled = current_alarms.is_empty() or finished
    for i in range(alarm_list_buttons.size()):
        var alarm_row: Button = alarm_list_buttons[i]
        if i < current_alarms.size():
            var entry: Dictionary = current_alarms[i]
            var acked: bool = acknowledged_alarm_ids.has(str(entry["id"]))
            alarm_row.text = "%s  %s  /  %s     [OPEN]" % ["CRIT" if int(entry["level"]) == 2 else "WARN", "ACK" if acked else "NEW", entry["message"]]
            alarm_row.add_theme_color_override("font_color", MUTED if acked else (RED if int(entry["level"]) == 2 else AMBER))
            alarm_row.disabled = finished
            alarm_row.visible = true
        elif i == 0 and current_alarms.is_empty():
            alarm_row.text = "●  ALL SYSTEMS NOMINAL"
            alarm_row.add_theme_color_override("font_color", GREEN)
            alarm_row.disabled = true
            alarm_row.visible = true
        else:
            alarm_row.visible = false
    for i in range(3):
        power_labels[i].text = "%d / 3" % power[i]
        demand_labels[i].text = "DEMAND  %d UNITS" % demand[i]
        integrity_labels[i].text = "%d%%" % int(ceil(integrity[i]))
        integrity_bars[i].value = integrity[i]
        _set_bar_accent(integrity_bars[i], RED if integrity[i] <= 30.0 else (AMBER if integrity[i] <= 60.0 else [LIFE_TEAL, COOL_BLUE, COMMS_VIOLET][i]))
        line_labels[i].text = "BUS %s  %dU" % [["A", "B", "C"][i], power[i]]
        var okay: bool = power[i] >= demand[i] and not breakers_tripped[i]
        demand_labels[i].add_theme_color_override("font_color", GREEN if okay else RED)
        line_labels[i].add_theme_color_override("font_color", [LIFE_TEAL, COOL_BLUE, COMMS_VIOLET][i] if okay else AMBER)
        integrity_labels[i].add_theme_color_override("font_color", GREEN if integrity[i] > 60.0 else (AMBER if integrity[i] > 30.0 else RED))
        subsystem_leds[i].text = "●  BREAKER TRIPPED" if breakers_tripped[i] else ("●  NOMINAL" if okay else "●  UNDERSUPPLIED")
        subsystem_leds[i].add_theme_color_override("font_color", RED if breakers_tripped[i] else (GREEN if okay else AMBER))
        if breakers_tripped[i]:
            breaker_labels[i].text = "OPEN / COOLING %dS" % int(ceil(breaker_cooldowns[i])) if breaker_cooldowns[i] > 0.0 else "OPEN / READY TO RESET"
        else:
            breaker_labels[i].text = "CLOSED / HEALTHY"
        breaker_labels[i].add_theme_color_override("font_color", RED if breakers_tripped[i] else GREEN)
        breaker_buttons[i].disabled = finished or shift_number < 3 or not breakers_tripped[i] or breaker_cooldowns[i] > 0.0
        plus_buttons[i].disabled = finished or power[i] >= MAX_SYSTEM_POWER or allocated >= capacity
        minus_buttons[i].disabled = finished or power[i] <= 0

func _label(value: String, size: int = 15, color: Color = TEXT) -> Label:
    var l := Label.new()
    l.text = value
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    return l

func _panel(dark: bool = false) -> PanelContainer:
    var p := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = PANEL_DARK if dark else PANEL
    style.border_color = BORDER
    style.set_border_width_all(1)
    style.set_corner_radius_all(7)
    style.set_content_margin_all(8)
    p.add_theme_stylebox_override("panel", style)
    return p

func _style_panel_accent(panel: PanelContainer, accent: Color) -> void:
    var border_style := panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
    border_style.border_color = accent.darkened(0.43)
    border_style.set_border_width_all(2)
    panel.add_theme_stylebox_override("panel", border_style)

func _set_bar_accent(bar: ProgressBar, accent: Color) -> void:
    # Progress bars already own a unique fill style from _bar().
    # Update only when the color changes; do not allocate every frame.
    var fill_style := bar.get_theme_stylebox("fill") as StyleBoxFlat
    if fill_style != null and fill_style.bg_color != accent:
        fill_style.bg_color = accent

func _vbox(separation: int = 12) -> VBoxContainer:
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", separation)
    return v

func _hbox(separation: int = 12) -> HBoxContainer:
    var h := HBoxContainer.new()
    h.add_theme_constant_override("separation", separation)
    return h

func _bar(maximum: float, current: float) -> ProgressBar:
    var b := ProgressBar.new()
    b.custom_minimum_size = Vector2(0, 13)
    b.max_value = maximum
    b.value = current
    b.show_percentage = false
    var fill := StyleBoxFlat.new()
    fill.bg_color = CYAN
    fill.set_corner_radius_all(3)
    b.add_theme_stylebox_override("fill", fill)
    var trough := StyleBoxFlat.new()
    trough.bg_color = Color("#07111d")
    trough.set_corner_radius_all(3)
    b.add_theme_stylebox_override("background", trough)
    return b

func _button(title: String) -> Button:
    var b := Button.new()
    b.text = title
    b.custom_minimum_size = Vector2(46, 30)
    b.add_theme_color_override("font_color", TEXT)
    b.add_theme_color_override("font_hover_color", Color.WHITE)
    var idle := StyleBoxFlat.new()
    idle.bg_color = Color("#16354a")
    idle.border_color = Color("#2c6b83")
    idle.set_border_width_all(1)
    idle.set_corner_radius_all(4)
    idle.set_content_margin_all(7)
    b.add_theme_stylebox_override("normal", idle)
    var hover := idle.duplicate()
    hover.bg_color = Color("#1f536a")
    b.add_theme_stylebox_override("hover", hover)
    return b

func _diagnostic_target_system() -> int:
    # Electrical repairs the weakest subsystem; other test modes are fixed.
    match selected_diagnostic:
        0:
            var result: int = 0
            for i in range(1, 3):
                if integrity[i] < integrity[result]:
                    result = i
            return result
        1:
            return 1
        2:
            return 0
        _:
            return -1

func _start_diagnostic_test() -> void:
    if finished or (game_menu != null and game_menu.is_blocking()):
        return
    if diagnostic_test_remaining > 0.0 or diagnostic_test_cooldown > 0.0:
        return
    # Locked equipment is not yet part of the current shift.
    if selected_diagnostic == 1 and shift_number < 9:
        return
    if selected_diagnostic == 2 and shift_number < 11:
        return
    if selected_diagnostic == 3 and shift_number < 13:
        return
    diagnostic_test_target = selected_diagnostic
    diagnostic_test_valid = -1
    diagnostic_test_remaining = 6.0
    diagnostic_test_report = "SELF-TEST RUNNING... MONITORING LIVE SYSTEM RESPONSE"
    station_audio.effect("scan")
    _add_log("DIAGNOSTIC SELF-TEST STARTED: %s." % ["ELECTRICAL", "COOLING", "HABITAT", "EMERGENCY"][diagnostic_test_target])
    station_audio.effect("click")
    _refresh_diagnostics()

func _complete_diagnostic_test() -> void:
    var diagnostic_names := ["ELECTRICAL", "COOLING", "HABITAT", "EMERGENCY"]
    if diagnostic_test_target < 0 or diagnostic_test_target >= diagnostic_names.size():
        return
    # Results reflect the *current* simulated conditions, not a random pass/fail.
    var report: String = "PASS / ALL MONITORED PARAMETERS WITHIN OPERATING LIMITS"
    match diagnostic_test_target:
        0:
            if breakers_tripped.has(true):
                report = "FAULT FOUND / ONE OR MORE CIRCUIT BREAKERS OPEN"
            elif _total_power() > _available_capacity():
                report = "FAULT FOUND / INSUFFICIENT DISTRIBUTION CAPACITY"
            elif power[0] < demand[0] or power[1] < demand[1] or power[2] < demand[2]:
                report = "FAULT FOUND / SUBSYSTEM LOAD DEFICIT"
            elif integrity[0] < 90.0 or integrity[1] < 90.0 or integrity[2] < 90.0:
                report = "ADVISORY / SUBSYSTEM INTEGRITY BELOW 90%"
        1:
            if cooling_pump_fault_seconds > 0.0:
                report = "FAULT FOUND / COOLING PUMP UNAVAILABLE"
            elif breakers_tripped[1] or power[1] < demand[1]:
                report = "FAULT FOUND / COOLING ELECTRICAL SUPPLY"
            elif reactor_temp_c >= 85.0:
                report = "FAULT FOUND / REACTOR CORE ABOVE WARNING LIMIT"
            elif integrity[1] < 90.0:
                report = "ADVISORY / COOLING CIRCUIT WEAR DETECTED"
        2:
            if pressure_leak_seconds > 0.0:
                report = "FAULT FOUND / ACTIVE HABITAT PRESSURE LEAK"
            elif oxygen_pct <= 50.0 or cabin_pressure_kpa <= 80.0:
                report = "FAULT FOUND / ATMOSPHERIC RESERVES LOW"
            elif breakers_tripped[0] or power[0] < demand[0]:
                report = "FAULT FOUND / LIFE SUPPORT POWER SUPPLY"
            elif integrity[0] < 90.0:
                report = "ADVISORY / LIFE SUPPORT CIRCUIT WEAR DETECTED"
        3:
            if incident_type != 0:
                report = "FAULT FOUND / " + _incident_name()
            else:
                report = "PASS / NO ACTIVE COMPOUND INCIDENT"
    diagnostic_test_report = report
    diagnostic_test_valid = diagnostic_test_target
    diagnostic_test_target = -1
    diagnostic_test_cooldown = 12.0
    tests_completed += 1
    _add_log("DIAGNOSTIC SELF-TEST COMPLETE: " + report)
    station_audio.effect("success")

func _update_diagnostic_maintenance(delta: float) -> void:
    diagnostic_test_cooldown = maxf(0.0, diagnostic_test_cooldown - delta)
    repair_cooldown = maxf(0.0, repair_cooldown - delta)
    if diagnostic_test_remaining > 0.0:
        diagnostic_test_remaining = maxf(0.0, diagnostic_test_remaining - delta)
        if diagnostic_test_remaining <= 0.0:
            _complete_diagnostic_test()

func _repair_diagnostic_circuit() -> void:
    if finished or (game_menu != null and game_menu.is_blocking()):
        return
    if shift_number < 7 or spare_parts <= 0 or repair_cooldown > 0.0 or diagnostic_test_remaining > 0.0:
        return
    if diagnostic_test_valid != selected_diagnostic:
        return
    var target: int = _diagnostic_target_system()
    if target < 0 or integrity[target] >= 90.0:
        return
    # Limited in-shift repair: +18% integrity, max 100%; does not reset
    # breakers, cancel pump faults, seal leaks or extinguish incidents.
    var before: float = integrity[target]
    integrity[target] = minf(100.0, integrity[target] + 18.0)
    spare_parts -= 1
    repairs_completed += 1
    _action_feedback("FIELD REPAIR COMPLETE")
    repair_cooldown = 18.0
    diagnostic_test_valid = -1 # A fresh scan is required before another repair.
    diagnostic_test_report = "REPAIR DONE / %s %.0f%% -> %.0f%%" % [SYSTEMS[target], before, integrity[target]]
    station_audio.effect("repair")
    _add_log("FIELD REPAIR: %s INTEGRITY RESTORED %.0f%% TO %.0f%%." % [SYSTEMS[target], before, integrity[target]])
    station_audio.effect("success")
    _refresh()

func _update_preventive_maintenance(delta: float) -> void:
    if shift_number < 7:
        return
    var previous: float = inspection_remaining
    inspection_remaining = maxf(-60.0, inspection_remaining - delta)
    if previous > 0.0 and inspection_remaining <= 0.0:
        inspection_was_overdue = true
        _add_log("ALERT: SCHEDULED EQUIPMENT INSPECTION OVERDUE. OPEN MAINT TAB.")
    var overdue_multiplier: float = 1.50 if inspection_remaining <= 0.0 else 1.0
    var stage_multiplier: float = 1.0 + 0.025 * float(mini(shift_number - 7, 16))
    var wear_rates := [0.19, 0.23, 0.17]  # percent per second, by circuit
    for i in range(3):
        var previous_wear: float = equipment_wear[i]
        # Higher demand slightly increases wear, without changing power rules.
        var load_multiplier: float = 1.15 if power[i] >= 3 else 1.0
        equipment_wear[i] = minf(100.0, equipment_wear[i] + wear_rates[i] * stage_multiplier * overdue_multiplier * load_multiplier * delta)
        if previous_wear < WEAR_CRITICAL and equipment_wear[i] >= WEAR_CRITICAL:
            _add_log("CRITICAL: %s WEAR EXCEEDS 80%%. PREVENTATIVE SERVICE ADVISED." % SYSTEMS[i])

func _perform_inspection() -> void:
    if finished or shift_number < 7 or inspection_action_cooldown > 0.0 or (game_menu != null and game_menu.is_blocking()):
        return
    var maximum_wear: float = equipment_wear[0]
    var worst: int = 0
    for i in range(1, 3):
        if equipment_wear[i] > maximum_wear:
            maximum_wear = equipment_wear[i]
            worst = i
    inspection_remaining = INSPECTION_INTERVAL
    inspection_action_cooldown = 3.0
    inspection_was_overdue = false
    inspections_completed += 1
    _action_feedback("INSPECTION COMPLETE")
    selected_maintenance_system = worst
    station_audio.effect("click")
    _add_log("INSPECTION #%d COMPLETE. HIGHEST WEAR: %s %.0f%%." % [inspections_completed, SYSTEMS[worst], maximum_wear])
    _refresh()

func _select_maintenance_system(index: int) -> void:
    selected_maintenance_system = clampi(index, 0, 2)
    _refresh_maintenance_panel()

func _preventive_service() -> void:
    if finished or shift_number < 7 or spare_parts <= 0 or repair_cooldown > 0.0 or diagnostic_test_remaining > 0.0 or (game_menu != null and game_menu.is_blocking()):
        return
    var index: int = selected_maintenance_system
    if equipment_wear[index] < 15.0:
        return
    var before: float = equipment_wear[index]
    equipment_wear[index] = maxf(0.0, equipment_wear[index] - 35.0)
    spare_parts -= 1
    preventive_services += 1
    repair_cooldown = 18.0  # Shares field-repair cooldown and spare-parts stock.
    diagnostic_test_valid = -1  # Service changes monitored hardware state.
    station_audio.effect("success")
    _add_log("PREVENTATIVE SERVICE: %s WEAR %.0f%% -> %.0f%%. PARTS %d." % [SYSTEMS[index], before, equipment_wear[index], spare_parts])
    _refresh()

func _maintenance_guidance() -> String:
    if shift_number < 7:
        return "LOCKED / SHIFTS 1-6 TRAIN POWER, BREAKERS AND REACTOR STABILITY."
    if inspection_remaining <= 0.0:
        return "ACTION REQUIRED: INSPECT ALL CIRCUITS TO CLEAR OVERDUE STATUS."
    if inspection_remaining <= 12.0:
        return "INSPECTION DUE SOON: OPEN MAINT AND RUN INSPECT ALL CIRCUITS."
    if equipment_wear[selected_maintenance_system] >= 15.0 and spare_parts > 0 and repair_cooldown <= 0.0:
        return "SERVICE AVAILABLE: SELECT A CIRCUIT, THEN USE A SPARE PART (-35% WEAR)."
    return "MONITOR WEAR / INSPECT BEFORE TIMER EXPIRES / SAVE PARTS FOR REPAIRS."

func _refresh_maintenance_panel() -> void:
    if inspection_status_label == null:
        return
    if shift_number < 7:
        inspection_status_label.text = "INSPECTIONS UNLOCK AT SHIFT 07"
        inspection_status_label.add_theme_color_override("font_color", MUTED)
    elif inspection_remaining <= 0.0:
        inspection_status_label.text = "INSPECTION OVERDUE BY %.0fS  |  WEAR ACCUMULATION +50%%" % absf(inspection_remaining)
        inspection_status_label.add_theme_color_override("font_color", RED)
    else:
        inspection_status_label.text = "NEXT INSPECTION IN %.0fS  |  COMPLETED %d" % [inspection_remaining, inspections_completed]
        inspection_status_label.add_theme_color_override("font_color", AMBER if inspection_remaining <= 12.0 else GREEN)
    for i in range(maintenance_readings.size()):
        var v: float = equipment_wear[i]
        maintenance_readings[i].text = "%s  /  %.0f%% WEAR" % [SYSTEMS[i], v] if shift_number >= 7 else "%s  /  LOCKED" % SYSTEMS[i]
        maintenance_readings[i].add_theme_color_override("font_color", RED if v >= WEAR_CRITICAL else (AMBER if v >= WEAR_WARNING else [LIFE_TEAL, COOL_BLUE, COMMS_VIOLET][i]))
        maintenance_bars[i].value = v
        _set_bar_accent(maintenance_bars[i], RED if v >= WEAR_CRITICAL else (AMBER if v >= WEAR_WARNING else [LIFE_TEAL, COOL_BLUE, COMMS_VIOLET][i]))
        maintenance_select_buttons[i].button_pressed = i == selected_maintenance_system
    inspect_button.disabled = finished or shift_number < 7 or inspection_action_cooldown > 0.0
    preventive_button.disabled = finished or shift_number < 7 or spare_parts <= 0 or repair_cooldown > 0.0 or diagnostic_test_remaining > 0.0 or equipment_wear[selected_maintenance_system] < 15.0
    preventive_button.text = "SERVICE (-35%%) / PARTS %d" % spare_parts if repair_cooldown <= 0.0 else "SERVICE COOLDOWN %.0fs" % repair_cooldown
    maintenance_help.text = _maintenance_guidance()

func _set_diagnostic(index: int) -> void:
    selected_diagnostic = clampi(index, 0, 3)
    _refresh_diagnostics()

func _refresh_diagnostics() -> void:
    if diagnostic_status == null:
        return
    for i in range(diagnostic_buttons.size()):
        diagnostic_buttons[i].add_theme_color_override("font_color", COOL_BLUE if i == selected_diagnostic else MUTED)
    var state: String = "NOMINAL"
    var readings: String = ""
    var cause: String = "NO ACTIVE ANOMALY IN THIS CIRCUIT."
    var action: String = "MONITOR LIVE TELEMETRY."
    var severe: bool = false
    var caution: bool = false
    match selected_diagnostic:
        0:
            var capacity: int = _available_capacity()
            var draw: int = _total_power()
            var trips: int = 0
            for i in range(3):
                if breakers_tripped[i]:
                    trips += 1
            readings = "GEN %dU | BUS %d/%dU | BAT %.0f%% | OPEN CB %d" % [reactor_output, draw, capacity, battery_charge, trips]
            if draw > capacity:
                state = "CRITICAL  -  BUS OVERLOAD"
                cause = "ALLOCATED POWER EXCEEDS AVAILABLE GENERATION."
                action = "REDUCE LOAD (Q/A W/S E/D) OR ENABLE BATTERY [B]."
                severe = true
            elif trips > 0:
                state = "CRITICAL  -  CIRCUIT BREAKER OPEN"
                cause = "ONE OR MORE SYSTEMS DISCONNECTED FROM THE BUS."
                action = "RESET THE INDICATED BREAKER [1/2/3] WHEN READY."
                severe = true
            elif reactor_output < REACTOR_NOMINAL:
                state = "WARNING  -  REACTOR DERATED"
                cause = "TEMPORARY OUTPUT SAG; POWER MARGIN REDUCED."
                action = "REDUCE ALLOCATION OR USE BATTERY [B] UNTIL RECOVERY."
                caution = true
            else:
                for i in range(3):
                    if power[i] < demand[i]:
                        state = "WARNING  -  LOAD UNDERSUPPLIED"
                        cause = "%s REQUIRES %dU; ONLY %dU ASSIGNED." % [SYSTEMS[i], demand[i], power[i]]
                        action = "ADJUST POWER USING %s." % SHORT_KEYS[i]
                        caution = true
                        break
        1:
            if shift_number < 9:
                state = "LOCKED UNTIL SHIFT 09"
                readings = "THERMAL CONTROL AND PUMP DIAGNOSTICS NOT YET INTRODUCED."
                cause = "NO THERMAL FAILURE CONDITIONS ACTIVE IN THIS SHIFT."
                action = "FOCUS ON THE POWER DISTRIBUTION NETWORK."
            else:
                readings = "CORE %.1f C | PUMP %s | FAULT %.0fs | COOL BUS %d/%dU" % [reactor_temp_c, _pump_mode_name(), cooling_pump_fault_seconds, power[1], demand[1]]
                if cooling_pump_fault_seconds > 0.0:
                    state = "CRITICAL  -  PUMP FAULT"
                    cause = "COOLING PUMP UNAVAILABLE FOR %.0f MORE SECONDS." % cooling_pump_fault_seconds
                    action = "MONITOR CORE TEMPERATURE; RESTORE COOLING AFTER FAULT."
                    severe = true
                elif breakers_tripped[1] or power[1] < demand[1]:
                    state = "WARNING  -  COOLING POWER LIMITED"
                    cause = "COOLING CIRCUIT POWER OR BREAKER NOT HEALTHY."
                    action = "RESTORE COOLING ALLOCATION OR RESET CB 2 [2]."
                    caution = true
                elif reactor_temp_c >= 105.0:
                    state = "CRITICAL  -  CORE TEMPERATURE"
                    cause = "CORE TEMPERATURE ABOVE CRITICAL THRESHOLD (105 C)."
                    action = "SELECT BOOST PUMP [P] AND MAINTAIN COOLING POWER."
                    severe = true
                elif reactor_temp_c >= 85.0:
                    state = "WARNING  -  CORE HEATING"
                    cause = "CORE TEMPERATURE ABOVE WARNING THRESHOLD (85 C)."
                    action = "SELECT BOOST PUMP [P]; MONITOR REACTOR OUTPUT."
                    caution = true
                elif cooling_pump_mode == 0:
                    state = "WARNING  -  PUMP DISABLED"
                    cause = "OPERATOR HAS SET COOLING PUMP TO OFF."
                    action = "CYCLE PUMP [P] TO AUTO OR BOOST."
                    caution = true
        2:
            if shift_number < 11:
                state = "LOCKED UNTIL SHIFT 11"
                readings = "HABITAT ATMOSPHERE NOT YET ENABLED."
                cause = "NO ATMOSPHERIC FAILURE CONDITIONS ACTIVE IN THIS SHIFT."
                action = "FOCUS ON CURRENT UNLOCKED SYSTEMS."
            else:
                readings = "O2 %.1f%% | PRESSURE %.1f kPa | GEN %s | LEAK %.0fs" % [oxygen_pct, cabin_pressure_kpa, _oxygen_mode_name(), pressure_leak_seconds]
                if pressure_leak_seconds > 0.0:
                    state = "CRITICAL  -  ACTIVE CABIN LEAK"
                    cause = "PRESSURE DECAY INCREASED BY ACTIVE LEAK."
                    action = "SEAL CABIN [H] BEFORE PRESSURE FALLS FURTHER."
                    severe = true
                elif oxygen_pct <= 25.0 or cabin_pressure_kpa <= 65.0:
                    state = "CRITICAL  -  HABITAT RESERVES"
                    cause = "OXYGEN OR PRESSURE BELOW CRITICAL THRESHOLD."
                    action = "POWER LIFE SUPPORT; SET GENERATOR [G] TO BOOST."
                    severe = true
                elif breakers_tripped[0] or power[0] < demand[0]:
                    state = "WARNING  -  LIFE SUPPORT POWER LIMITED"
                    cause = "HABITAT GENERATOR MAY NOT RECEIVE SUFFICIENT POWER."
                    action = "RESTORE LIFE SUPPORT POWER OR RESET CB 1 [1]."
                    caution = true
                elif oxygen_pct <= 50.0 or cabin_pressure_kpa <= 80.0 or oxygen_mode == 0:
                    state = "WARNING  -  ATMOSPHERIC RESERVE / GENERATOR"
                    cause = "OXYGEN LOW, PRESSURE LOW, OR OXYGEN GENERATOR OFF."
                    action = "CYCLE OXYGEN GENERATOR [G] AND MONITOR PRESSURE."
                    caution = true
        3:
            if shift_number < 13:
                state = "LOCKED UNTIL SHIFT 13"
                readings = "COMPOUND INCIDENT DIAGNOSTICS NOT YET ENABLED."
                cause = "NO COMPOUND INCIDENTS IN THIS SHIFT."
                action = "CONTINUE NORMAL SYSTEM MONITORING."
            else:
                readings = "INCIDENT %s | TIMER %.1fs | CONTAIN COOLDOWN %.1fs" % [_incident_name(), incident_timer, containment_cooldown]
                if incident_type != 0:
                    state = "CRITICAL  -  MULTI-SYSTEM INCIDENT"
                    cause = "ACTIVE %s MAY DAMAGE STATION SYSTEMS." % _incident_name()
                    action = "CONTAIN INCIDENT [J] WHEN COOLDOWN ALLOWS."
                    severe = true
                elif containment_cooldown > 0.0:
                    state = "RECOVERING  -  CONTAINMENT COOLDOWN"
                    cause = "EMERGENCY CONTAINMENT CONTROL RESETTING."
                    action = "MONITOR FOR NEW FAULTS; CONTROL AVAILABLE SOON."
                    caution = true
    diagnostic_status.text = state
    diagnostic_status.add_theme_color_override("font_color", RED if severe else (AMBER if caution else GREEN))
    diagnostic_readings.text = readings
    diagnostic_cause.text = "ASSESSMENT  /  " + cause
    diagnostic_action.text = "OPERATOR ACTION  /  " + action
    if diagnostic_test_button != null:
        var locked: bool = (selected_diagnostic == 1 and shift_number < 9) or (selected_diagnostic == 2 and shift_number < 11) or (selected_diagnostic == 3 and shift_number < 13)
        diagnostic_test_button.disabled = finished or locked or diagnostic_test_remaining > 0.0 or diagnostic_test_cooldown > 0.0
        diagnostic_test_button.text = "TEST IN PROGRESS" if diagnostic_test_remaining > 0.0 else ("TEST COOLDOWN %.0fs" % diagnostic_test_cooldown if diagnostic_test_cooldown > 0.0 else "RUN SELF-TEST (6s)")
    if diagnostic_test_progress != null:
        diagnostic_test_progress.value = 6.0 - diagnostic_test_remaining if diagnostic_test_remaining > 0.0 else (6.0 if diagnostic_test_valid >= 0 else 0.0)
    if diagnostic_test_label != null:
        diagnostic_test_label.text = diagnostic_test_report if diagnostic_test_remaining <= 0.0 else "SCANNING %s... %.0fs" % [["ELECTRICAL", "COOLING", "HABITAT", "EMERGENCY"][diagnostic_test_target], diagnostic_test_remaining]
        diagnostic_test_label.add_theme_color_override("font_color", AMBER if diagnostic_test_report.begins_with("FAULT") else COOL_BLUE)
    if diagnostic_repair_button != null:
        var target: int = _diagnostic_target_system()
        diagnostic_repair_button.disabled = finished or shift_number < 7 or spare_parts <= 0 or repair_cooldown > 0.0 or diagnostic_test_remaining > 0.0 or target < 0 or diagnostic_test_valid != selected_diagnostic or (target >= 0 and integrity[target] >= 90.0)
        diagnostic_repair_button.text = "REPAIR CIRCUIT (+18%%) / PARTS %d" % spare_parts if repair_cooldown <= 0.0 else "REPAIR COOLDOWN %.0fs" % repair_cooldown

func _set_detail_tab(index: int) -> void:
    active_detail_tab = clampi(index, 0, detail_pages.size() - 1)
    for i in range(detail_pages.size()):
        detail_pages[i].visible = i == active_detail_tab
    _update_detail_tabs()

func apply_display_preferences(high_contrast: bool, steady_alerts: bool) -> void:
    # Settings are client-local and are never written into game save slots.
    ui_high_contrast = high_contrast
    ui_steady_alerts = steady_alerts
    _update_detail_tabs()

func _update_detail_tabs() -> void:
    if detail_buttons.size() != 8 or detail_tab_styles.size() != 8:
        return
    var trips: bool = breakers_tripped.has(true)
    var bus_fault: bool = trips or _total_power() > _available_capacity() or (shift_number >= 7 and maintenance_integrity < 35.0)
    var thermal_fault: bool = shift_number >= 9 and (reactor_temp_c >= 85.0 or cooling_pump_fault_seconds > 0.0)
    var atmospheric_fault: bool = shift_number >= 11 and (oxygen_pct <= 50.0 or cabin_pressure_kpa <= 80.0 or pressure_leak_seconds > 0.0)
    var incident_fault: bool = shift_number >= 13 and incident_type != 0
    var power_fault: bool = false
    for j in range(3):
        if power[j] < demand[j] or integrity[j] < 40.0:
            power_fault = true
            break
    var maintenance_fault: bool = shift_number >= 7 and (inspection_remaining <= 0.0 or equipment_wear[0] >= WEAR_WARNING or equipment_wear[1] >= WEAR_WARNING or equipment_wear[2] >= WEAR_WARNING)
    tab_alarm_flags = [bus_fault or power_fault, thermal_fault, atmospheric_fault, incident_fault, false, not current_alarms.is_empty(), false, maintenance_fault]
    var names := ["BUS + AUX", "THERMAL", "ATMOSPHERE", "INCIDENTS", "EVENT LOG", "ALARMS", "DIAGNOSTICS", "MAINT"]
    var tab_accents := [CYAN, REACTOR_ORANGE, LIFE_TEAL, AMBER, COMMS_VIOLET, RED, COOL_BLUE, BATTERY_GOLD]
    var warning_levels: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
    for entry in current_alarms:
        var tab_index: int = clampi(int(entry.get("tab", 0)), 0, warning_levels.size() - 1)
        warning_levels[tab_index] = maxi(warning_levels[tab_index], int(entry.get("level", 1)))
        warning_levels[5] = maxi(warning_levels[5], int(entry.get("level", 1)))
    for i in range(detail_buttons.size()):
        var attention: bool = tab_alarm_flags[i]
        if attention and warning_levels[i] == 0:
            warning_levels[i] = 1
        var selected: bool = i == active_detail_tab
        var flash_active: bool = not ui_steady_alerts and fposmod(tab_flash_clock, 1.0) < 0.5
        var fault_color: Color = RED if warning_levels[i] >= 2 else AMBER
        var accent: Color = tab_accents[i]
        var prefix: String = "▶ " if selected else ("▲ " if attention else "  ")
        # Faults remain marked in text and border even with flashing disabled.
        detail_buttons[i].text = prefix + names[i]
        var ink: Color = fault_color if attention and (ui_steady_alerts or flash_active) else (accent if selected else (TEXT if ui_high_contrast else MUTED))
        detail_buttons[i].add_theme_color_override("font_color", ink)
        detail_buttons[i].add_theme_color_override("font_pressed_color", ink)
        detail_buttons[i].add_theme_color_override("font_hover_pressed_color", ink)
        var background_color: Color = Color("#21445a") if selected else Color("#102431")
        if attention and (ui_steady_alerts or flash_active):
            background_color = Color("#512638") if warning_levels[i] >= 2 else Color("#493a24")
        if ui_high_contrast:
            background_color = background_color.lightened(0.16)
        var style: StyleBoxFlat = detail_tab_styles[i]
        var outline: Color = fault_color if attention else (accent if selected else Color("#315164"))
        var border_px: int = 3 if (selected or attention or ui_high_contrast) else 1
        if style.bg_color != background_color:
            style.bg_color = background_color
        if style.border_color != outline:
            style.border_color = outline
        if style.border_width_left != border_px:
            style.set_border_width_all(border_px)
        detail_buttons[i].button_pressed = selected

func _build_ui() -> void:
    var bg := ColorRect.new()
    bg.color = BG
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(bg)
    var margins := MarginContainer.new()
    margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side in ["left", "right", "top", "bottom"]:
        margins.add_theme_constant_override("margin_" + side, 10)
    add_child(margins)
    # Fixed dashboard. No vertical or horizontal scrolling in gameplay.
    var root := _vbox(6)
    root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    root.size_flags_vertical = Control.SIZE_EXPAND_FILL
    margins.add_child(root)
    var header := _hbox()
    root.add_child(header)
    var head_left := _vbox(2)
    head_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(head_left)
    head_left.add_child(_label("OS / 07    ·    ORBITAL ENGINEERING NETWORK    ·    SECURE OPERATOR TERMINAL", 12, CYAN))
    head_left.add_child(_label("NIGHT SHIFT   /   STATION ZERO", 24))
    shift_label = _label("SHIFT 01 / POWER TRAINING", 14, CYAN)
    head_left.add_child(shift_label)
    var head_right := _vbox(2)
    header.add_child(head_right)
    head_right.add_child(_label("TIME UNTIL SHIFT HANDOVER", 11, MUTED))
    clock_label = _label("02:00", 26, CYAN)
    head_right.add_child(clock_label)
    var top := _panel(true)
    root.add_child(top)
    var top_row := _hbox(15)
    top.add_child(top_row)
    budget_label = _label("", 17)
    budget_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_row.add_child(budget_label)
    status_label = _label("ON DUTY", 16, GREEN)
    top_row.add_child(status_label)
    var alarm_panel := _panel(true)
    root.add_child(alarm_panel)
    var alarm_stack := _vbox(3)
    alarm_panel.add_child(alarm_stack)
    var alarms := _hbox(10)
    alarm_stack.add_child(alarms)
    alarm_label = _label("●  ALL SYSTEMS NOMINAL", 14, GREEN)
    alarm_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    alarms.add_child(alarm_label)
    alarm_button = _button("ACK ALL [C]")
    alarm_button.pressed.connect(_acknowledge_alarm)
    alarms.add_child(alarm_button)
    jump_fault_button = _button("GO TO FAULT [F]")
    jump_fault_button.pressed.connect(_jump_to_priority_fault)
    alarms.add_child(jump_fault_button)
    audio_button = _button("SOUND ON [M]")
    audio_button.pressed.connect(_toggle_audio)
    alarms.add_child(audio_button)
    alarm_summary = _label("NO ACTIVE FAULTS", 12, GREEN)
    alarm_summary.clip_text = true
    alarm_stack.add_child(alarm_summary)

    var power_row := _hbox(8)
    root.add_child(power_row)
    var reactor_panel := _panel()
    reactor_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _style_panel_accent(reactor_panel, REACTOR_ORANGE)
    power_row.add_child(reactor_panel)
    var reactor_stack := _vbox(8)
    reactor_panel.add_child(reactor_stack)
    reactor_stack.add_child(_label("01   PRIMARY REACTOR", 15, REACTOR_ORANGE))
    reactor_label = _label("6 / 6 UNITS", 20)
    reactor_stack.add_child(reactor_label)
    reactor_bar = _bar(6.0, 6.0)
    reactor_stack.add_child(reactor_bar)
    _set_bar_accent(reactor_bar, REACTOR_ORANGE)
    reactor_stack.add_child(_label("FAULT EVENTS CAN REDUCE AVAILABLE OUTPUT", 11, MUTED))

    var battery_panel := _panel()
    battery_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _style_panel_accent(battery_panel, BATTERY_GOLD)
    power_row.add_child(battery_panel)
    var battery_stack := _vbox(7)
    battery_panel.add_child(battery_stack)
    battery_stack.add_child(_label("02   EMERGENCY BATTERY", 15, BATTERY_GOLD))
    var battery_row := _hbox()
    battery_stack.add_child(battery_row)
    battery_label = _label("100% CHARGE", 20)
    battery_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    battery_row.add_child(battery_label)
    battery_button = _button("CONNECT BACKUP [B]")
    battery_button.pressed.connect(_toggle_battery)
    battery_row.add_child(battery_button)
    battery_bar = _bar(100.0, 100.0)
    battery_stack.add_child(battery_bar)
    _set_bar_accent(battery_bar, BATTERY_GOLD)
    battery_stack.add_child(_label("+2 BUS UNITS WHEN ENABLED  /  DRAINS ONLY WHEN NEEDED  /  FREE REACTOR CAPACITY TO RECHARGE", 11, MUTED))

    var systems_row := _hbox(12)
    systems_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root.add_child(systems_row)
    var system_accents := [LIFE_TEAL, COOL_BLUE, COMMS_VIOLET]
    for i in range(3):
        var p := _panel()
        _style_panel_accent(p, system_accents[i])
        p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        systems_row.add_child(p)
        var stack := _vbox(5)
        p.add_child(stack)
        stack.add_child(_label("0%d   %s" % [i + 4, SYSTEMS[i]], 15, system_accents[i]))
        var led := _label("●  NOMINAL", 12, GREEN)
        stack.add_child(led)
        subsystem_leds.append(led)
        var line := _label("BUS %s  2U" % ['A', 'B', 'C'][i], 13, system_accents[i])
        stack.add_child(line)
        line_labels.append(line)
        var health_row := _hbox()
        stack.add_child(health_row)
        var health_title := _label("SUBSYSTEM INTEGRITY", 12, MUTED)
        health_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        health_row.add_child(health_title)
        var health := _label("100%", 20, GREEN)
        health_row.add_child(health)
        integrity_labels.append(health)
        var bar := _bar(100.0, 100.0)
        stack.add_child(bar)
        _set_bar_accent(bar, system_accents[i])
        integrity_bars.append(bar)
        var request := _label("DEMAND  2 UNITS", 16, GREEN)
        stack.add_child(request)
        demand_labels.append(request)
        
        var breaker_row := _hbox(8)
        stack.add_child(breaker_row)
        var breaker_status := _label("CLOSED / HEALTHY", 12, GREEN)
        breaker_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        breaker_row.add_child(breaker_status)
        breaker_labels.append(breaker_status)
        var reset_cb := _button("RESET CB %d [%d]" % [i + 1, i + 1])
        reset_cb.pressed.connect(_reset_breaker.bind(i))
        breaker_row.add_child(reset_cb)
        breaker_buttons.append(reset_cb)
        stack.add_child(_label("POWER ALLOCATION", 12, MUTED))
        var inputs := _hbox(7)
        stack.add_child(inputs)
        var minus := _button("−")
        inputs.add_child(minus)
        var reading := _label("2 / 3", 22)
        reading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        reading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        inputs.add_child(reading)
        var plus := _button("+")
        inputs.add_child(plus)
        minus.pressed.connect(_shift_power.bind(i, -1))
        plus.pressed.connect(_shift_power.bind(i, 1))
        minus_buttons.append(minus)
        plus_buttons.append(plus)
        power_labels.append(reading)
        stack.add_child(_label("KEYBOARD  " + SHORT_KEYS[i], 11, MUTED))

    # Tabs only change the lower detail area. Power controls, integrity and alarms
    # stay visible continuously, so changing pages never hides vital operations.
    var tab_strip := _hbox(6)
    root.add_child(tab_strip)
    var tab_names := ["BUS + AUX", "THERMAL", "ATMOSPHERE", "INCIDENTS", "EVENT LOG", "ALARMS", "DIAGNOSTICS", "MAINT"]
    for i in range(tab_names.size()):
        var tab := _button(tab_names[i])
        tab.toggle_mode = true
        tab.custom_minimum_size.y = 35.0
        tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        tab.add_theme_font_size_override("font_size", 12)
        tab.tooltip_text = "Open " + tab_names[i] + " system (red = critical, amber = warning)"
        var tab_style := StyleBoxFlat.new()
        tab_style.bg_color = Color("#102431")
        tab_style.border_color = Color("#315164")
        tab_style.set_border_width_all(1)
        tab_style.set_corner_radius_all(5)
        tab_style.set_content_margin_all(6)
        tab.add_theme_stylebox_override("normal", tab_style)
        tab.add_theme_stylebox_override("pressed", tab_style)
        tab.add_theme_stylebox_override("hover_pressed", tab_style)
        var hover_style := tab_style.duplicate() as StyleBoxFlat
        hover_style.bg_color = Color("#28465b")
        tab.add_theme_stylebox_override("hover", hover_style)
        tab.pressed.connect(_set_detail_tab.bind(i))
        tab_strip.add_child(tab)
        detail_buttons.append(tab)
        detail_tab_styles.append(tab_style)
    var detail_host := Control.new()
    detail_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
    detail_host.custom_minimum_size.y = 214.0
    root.add_child(detail_host)
    for i in range(tab_names.size()):
        var page := VBoxContainer.new()
        page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        page.size_flags_vertical = Control.SIZE_EXPAND_FILL
        detail_host.add_child(page)
        detail_pages.append(page)
        page.visible = i == 0
    var bus_panel := _panel(true)
    detail_pages[0].add_child(bus_panel)
    _style_panel_accent(bus_panel, CYAN)
    var bus_stack := _vbox(4)
    bus_panel.add_child(bus_stack)
    bus_stack.add_child(_label("03   HIGH-VOLTAGE DISTRIBUTION  /  LIVE SINGLE-LINE DIAGRAM", 12, CYAN))
    bus_diagram = Control.new()
    bus_diagram.set_script(load("res://scripts/bus_diagram.gd"))
    bus_diagram.custom_minimum_size = Vector2(0, 153)
    bus_diagram.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bus_stack.add_child(bus_diagram)
    bus_label = _label("", 12, MUTED)
    bus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    bus_stack.add_child(bus_label)
    var aux_row := _hbox(12)
    bus_stack.add_child(aux_row)
    maintenance_label = _label("AUX STABILISER  /  UNLOCKS SHIFT 07", 13, MUTED)
    maintenance_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    aux_row.add_child(maintenance_label)
    maintenance_button = _button("SERVICE AUX [T]")
    maintenance_button.pressed.connect(_service_auxiliary)
    aux_row.add_child(maintenance_button)

    var thermal_panel := _panel(true)
    detail_pages[1].add_child(thermal_panel)
    _style_panel_accent(thermal_panel, REACTOR_ORANGE)
    var thermal_stack := _vbox(5)
    thermal_panel.add_child(thermal_stack)
    var thermal_row := _hbox(12)
    thermal_stack.add_child(thermal_row)
    temperature_label = _label("REACTOR THERMAL CONTROLS  /  UNLOCK SHIFT 09", 14, REACTOR_ORANGE)
    temperature_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    thermal_row.add_child(temperature_label)
    cooling_pump_button = _button("PUMP LOCKED")
    cooling_pump_button.pressed.connect(_cycle_cooling_pump)
    thermal_row.add_child(cooling_pump_button)
    temperature_bar = _bar(130.0, reactor_temp_c)
    thermal_stack.add_child(temperature_bar)
    _set_bar_accent(temperature_bar, REACTOR_ORANGE)
    cooling_tip_label = _label("AUTO / BOOST COOLING CONTROL UNLOCKS AT SHIFT 09", 11, MUTED)
    thermal_stack.add_child(cooling_tip_label)

    var atmosphere_panel := _panel(true)
    detail_pages[2].add_child(atmosphere_panel)
    _style_panel_accent(atmosphere_panel, LIFE_TEAL)
    var atmosphere_stack := _vbox(6)
    atmosphere_panel.add_child(atmosphere_stack)
    atmosphere_stack.add_child(_label("08   ATMOSPHERIC SYSTEMS / LIFE SUPPORT CONTROL", 13, LIFE_TEAL))
    var atmosphere_top := _hbox(12)
    atmosphere_stack.add_child(atmosphere_top)
    oxygen_label = _label("OXYGEN GENERATOR / UNLOCKS SHIFT 11", 14, CYAN)
    oxygen_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    atmosphere_top.add_child(oxygen_label)
    oxygen_mode_button = _button("OXYGEN LOCKED")
    oxygen_mode_button.pressed.connect(_cycle_oxygen_generator)
    atmosphere_top.add_child(oxygen_mode_button)
    oxygen_bar = _bar(100.0, 96.0)
    atmosphere_stack.add_child(oxygen_bar)
    _set_bar_accent(oxygen_bar, LIFE_TEAL)
    var atmosphere_bottom := _hbox(12)
    atmosphere_stack.add_child(atmosphere_bottom)
    pressure_label = _label("PRESSURE MONITOR / UNLOCKS SHIFT 11", 14, CYAN)
    pressure_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    atmosphere_bottom.add_child(pressure_label)
    seal_button = _button("CABIN SEALED")
    seal_button.pressed.connect(_seal_cabin)
    atmosphere_bottom.add_child(seal_button)
    pressure_bar = _bar(110.0, 101.0)
    atmosphere_stack.add_child(pressure_bar)
    _set_bar_accent(pressure_bar, COOL_BLUE)
    atmosphere_hint = _label("ATMOSPHERIC SYSTEMS UNLOCK AT SHIFT 11", 11, MUTED)
    atmosphere_stack.add_child(atmosphere_hint)

    var incident_panel := _panel(true)
    detail_pages[3].add_child(incident_panel)
    _style_panel_accent(incident_panel, AMBER)
    var incident_stack := _vbox(6)
    incident_panel.add_child(incident_stack)
    var incident_row := _hbox(10)
    incident_stack.add_child(incident_row)
    incident_label = _label("COMPOUND INCIDENT PROTOCOL / UNLOCK SHIFT 13", 13, CYAN)
    incident_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    incident_row.add_child(incident_label)
    incident_button = _button("NO ACTIVE INCIDENT")
    incident_button.pressed.connect(_contain_incident)
    incident_row.add_child(incident_button)
    incident_progress = _bar(18.0, 0.0)
    incident_stack.add_child(incident_progress)
    _set_bar_accent(incident_progress, AMBER)
    incident_stack.add_child(_label("SHIFT 13+: ISOLATE MULTI-SYSTEM INCIDENTS WITH [J] BEFORE THEY ESCALATE.", 11, MUTED))

    var log_panel := _panel(true)
    detail_pages[4].add_child(log_panel)
    _style_panel_accent(log_panel, COMMS_VIOLET)
    var log_stack := _vbox(5)
    log_panel.add_child(log_stack)
    log_stack.add_child(_label("ENGINEERING EVENT RECORDER  /  LATEST EVENTS  /  NO SCROLL", 13, CYAN))
    log_label = RichTextLabel.new()
    log_label.custom_minimum_size.y = 130
    log_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    log_label.bbcode_enabled = false
    log_label.scroll_active = false
    log_label.scroll_following = false
    log_label.fit_content = false
    log_label.add_theme_font_size_override("normal_font_size", 13)
    log_label.add_theme_color_override("default_color", MUTED)
    log_stack.add_child(log_label)
    var alarm_list_panel := _panel(true)
    _style_panel_accent(alarm_list_panel, RED)
    detail_pages[5].add_child(alarm_list_panel)
    var alarms_stack := _vbox(3)
    alarm_list_panel.add_child(alarms_stack)
    alarms_stack.add_child(_label("ACTIVE ALARMS / CRITICAL FIRST / [C] ACKNOWLEDGES WITHOUT CLEARING", 12, CYAN))
    for i in range(5):
        var alarm_row := _button("NO ACTIVE ALARM")
        alarm_row.custom_minimum_size.y = 25.0
        alarm_row.add_theme_font_size_override("font_size", 13)
        alarm_row.alignment = HORIZONTAL_ALIGNMENT_LEFT
        alarm_row.clip_text = true
        alarm_row.pressed.connect(_open_alarm.bind(i))
        alarms_stack.add_child(alarm_row)
        alarm_list_buttons.append(alarm_row)
    alarms_stack.add_child(_label("CLICK AN ALARM TO OPEN ITS SYSTEM. [F] JUMPS TO HIGHEST-PRIORITY NEW FAULT.", 11, MUTED))
    # Diagnostic console is an interpretation of the *current game model*.
    # It does not generate random readings or introduce new failure mechanics.
    var diagnostic_panel := _panel(true)
    detail_pages[6].add_child(diagnostic_panel)
    _style_panel_accent(diagnostic_panel, COOL_BLUE)
    var diagnostic_stack := _vbox(5)
    diagnostic_panel.add_child(diagnostic_stack)
    diagnostic_stack.add_child(_label("07 / SYSTEM DIAGNOSTICS  -  LIVE SIMULATION TELEMETRY", 12, COOL_BLUE))
    var diagnostic_body := _hbox(14)
    diagnostic_stack.add_child(diagnostic_body)
    var diagnostic_info := _vbox(4)
    diagnostic_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    diagnostic_body.add_child(diagnostic_info)
    var diagnostic_selector := _hbox(7)
    diagnostic_info.add_child(diagnostic_selector)
    var diagnostic_names := ["ELECTRICAL", "COOLING", "HABITAT", "EMERGENCY"]
    for i in range(diagnostic_names.size()):
        var select_button := _button(diagnostic_names[i])
        select_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        select_button.custom_minimum_size.y = 27.0
        select_button.pressed.connect(_set_diagnostic.bind(i))
        diagnostic_selector.add_child(select_button)
        diagnostic_buttons.append(select_button)
    diagnostic_status = _label("CHECKING SYSTEM", 14, GREEN)
    diagnostic_info.add_child(diagnostic_status)
    diagnostic_readings = _label("", 12, TEXT)
    diagnostic_info.add_child(diagnostic_readings)
    diagnostic_cause = _label("", 12, AMBER)
    diagnostic_cause.clip_text = true
    diagnostic_info.add_child(diagnostic_cause)
    diagnostic_action = _label("", 12, COOL_BLUE)
    diagnostic_action.clip_text = true
    diagnostic_info.add_child(diagnostic_action)
    var diagnostic_ops := _vbox(6)
    diagnostic_ops.custom_minimum_size.x = 275.0
    diagnostic_body.add_child(diagnostic_ops)
    diagnostic_test_button = _button("RUN SELF-TEST (6s)")
    diagnostic_test_button.pressed.connect(_start_diagnostic_test)
    diagnostic_ops.add_child(diagnostic_test_button)
    diagnostic_repair_button = _button("REPAIR CIRCUIT (+18%)")
    diagnostic_repair_button.pressed.connect(_repair_diagnostic_circuit)
    diagnostic_ops.add_child(diagnostic_repair_button)
    diagnostic_test_progress = _bar(6.0, 0.0)
    diagnostic_ops.add_child(diagnostic_test_progress)
    _set_bar_accent(diagnostic_test_progress, COOL_BLUE)
    diagnostic_test_label = _label("NO COMPLETED SELF-TEST", 11, COOL_BLUE)
    diagnostic_test_label.clip_text = true
    diagnostic_ops.add_child(diagnostic_test_label)
    var wear_panel := _panel(true)
    detail_pages[7].add_child(wear_panel)
    _style_panel_accent(wear_panel, BATTERY_GOLD)
    var wear_stack := _vbox(5)
    wear_panel.add_child(wear_stack)
    wear_stack.add_child(_label("08 / PREVENTATIVE MAINTENANCE  -  EQUIPMENT WEAR AND SCHEDULED INSPECTIONS", 12, BATTERY_GOLD))
    var inspection_row := _hbox(12)
    wear_stack.add_child(inspection_row)
    inspection_status_label = _label("INSPECTIONS UNLOCK AT SHIFT 07", 13, GREEN)
    inspection_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    inspection_row.add_child(inspection_status_label)
    inspect_button = _button("INSPECT ALL CIRCUITS")
    inspect_button.pressed.connect(_perform_inspection)
    inspection_row.add_child(inspect_button)
    var wear_row := _hbox(12)
    wear_stack.add_child(wear_row)
    var wear_accents := [LIFE_TEAL, COOL_BLUE, COMMS_VIOLET]
    for i in range(3):
        var wear_cell := _vbox(4)
        wear_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        wear_row.add_child(wear_cell)
        var wear_select := _button(SYSTEMS[i])
        wear_select.toggle_mode = true
        wear_select.pressed.connect(_select_maintenance_system.bind(i))
        wear_cell.add_child(wear_select)
        maintenance_select_buttons.append(wear_select)
        var wear_reading := _label("%s  /  0%% WEAR" % SYSTEMS[i], 12, wear_accents[i])
        wear_cell.add_child(wear_reading)
        maintenance_readings.append(wear_reading)
        var wear_bar := _bar(100.0, 0.0)
        wear_cell.add_child(wear_bar)
        _set_bar_accent(wear_bar, wear_accents[i])
        maintenance_bars.append(wear_bar)
    var service_row := _hbox(12)
    wear_stack.add_child(service_row)
    preventive_button = _button("SERVICE SELECTED / PARTS 2")
    preventive_button.pressed.connect(_preventive_service)
    service_row.add_child(preventive_button)
    maintenance_help = _label("REPAIR STOCK SHARED WITH DIAGNOSTICS", 11, MUTED)
    maintenance_help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    service_row.add_child(maintenance_help)
    var footer := _hbox()
    root.add_child(footer)
    var help := _label("Q/A LIFE   W/S COOL   E/D COMMS   B BATTERY  1/2/3 CB  T AUX  P PUMP  G O2  H SEAL  J CONTAIN  C ACK  F FAULT  M MUTE", 12, MUTED)
    help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer.add_child(help)
    restart_button = _button("RESTART SHIFT")
    restart_button.visible = false
    restart_button.pressed.connect(_reset)
    footer.add_child(restart_button)
    _set_detail_tab(0)

func _toggle_audio() -> void:
    game_menu.show_audio = not game_menu.show_audio
    game_menu._apply_audio()
    game_menu._save_settings()
    audio_button.text = "SOUND ON [M]" if game_menu.show_audio else "SOUND OFF [M]"
    _add_log("AUDIO %s." % ("ENABLED" if game_menu.show_audio else "MUTED"))

func get_save_data() -> Dictionary:
    return {
        "version": 11,
        "difficulty_mode": difficulty_mode,
        "achievements_earned": achievements_earned.duplicate(),
        "campaign_history": campaign_history.duplicate(true),
        "shift_measured_s": shift_measured_s,
        "shift_supply_deficit_s": shift_supply_deficit_s,
        "shift_bus_overload_s": shift_bus_overload_s,
        "shift_unacknowledged_s": shift_unacknowledged_s,
        "shift_inspection_overdue_s": shift_inspection_overdue_s,
        "shift_critical_s": shift_critical_s,
        "shift_integrity_sum": shift_integrity_sum,
        "shift_battery_assist_s": shift_battery_assist_s,
        "shift_successful_resets": shift_successful_resets,
        "shift_emergency_seals": shift_emergency_seals,
        "equipment_wear": equipment_wear.duplicate(),
        "inspection_remaining": inspection_remaining,
        "inspections_completed": inspections_completed,
        "preventive_services": preventive_services,
        "selected_maintenance_system": selected_maintenance_system,
        "inspection_was_overdue": inspection_was_overdue,
        "diagnostic_test_remaining": diagnostic_test_remaining,
        "diagnostic_test_cooldown": diagnostic_test_cooldown,
        "diagnostic_test_target": diagnostic_test_target,
        "diagnostic_test_valid": diagnostic_test_valid,
        "diagnostic_test_report": diagnostic_test_report,
        "spare_parts": spare_parts,
        "repair_cooldown": repair_cooldown,
        "tests_completed": tests_completed,
        "repairs_completed": repairs_completed,
        "incident_type": incident_type,
        "incident_timer": incident_timer,
        "containment_cooldown": containment_cooldown,
        "incidents_contained": incidents_contained,
        "incidents_total": incidents_total,
        "oxygen_pct": oxygen_pct,
        "cabin_pressure_kpa": cabin_pressure_kpa,
        "oxygen_mode": oxygen_mode,
        "pressure_leak_seconds": pressure_leak_seconds,
        "seal_cooldown": seal_cooldown,
        "reactor_temp_c": reactor_temp_c,
        "cooling_pump_mode": cooling_pump_mode,
        "cooling_pump_fault_seconds": cooling_pump_fault_seconds,
        "shift_number": shift_number,
        "shift_duration": shift_duration,
        "maintenance_integrity": maintenance_integrity,
        "maintenance_cooldown": maintenance_cooldown,
        "total_faults": total_faults,
        "remaining": remaining,
        "event_timer": event_timer,
        "reactor_output": reactor_output,
        "sag_timer": sag_timer,
        "battery_charge": battery_charge,
        "battery_enabled": battery_enabled,
        "event_count": event_count,
        "power": power.duplicate(),
        "demand": demand.duplicate(),
        "integrity": integrity.duplicate(),
        "breakers_tripped": breakers_tripped.duplicate(),
        "breaker_cooldowns": breaker_cooldowns.duplicate(),
        "log_lines": log_lines.duplicate(),
        "alarm_acknowledged": alarm_acknowledged,
        "alarm_signature": alarm_signature,
        "acknowledged_alarm_ids": acknowledged_alarm_ids.duplicate()
    }

func load_save_data(data: Dictionary) -> bool:
    if int(data.get("version", -1)) not in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]:
        return false
    for name in ["power", "demand", "integrity", "breakers_tripped", "breaker_cooldowns", "log_lines"]:
        if not data.has(name) or typeof(data[name]) != TYPE_ARRAY:
            return false
    for name in ["power", "demand", "integrity", "breakers_tripped", "breaker_cooldowns"]:
        if data[name].size() != 3:
            return false
    load_campaign_history(data)
    restore_achievement_awards(data)
    shift_number = clampi(int(data.get("shift_number", 1)), 1, 99)
    difficulty_mode = clampi(int(data.get("difficulty_mode", 1)), 0, 2)
    shift_duration = get_shift_duration()
    maintenance_integrity = clampf(float(data.get("maintenance_integrity", 100.0)), 0.0, 100.0)
    maintenance_cooldown = clampf(float(data.get("maintenance_cooldown", 0.0)), 0.0, 30.0)
    total_faults = maxi(0, int(data.get("total_faults", 0)))
    # Older saves have no V1.9 telemetry. Start measuring only from load.
    shift_measured_s = clampf(float(data.get("shift_measured_s", 0.0)), 0.0, get_shift_duration())
    shift_supply_deficit_s = clampf(float(data.get("shift_supply_deficit_s", 0.0)), 0.0, shift_measured_s)
    shift_bus_overload_s = clampf(float(data.get("shift_bus_overload_s", 0.0)), 0.0, shift_measured_s)
    shift_unacknowledged_s = clampf(float(data.get("shift_unacknowledged_s", 0.0)), 0.0, shift_measured_s)
    shift_inspection_overdue_s = clampf(float(data.get("shift_inspection_overdue_s", 0.0)), 0.0, shift_measured_s)
    shift_critical_s = clampf(float(data.get("shift_critical_s", 0.0)), 0.0, shift_measured_s)
    shift_integrity_sum = clampf(float(data.get("shift_integrity_sum", 0.0)), 0.0, shift_measured_s * 100.0)
    shift_battery_assist_s = clampf(float(data.get("shift_battery_assist_s", 0.0)), 0.0, shift_measured_s)
    shift_successful_resets = clampi(int(data.get("shift_successful_resets", 0)), 0, 9999)
    shift_emergency_seals = clampi(int(data.get("shift_emergency_seals", 0)), 0, 9999)
    equipment_wear = [0.0, 0.0, 0.0]
    if typeof(data.get("equipment_wear", null)) == TYPE_ARRAY and data["equipment_wear"].size() == 3:
        for i in range(3):
            equipment_wear[i] = clampf(float(data["equipment_wear"][i]), 0.0, 100.0)
    inspection_remaining = clampf(float(data.get("inspection_remaining", INSPECTION_INTERVAL)), -60.0, INSPECTION_INTERVAL)
    inspections_completed = maxi(0, int(data.get("inspections_completed", 0)))
    preventive_services = maxi(0, int(data.get("preventive_services", 0)))
    selected_maintenance_system = clampi(int(data.get("selected_maintenance_system", 0)), 0, 2)
    inspection_was_overdue = bool(data.get("inspection_was_overdue", false))
    inspection_action_cooldown = 0.0
    diagnostic_test_remaining = clampf(float(data.get("diagnostic_test_remaining", 0.0)), 0.0, 6.0)
    diagnostic_test_cooldown = clampf(float(data.get("diagnostic_test_cooldown", 0.0)), 0.0, 12.0)
    diagnostic_test_target = clampi(int(data.get("diagnostic_test_target", -1)), -1, 3)
    diagnostic_test_valid = clampi(int(data.get("diagnostic_test_valid", -1)), -1, 3)
    diagnostic_test_report = str(data.get("diagnostic_test_report", "NO COMPLETED SELF-TEST")).substr(0, 160)
    spare_parts = clampi(int(data.get("spare_parts", 2)), 0, 2)
    repair_cooldown = clampf(float(data.get("repair_cooldown", 0.0)), 0.0, 18.0)
    tests_completed = maxi(0, int(data.get("tests_completed", 0)))
    repairs_completed = maxi(0, int(data.get("repairs_completed", 0)))
    if diagnostic_test_target == -1:
        diagnostic_test_remaining = 0.0
    if diagnostic_test_remaining == 0.0:
        diagnostic_test_target = -1
    incident_type = clampi(int(data.get("incident_type", 0)), 0, 3)
    incident_timer = clampf(float(data.get("incident_timer", 0.0)), 0.0, 18.0)
    containment_cooldown = clampf(float(data.get("containment_cooldown", 0.0)), 0.0, 12.0)
    incidents_contained = maxi(0, int(data.get("incidents_contained", 0)))
    incidents_total = maxi(0, int(data.get("incidents_total", 0)))
    if incident_timer <= 0.0:
        incident_type = 0
    reactor_temp_c = clampf(float(data.get("reactor_temp_c", 62.0)), 0.0, 130.0)
    cooling_pump_mode = clampi(int(data.get("cooling_pump_mode", 1)), 0, 2)
    cooling_pump_fault_seconds = clampf(float(data.get("cooling_pump_fault_seconds", 0.0)), 0.0, 8.0)
    temp_alert_state = 0
    oxygen_pct = clampf(float(data.get("oxygen_pct", 96.0)), 0.0, 100.0)
    cabin_pressure_kpa = clampf(float(data.get("cabin_pressure_kpa", 101.0)), 0.0, 110.0)
    oxygen_mode = clampi(int(data.get("oxygen_mode", 1)), 0, 2)
    pressure_leak_seconds = clampf(float(data.get("pressure_leak_seconds", 0.0)), 0.0, 14.0)
    seal_cooldown = clampf(float(data.get("seal_cooldown", 0.0)), 0.0, 12.0)
    atmosphere_alert = 0
    remaining = clampf(float(data.get("remaining", shift_duration)), 0.1, shift_duration)
    event_timer = clampf(float(data.get("event_timer", get_event_interval())), 0.1, get_event_interval())
    reactor_output = clampi(int(data.get("reactor_output", REACTOR_NOMINAL)), 1, REACTOR_NOMINAL)
    sag_timer = clampf(float(data.get("sag_timer", 0.0)), 0.0, REACTOR_SAG_SECONDS)
    battery_charge = clampf(float(data.get("battery_charge", 100.0)), 0.0, 100.0)
    battery_enabled = bool(data.get("battery_enabled", false)) and battery_charge > 0.0
    event_count = maxi(0, int(data.get("event_count", 0)))
    power.clear()
    demand.clear()
    integrity.clear()
    breakers_tripped.clear()
    breaker_cooldowns.clear()
    for i in range(3):
        power.append(clampi(int(data["power"][i]), 0, MAX_SYSTEM_POWER))
        demand.append(clampi(int(data["demand"][i]), 0, MAX_SYSTEM_POWER))
        integrity.append(clampf(float(data["integrity"][i]), 0.0, 100.0))
        breakers_tripped.append(bool(data["breakers_tripped"][i]))
        breaker_cooldowns.append(clampf(float(data["breaker_cooldowns"][i]), 0.0, BREAKER_RESET_DELAY))
    log_lines.clear()
    for entry in data["log_lines"]:
        if log_lines.size() >= 150:
            break
        log_lines.append(str(entry).substr(0, 200))
    alarm_acknowledged = bool(data.get("alarm_acknowledged", false))
    alarm_signature = str(data.get("alarm_signature", ""))
    acknowledged_alarm_ids.clear()
    if typeof(data.get("acknowledged_alarm_ids", null)) == TYPE_ARRAY:
        for alarm_id in data["acknowledged_alarm_ids"]:
            if acknowledged_alarm_ids.size() >= 50:
                break
            acknowledged_alarm_ids.append(str(alarm_id).substr(0, 64))
    elif alarm_acknowledged and alarm_signature != "":
        # Legacy top-alarm text cannot reliably identify individual fault IDs.
        # Reset acknowledgement rather than silently muting an unrelated fault.
        alarm_acknowledged = false
    prior_alarm_ids.clear()
    alarm_snapshot_ready = false
    finished = false
    action_feedback_seconds = 0.0
    restart_button.visible = false
    status_label.text = "ON DUTY"
    status_label.add_theme_color_override("font_color", GREEN)
    station_audio.set_alarm(false)
    _render_log()
    _refresh()
    return true

func get_shift_duration() -> float:
    if shift_number <= 2:
        return 90.0
    if shift_number <= 4:
        return 105.0
    if shift_number <= 6:
        return 120.0
    return minf(240.0, 135.0 + float(shift_number - 7) * 15.0)

func get_event_interval() -> float:
    var base: float = 23.0
    if shift_number <= 2:
        base = 23.0
    elif shift_number <= 4:
        base = 19.0
    elif shift_number <= 6:
        base = 17.0
    else:
        base = maxf(13.0, 16.0 - float(shift_number - 7) * 0.5)
    return base * _difficulty_event_multiplier()

func get_shift_phase() -> String:
    if shift_number <= 2:
        return "POWER TRAINING"
    if shift_number <= 4:
        return "BREAKER OPERATIONS"
    if shift_number <= 6:
        return "REACTOR STABILITY"
    if shift_number <= 8:
        return "AUXILIARY OPERATIONS"
    if shift_number <= 10:
        return "THERMAL OPERATIONS"
    if shift_number <= 12:
        return "ATMOSPHERIC OPERATIONS"
    return "ADVANCED EMERGENCY OPERATIONS"

func start_campaign() -> void:
    practice_mode = false
    campaign_history.clear()
    achievements_earned.clear()
    achievements_new_this_shift.clear()
    shift_number = 1
    _reset()

func start_next_shift() -> void:
    practice_mode = false
    shift_number += 1
    _reset()

func retry_shift() -> void:
    _reset()

func _service_auxiliary() -> void:
    if finished or shift_number < 7 or maintenance_cooldown > 0.0 or (game_menu != null and game_menu.is_blocking()):
        return
    maintenance_integrity = minf(100.0, maintenance_integrity + 45.0)
    _action_feedback("AUX SERVICED")
    maintenance_cooldown = 16.0
    station_audio.effect("success")
    _add_log("AUXILIARY STABILISER SERVICED. INTEGRITY RECOVERED.")
    _refresh()

func _pump_mode_name() -> String:
    match cooling_pump_mode:
        0: return "OFF"
        1: return "AUTO"
        _: return "BOOST"

func _thermal_status() -> String:
    if cooling_pump_fault_seconds > 0.0:
        return "PUMP FAULT"
    if reactor_temp_c >= 105.0:
        return "CRITICAL"
    if reactor_temp_c >= 85.0:
        return "WARNING"
    return "NORMAL"

func _cycle_cooling_pump() -> void:
    if shift_number < 9 or finished or (game_menu != null and game_menu.is_blocking()):
        return
    cooling_pump_mode = (cooling_pump_mode + 1) % 3
    _action_feedback("PUMP: %s" % _pump_mode_name())
    station_audio.effect("click")
    _add_log("COOLING PUMP CONTROL SET TO %s." % _pump_mode_name())
    _refresh()

func _update_thermal(delta: float) -> void:
    if cooling_pump_fault_seconds > 0.0:
        cooling_pump_fault_seconds = maxf(0.0, cooling_pump_fault_seconds - delta)
        if cooling_pump_fault_seconds <= 0.0:
            _add_log("COOLING PUMP FAULT CLEARED; CONTROL RESTORED.")
    var powered: bool = not breakers_tripped[1] and power[1] >= demand[1]
    var cooling_rate: float = 0.0
    if powered and cooling_pump_fault_seconds <= 0.0:
        if cooling_pump_mode == 1:
            cooling_rate = 0.68
        elif cooling_pump_mode == 2:
            cooling_rate = 1.4
    # These are gameplay tuning rates, not thermodynamic calculations.
    var heat_rate: float = 0.50 + float(maxi(0, 6 - reactor_output)) * 0.12
    if incident_type == 1:
        heat_rate += 0.65
    if not powered:
        heat_rate += 0.12
    reactor_temp_c = clampf(reactor_temp_c + (heat_rate - cooling_rate) * delta, 35.0, 130.0)
    var new_alert := 0
    if reactor_temp_c >= 105.0:
        new_alert = 2
    elif reactor_temp_c >= 85.0:
        new_alert = 1
    if new_alert != temp_alert_state:
        temp_alert_state = new_alert
        if new_alert == 2:
            _add_log("CRITICAL: REACTOR CORE ABOVE 105°C! RESTORE COOLING.")
        elif new_alert == 1:
            _add_log("WARNING: REACTOR CORE ABOVE 85°C.")
        else:
            _add_log("REACTOR TEMPERATURE RETURNED TO NORMAL RANGE.")
    if reactor_temp_c >= 130.0:
        _finish(false, "REACTOR OVERHEAT SHUTDOWN.")

func _oxygen_mode_name() -> String:
    match oxygen_mode:
        0:
            return "OFF"
        1:
            return "AUTO"
        _:
            return "BOOST"

func _cycle_oxygen_generator() -> void:
    if shift_number < 11 or finished or (game_menu != null and game_menu.is_blocking()):
        return
    oxygen_mode = (oxygen_mode + 1) % 3
    _action_feedback("OXYGEN: %s" % _oxygen_mode_name())
    station_audio.effect("click")
    _add_log("OXYGEN GENERATOR SET TO %s." % _oxygen_mode_name())
    _refresh()

func _seal_cabin() -> void:
    if shift_number < 12 or finished or pressure_leak_seconds <= 0.0 or seal_cooldown > 0.0 or (game_menu != null and game_menu.is_blocking()):
        return
    pressure_leak_seconds = 0.0
    _action_feedback("CABIN SEALED")
    seal_cooldown = 8.0
    shift_emergency_seals += 1
    station_audio.effect("success")
    station_audio.effect("seal")
    _add_log("CABIN EMERGENCY SEAL ENGAGED. PRESSURE RECOVERY ACTIVE.")
    _refresh()

func _update_atmosphere(delta: float) -> void:
    seal_cooldown = maxf(0.0, seal_cooldown - delta)
    if pressure_leak_seconds > 0.0:
        pressure_leak_seconds = maxf(0.0, pressure_leak_seconds - delta)
        if pressure_leak_seconds <= 0.0:
            _add_log("CABIN LEAK AUTO-CONTAINED; PRESSURISATION RESTORING.")
    var life_powered: bool = not breakers_tripped[0] and power[0] >= demand[0]
    var generation := 0.0
    if life_powered:
        if oxygen_mode == 1:
            generation = 0.37
        elif oxygen_mode == 2:
            generation = 0.82
    # Fictional arcade balancing, not real crew oxygen dynamics.
    oxygen_pct = clampf(oxygen_pct + (generation - 0.25) * delta, 0.0, 100.0)
    var pressure_rate := 0.16 if life_powered and oxygen_mode != 0 else -0.12
    if pressure_leak_seconds > 0.0:
        pressure_rate -= 1.25
    if incident_type == 2:
        pressure_rate -= 0.8
    cabin_pressure_kpa = clampf(cabin_pressure_kpa + pressure_rate * delta, 0.0, 101.0)
    var level := 0
    if oxygen_pct <= 25.0 or cabin_pressure_kpa <= 65.0:
        level = 2
    elif oxygen_pct <= 50.0 or cabin_pressure_kpa <= 80.0:
        level = 1
    if level != atmosphere_alert:
        atmosphere_alert = level
        if level == 2:
            _add_log("CRITICAL: ATMOSPHERIC RESERVES LOW. RESTORE LIFE SUPPORT.")
        elif level == 1:
            _add_log("WARNING: OXYGEN OR CABIN PRESSURE LOW.")
        else:
            _add_log("ATMOSPHERIC CONDITIONS RETURNED TO SAFE RANGE.")
    if oxygen_pct <= 0.0 or cabin_pressure_kpa <= 50.0:
        _finish(false, "HABITAT ATMOSPHERE FAILED.")

func _incident_name() -> String:
    match incident_type:
        1:
            return "COOLANT MANIFOLD RUPTURE"
        2:
            return "HULL PRESSURE BREACH"
        3:
            return "COMMUNICATIONS BUS ARC"
        _:
            return "NONE"

func _start_compound_incident() -> void:
    # Every fourth event from Shift 13; a new event cannot overwrite an active one.
    incident_type = 1 + rng.randi_range(0, 2)
    incident_timer = 18.0
    incidents_total += 1
    station_audio.effect("incident")
    _add_log("CRITICAL: COMPOUND INCIDENT / %s. CONTAIN WITH [J]." % _incident_name())

func _update_incident(delta: float) -> void:
    containment_cooldown = maxf(0.0, containment_cooldown - delta)
    if incident_type == 0:
        return
    incident_timer = maxf(0.0, incident_timer - delta)
    if incident_timer <= 0.0:
        _add_log("WARNING: %s SUBSIDED WITHOUT OPERATOR CONTAINMENT." % _incident_name())
        incident_type = 0

func _contain_incident() -> void:
    if shift_number < 13 or finished or incident_type == 0 or containment_cooldown > 0.0 or (game_menu != null and game_menu.is_blocking()):
        return
    var name: String = _incident_name()
    incident_type = 0
    incident_timer = 0.0
    containment_cooldown = 10.0
    incidents_contained += 1
    _action_feedback("INCIDENT CONTAINED")
    station_audio.effect("success")
    _add_log("EMERGENCY CONTAINMENT COMPLETED: %s." % name)
    _refresh()
