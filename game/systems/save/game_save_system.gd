class_name GameSaveSystem
extends Node

signal save_completed(path: String)
signal load_completed
signal save_failed(reason: String)

const SAVE_VERSION := 1
const DEFAULT_SAVE_PATH := "user://ashes_of_the_sky_save.json"

@export var save_path: String = DEFAULT_SAVE_PATH
var last_safe_position: Vector3 = ValleyOfAsh.SPAWN_POSITION
var autosave_count: int = 0


func save_snapshot(snapshot: Dictionary) -> bool:
  var payload := snapshot.duplicate(true)
  payload["save_version"] = SAVE_VERSION
  payload["saved_at_unix"] = int(Time.get_unix_time_from_system())
  payload["safe_player_position"] = [last_safe_position.x, last_safe_position.y, last_safe_position.z]
  var json := JSON.stringify(payload, "  ")
  var temporary_path := save_path + ".tmp"
  var file := FileAccess.open(temporary_path, FileAccess.WRITE)
  if file == null:
    save_failed.emit("Could not open temporary save file.")
    return false
  var written := file.store_string(json)
  file.flush()
  var write_error := file.get_error()
  file.close()
  if not written or write_error != OK or FileAccess.get_file_as_string(temporary_path) != json:
    save_failed.emit("Could not verify temporary save file.")
    return false
  if not _read_valid_snapshot(save_path).is_empty():
    var backup_temp := save_path + ".bak.tmp"
    if DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(backup_temp)) != OK \
        or _read_valid_snapshot(backup_temp).is_empty() \
        or DirAccess.rename_absolute(ProjectSettings.globalize_path(backup_temp), ProjectSettings.globalize_path(save_path + ".bak")) != OK:
      save_failed.emit("Could not preserve the previous checkpoint.")
      return false
  var error := DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary_path), ProjectSettings.globalize_path(save_path))
  if error != OK:
    save_failed.emit("Could not finalize save file.")
    return false
  save_completed.emit(save_path)
  return true


func autosave(snapshot: Dictionary, safe_position: Vector3) -> bool:
  last_safe_position = safe_position
  var success := save_snapshot(snapshot)
  if success:
    autosave_count += 1
  return success


func load_snapshot() -> Dictionary:
  var snapshot := _read_valid_snapshot(save_path)
  if snapshot.is_empty():
    snapshot = _read_valid_snapshot(save_path + ".bak")
  if snapshot.is_empty():
    save_failed.emit("No valid checkpoint or backup was found.")
    return {}
  var position: Array = snapshot["safe_player_position"]
  last_safe_position = Vector3(float(position[0]), float(position[1]), float(position[2]))
  load_completed.emit()
  return snapshot


func _read_valid_snapshot(path: String) -> Dictionary:
  var file := FileAccess.open(path, FileAccess.READ)
  if file == null:
    return {}
  var parser := JSON.new()
  var parse_error := parser.parse(file.get_as_text())
  file.close()
  if parse_error != OK or not parser.data is Dictionary:
    return {}
  var snapshot: Dictionary = parser.data
  if snapshot.get("save_version") != SAVE_VERSION:
    return {}
  var stored_position: Variant = snapshot.get("safe_player_position")
  if not stored_position is Array or stored_position.size() != 3:
    return {}
  for coordinate: Variant in stored_position:
    if not _number_between(coordinate, -10000.0, 10000.0):
      return {}
  for key: String in ["prologue", "evolution", "chapter_world", "chapter_combat", "discoveries", "settings"]:
    if not snapshot.get(key) is Dictionary:
      return {}
  if not _valid_sections(snapshot):
    return {}
  return snapshot


func _valid_sections(snapshot: Dictionary) -> bool:
  var chapter: Variant = snapshot.get("chapter_state")
  var prologue: Dictionary = snapshot["prologue"]
  var prologue_state: Variant = prologue.get("state_id")
  var evolution: Dictionary = snapshot["evolution"]
  var tendency: Variant = evolution.get("tendency")
  if not chapter is String or not MasterBuildDirector.STATE_IDS.has(StringName(chapter)):
    return false
  if not prologue_state is String or not PrologueDirector.STATE_IDS.has(StringName(prologue_state)) or prologue.get("version") != 1:
    return false
  if not tendency is String or not LunarisEvolution.TENDENCY_IDS.has(StringName(tendency)):
    return false
  if not _valid_discoveries(prologue.get("discoveries")) or not _valid_discoveries(snapshot["discoveries"]):
    return false
  for key: String in ["spire_state", "warden_state"]:
    if not _integer_between(prologue.get(key), 0, 2):
      return false
  for key: String in ["signal_reaction_stage", "signal_reaction_count", "aftermath_stage"]:
    if not _integer_between(prologue.get(key), -1, 1000):
      return false
  if not _integer_between(evolution.get("evolution_stage"), 0, 1):
    return false
  for key: String in ["predator_affinity", "guardian_affinity", "oracle_affinity", "wraith_affinity"]:
    if not _number_between(evolution.get(key), 0.0, 1000.0):
      return false
  var world: Dictionary = snapshot["chapter_world"]
  var nodes: Variant = world.get("puzzle_nodes")
  if not nodes is Array or nodes.size() != 3 or not nodes.all(func(value): return value is bool):
    return false
  if not world.get("vault_response") is String:
    return false
  var combat: Dictionary = snapshot["chapter_combat"]
  if not _integer_between(combat.get("sentinel_phase"), 0, 3) or not _integer_between(combat.get("skimmer_encounters_completed"), 0, 2):
    return false
  var settings: Dictionary = snapshot["settings"]
  for key: String in ["master_volume", "music_volume", "effects_volume", "camera_shake", "mouse_sensitivity"]:
    if not _number_between(settings.get(key), 0.0, 1.5 if key == "mouse_sensitivity" else 1.0):
      return false
  if settings.get("resolution") not in ["1280x720", "1600x900", "1920x1080"]:
    return false
  for section: Array in [
    [snapshot, ["second_resonance_detected"]],
    [prologue, ["chamber_responded", "inner_door_responded"]],
    [world, ["spire_accessible", "puzzle_complete", "revelation_complete", "pale_reach_revealed"]],
    [combat, ["sentinel_defeated"]],
    [settings, ["invert_y", "subtitles", "fullscreen"]],
  ]:
    for key: String in section[1]:
      if not section[0].get(key) is bool:
        return false
  return world["puzzle_complete"] == nodes.all(func(value): return value) \
    and (not combat["sentinel_defeated"] or combat["sentinel_phase"] == 3)


func _valid_discoveries(value: Variant) -> bool:
  if not value is Dictionary:
    return false
  var ids: Variant = value.get("discovered_ids")
  return ids is Array and ids.size() <= 1000 and ids.all(func(id): return id is String)


func _number_between(value: Variant, lower: float, upper: float) -> bool:
  return (value is int or value is float) and is_finite(float(value)) and float(value) >= lower and float(value) <= upper


func _integer_between(value: Variant, lower: int, upper: int) -> bool:
  return _number_between(value, lower, upper) and float(value) == floorf(float(value))


func has_save() -> bool:
  return FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path + ".bak")


func delete_save() -> bool:
  for path: String in [save_path, save_path + ".bak"]:
    if FileAccess.file_exists(path) and DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
      return false
  return true


func validate_save() -> bool:
  return not _read_valid_snapshot(save_path).is_empty() or not _read_valid_snapshot(save_path + ".bak").is_empty()
