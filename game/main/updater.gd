class_name PokeUpdater
extends RefCounted

## Puts a downloaded release in the place of the running build, where a build is one file or one app. The running one is moved aside first, moved back
## if the new one cannot take its place, and removed at the next start.

## Beside the build, so that every move is a rename on one volume.
const WORK: String = ".pokerecomp-update"


static func is_launcher_managed() -> bool:
	return OS.get_environment("RECOMPLAUNCHER") == "1"


## What a release replaces: the executable, or the app around it on macOS. Empty
## for a run from source and wherever a system installs its own packages.
static func target() -> String:
	var running: String = OS.get_executable_path()
	if not OS.has_feature("template"):
		return ""
	match OS.get_name():
		"Windows", "Linux":
			return running
		"macOS":
			var app: String = running.get_base_dir().get_base_dir().get_base_dir()
			return app if app.ends_with(".app") else ""
	return ""


## Why [param build] cannot replace itself, or nothing when it can.
static func refusal(build: String) -> String:
	if build.is_empty():
		return "Open the file once it is downloaded, and Android installs it." \
			if OS.get_name() == "Android" else "This build is updated by hand."
	# macOS runs a downloaded app out of a read-only copy until it is moved.
	if build.contains("/AppTranslocation/"):
		return "Move pokerecomp to your Applications folder, and it can update itself."
	prepare(build)
	var writable: bool = DirAccess.dir_exists_absolute(work_dir(build))
	clear(build)
	return "" if writable else "Its folder is read-only, so this build is updated by hand."


static func work_dir(build: String) -> String:
	return build.get_base_dir().path_join(WORK)


## Where the release is downloaded to. Windows starts nothing without its ending.
static func download_path(build: String) -> String:
	return work_dir(build).path_join("new.zip" if build.ends_with(".app") else "new.exe")


## Empties the folder of an earlier try.
static func prepare(build: String) -> void:
	clear(build)
	DirAccess.make_dir_absolute(work_dir(build))


## False while something in the folder is still held, as Windows holds the file of a build that has not finished quitting.
static func clear(build: String) -> bool:
	var work: String = work_dir(build)
	if not DirAccess.dir_exists_absolute(work):
		return true
	if build.ends_with(".app"):
		OS.execute("/bin/rm", ["-rf", work])
	else:
		for file: String in DirAccess.get_files_at(work):
			DirAccess.remove_absolute(work.path_join(file))
		DirAccess.remove_absolute(work)
	return not DirAccess.dir_exists_absolute(work)


static func install(build: String) -> bool:
	var fresh: String = download_path(build)
	var runs: String = fresh
	if build.ends_with(".app"):
		# Not [ZIPReader]: the app's signature covers its permissions and links.
		var unpacked: String = work_dir(build).path_join("new")
		if OS.execute("/usr/bin/ditto", ["-x", "-k", fresh, unpacked]) != 0:
			return false
		var apps: PackedStringArray = DirAccess.get_directories_at(unpacked)
		if apps.size() != 1 or not apps[0].ends_with(".app"):
			return false
		fresh = unpacked.path_join(apps[0])
		runs = fresh.path_join("Contents/MacOS").path_join(OS.get_executable_path().get_file())
	elif OS.get_name() != "Windows":
		FileAccess.set_unix_permissions(fresh, FileAccess.get_unix_permissions(build))
	# A build this machine cannot start takes no place, and one that can has been
	# through the system's scan of a new program before the restart waits on it.
	if OS.execute(runs, ["--version"]) != 0:
		return false
	var old: String = _old_path(build)
	if DirAccess.rename_absolute(build, old) != OK:
		return false
	if DirAccess.rename_absolute(fresh, build) != OK:
		DirAccess.rename_absolute(old, build)
		return false
	return true


static func was_replaced(build: String) -> bool:
	var old: String = _old_path(build)
	return FileAccess.file_exists(old) or DirAccess.dir_exists_absolute(old)


static func _old_path(build: String) -> String:
	return work_dir(build).path_join("old")


static func start(build: String) -> void:
	if build.ends_with(".app"):
		OS.create_process("/usr/bin/open", ["-n", build])
	else:
		OS.create_process(build, OS.get_cmdline_args())
