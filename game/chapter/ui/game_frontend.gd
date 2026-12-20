class_name GameFrontend
extends CanvasLayer

signal new_journey_requested
signal continue_requested
signal return_to_title_requested
signal journal_requested

@export_node_path("GameSaveSystem") var save_system_path: NodePath
@export var show_menu_on_start: bool = true

var save_system: GameSaveSystem
var title_screen: Control
var pause_screen: Control
var settings_screen: Control
var continue_button: Button
var overwrite_confirmation: ConfirmationDialog
var settings_from_title := true
var continue_error: Label
var title_focus: Button
var pause_focus: Button
var settings_focus: Control
var setting_controls: Dictionary = {}
const RESOLUTIONS := ["1280x720", "1600x900", "1920x1080"]
var settings: Dictionary = {
  "master_volume": 1.0, "music_volume": 0.8, "effects_volume": 0.9,
  "mouse_sensitivity": 1.0, "invert_y": false, "camera_shake": 0.7,
  "subtitles": true, "fullscreen": false, "resolution": "1280x720",
}


func _ready() -> void:
  layer = 30
  process_mode = Node.PROCESS_MODE_ALWAYS
  save_system = get_node_or_null(save_system_path) as GameSaveSystem
  _ensure_audio_buses()
  _build_title()
  _build_pause()
  _build_settings()
  if show_menu_on_start and DisplayServer.get_name() != "headless":
    show_title()
  else:
    hide_all()


func _unhandled_input(event: InputEvent) -> void:
  if event.is_action_pressed(&"pause") and not title_screen.visible and not settings_screen.visible:
    if pause_screen.visible:
      resume_game()
    else:
      show_pause()
    get_viewport().set_input_as_handled()


func show_title() -> void:
  hide_all()
  continue_error.hide()
  title_screen.visible = true
  continue_button.disabled = save_system == null or not save_system.has_save()
  get_tree().paused = true
  (title_focus if continue_button.disabled else continue_button).grab_focus()


func show_pause() -> void:
  hide_all()
  pause_screen.visible = true
  get_tree().paused = true
  pause_focus.grab_focus()


func show_settings() -> void:
  settings_from_title = title_screen.visible
  title_screen.visible = false
  pause_screen.visible = false
  settings_screen.visible = true
  get_tree().paused = true
  settings_focus.grab_focus()


func resume_game() -> void:
  hide_all()
  get_tree().paused = false


func hide_all() -> void:
  title_screen.visible = false if title_screen != null else false
  pause_screen.visible = false if pause_screen != null else false
  settings_screen.visible = false if settings_screen != null else false


func apply_setting(setting_id: StringName, value: Variant) -> void:
  if not settings.has(setting_id):
    return
  settings[setting_id] = value
  var control: Control = setting_controls.get(setting_id)
  if control is Slider:
    control.set_value_no_signal(float(value))
  elif control is CheckButton:
    control.set_pressed_no_signal(bool(value))
  elif control is OptionButton:
    control.select(RESOLUTIONS.find(String(value)))
  match setting_id:
    &"master_volume": AudioServer.set_bus_volume_db(0, linear_to_db(float(value)))
    &"music_volume": AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(float(value)))
    &"effects_volume": AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Effects"), linear_to_db(float(value)))
    &"fullscreen": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if bool(value) else DisplayServer.WINDOW_MODE_WINDOWED)
    &"resolution":
      var parts := String(value).split("x")
      if parts.size() == 2:
        DisplayServer.window_set_size(Vector2i(int(parts[0]), int(parts[1])))
    &"mouse_sensitivity":
      var flight_camera := get_node_or_null("../FlightCameraRig") as LunarisFlightCamera
      var ground_player := get_node_or_null("../GroundPlayer") as GroundPlayer
      if flight_camera != null:
        flight_camera.mouse_sensitivity = 0.12 * float(value)
      if ground_player != null:
        ground_player.mouse_sensitivity = 0.0022 * float(value)
    &"invert_y":
      var flight_camera := get_node_or_null("../FlightCameraRig") as LunarisFlightCamera
      var ground_player := get_node_or_null("../GroundPlayer") as GroundPlayer
      if flight_camera != null:
        flight_camera.invert_y = bool(value)
      if ground_player != null:
        ground_player.invert_y = bool(value)
    &"camera_shake":
      var flight_camera := get_node_or_null("../FlightCameraRig") as LunarisFlightCamera
      if flight_camera != null:
        flight_camera.shake_strength = float(value)


func create_settings_snapshot() -> Dictionary:
  return settings.duplicate(true)


func restore_settings_snapshot(snapshot: Dictionary) -> void:
  for key in settings:
    if snapshot.has(key):
      apply_setting(key, snapshot[key])


func _request_new_journey() -> void:
  if save_system != null and save_system.has_save():
    overwrite_confirmation.popup_centered()
    return
  _confirm_new_journey()


func _confirm_new_journey() -> void:
  resume_game()
  new_journey_requested.emit()


func _request_continue() -> void:
  continue_requested.emit()


func show_continue_error() -> void:
  continue_error.show()


func _back_from_settings() -> void:
  if settings_from_title:
    show_title()
  else:
    show_pause()


func _return_to_title() -> void:
  return_to_title_requested.emit()
  show_title()


func _build_title() -> void:
  title_screen = _base_screen("TitleScreen")
  var column := _center_column(title_screen, Vector2(370, 145), Vector2(540, 430))
  var title := Label.new()
  title.text = "ASHES OF THE SKY"
  title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  title.add_theme_font_size_override("font_size", 38)
  title.add_theme_color_override("font_color", Color(0.72, 0.9, 0.91))
  column.add_child(title)
  var subtitle := Label.new()
  subtitle.text = "ELYNDRA  •  AFTER THE SILENCE"
  subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  subtitle.add_theme_font_size_override("font_size", 14)
  column.add_child(subtitle)
  continue_button = _button("CONTINUE", _request_continue)
  column.add_child(continue_button)
  continue_error = Label.new()
  continue_error.text = "Could not load progress. Try again or return later."
  continue_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  continue_error.hide()
  column.add_child(continue_error)
  title_focus = _button("NEW JOURNEY", _request_new_journey)
  column.add_child(title_focus)
  column.add_child(_button("SETTINGS", show_settings))
  column.add_child(_button("QUIT", func(): get_tree().quit()))
  overwrite_confirmation = ConfirmationDialog.new()
  overwrite_confirmation.dialog_text = "Begin a new journey and overwrite current progress?"
  overwrite_confirmation.confirmed.connect(_confirm_new_journey)
  overwrite_confirmation.canceled.connect(title_focus.grab_focus)
  title_screen.add_child(overwrite_confirmation)


func _build_pause() -> void:
  pause_screen = _base_screen("PauseScreen")
  var column := _center_column(pause_screen, Vector2(440, 160), Vector2(400, 390))
  var title := Label.new()
  title.text = "PAUSED"
  title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  title.add_theme_font_size_override("font_size", 30)
  column.add_child(title)
  pause_focus = _button("RESUME", resume_game)
  column.add_child(pause_focus)
  column.add_child(_button("JOURNAL", func(): resume_game(); journal_requested.emit()))
  column.add_child(_button("SETTINGS", show_settings))
  column.add_child(_button("RETURN TO TITLE", _return_to_title))


func _build_settings() -> void:
  settings_screen = _base_screen("SettingsScreen")
  var column := _center_column(settings_screen, Vector2(340, 72), Vector2(600, 575))
  var title := Label.new()
  title.text = "SETTINGS"
  title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  title.add_theme_font_size_override("font_size", 28)
  column.add_child(title)
  for data in [["MASTER VOLUME", &"master_volume"], ["MUSIC VOLUME", &"music_volume"], ["EFFECTS VOLUME", &"effects_volume"], ["MOUSE SENSITIVITY", &"mouse_sensitivity"], ["CAMERA SHAKE", &"camera_shake"]]:
    var row := HBoxContainer.new()
    var label := Label.new()
    label.text = data[0]
    label.custom_minimum_size.x = 230
    row.add_child(label)
    var slider := HSlider.new()
    slider.min_value = 0.0
    slider.max_value = 1.5 if data[1] == &"mouse_sensitivity" else 1.0
    slider.step = 0.05
    slider.value = float(settings[data[1]])
    slider.custom_minimum_size.x = 280
    setting_controls[data[1]] = slider
    if settings_focus == null:
      settings_focus = slider
    slider.value_changed.connect(func(value): apply_setting(data[1], value))
    row.add_child(slider)
    column.add_child(row)
  for data in [["INVERT Y", &"invert_y"], ["FULLSCREEN", &"fullscreen"]]:
    var toggle := CheckButton.new()
    toggle.text = data[0]
    toggle.button_pressed = bool(settings[data[1]])
    setting_controls[data[1]] = toggle
    toggle.toggled.connect(func(value): apply_setting(data[1], value))
    column.add_child(toggle)
  var resolution := OptionButton.new()
  resolution.add_item("1280 × 720")
  resolution.add_item("1600 × 900")
  resolution.add_item("1920 × 1080")
  setting_controls[&"resolution"] = resolution
  resolution.item_selected.connect(func(index): apply_setting(&"resolution", RESOLUTIONS[index]))
  column.add_child(resolution)
  column.add_child(_button("BACK", _back_from_settings))


func _ensure_audio_buses() -> void:
  for bus_name in ["Music", "Effects"]:
    if AudioServer.get_bus_index(bus_name) < 0:
      AudioServer.add_bus()
      AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)


func _base_screen(node_name: String) -> Control:
  var screen := Control.new()
  screen.name = node_name
  screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  var shade := ColorRect.new()
  shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  shade.color = Color(0.012, 0.017, 0.02, 0.94)
  screen.add_child(shade)
  add_child(screen)
  return screen


func _center_column(parent: Control, position: Vector2, size: Vector2) -> VBoxContainer:
  var column := VBoxContainer.new()
  column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
  column.offset_left = position.x - 640.0
  column.offset_top = position.y - 360.0
  column.offset_right = column.offset_left + size.x
  column.offset_bottom = column.offset_top + size.y
  column.add_theme_constant_override("separation", 18)
  parent.add_child(column)
  return column


func _button(text_value: String, callback: Callable) -> Button:
  var button := Button.new()
  button.text = text_value
  button.custom_minimum_size.y = 48
  button.add_theme_font_size_override("font_size", 18)
  button.pressed.connect(callback)
  return button
