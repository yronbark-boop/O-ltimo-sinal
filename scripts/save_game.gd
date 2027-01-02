extends RefCounted
## Salvamento local versionado. Um arquivo inválido é ignorado, nunca carregado.

const PATH := "user://savegame.cfg"
const VERSION := 1

static func read() -> Dictionary:
	var c := ConfigFile.new()
	if c.load(PATH) != OK or c.get_value("save", "version", 0) != VERSION:
		return {}
	var pos = c.get_value("save", "position", null)
	if not pos is Vector3 or not pos.is_finite() or absf(pos.x) > 9.0 or pos.z > 7.0 or pos.z < -15.0 or pos.y < -0.5:
		return {}
	return {"position": pos, "yaw": float(c.get_value("save", "yaw", 0.0)),
		"key_found": bool(c.get_value("save", "key_found", false)),
		"door_open": bool(c.get_value("save", "door_open", false))}

static func write(data: Dictionary) -> void:
	var c := ConfigFile.new()
	c.set_value("save", "version", VERSION)
	for k in data:
		c.set_value("save", k, data[k])
	# grava em arquivo temporário para não corromper o salvamento anterior
	if c.save(PATH + ".tmp") == OK:
		DirAccess.rename_absolute(PATH + ".tmp", PATH)
