extends GutTest

## Version rules, release parsing and the swap of one build for another. Nothing
## here touches the network: the launcher owns the request.


func test_the_project_declares_a_version() -> void:
	assert_false(PokeUpdateCheck.current_version().is_empty())
	assert_false(PokeUpdateCheck.parse_version(PokeUpdateCheck.current_version()).is_empty())
	assert_eq(PokeUpdateCheck.current_version(), PokeAppVersion.VERSION)
	assert_string_contains(PokeAppVersion.display(), PokeAppVersion.CHANNEL)


func test_a_tag_may_carry_a_leading_v() -> void:
	assert_eq(PokeUpdateCheck.parse_version("v1.2.3"), [1, 2, 3] as Array[int])
	assert_eq(PokeUpdateCheck.parse_version("1.2.3"), [1, 2, 3] as Array[int])


func test_a_prerelease_or_build_suffix_is_cut() -> void:
	assert_eq(PokeUpdateCheck.parse_version("1.2.3-beta.1"), [1, 2, 3] as Array[int])
	assert_eq(PokeUpdateCheck.parse_version("1.2.3+build7"), [1, 2, 3] as Array[int])


func test_a_version_without_numbers_parses_empty() -> void:
	assert_eq(PokeUpdateCheck.parse_version("nightly"), [] as Array[int])


func test_missing_components_count_as_zero() -> void:
	assert_eq(PokeUpdateCheck.compare_versions("1.2", "1.2.0"), 0)
	assert_eq(PokeUpdateCheck.compare_versions("1.2", "1.2.1"), -1)


func test_versions_order_by_component_not_by_text() -> void:
	assert_eq(PokeUpdateCheck.compare_versions("0.9.0", "0.10.0"), -1)
	assert_eq(PokeUpdateCheck.compare_versions("1.0.0", "0.99.99"), 1)
	assert_eq(PokeUpdateCheck.compare_versions("2.0.0", "2.0.0"), 0)


func test_a_release_document_reads_into_display_fields() -> void:
	var release: Dictionary = PokeUpdateCheck.parse_release(JSON.stringify({
		"tag_name": "v0.2.0",
		"name": "Second release",
		"html_url": "https://github.com/Decryptu/pokerecomp/releases/tag/v0.2.0",
		"published_at": "2026-08-08T10:00:00Z",
	}))

	assert_true(release["ok"])
	assert_eq(release["version"], "v0.2.0")
	assert_eq(release["name"], "Second release")
	assert_string_contains(release["url"], "releases/tag/v0.2.0")


func test_the_file_for_each_system_is_found_in_a_release() -> void:
	var assets: Array = []
	for suffix: String in ["windows-x86_64.exe", "windows-arm64.exe", "linux-x86_64",
			"linux-arm64", "macos.zip", "android.apk"]:
		assets.append({
			"name": "pokerecomp-0.2.0-%s" % suffix, "size": 5, "digest": "sha256:" + "AB".repeat(32),
			"browser_download_url": "https://example.invalid/elsewhere",
		})
	for system: String in ["Windows", "Linux", "macOS", "Android"]:
		for machine: String in ["x86_64", "arm64"]:
			var suffix: String = PokeUpdateCheck.asset_suffix(system, machine)
			var asset: Dictionary = PokeUpdateCheck.asset_for(assets, "v0.2.0", suffix)
			assert_eq(asset.get("url"), "%s/download/v0.2.0/pokerecomp-0.2.0-%s" % [
				PokeUpdateCheck.RELEASES_PAGE, suffix,
			])
			assert_eq(asset.get("sha256"), "ab".repeat(32))

	assert_eq(PokeUpdateCheck.asset_suffix("iOS", "arm64"), "")
	assets[0].erase("digest")
	assert_eq(PokeUpdateCheck.asset_for(assets, "v0.2.0", "windows-x86_64.exe"), {},
		"nothing to check the download against")
	assert_eq(PokeUpdateCheck.asset_for(assets, "v0.2.0/../..", "macos.zip"), {})


## The files are shell scripts, so that the new one can be asked whether it starts.
func test_a_build_is_replaced_only_by_one_that_starts() -> void:
	if OS.get_name() == "Windows":
		pass_test("no shell to run them")
		return
	var folder: String = ProjectSettings.globalize_path("user://updater_probe")
	var build: String = folder.path_join("game")
	DirAccess.make_dir_recursive_absolute(folder)
	_write_script(build, "exit 0 # old")
	FileAccess.set_unix_permissions(build, 0x1ed)

	PokeUpdater.prepare(build)
	_write_script(PokeUpdater.download_path(build), "exit 1 # broken")
	assert_false(PokeUpdater.install(build))
	assert_string_contains(FileAccess.get_file_as_string(build), "old")
	assert_false(PokeUpdater.was_replaced(build))

	PokeUpdater.prepare(build)
	_write_script(PokeUpdater.download_path(build), "exit 0 # new")
	assert_true(PokeUpdater.install(build))
	assert_string_contains(FileAccess.get_file_as_string(build), "new")
	assert_eq(FileAccess.get_unix_permissions(build), 0x1ed)
	assert_true(PokeUpdater.was_replaced(build))
	assert_true(PokeUpdater.clear(build))
	assert_eq(PokeUpdater.refusal(build), "")
	assert_eq(DirAccess.get_directories_at(folder), PackedStringArray())
	FileAccess.set_unix_permissions(folder, 0x16d)
	assert_string_contains(PokeUpdater.refusal(build), "read-only")
	FileAccess.set_unix_permissions(folder, 0x1ed)
	DirAccess.remove_absolute(build)
	DirAccess.remove_absolute(folder)


func _write_script(path: String, line: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("#!/bin/sh\n%s\n" % line)
	file.close()


func test_a_release_url_that_is_not_https_falls_back_to_the_releases_page() -> void:
	var release: Dictionary = PokeUpdateCheck.parse_release(JSON.stringify({
		"tag_name": "0.2.0", "html_url": "http://example.invalid/tricked",
	}))

	assert_true(release["ok"])
	assert_eq(release["url"], PokeUpdateCheck.RELEASES_PAGE)


func test_a_release_without_a_usable_tag_is_refused() -> void:
	assert_false(PokeUpdateCheck.parse_release(JSON.stringify({"name": "no tag"}))["ok"])
	assert_false(PokeUpdateCheck.parse_release(JSON.stringify({"tag_name": "nightly"}))["ok"])


func test_unreadable_json_is_refused() -> void:
	assert_false(PokeUpdateCheck.parse_release("{ not json")["ok"])


func test_a_newer_release_reports_an_update() -> void:
	var body: String = JSON.stringify({"tag_name": "v0.2.0"})
	var result: Dictionary = PokeUpdateCheck.status_for(200, body, "0.1.0")

	assert_eq(result["status"], PokeUpdateCheck.Status.UPDATE_AVAILABLE)
	assert_string_contains(PokeUpdateCheck.describe(result), "0.2.0")


func test_the_same_release_reports_up_to_date() -> void:
	var body: String = JSON.stringify({"tag_name": "v0.1.0"})
	var result: Dictionary = PokeUpdateCheck.status_for(200, body, "0.1.0")

	assert_eq(result["status"], PokeUpdateCheck.Status.UP_TO_DATE)


func test_a_local_build_ahead_of_the_release_says_so() -> void:
	var body: String = JSON.stringify({"tag_name": "v0.1.0"})
	var result: Dictionary = PokeUpdateCheck.status_for(200, body, "0.2.0")

	assert_eq(result["status"], PokeUpdateCheck.Status.AHEAD)


## GitHub answers 404 for a repository that has published nothing. The check
## worked; there is simply nothing to compare against.
func test_a_repository_with_no_releases_is_an_answer_not_a_failure() -> void:
	var result: Dictionary = PokeUpdateCheck.status_for(404, "", "0.1.0")

	assert_eq(result["status"], PokeUpdateCheck.Status.NO_RELEASES)
	assert_string_contains(PokeUpdateCheck.describe(result), "0.1.0")


func test_any_other_http_code_is_unreadable() -> void:
	assert_eq(
		PokeUpdateCheck.status_for(503, "", "0.1.0")["status"],
		PokeUpdateCheck.Status.UNREADABLE,
	)


func test_a_two_hundred_with_a_damaged_body_is_unreadable() -> void:
	assert_eq(
		PokeUpdateCheck.status_for(200, "{ not json", "0.1.0")["status"],
		PokeUpdateCheck.Status.UNREADABLE,
	)


func test_an_oversized_response_is_refused_before_parsing() -> void:
	var huge: String = "x".repeat(PokeUpdateCheck.MAX_RESPONSE_BYTES + 1)
	assert_false(PokeUpdateCheck.parse_release(huge)["ok"])
