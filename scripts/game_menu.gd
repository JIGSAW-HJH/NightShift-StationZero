extends CanvasLayer
## V2.7 public release: campaign, engineering operations and player tools.
signal menu_closed
const SAVE_PATH := "user://station_zero_save.json" # Legacy V0.6 save, still readable
const SAVE_PREFIX := "user://station_zero_slot_%d.json"
const SETTINGS_PATH := "user://station_zero_settings.cfg"
const SAVE_BACKUP_SUFFIX := ".bak"
const ACTIONS := [
    "life_up", "life_down", "cool_up", "cool_down", "comms_up", "comms_down",
    "battery", "ack", "breaker_1", "breaker_2", "breaker_3", "mute", "service", "pump", "oxygen", "seal", "contain", "jump_fault"
]
const ACTION_LABELS := [
    "Life support +", "Life support -", "Cooling +", "Cooling -",
    "Communications +", "Communications -", "Toggle battery", "Acknowledge alarm",
    "Reset breaker 1", "Reset breaker 2", "Reset breaker 3", "Mute audio", "Service auxiliary", "Cycle cooling pump", "Cycle oxygen generator", "Seal cabin leak", "Contain compound incident", "Jump to highest-priority fault"
]
const DEFAULT_KEYS := [KEY_Q, KEY_A, KEY_W, KEY_S, KEY_E, KEY_D, KEY_B, KEY_C, KEY_1, KEY_2, KEY_3, KEY_M, KEY_T, KEY_P, KEY_G, KEY_H, KEY_J, KEY_F]
const CYAN := Color("#65e2e8")
const WHITE := Color("#e7f3f7")
const MUTED := Color("#8ba6b7")
const BG := Color("#060d17")
const PANEL := Color("#102335")
const BORDER := Color("#28546a")
var game
var overlay: ColorRect
var attract_background: Control
var attract_dimmer: ColorRect
var content: VBoxContainer
var current_page := "title"
var settings_return := "title"
var in_session := false
var waiting_for_key := ""
var bindings: Dictionary = {}
var master_volume := 0.75
var ambience_volume := 0.45
var effects_volume := 0.85
var alarm_volume := 0.85
var dynamic_machinery_audio := true
var show_audio := true
var next_run_difficulty: int = 1
var high_contrast_ui: bool = false
var steady_alerts_ui: bool = false
var status_message := ""
var slots_return := "title"
var archive_return := "title"
var archive_open_records: Array = []
var archive_open_title := ""
var profile_return := "title"
var briefing_return := "title"
var result_won := false
var confirm_dialog: ConfirmationDialog

func _ready() -> void:
    game = get_parent()
    process_mode = Node.PROCESS_MODE_ALWAYS
    _load_settings()
    game.apply_display_preferences(high_contrast_ui, steady_alerts_ui)
    _apply_audio()
    overlay = ColorRect.new()
    overlay.color = BG
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(overlay)
    # Separate ambient visualisation: it NEVER advances gameplay or touches saves.
    attract_background = Control.new()
    attract_background.set_script(load("res://scripts/menu_scada_bg.gd"))
    attract_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    attract_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay.add_child(attract_background)
    attract_dimmer = ColorRect.new()
    attract_dimmer.color = Color(0.012, 0.025, 0.042, 0.57)
    attract_dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    attract_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.add_child(attract_dimmer)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(700.0, 0.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.035, 0.105, 0.16, 0.97)
    style.border_color = Color("#397d90")
    style.set_border_width_all(2)
    style.set_corner_radius_all(12)
    style.set_content_margin_all(34)
    panel.add_theme_stylebox_override("panel", style)
    center.add_child(panel)
    var scroller := ScrollContainer.new()
    scroller.custom_minimum_size = Vector2(630.0, minf(680.0, get_viewport().get_visible_rect().size.y * 0.70))
    scroller.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    panel.add_child(scroller)
    content = VBoxContainer.new()
    content.custom_minimum_size.x = 620.0
    content.add_theme_constant_override("separation", 12)
    scroller.add_child(content)
    confirm_dialog = ConfirmationDialog.new()
    confirm_dialog.title = "Confirm action"
    confirm_dialog.ok_button_text = "Confirm"
    add_child(confirm_dialog)
    show_title()

func _set_background_mode(is_title_context: bool) -> void:
    # Title/settings from title: ambient animated SCADA.
    # Pause/results/settings from pause: the real frozen station remains behind
    # a transparent dark tint, with no simulated station overlay.
    attract_background.visible = is_title_context
    attract_background.set_process(is_title_context)
    attract_dimmer.visible = is_title_context
    overlay.color = BG if is_title_context else Color(0.01, 0.02, 0.035, 0.77)

func is_blocking() -> bool:
    return overlay.visible

func _input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    var key_event := event as InputEventKey
    if waiting_for_key != "":
        get_viewport().set_input_as_handled()
        if key_event.keycode == KEY_ESCAPE:
            waiting_for_key = ""
            show_settings()
            return
        var chosen := key_event.keycode
        if chosen == KEY_NONE:
            chosen = key_event.physical_keycode
        if chosen == KEY_NONE:
            return
        for action in ACTIONS:
            if action != waiting_for_key and int(bindings.get(action, 0)) == chosen:
                status_message = "Key already assigned to %s. Choose another key." % ACTION_LABELS[ACTIONS.find(action)]
                waiting_for_key = ""
                show_settings()
                return
        bindings[waiting_for_key] = chosen
        waiting_for_key = ""
        _save_settings()
        show_settings()
        return
    if key_event.keycode == KEY_ESCAPE:
        get_viewport().set_input_as_handled()
        if current_page == "settings":
            _settings_back()
        elif current_page == "slots":
            _slots_back()
        elif current_page == "briefing":
            _briefing_back()
        elif current_page == "howto" or current_page == "credits":
            _info_back()
        elif current_page == "archive_entry":
            _show_archive_records(archive_open_records, archive_open_title)
        elif current_page == "archive_detail":
            show_archive()
        elif current_page == "archive":
            _archive_back()
        elif current_page == "profile":
            _profile_back()
        elif current_page == "save_health":
            _health_back()
        elif current_page == "result":
            show_title()
        elif in_session and overlay.visible:
            resume_game()
        elif in_session:
            show_pause()
        return

func action_for_key(code: int) -> String:
    for action in ACTIONS:
        if int(bindings.get(action, 0)) == code:
            return action
    return ""

func _clear() -> void:
    for child in content.get_children():
        content.remove_child(child)
        child.queue_free()

func _label(value: String, size: int = 18, color: Color = WHITE) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_color_override("font_color", color)
    label.add_theme_font_size_override("font_size", size)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    return label

func _button(value: String, callback: Callable) -> Button:
    var button := Button.new()
    button.text = value
    button.custom_minimum_size = Vector2(0.0, 44.0)
    button.add_theme_font_size_override("font_size", 17)
    button.pressed.connect(callback)
    content.add_child(button)
    return button

func _heading(subtitle: String) -> void:
    content.add_child(_label("NIGHT SHIFT", 38, CYAN))
    content.add_child(_label("STATION ZERO  //  ENGINEERING DIVISION", 18, WHITE))
    content.add_child(_label(subtitle, 15, MUTED))
    content.add_child(HSeparator.new())

func _notice() -> void:
    if status_message != "":
        content.add_child(_label(status_message, 14, CYAN))
        status_message = ""

func show_title() -> void:
    current_page = "title"
    overlay.show()
    _set_background_mode(true)
    _clear()
    _heading("GITHUB GAME OFF 2026  •  SHIFT")
    _button("NEW CAMPAIGN", _new_game_request)
    _button("OPERATOR BRIEFING / QUICK START", show_operator_briefing)
    _button("OPERATIONS ARCHIVE / CAMPAIGN RECORDS", show_archive)
    _button("OPERATOR PROFILE / ACHIEVEMENTS", show_operator_profile)
    var has_save := FileAccess.file_exists(SAVE_PATH)
    for i in range(1, 4):
        has_save = has_save or FileAccess.file_exists(SAVE_PREFIX % i)
    _button("CONTINUE / LOAD GAME", _show_load_slots).disabled = not has_save
    _button("SAVE SLOT HEALTH CHECK", show_save_health)
    _button("HOW TO PLAY", show_howto)
    _button("SETTINGS", show_settings)
    _button("CREDITS", show_credits)
    _button("EXIT GAME", _exit_game)
    _notice()

func show_operator_profile() -> void:
    if current_page != "profile":
        profile_return = current_page
    current_page = "profile"
    overlay.show()
    _set_background_mode(profile_return == "title")
    _clear()
    _heading("OPERATOR PROFILE  //  ENGINEERING ACHIEVEMENTS")
    content.add_child(_label("ACHIEVEMENTS ARE TRACKED SEPARATELY FOR EACH SAVED CAMPAIGN.", 12, MUTED))
    if in_session and not game.practice_mode:
        _button("CURRENT CAMPAIGN / %d ACHIEVEMENTS" % game.achievements_earned.size(), _show_current_profile)
    for slot in range(1, 4):
        var data: Dictionary = _read_slot(slot)
        var button := _button("SAVE SLOT %d  /  VIEW OPERATOR RECORD" % slot, _show_slot_profile.bind(slot))
        button.disabled = data.is_empty()
    _button("BACK", _profile_back)

func _show_current_profile() -> void:
    _show_profile_records(game.achievements_earned, "CURRENT CAMPAIGN", game.get_operator_rank())

func _show_slot_profile(slot: int) -> void:
    var data: Dictionary = _read_slot(slot)
    var ids: Array[String] = []
    var raw: Variant = data.get("achievements_earned", [])
    if typeof(raw) == TYPE_ARRAY:
        for item in raw:
            var id: String = str(item)
            if not ids.has(id):
                ids.append(id)
    # Older save formats have no award list: reconstruct from archived
    # shift records, without modifying the save file.
    if ids.is_empty():
        var archive: Variant = data.get("campaign_history", [])
        if typeof(archive) == TYPE_ARRAY:
            ids = _achievements_from_records(archive)
    var rank: String = _rank_from_award_count(ids.size())
    _show_profile_records(ids, "SAVE SLOT %d" % slot, rank)

func _achievements_from_records(records: Array) -> Array[String]:
    var awards: Array[String] = []
    var failed: Array[int] = []
    var wins: int = 0
    for item in records:
        if typeof(item) != TYPE_DICTIONARY:
            continue
        var shift: int = int(item.get("shift", 0))
        if str(item.get("result", "")) != "COMPLETE":
            if not failed.has(shift):
                failed.append(shift)
            continue
        wins += 1
        var candidates := ["first_watch"]
        if int(item.get("score", 0)) >= 90:
            candidates.append("ace_operator")
        if float(item.get("overload_s", 9999.0)) <= 1.0:
            candidates.append("steady_grid")
        if float(item.get("deficit_s", 9999.0)) <= 2.0:
            candidates.append("load_balancer")
        if shift >= 3 and int(item.get("faults", 0)) >= 1 and float(item.get("unack_s", 9999.0)) <= 5.0:
            candidates.append("composed")
        if shift >= 7 and int(item.get("inspections", 0)) >= 1 and float(item.get("overdue_s", 9999.0)) <= 1.0:
            candidates.append("maintenance_pro")
        if shift >= 13 and int(item.get("incidents", 0)) >= 1 and int(item.get("contained", -1)) >= int(item.get("incidents", 0)):
            candidates.append("incident_commander")
        if failed.has(shift):
            candidates.append("second_chance")
        for id in candidates:
            if not awards.has(id):
                awards.append(id)
    if wins >= 10:
        awards.append("veteran")
    return awards

func _rank_from_award_count(count: int) -> String:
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

func _show_profile_records(ids: Array[String], source: String, rank: String) -> void:
    current_page = "profile"
    overlay.show()
    _clear()
    _heading("OPERATOR PROFILE  //  " + source)
    content.add_child(_label("RANK: %s   /   ACHIEVEMENTS: %d OF %d" % [rank, ids.size(), game.get_achievement_catalog().size()], 18, CYAN))
    content.add_child(HSeparator.new())
    for award in game.get_achievement_catalog():
        var earned: bool = ids.has(str(award["id"]))
        var prefix: String = "[EARNED]  " if earned else "[LOCKED]  "
        content.add_child(_label(prefix + str(award["title"]), 15, CYAN if earned else MUTED))
        content.add_child(_label(str(award["description"]), 12, WHITE if earned else MUTED))
    _button("BACK TO OPERATOR PROFILE", show_operator_profile)

func _profile_back() -> void:
    if profile_return == "pause":
        show_pause()
    elif profile_return == "result":
        show_result(result_won, "SHIFT COMPLETE" if result_won else "STATION LOST")
    elif profile_return == "archive":
        show_archive()
    else:
        show_title()

func show_archive() -> void:
    if current_page != "archive" and current_page != "archive_detail":
        archive_return = current_page
    current_page = "archive"
    overlay.show()
    _set_background_mode(archive_return == "title")
    _clear()
    _heading("OPERATIONS ARCHIVE  //  CAMPAIGN RECORDS")
    content.add_child(_label("RESULTS ARE SAVED WITH EACH CAMPAIGN SLOT, NOT SHARED BETWEEN SLOTS.", 13, MUTED))
    if in_session and not game.practice_mode:
        _button("CURRENT CAMPAIGN  /  %d RECORDED SHIFTS" % game.campaign_history.size(), _show_current_archive)
    for slot in range(1, 4):
        var data: Dictionary = _read_slot(slot)
        var history: Variant = data.get("campaign_history", [])
        var number: int = history.size() if typeof(history) == TYPE_ARRAY else 0
        var title: String = "SAVE SLOT %d  /  %d RECORDED SHIFTS" % [slot, number]
        var button := _button(title, _show_slot_archive.bind(slot))
        button.disabled = data.is_empty()
    _button("BACK", _archive_back)

func _show_current_archive() -> void:
    _show_archive_records(game.campaign_history, "CURRENT CAMPAIGN / UNSAVED RESULTS INCLUDED")

func _show_slot_archive(slot: int) -> void:
    var data: Dictionary = _read_slot(slot)
    var history: Variant = data.get("campaign_history", [])
    if typeof(history) != TYPE_ARRAY:
        history = []
    _show_archive_records(history, "SAVE SLOT %d / SAVED OPERATIONS RECORD" % slot)

func _show_archive_records(records: Array, title: String) -> void:
    archive_open_records = records.duplicate(true)
    archive_open_title = title
    current_page = "archive_detail"
    overlay.show()
    _clear()
    _heading("OPERATIONS ARCHIVE  //  SHIFT HISTORY")
    content.add_child(_label(title, 14, CYAN))
    var verified: Array[Dictionary] = []
    for item in records:
        if typeof(item) == TYPE_DICTIONARY and item.has("shift") and item.has("score"):
            verified.append(item)
    if verified.is_empty():
        content.add_child(_label("NO RECORDED RESULTS YET. FINISH A CAMPAIGN SHIFT, THEN SAVE TO A SLOT.", 14, MUTED))
    else:
        var points: int = 0
        var victories: int = 0
        var best: int = 0
        for entry in verified:
            var score: int = clampi(int(entry.get("score", 0)), 0, 100)
            points += score
            best = maxi(best, score)
            if str(entry.get("result", "")) == "COMPLETE":
                victories += 1
        content.add_child(_label("ATTEMPTS %d   |   COMPLETED %d   |   MEAN SCORE %.1f   |   BEST %d" % [verified.size(), victories, float(points) / float(verified.size()), best], 15, WHITE))
        content.add_child(_label("MOST RECENT FIRST  /  LAST %d OF %d RECORDS" % [mini(12, verified.size()), verified.size()], 12, MUTED))
        for index in range(verified.size() - 1, maxi(-1, verified.size() - 13), -1):
            var entry: Dictionary = verified[index]
            var score: int = clampi(int(entry.get("score", 0)), 0, 100)
            var color: Color = Color("#77e3ae") if score >= 75 else (Color("#ffc56e") if score >= 45 else Color("#ff7187"))
            var row: String = "SHIFT %02d  /  %s  /  %s  %d/100  /  %s" % [int(entry.get("shift", 1)), str(entry.get("result", "FAILED")), str(entry.get("grade", "E")), score, str(entry.get("date", ""))]
            var row_button := _button(row, _show_archive_entry.bind(entry))
            row_button.add_theme_color_override("font_color", color)
        var last: Dictionary = verified.back()
        content.add_child(HSeparator.new())
        content.add_child(_label("LATEST IMPROVEMENT: " + str(last.get("focus", "NOT RECORDED")), 12, CYAN))
    _button("BACK TO ARCHIVE", show_archive)

func _show_archive_entry(entry: Dictionary) -> void:
    current_page = "archive_entry"
    overlay.show()
    _clear()
    _heading("OPERATIONS ARCHIVE  //  SHIFT DEBRIEF")
    var score: int = clampi(int(entry.get("score", 0)), 0, 100)
    var tone: Color = Color("#77e3ae") if score >= 75 else (Color("#ffc56e") if score >= 45 else Color("#ff7187"))
    content.add_child(_label("SHIFT %02d  /  %s  /  GRADE %s  /  %d OF 100" % [int(entry.get("shift", 1)), str(entry.get("result", "FAILED")), str(entry.get("grade", "E")), score], 19, tone))
    content.add_child(_label("RECORDED: " + str(entry.get("date", "DATE NOT AVAILABLE")), 12, MUTED))
    content.add_child(HSeparator.new())
    content.add_child(_label("DURATION TRACKED %.1fs   /   UNDERSUPPLY %.1fs" % [float(entry.get("tracked_s", 0.0)), float(entry.get("deficit_s", 0.0))], 15, WHITE))
    content.add_child(_label("OVERLOAD %.1fs   /   UNACKNOWLEDGED ALARMS %.1fs" % [float(entry.get("overload_s", 0.0)), float(entry.get("unack_s", 0.0))], 15, WHITE))
    content.add_child(_label("CRITICAL %.1fs   /   INSPECTIONS OVERDUE %.1fs" % [float(entry.get("critical_s", 0.0)), float(entry.get("overdue_s", 0.0))], 15, WHITE))
    content.add_child(_label("BREAKER TRIPS %d   /   INCIDENTS CONTAINED %d OF %d" % [int(entry.get("faults", 0)), int(entry.get("contained", 0)), int(entry.get("incidents", 0))], 15, WHITE))
    content.add_child(_label("INSPECTIONS %d   /   FIELD REPAIRS %d" % [int(entry.get("inspections", 0)), int(entry.get("field_repairs", 0))], 15, WHITE))
    content.add_child(HSeparator.new())
    content.add_child(_label("FINAL EVENT: " + str(entry.get("reason", "NO EVENT RECORDED")), 13, MUTED))
    content.add_child(_label("RECOMMENDATION: " + str(entry.get("focus", "NO ADVICE RECORDED")), 13, CYAN))
    _button("BACK TO SHIFT HISTORY", _return_to_archive_records)

func _return_to_archive_records() -> void:
    _show_archive_records(archive_open_records, archive_open_title)

func _archive_back() -> void:
    if archive_return == "pause":
        show_pause()
    elif archive_return == "result":
        show_result(result_won, "SHIFT COMPLETE" if result_won else "STATION LOST")
    else:
        show_title()

func show_pause() -> void:
    if game.finished:
        show_result(result_won, "SHIFT ENDED")
        return
    current_page = "pause"
    overlay.show()
    _set_background_mode(false)
    game.station_audio.set_alarm(false)
    _clear()
    _heading("SHIFT %02d PAUSED  //  OPERATIONS SUSPENDED" % game.shift_number)
    _button("RESUME SHIFT", resume_game)
    _button("SAVE GAME", _show_save_slots)
    _button("OPERATIONS ARCHIVE", show_archive)
    _button("OPERATOR PROFILE / ACHIEVEMENTS", show_operator_profile)
    _button("LOAD GAME", _show_load_slots)
    _button("SAVE SLOT HEALTH CHECK", show_save_health)
    _button("OPERATOR BRIEFING", show_operator_briefing)
    _button("HOW TO PLAY", show_howto)
    _button("SETTINGS", show_settings)
    _button("NEW CAMPAIGN", _new_game_request)
    _button("RETURN TO MAIN MENU", _return_to_title)
    _button("EXIT GAME", _exit_game)
    _notice()

func show_result(won: bool, reason: String) -> void:
    result_won = won
    in_session = true
    current_page = "result"
    overlay.show()
    _set_background_mode(false)
    game.station_audio.set_alarm(false)
    _clear()
    _heading("SHIFT %02d  /  %s" % [game.shift_number, "COMPLETE" if won else "STATION LOST"])
    content.add_child(_label("DIFFICULTY: %s" % game.difficulty_name(), 13, MUTED))
    var report: Dictionary = game.get_shift_debrief()
    var grade_color: Color = Color("#77e3ae") if int(report["score"]) >= 75 else (Color("#ffc56e") if int(report["score"]) >= 45 else Color("#ff7187"))
    content.add_child(_label("OPERATIONAL DEBRIEF  /  GRADE %s  /  %d OF 100" % [report["grade"], report["score"]], 21, grade_color))
    content.add_child(_label("INTEGRITY %d/35   |   POWER %d/30   |   BUS %d/15   |   ALARMS %d/10   |   MAINT %d/10" % [report["integrity_pts"], report["supply_pts"], report["bus_pts"], report["alarm_pts"], report["maintenance_pts"]], 13, WHITE))
    content.add_child(_label("TRACKED %.0fs  |  UNDERSUPPLY %.1fs  |  OVERLOAD %.1fs  |  UNACK ALARMS %.1fs" % [report["tracked_s"], report["deficit_s"], report["overload_s"], report["unack_s"]], 13, MUTED))
    content.add_child(_label("CRITICAL CONDITIONS %.1fs  |  BATTERY SUPPORT %.1fs  |  BREAKER RESETS %d  |  CABIN SEALS %d" % [report["critical_s"], report["battery_assist_s"], report["reset_count"], report["seal_count"]], 13, MUTED))
    if game.shift_number >= 7:
        content.add_child(_label("INSPECTION OVERDUE %.1fs  |  SELF-TESTS %d  |  FIELD REPAIRS %d" % [report["overdue_s"], game.tests_completed, game.repairs_completed], 13, MUTED))
    content.add_child(_label("NEXT IMPROVEMENT: " + str(report["focus"]), 13, CYAN))

    if not game.practice_mode:
        content.add_child(_label("OPERATOR RANK: %s  /  %d OF %d ACHIEVEMENTS" % [game.get_operator_rank(), game.achievements_earned.size(), game.get_achievement_catalog().size()], 14, CYAN))
        for id in game.achievements_new_this_shift:
            for award in game.get_achievement_catalog():
                if str(award["id"]) == id:
                    content.add_child(_label("NEW ACHIEVEMENT: " + str(award["title"]), 15, Color("#f4d374")))
                    break
    content.add_child(_label(reason, 19, CYAN if won else Color("#ff7187")))
    content.add_child(_label("Duration: %ds   •   Emergencies: %d   •   Breaker trips: %d" % [int(game.shift_duration), game.event_count, game.total_faults], 15, WHITE))
    content.add_child(_label("Battery remaining: %d%%   •   Average subsystem integrity: %d%%" % [int(game.battery_charge), int((game.integrity[0] + game.integrity[1] + game.integrity[2]) / 3.0)], 15, MUTED))
    if game.shift_number >= 13:
        content.add_child(_label("Compound incidents contained: %d / %d" % [game.incidents_contained, game.incidents_total], 15, CYAN))
    if game.shift_number >= 7:
        content.add_child(_label("Maintenance inspections: %d   •   Preventative services: %d   •   Parts remaining: %d" % [game.inspections_completed, game.preventive_services, game.spare_parts], 15, MUTED))
    if won:
        content.add_child(_label("UP NEXT: SHIFT %02d  /  %s" % [game.shift_number + 1, _next_phase()], 16, CYAN))
        _button("START NEXT SHIFT", _start_next_shift)
    else:
        _button("RETRY THIS SHIFT", _retry_shift)
    content.add_child(_label("RECORD ADDED TO CURRENT CAMPAIGN. SAVE TO A SLOT TO KEEP IT.", 12, MUTED))
    _button("OPERATIONS ARCHIVE", show_archive)
    _button("OPERATOR PROFILE / ACHIEVEMENTS", show_operator_profile)
    _button("SAVE CAMPAIGN TO SLOT", _show_save_slots)
    _button("HOW TO PLAY", show_howto)
    _button("MAIN MENU", show_title)
    _button("EXIT GAME", _exit_game)

func _next_phase() -> String:
    var next_num: int = game.shift_number + 1
    if next_num <= 2:
        return "POWER TRAINING"
    if next_num <= 4:
        return "BREAKER OPERATIONS"
    if next_num <= 6:
        return "REACTOR STABILITY"
    if next_num <= 8:
        return "AUXILIARY OPERATIONS"
    if next_num <= 10:
        return "THERMAL OPERATIONS"
    if next_num <= 12:
        return "ATMOSPHERIC OPERATIONS"
    return "ADVANCED EMERGENCY OPERATIONS"

func _start_next_shift() -> void:
    game.start_next_shift()
    resume_game()

func _retry_shift() -> void:
    game.retry_shift()
    resume_game()

func _save_payload_status(data: Dictionary) -> String:
    if data.is_empty():
        return "INVALID OR UNREADABLE JSON"
    var version: int = int(data.get("version", -1))
    if version < 1 or version > 11:
        return "UNSUPPORTED VERSION"
    for field in ["power", "demand", "integrity", "breakers_tripped", "breaker_cooldowns", "log_lines"]:
        if typeof(data.get(field, null)) != TYPE_ARRAY:
            return "MISSING / INVALID FIELD: " + field.to_upper()
    for field in ["power", "demand", "integrity", "breakers_tripped", "breaker_cooldowns"]:
        if data[field].size() != 3:
            return "INVALID CIRCUIT COUNT: " + field.to_upper()
    if typeof(data.get("shift_number", null)) != TYPE_FLOAT and typeof(data.get("shift_number", null)) != TYPE_INT:
        return "INVALID SHIFT INDEX"
    return "VALID V%d / SHIFT %02d" % [version, clampi(int(data.get("shift_number", 1)), 1, 99)]

func _save_path_status(path: String) -> String:
    if not FileAccess.file_exists(path):
        return "EMPTY"
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return "UNREADABLE FILE"
    var raw: String = file.get_as_text()
    file.close()
    if raw.length() > 2097152:
        return "FILE TOO LARGE"
    var parsed: Variant = JSON.parse_string(raw)
    if typeof(parsed) != TYPE_DICTIONARY:
        return "INVALID JSON"
    return _save_payload_status(parsed)

func show_save_health() -> void:
    current_page = "save_health"
    overlay.show()
    _set_background_mode(not in_session)
    _clear()
    _heading("SAVE SLOT HEALTH CHECK  //  READ-ONLY AUDIT")
    content.add_child(_label("Checks save-file structure and version only; it does not modify any file or start a shift.", 13, MUTED))
    for slot in range(1, 4):
        var path: String = SAVE_PREFIX % slot
        var result: String = _save_path_status(path)
        var ink: Color = Color("#77e3ae") if result.begins_with("VALID") else (MUTED if result == "EMPTY" else Color("#ffc56e"))
        content.add_child(_label("SLOT %d  /  %s" % [slot, result], 16, ink))
        if FileAccess.file_exists(path + SAVE_BACKUP_SUFFIX):
            content.add_child(_label("BACKUP AVAILABLE  /  " + _save_path_status(path + SAVE_BACKUP_SUFFIX), 12, MUTED))
            _button("RESTORE SLOT %d FROM BACKUP" % slot, _request_restore_backup.bind(slot))
    var legacy: String = _save_path_status(SAVE_PATH)
    content.add_child(_label("LEGACY SAVE  /  " + legacy, 13, MUTED))
    _button("RECHECK", show_save_health)
    _button("BACK", _health_back)
    _notice()

func _health_back() -> void:
    if in_session and not game.finished:
        show_pause()
    elif in_session and game.finished:
        show_result(result_won, "SHIFT COMPLETE" if result_won else "STATION LOST")
    else:
        show_title()

func _request_restore_backup(slot: int) -> void:
    var backup_path: String = (SAVE_PREFIX % slot) + SAVE_BACKUP_SUFFIX
    if not _save_path_status(backup_path).begins_with("VALID"):
        status_message = "Backup failed structural validation. No files changed."
        show_save_health()
        return
    _confirm("Restore Slot %d?" % slot, "Replaces the current save in this slot with the existing backup.", _restore_backup.bind(slot))

func _restore_backup(slot: int) -> void:
    var path: String = SAVE_PREFIX % slot
    var backup_path: String = path + SAVE_BACKUP_SUFFIX
    if not _save_path_status(backup_path).begins_with("VALID"):
        status_message = "Backup invalid. No files changed."
        show_save_health()
        return
    var backup_bytes: PackedByteArray = FileAccess.get_file_as_bytes(backup_path)
    if backup_bytes.is_empty():
        status_message = "Backup unreadable. No files changed."
        show_save_health()
        return
    var target: FileAccess = FileAccess.open(path, FileAccess.WRITE)
    if target == null:
        status_message = "Could not open save slot for restore."
    else:
        target.store_buffer(backup_bytes)
        target.close()
        status_message = "Backup restored to slot %d." % slot
    show_save_health()

func _show_save_slots() -> void:
    if game.practice_mode:
        status_message = "Practice runs cannot be saved to campaign slots."
        show_pause()
        return
    slots_return = current_page
    _show_slots(true)

func _show_load_slots() -> void:
    slots_return = current_page
    _show_slots(false)

func _show_slots(saving: bool) -> void:
    current_page = "slots"
    overlay.show()
    _clear()
    _heading("SAVE SLOTS  //  %s" % ("SELECT DESTINATION" if saving else "SELECT SAVED SHIFT"))
    for i in range(1, 4):
        var path: String = SAVE_PREFIX % i
        var exists := FileAccess.file_exists(path)
        var desc := "SLOT %d  /  EMPTY" % i
        var status: String = _save_path_status(path) if exists else "EMPTY"
        if exists:
            desc = "SLOT %d  /  %s" % [i, status]
        var btn := _button(desc + ("  •  OVERWRITE" if saving and exists else ""), _save_to_slot.bind(i) if saving else _load_from_slot.bind(i))
        btn.disabled = not saving and (not exists or not status.begins_with("VALID"))
    if not saving and FileAccess.file_exists(SAVE_PATH):
        _button("LEGACY V0.6 SAVE", _load_legacy_save)
    _button("BACK", _slots_back)
    _notice()

func _slots_back() -> void:
    if slots_return == "pause":
        show_pause()
    elif slots_return == "result":
        show_result(result_won, "SHIFT COMPLETE" if result_won else "STATION LOST")
    else:
        show_title()

func _save_to_slot(slot: int) -> void:
    var path: String = SAVE_PREFIX % slot
    if FileAccess.file_exists(path):
        _confirm("Overwrite Save Slot %d?" % slot, "The previous save will be replaced.", _write_slot.bind(slot))
    else:
        _write_slot(slot)

func _write_slot(slot: int) -> void:
    var path: String = SAVE_PREFIX % slot
    # Keep one recoverable copy of the previous valid save before overwriting.
    if FileAccess.file_exists(path):
        if not _save_path_status(path).begins_with("VALID"):
            status_message = "Existing slot is invalid. Use the health check before overwriting."
            _show_slots(true)
            return
        var original: PackedByteArray = FileAccess.get_file_as_bytes(path)
        if original.is_empty():
            status_message = "Could not back up the previous slot. Save cancelled."
            _show_slots(true)
            return
        var backup := FileAccess.open(path + SAVE_BACKUP_SUFFIX, FileAccess.WRITE)
        if backup == null:
            status_message = "Could not create safety backup. Save cancelled."
            _show_slots(true)
            return
        backup.store_buffer(original)
        backup.close()
    var file := FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        status_message = "Could not save slot %d." % slot
        _show_slots(true)
        return
    var data: Dictionary = game.get_save_data()
    if game.finished and result_won:
        data["shift_number"] = game.shift_number + 1
        data["remaining"] = -1.0
    elif game.finished:
        data["remaining"] = -1.0
    file.store_string(JSON.stringify(data, "\t"))
    file.close()
    status_message = "Saved to slot %d." % slot
    _show_slots(true)

func _read_slot(slot: int) -> Dictionary:
    var file := FileAccess.open(SAVE_PREFIX % slot, FileAccess.READ)
    if file == null:
        return {}
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) == TYPE_DICTIONARY:
        return parsed
    return {}

func _load_from_slot(slot: int) -> void:
    var data: Dictionary = _read_slot(slot)
    if data.is_empty():
        status_message = "Save slot %d could not be read." % slot
        _show_slots(false)
        return
    if in_session and not game.finished:
        _confirm("Load Save Slot %d?" % slot, "Unsaved progress will be replaced.", _apply_loaded.bind(data))
    else:
        _apply_loaded(data)

func _load_legacy_save() -> void:
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        status_message = "Legacy save could not be read."
        _show_slots(false)
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) != TYPE_DICTIONARY:
        status_message = "Invalid legacy save."
        _show_slots(false)
        return
    _apply_loaded(parsed)

func _apply_loaded(data: Dictionary) -> void:
    var save_status: String = _save_payload_status(data)
    if not save_status.begins_with("VALID"):
        status_message = "Save rejected: " + save_status
        _show_slots(false)
        return
    game.practice_mode = false
    # A completed shift is stored as a checkpoint for the next shift.
    if float(data.get("remaining", 0.0)) < 0.0:
        if int(data.get("version", -1)) < 1 or int(data.get("version", -1)) > 11:
            status_message = "Unsupported checkpoint version."
            _show_slots(false)
            return
        game.load_campaign_history(data)
        game.restore_achievement_awards(data)
        game.shift_number = clampi(int(data.get("shift_number", 1)), 1, 99)
        game.difficulty_mode = clampi(int(data.get("difficulty_mode", 1)), 0, 2)
        game._reset()
    elif not game.load_save_data(data):
        status_message = "Invalid or unsupported save file."
        _show_slots(false)
        return
    in_session = true
    resume_game()

func show_operator_briefing() -> void:
    if current_page != "briefing":
        briefing_return = current_page
    current_page = "briefing"
    overlay.show()
    _set_background_mode(briefing_return == "title")
    _clear()
    _heading("OPERATOR BRIEFING  //  FIRST WATCH")
    content.add_child(_label("MISSION: KEEP LIFE SUPPORT, COOLING AND COMMS RUNNING UNTIL HANDOVER.", 15, CYAN))
    content.add_child(_label("01  READ DEMAND: EACH SYSTEM STARTS AT TWO POWER UNITS; REACTOR CAPACITY IS SIX.", 14))
    content.add_child(_label("02  ADJUST POWER WITH Q/A (LIFE), W/S (COOLING), E/D (COMMS). MATCH DEMAND.", 14))
    content.add_child(_label("03  CONNECT BATTERY [B] FOR TWO EXTRA UNITS WHEN NEEDED; IT DRAINS UNDER LOAD.", 14))
    content.add_child(_label("04  WATCH THE TOP ALARM LINE FOR A SUGGESTED RESPONSE TO THE CURRENT FAULT.", 14))
    content.add_child(_label("05  PRESS [F] TO OPEN THE HIGHEST-PRIORITY FAULT; [C] ACKNOWLEDGES ALARMS.", 14))
    content.add_child(_label("06  LATER SHIFTS UNLOCK BREAKERS, MAINTENANCE, THERMAL, HABITAT AND INCIDENTS.", 14))
    _button("BACK", _briefing_back)

func _briefing_back() -> void:
    if briefing_return == "pause":
        show_pause()
    elif briefing_return == "result":
        show_result(result_won, "SHIFT COMPLETE" if result_won else "STATION LOST")
    else:
        show_title()

func show_howto() -> void:
    settings_return = current_page
    current_page = "howto"
    overlay.show()
    _clear()
    _heading("OPERATOR TRAINING  //  HOW TO PLAY")
    content.add_child(_label("GOAL: KEEP ALL THREE SYSTEMS ABOVE 0% INTEGRITY UNTIL THE SHIFT ENDS.", 16, CYAN))
    content.add_child(_label("Allocate reactor units to LIFE SUPPORT, COOLING and COMMUNICATIONS. Match the displayed demands. Your reactor normally supplies six units.", 15))
    content.add_child(_label("Press B to connect the emergency battery. It can supply two extra units but will discharge. Free reactor units to recharge it.", 15))
    content.add_child(_label("Shifts 1–2: practice allocation. Shifts 3–4: tripped circuit breakers; wait three seconds and reset with 1, 2 or 3.", 15))
    content.add_child(_label("Shifts 5–6: temporary reactor derating. Shift 7 onward: maintain the AUX STABILISER using T when available.", 15))
    content.add_child(_label("Shift 9 onward: reactor temperature and cooling pumps unlock. Press P to cycle OFF / AUTO / BOOST. Cooling power must meet demand. Shift 10 onward: temporary pump faults can occur. Keep temperature below 130°C.", 15))
    content.add_child(_label("Shift 11: oxygen generation and cabin pressure unlock. Press G for OFF / AUTO / BOOST. Keep life support powered. Shift 12 onward: cabin leaks may occur; press H to seal them. Prevent oxygen reaching 0% or pressure falling to 50 kPa.", 15))
    content.add_child(_label("Shift 13 onward: multi-system emergency incidents occur alongside ordinary faults. Press J to contain a coolant rupture, hull breach or communications bus arc before its 18-second timer expires.", 15))
    content.add_child(_label("MAINT TAB (Shift 7+): inspect equipment every 55 seconds. Late inspections accelerate wear. Select a circuit and service it using spare parts when wear exceeds 15%; wear over 85% strains integrity. Repairs and servicing share the same two parts per shift.", 15))
    content.add_child(_label("ALARMS TAB: click any active fault to open its system. Press F (or GO TO FAULT) for the highest-priority unacknowledged alarm; C acknowledges all active alarms but does not fix faults.", 15))
    content.add_child(_label("Esc pauses the game; you can save your campaign in three slots.", 15))
    _button("BACK", _info_back)

func show_credits() -> void:
    settings_return = current_page
    current_page = "credits"
    overlay.show()
    _clear()
    _heading("CREDITS  //  GAME OFF 2026")
    content.add_child(_label("NIGHT SHIFT: STATION ZERO", 19, CYAN))
    content.add_child(_label("Game creator / repository: JIGSAW-HJH", 16))
    content.add_child(_label("Engine: Godot 4.7 (Godot Engine contributors)", 15, MUTED))
    content.add_child(_label("Programming, interface design and testing: Developed with AI assistance (OpenAI ChatGPT); human-directed gameplay and testing.", 15))
    content.add_child(_label("Game source code: MIT. Original game assets and creative content: All rights reserved. See the repository license files.", 15))
    content.add_child(_label("All in-game audio is generated programmatically; no third-party music files are included.", 15))
    _button("BACK", _info_back)

func _info_back() -> void:
    if settings_return == "pause":
        show_pause()
    elif settings_return == "result":
        show_result(result_won, "SHIFT COMPLETE" if result_won else "STATION LOST")
    else:
        show_title()

func show_settings() -> void:
    if current_page != "settings":
        settings_return = current_page
    current_page = "settings"
    overlay.show()
    _clear()
    _heading("SETTINGS  //  AUDIO, DISPLAY & CONTROLS")
    _button("HIGH CONTRAST SCADA: %s" % ("ON" if high_contrast_ui else "OFF"), _toggle_high_contrast)
    _button("STEADY ALARM INDICATORS: %s" % ("ON" if steady_alerts_ui else "OFF"), _toggle_steady_alerts)
    content.add_child(_label("HIGH CONTRAST ADDS STRONGER PANEL OUTLINES. STEADY ALERTS KEEP FAULT TABS LIT WITHOUT FLASHING.", 12, MUTED))
    var modes := ["RELAXED", "STANDARD", "CHALLENGE"]
    _button("NEXT RUN DIFFICULTY: %s  /  CHANGE" % modes[next_run_difficulty], _cycle_next_difficulty)
    content.add_child(_label("STANDARD RETAINS ORIGINAL BALANCE. RELAXED: 25%% LONGER EVENT INTERVALS, 20%% LESS DAMAGE. CHALLENGE: 20%% SHORTER INTERVALS, 20%% MORE DAMAGE.", 12, MUTED))
    content.add_child(_label("THIS SETTING APPLIES ONLY TO NEW CAMPAIGNS; SAVED CAMPAIGNS KEEP THEIR OWN DIFFICULTY.", 12, MUTED))
    _slider("MASTER VOLUME", master_volume, _master_changed)
    _slider("STATION AMBIENCE", ambience_volume, _ambience_changed)
    _slider("UI & BREAKER SOUNDS", effects_volume, _effects_changed)
    _slider("ALARM VOLUME", alarm_volume, _alarm_changed)
    _button("DYNAMIC MACHINERY LAYERS: %s" % ("ON" if dynamic_machinery_audio else "OFF"), _toggle_dynamic_machinery)
    var audio_button := _button("SOUND: ON" if show_audio else "SOUND: OFF", _toggle_sound)
    audio_button.tooltip_text = "Enable or mute all station audio."
    content.add_child(HSeparator.new())
    content.add_child(_label("KEY BINDINGS  //  CLICK TO REASSIGN", 15, CYAN))
    for i in range(ACTIONS.size()):
        var action: String = ACTIONS[i]
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        var name_label := _label(ACTION_LABELS[i], 14, WHITE)
        name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
        row.add_child(name_label)
        var key_button := Button.new()
        key_button.text = OS.get_keycode_string(int(bindings[action]))
        key_button.custom_minimum_size = Vector2(160, 33)
        key_button.pressed.connect(_begin_rebind.bind(action))
        row.add_child(key_button)
        content.add_child(row)
    content.add_child(_label("ESC is reserved for pause/back. Duplicate keys are blocked.", 13, MUTED))
    _button("RESET DEFAULT KEYS", _reset_keys)
    _button("BACK", _settings_back)
    _notice()

func _slider(title: String, value: float, callback: Callable) -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 15)
    var title_label := _label(title, 13)
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    title_label.custom_minimum_size.x = 220
    row.add_child(title_label)
    var slider := HSlider.new()
    slider.min_value = 0.0
    slider.max_value = 1.0
    slider.step = 0.05
    slider.value = value
    slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(slider)
    var value_label := _label("%d%%" % int(round(value * 100.0)), 13, CYAN)
    value_label.custom_minimum_size.x = 52
    row.add_child(value_label)
    slider.value_changed.connect(func(v: float) -> void:
        value_label.text = "%d%%" % int(round(v * 100.0))
        callback.call(v)
    )
    content.add_child(row)

func _begin_rebind(action: String) -> void:
    waiting_for_key = action
    status_message = "Press new key for %s; Esc cancels." % ACTION_LABELS[ACTIONS.find(action)]
    _clear()
    _heading("PRESS A KEY")
    _notice()

func _reset_keys() -> void:
    for i in range(ACTIONS.size()):
        bindings[ACTIONS[i]] = DEFAULT_KEYS[i]
    _save_settings()
    show_settings()

func _settings_back() -> void:
    if settings_return == "pause":
        show_pause()
    elif settings_return == "result":
        show_result(result_won, "SHIFT COMPLETE" if result_won else "STATION LOST")
    else:
        show_title()

func _master_changed(value: float) -> void:
    master_volume = value
    _apply_audio()
    _save_settings()

func _ambience_changed(value: float) -> void:
    ambience_volume = value
    _apply_audio()
    _save_settings()

func _effects_changed(value: float) -> void:
    effects_volume = value
    _apply_audio()
    _save_settings()

func _alarm_changed(value: float) -> void:
    alarm_volume = value
    _apply_audio()
    _save_settings()

func _toggle_dynamic_machinery() -> void:
    dynamic_machinery_audio = not dynamic_machinery_audio
    _apply_audio()
    _save_settings()
    show_settings()

func _toggle_sound() -> void:
    show_audio = not show_audio
    _apply_audio()
    _save_settings()
    show_settings()

func _apply_audio() -> void:
    if game == null or game.station_audio == null:
        return
    var audio = game.station_audio
    var master_db := linear_to_db(maxf(master_volume, 0.001))
    AudioServer.set_bus_volume_db(0, master_db)
    AudioServer.set_bus_mute(0, not show_audio)
    audio.ambience.volume_db = -29.0 + linear_to_db(maxf(ambience_volume, 0.001))
    audio.machinery.volume_db = -33.0 + linear_to_db(maxf(ambience_volume, 0.001))
    audio.ventilation.volume_db = -35.0 + linear_to_db(maxf(ambience_volume, 0.001))
    audio.set_dynamic_ambience(dynamic_machinery_audio)
    audio.effects.volume_db = -9.0 + linear_to_db(maxf(effects_volume, 0.001))
    audio.alarm.volume_db = -13.0 + linear_to_db(maxf(alarm_volume, 0.001))

func _toggle_high_contrast() -> void:
    high_contrast_ui = not high_contrast_ui
    game.apply_display_preferences(high_contrast_ui, steady_alerts_ui)
    _save_settings()
    show_settings()

func _toggle_steady_alerts() -> void:
    steady_alerts_ui = not steady_alerts_ui
    game.apply_display_preferences(high_contrast_ui, steady_alerts_ui)
    _save_settings()
    show_settings()

func _cycle_next_difficulty() -> void:
    next_run_difficulty = (next_run_difficulty + 1) % 3
    _save_settings()
    show_settings()

func _load_settings() -> void:
    for i in range(ACTIONS.size()):
        bindings[ACTIONS[i]] = DEFAULT_KEYS[i]
    var config := ConfigFile.new()
    if config.load(SETTINGS_PATH) != OK:
        return
    master_volume = clampf(float(config.get_value("audio", "master", 0.75)), 0.0, 1.0)
    ambience_volume = clampf(float(config.get_value("audio", "ambience", 0.45)), 0.0, 1.0)
    effects_volume = clampf(float(config.get_value("audio", "effects", 0.85)), 0.0, 1.0)
    alarm_volume = clampf(float(config.get_value("audio", "alarm", 0.85)), 0.0, 1.0)
    show_audio = bool(config.get_value("audio", "enabled", true))
    dynamic_machinery_audio = bool(config.get_value("audio", "dynamic_machinery", true))
    next_run_difficulty = clampi(int(config.get_value("gameplay", "next_difficulty", 1)), 0, 2)
    high_contrast_ui = bool(config.get_value("display", "high_contrast", false))
    steady_alerts_ui = bool(config.get_value("display", "steady_alerts", false))
    for action in ACTIONS:
        var key := int(config.get_value("keys", action, int(bindings[action])))
        if key != KEY_ESCAPE and key != KEY_NONE and not bindings.values().has(key):
            bindings[action] = key
    # Keep bindings unique even if an old settings file contains duplicates.
    var taken: Array[int] = []
    for i in range(ACTIONS.size()):
        var action: String = ACTIONS[i]
        var code: int = int(bindings[action])
        if taken.has(code) or code == KEY_ESCAPE:
            code = DEFAULT_KEYS[i]
        bindings[action] = code
        taken.append(code)

func _save_settings() -> void:
    var config := ConfigFile.new()
    config.set_value("audio", "master", master_volume)
    config.set_value("audio", "ambience", ambience_volume)
    config.set_value("audio", "effects", effects_volume)
    config.set_value("audio", "alarm", alarm_volume)
    config.set_value("audio", "enabled", show_audio)
    config.set_value("audio", "dynamic_machinery", dynamic_machinery_audio)
    config.set_value("gameplay", "next_difficulty", next_run_difficulty)
    config.set_value("display", "high_contrast", high_contrast_ui)
    config.set_value("display", "steady_alerts", steady_alerts_ui)
    for action in ACTIONS:
        config.set_value("keys", action, bindings[action])
    var error := config.save(SETTINGS_PATH)
    if error != OK:
        push_warning("Could not save settings: %d" % error)

func _new_game_request() -> void:
    if in_session and not game.finished:
        _confirm("Start New Campaign?", "Current unsaved progress will be lost. Start at Shift 1?", _start_new)
    else:
        _start_new()

func _start_new() -> void:
    game.difficulty_mode = next_run_difficulty
    game.start_campaign()
    in_session = true
    resume_game()

func _return_to_title() -> void:
    if in_session and not game.finished:
        _confirm("Return to Main Menu?", "Unsaved progress will be lost unless you save it first.", show_title)
    else:
        show_title()

func resume_game() -> void:
    if game.finished:
        return
    attract_background.set_process(false)
    overlay.hide()
    current_page = "game"
    game._refresh()
    menu_closed.emit()

func _exit_game() -> void:
    if in_session and not game.finished:
        _confirm("Exit Station Zero?", "Unsaved progress will be lost. Exit the game?", func() -> void: get_tree().quit())
    else:
        get_tree().quit()

func _confirm(title: String, message: String, callback: Callable) -> void:
    confirm_dialog.title = title
    confirm_dialog.dialog_text = message
    for c in confirm_dialog.confirmed.get_connections():
        confirm_dialog.confirmed.disconnect(c.callable)
    confirm_dialog.confirmed.connect(callback, CONNECT_ONE_SHOT)
    confirm_dialog.popup_centered()
