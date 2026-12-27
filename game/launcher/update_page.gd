class_name Gen2UpdatePage
extends VBoxContainer

## A newer release, in the strip only while there is one. Its button downloads the file for this machine, checks it, puts it in this build's place and
## starts it. A build that cannot replace itself is given the download instead.

const MEGABYTE: float = 1000000.0
const BUTTON_WIDTH: float = 320.0

var _theme: Gen2LauncherTheme = null
var _release: Dictionary = {}
var _host: Control = null
var _build_path: String = ""
var _go: Gen2LauncherButton = null
var _sheet: Gen2LauncherSheet = null
var _http: HTTPRequest = null
var _bar: ProgressBar = null
var _line: Label = null


## [param release] is what [method PokeUpdateCheck.status_for] answered.
static func create(
	palette: Gen2LauncherTheme, release: Dictionary, host: Control
) -> Gen2UpdatePage:
	var page := Gen2UpdatePage.new()
	page._theme = palette
	page._release = release
	page._host = host
	page._build()
	return page


func _build() -> void:
	var scroll: Gen2LauncherScroll = Gen2LauncherScroll.create()
	add_child(scroll)
	var column: VBoxContainer = Gen2LauncherUI.page_column(scroll)
	column.add_child(Gen2LauncherUI.title(
		_theme, "Version %s" % _version(), Gen2LauncherTheme.FONT_HERO
	))
	column.add_child(Gen2LauncherUI.muted(
		_theme, "You have %s. Your saves, settings and cartridges stay where they are."
			% _release["current"]
	))
	var asset: Dictionary = _release["asset"]
	_build_path = PokeUpdater.target()
	var refusal: String = PokeUpdater.refusal(_build_path)
	if not refusal.is_empty():
		column.add_child(Gen2LauncherUI.muted(_theme, refusal))
	var gap := Control.new()
	gap.custom_minimum_size.y = Gen2LauncherUI.GAP_MD
	column.add_child(gap)

	var installs: bool = refusal.is_empty() and not asset.is_empty()
	var size_note: String = "" if asset.is_empty() \
		else "  ·  %d MB" % ceili(int(asset["size"]) / MEGABYTE)
	_go = Gen2LauncherButton.create(
		_theme, ("Update and restart" if installs else "Download") + size_note,
		Gen2LauncherButton.Variant.PRIMARY
	)
	_go.custom_minimum_size = Vector2(BUTTON_WIDTH, Gen2LauncherUI.TOUCH_TARGET)
	_go.pressed.connect(
		_download if installs
		else func() -> void: OS.shell_open(asset.get("url", _release["url"]))
	)
	column.add_child(_go)
	var news: Gen2LauncherButton = Gen2LauncherButton.create(
		_theme, "What is new", Gen2LauncherButton.Variant.ROW, &"github"
	)
	news.pressed.connect(func() -> void: OS.shell_open(_release["url"]))
	column.add_child(news)
	column.add_child(Gen2LauncherUI.bottom_safe_space())


## As wide as the page only where the page is no wider than a hand.
func set_compact(compact: bool) -> void:
	_go.size_flags_horizontal = Control.SIZE_FILL if compact else Control.SIZE_SHRINK_BEGIN


func focus_target() -> Control:
	return _go


func _version() -> String:
	return String(_release["version"]).lstrip("vV")


## Behind a sheet, so that nothing else is started meanwhile. Closing it cancels.
func _download() -> void:
	_sheet = Gen2LauncherSheet.question(_theme, "Updating to %s" % _version())
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 8.0
	_bar.max_value = 1.0
	_sheet.body().add_child(_bar)
	_line = Gen2LauncherUI.muted(_theme, "Connecting...")
	_sheet.body().add_child(_line)
	_sheet.closed.connect(_on_sheet_closed)
	PokeUpdater.prepare(_build_path)
	# Not on a thread, as on the Mods page.
	_http = HTTPRequest.new()
	_http.download_chunk_size = 1 << 20
	_http.download_file = PokeUpdater.download_path(_build_path)
	_http.request_completed.connect(_on_downloaded)
	add_child(_http)
	_sheet.open(_host)
	if _http.request(_release["asset"]["url"]) != OK:
		_fail("The download could not start.")


func _process(_delta: float) -> void:
	if _http == null or _http.get_downloaded_bytes() == 0:
		return
	var total: float = maxf(float(_release["asset"]["size"]), 1.0)
	_bar.value = _http.get_downloaded_bytes() / total
	_line.text = "%d of %d MB" % [
		floori(_http.get_downloaded_bytes() / MEGABYTE), ceili(total / MEGABYTE)
	]


func _on_downloaded(
	result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray
) -> void:
	var file: String = _http.download_file
	_drop_request()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("The download did not finish.")
		return
	_bar.value = 1.0
	_line.text = "Installing..."
	# The two waits put the line on screen before the main thread is taken.
	await get_tree().process_frame
	await get_tree().process_frame
	if _sheet == null:
		return
	if FileAccess.get_sha256(file) != String(_release["asset"]["sha256"]):
		_fail("The download is damaged.")
	elif not PokeUpdater.install(_build_path):
		_fail("The new version could not take this one's place.")
	else:
		# After the diagnostics have written that this session ended well.
		Gen2Diagnostics.instance().tree_exited.connect(PokeUpdater.start.bind(_build_path))
		get_tree().quit()


func _fail(why: String) -> void:
	_drop_request()
	PokeUpdater.clear(_build_path)
	_bar.visible = false
	_line.text = "%s This version is still here and unchanged." % why
	var by_hand: Gen2LauncherButton = Gen2LauncherButton.create(
		_theme, "Open the download page", Gen2LauncherButton.Variant.PRIMARY
	)
	by_hand.pressed.connect(func() -> void: OS.shell_open(_release["url"]))
	_sheet.add_action(by_hand)
	by_hand.grab_focus()


func _drop_request() -> void:
	if _http != null:
		_http.queue_free()
	_http = null


func _on_sheet_closed() -> void:
	_sheet = null
	if _http != null:
		_http.cancel_request()
		_drop_request()
		PokeUpdater.clear(_build_path)
