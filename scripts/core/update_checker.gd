class_name UpdateChecker
extends Node
## Checks GitHub Releases for newer APK versions on a public repository
## and provides a 1-tap browser download + Android in-place install flow.

signal status_message(text: String)

const RELEASES_API_URL := "https://api.github.com/repos/theFolt/Game-for-Dunia/releases?per_page=1"
const FALLBACK_RELEASES_URL := "https://github.com/theFolt/Game-for-Dunia/releases/latest"

var _http: HTTPRequest
var _save_manager: SaveManager
var _ui_root: Control
var _is_checking: bool = false
var _is_manual: bool = false

var _latest_tag: String = ""
var _latest_url: String = ""
var _latest_notes: String = ""
var _latest_size_mb: float = 0.0

# Modal UI nodes
var _overlay: Control
var _title_label: Label
var _version_label: Label
var _notes_label: Label
var _hint_label: Label
var _btn_download: Button
var _btn_later: Button
var _btn_skip: Button


func setup(ui_root: Control, save_manager: SaveManager) -> void:
	_ui_root = ui_root
	_save_manager = save_manager
	if _http == null:
		_http = HTTPRequest.new()
		_http.timeout = 8.0
		add_child(_http)
		_http.request_completed.connect(_on_request_completed)


func get_current_version() -> String:
	if PatchNotes.ENTRIES.size() > 0:
		return str(PatchNotes.ENTRIES[0].get("version", "v0.7.4-beta"))
	return "v0.7.4-beta"


func check_auto() -> void:
	if _is_checking or _http == null:
		return
	_is_manual = false
	_start_request()


func check_manual() -> void:
	if _is_checking or _http == null:
		return
	_is_manual = true
	status_message.emit("Sprawdzanie aktualizacji...")
	_start_request()


func _start_request() -> void:
	_is_checking = true
	var headers := PackedStringArray([
		"User-Agent: GameForDunia-Updater",
		"Accept: application/vnd.github+json",
	])
	var err := _http.request(RELEASES_API_URL, headers)
	if err != OK:
		_is_checking = false
		if _is_manual:
			status_message.emit("Nie udało się połączyć z GitHubem.")


func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_is_checking = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		if _is_manual:
			status_message.emit("Brak połączenia lub limit zapytań (%d)." % response_code)
		return

	var json_text := body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(json_text)
	if not (parsed is Array) or (parsed as Array).is_empty():
		if _is_manual:
			status_message.emit("Brak opublikowanych wersji.")
		return

	var release: Dictionary = (parsed as Array)[0]
	if bool(release.get("draft", false)):
		if _is_manual:
			status_message.emit("Masz najnowszą wersję (%s)." % get_current_version())
		return

	var remote_tag := str(release.get("tag_name", "")).strip_edges()
	var current_tag := get_current_version()
	if remote_tag.is_empty() or not _is_version_newer(remote_tag, current_tag):
		if _is_manual:
			status_message.emit("Masz najnowszą wersję (%s)." % current_tag)
		return

	if not _is_manual and _save_manager != null and _save_manager.skipped_update_version == remote_tag:
		return

	_latest_tag = remote_tag
	_latest_url = str(release.get("html_url", FALLBACK_RELEASES_URL))
	_latest_notes = str(release.get("body", "")).strip_edges()
	_latest_size_mb = 0.0

	var assets: Variant = release.get("assets", [])
	if assets is Array:
		for item in assets:
			if item is Dictionary:
				var asset_name := str(item.get("name", ""))
				if asset_name.to_lower().ends_with(".apk"):
					_latest_url = str(item.get("browser_download_url", _latest_url))
					var size_bytes := float(item.get("size", 0))
					if size_bytes > 0.0:
						_latest_size_mb = size_bytes / (1024.0 * 1024.0)
					break

	if _is_manual:
		status_message.emit("Dostępna nowa wersja: %s!" % _latest_tag)
	_show_update_modal()


func _is_version_newer(remote: String, local: String) -> bool:
	var r := _parse_semver(remote)
	var l := _parse_semver(local)
	for i in range(3):
		if int(r["nums"][i]) > int(l["nums"][i]):
			return true
		if int(r["nums"][i]) < int(l["nums"][i]):
			return false
	# Same X.Y.Z: stable (no prerelease) > prerelease (e.g. -beta)
	var r_pre := str(r["pre"])
	var l_pre := str(l["pre"])
	if r_pre.is_empty() and not l_pre.is_empty():
		return true
	if not r_pre.is_empty() and l_pre.is_empty():
		return false
	return r_pre > l_pre


func _parse_semver(tag: String) -> Dictionary:
	var clean := tag.strip_edges()
	if clean.begins_with("v") or clean.begins_with("V"):
		clean = clean.substr(1)
	var pre := ""
	var dash_idx := clean.find("-")
	if dash_idx >= 0:
		pre = clean.substr(dash_idx + 1)
		clean = clean.substr(0, dash_idx)
	var parts := clean.split(".")
	var nums: Array[int] = [0, 0, 0]
	for i in range(mini(3, parts.size())):
		nums[i] = int(parts[i])
	return {"nums": nums, "pre": pre}


func _show_update_modal() -> void:
	if _ui_root == null:
		return
	if _overlay == null:
		_build_modal_ui()

	var size_str := ""
	if _latest_size_mb > 0.1:
		size_str = ("  (%.1f MB)" % _latest_size_mb).replace(".", ",")
	_version_label.text = "%s  ➔  %s%s" % [get_current_version(), _latest_tag, size_str]
	_notes_label.text = _latest_notes if not _latest_notes.is_empty() else "Nowa wersja gry jest gotowa do pobrania i instalacji."
	_hint_label.text = "Zapis gry zostanie automatycznie zachowany przy aktualizacji."
	_hint_label.modulate = Color(0.75, 0.88, 1.0, 1.0)
	_btn_download.text = "POBIERZ I ZAINSTALUJ"
	_btn_skip.visible = not _is_manual
	_overlay.visible = true


func _build_modal_ui() -> void:
	_overlay = Control.new()
	_overlay.name = "UpdateOverlay"
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.z_index = 90
	_overlay.visible = false
	_ui_root.add_child(_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.08, 0.78)
	_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(900, 0)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.055, 0.078, 0.135, 0.98)
	card_style.border_color = Color(0.18, 0.71, 1.0, 0.95)
	card_style.set_border_width_all(3)
	card_style.set_corner_radius_all(22)
	card_style.set_content_margin_all(32)
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	card.add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "DOSTĘPNA AKTUALIZACJA!"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 36)
	_title_label.add_theme_color_override("font_color", Color(0.32, 0.92, 1.0, 1.0))
	vbox.add_child(_title_label)

	_version_label = Label.new()
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_version_label.add_theme_font_size_override("font_size", 28)
	_version_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32, 1.0))
	vbox.add_child(_version_label)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 220)
	vbox.add_child(scroll)

	_notes_label = Label.new()
	_notes_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notes_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notes_label.add_theme_font_size_override("font_size", 22)
	_notes_label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98, 1.0))
	scroll.add_child(_notes_label)

	_hint_label = Label.new()
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 21)
	vbox.add_child(_hint_label)

	_btn_download = Button.new()
	_btn_download.custom_minimum_size = Vector2(0, 84)
	_btn_download.add_theme_font_size_override("font_size", 30)
	var dl_style := StyleBoxFlat.new()
	dl_style.bg_color = Color(0.10, 0.72, 0.40, 1.0)
	dl_style.set_corner_radius_all(14)
	_btn_download.add_theme_stylebox_override("normal", dl_style)
	_btn_download.pressed.connect(_on_download_pressed)
	vbox.add_child(_btn_download)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vbox.add_child(row)

	_btn_later = Button.new()
	_btn_later.text = "PÓŹNIEJ"
	_btn_later.custom_minimum_size = Vector2(0, 68)
	_btn_later.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_later.add_theme_font_size_override("font_size", 24)
	_btn_later.pressed.connect(_on_later_pressed)
	row.add_child(_btn_later)

	_btn_skip = Button.new()
	_btn_skip.text = "POMIŃ TĘ WERSJĘ"
	_btn_skip.custom_minimum_size = Vector2(0, 68)
	_btn_skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_skip.add_theme_font_size_override("font_size", 24)
	_btn_skip.pressed.connect(_on_skip_pressed)
	row.add_child(_btn_skip)


func _on_download_pressed() -> void:
	if _latest_url.is_empty():
		return
	OS.shell_open(_latest_url)
	_hint_label.text = "Pobieranie rozpoczęte! Gdy plik .apk się pobierze, kliknij go w powiadomieniach i wybierz ZAINSTALUJ."
	_hint_label.modulate = Color(0.35, 1.0, 0.58, 1.0)
	_btn_download.text = "OTWÓRZ PONOWNIE"


func _on_later_pressed() -> void:
	if _overlay != null:
		_overlay.visible = false


func _on_skip_pressed() -> void:
	if _save_manager != null and not _latest_tag.is_empty():
		_save_manager.skipped_update_version = _latest_tag
		_save_manager.save_data()
	if _overlay != null:
		_overlay.visible = false
