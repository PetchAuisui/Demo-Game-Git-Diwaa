extends SceneTree
## Integration tests ของ engine Git จริง (ไม่ต้องมี UI)
##
## รัน:
##   godot --headless --path game --import        # ครั้งแรกหลัง clone
##   godot --headless --path game --script $PWD/tests/engine/run_tests.gd
## (หรือใส่ path เต็มของไฟล์นี้หลัง --script)

const WATCHDOG_SECONDS := 300.0

var _test_root: String
var _passed := 0
var _total := 0
var _failures: Array[String] = []
var _current := ""
var _factory: RealGitGameSessionFactory
## session หลักที่หลายเทสต์ใช้ร่วมกัน (เหมือนตัวแปร session ของเทสต์เดิม)
var _session: GitGameSession


func _initialize() -> void:
	_test_root = OS.get_cache_dir().path_join("git-diwaa-tests").path_join(
			"%08x%08x" % [randi(), Time.get_ticks_usec()])
	create_timer(WATCHDOG_SECONDS).timeout.connect(func() -> void:
		printerr("FAIL watchdog: tests did not finish within %d seconds" % int(WATCHDOG_SECONDS))
		FsUtil.delete_recursive(_test_root)
		quit(1))
	_run()


func _run() -> void:
	_factory = RealGitGameSessionFactory.new(_test_root)
	_session = await _create("act1", "player", RemoteSeed.empty())

	await _test("session starts outside a repository", _t_outside_repository)
	await _test("Git version and config are real and isolated", _t_version_and_config)
	await _test("unsafe commands and paths are rejected", _t_unsafe_commands)
	await _test("init, files, status, add and commit update snapshot", _t_init_add_commit)
	await _test("branch and merge produce a real commit graph", _t_branch_merge)
	await _test("diff, restore and reset affect only the player repository", _t_diff_restore_reset)
	await _test("local remote supports push, fetch and pull", _t_push_fetch_pull)
	await _test("clone works against the session's local bare remote", _t_clone)
	await _test("default remote is an empty GitHub repository owned by the player", _t_empty_remote)
	await _test("default session starts with no repository until the player creates one", _t_no_repository)
	await _test("pushing from the player repository shows up on the remote host", _t_publish)
	await _test("the player name becomes the owner of the remote repository", _t_player_owner)
	await _test("simulated GitHub clones seeded history and never reaches the real GitHub", _t_seeded_clone)
	await _test("account creates extra repositories that can be pushed to and cloned", _t_account_repositories)
	await _test("remote host exposes repository, branches, commits and files", _t_host_listing)
	await _test("pull requests: detail, review rules, merge and branch cleanup", _t_pull_requests)
	await _test("pull request reports conflicts and can be closed", _t_pull_request_conflicts)
	await _test("line comments post immediately or wait in a pending review until it is submitted", _t_line_comments)
	await _test("pull request file list and diff use the real (unquoted) path for non-ASCII file names", _t_thai_paths)
	await _test("solo player can review and merge their own pull requests by default", _t_solo_player)
	await _test("pull request needs commits beyond its own base branch", _t_pull_request_base)
	await _test("file API blocks traversal and Git metadata", _t_file_api_blocks)
	await _test("workspace API manages folders and renames safely", _t_workspace_api)
	await _test("attempt identifiers and duplicate attempts are rejected", _t_attempt_identifiers)
	await _test("sandbox: before a tome exists git never reaches a repository above the sandbox", _t_sandbox_escape_guards)
	await _test("sandbox: fetch, pull and push go only through bound remotes, never local paths or force", _t_remote_arg_guards)
	await _test("sandbox: Git metadata is blocked in any letter case, trailing-dot or short-name spelling", _t_git_metadata_case)
	await _test("sandbox: dispose removes the attempt folder and nothing outside the workspace root", _t_attempt_cleanup)
	await _test("level 1 mission step 1 accepts only the exact version spell", _t_level1_step1)
	await _test("clear scoring: no timer is not a timeout, expiry gives 2 stars", _t_clear_scoring)
	await _test("saves: every player name has its own progress and a new name starts at level 1", _t_save_per_player)
	await _test("saves: the old shared save moves once to its owner, without levels unlocked for testing", _t_legacy_save_import)
	await _test("level 1 mission step 2 needs name, email and a non-empty name check", _t_level1_step2)
	await _test("state objectives follow the real repository, not the command text", _t_state_objectives)
	await _test("state objectives are judged in story order and can require a spell", _t_state_objective_order)
	await _test("spell effects follow what git really did to the repository", _t_spell_effects)
	await _test("spell effect real-meaning label shows only on the first cast of each spell", _t_spell_meaning_first_use)
	await _test("levels 2-15: every step's setup builds its world and the intended play clears it", _t_levels_2_to_5)
	await _test("levels 2-5: the wrong spell does not clear state goals", _t_levels_wrong_spells)
	await _test("levels 6-9: guessing, fake runes, inscribing curses and --hard are punished", _t_levels_6_to_9_wrong)
	await _test("levels 10-12: phantoms drain, keys need committing, merges need judging", _t_levels_10_to_12_wrong)
	await _test("vault: seeded remote, behind/ahead drift and in_sync after pull and push", _t_vault_sync)
	await _test("finishing a level's last step resumes the outro so the level is cleared", _t_resume_phase)
	await _test("spellbook: every step teaches known spells and every level's solution only uses learned spells", _t_spellbook)
	await _test("levels 13-15: no tome, a stale tome and an unpublished tome all drain hearts", _t_levels_13_to_15_wrong)
	await _test("levels 1-15: character lines and floor 6-15 goals use world terms, not git commands or flags", _t_speaker_lines_world_terms)
	await _test("levels 1-15: three-level hints on every goal, spellbook examples never give away an answer", _t_level_hint_shape)
	await _test("levels v1: puzzles need the spell (staged true name, ghost dimensions, key dimension, steam core, clone, fetch, push -u)", _t_level_v1_puzzles)
	await _test("room: chaos waves destroy uninscribed scrolls, inscriptions are safe", _t_room_waves)
	await _test("room: altar shield, cursed inscriptions, restore and phantom dimensions", _t_room_rules)
	await _test("room v2: tome needed, cursed altar, essential scrolls and exclusion checks", _t_room_rules_v2)
	await _test("room: waves never corrupt clue notes, and cursed text stays readable", _t_room_notes_safe)
	await _test("room v1: needs_tome pages, hidden dimensions and a portal room with waves", _t_room_v1_rules)
	await _test("spell effects: fetch peeks at the vault, pull pours the page into the tome", _t_spell_effect_fetch_peek)
	await _test("status labels: room tags and Miura's translation match git status", _t_status_labels)
	await _test("fragment ledger: 20 fragments, every existing level awards its own scroll fragment", _t_fragment_ledger)
	await _test("terminal: a merge conflict is a dimension clash, other failures are not", _t_dimension_clash)
	await _test("hints: multi-level hints capped by Act, legacy single hint, Miura auto-help off in Act 3", _t_hint_levels)
	await _test("mission checks v1: content, fetched, branch_absent branches, on_branch and exclude follow the real repository", _t_v1_state_checks)
	await _test("mission terminal: Git spells only during missions, dev commands debug-only, no Mock fallback in missions", _t_mission_terminal_git_only)
	await _test("level select: 24 magic-world cards, Act 3 has 4 floors, no untaught commands", _t_level_select_cards)
	await _test("act 1 closure: floor 15 closes Act 1, floors 16-24 say coming soon, no coin reward", _t_act1_closure)
	await _test("room sealed: a sealed scroll is listed but never opens, unsealed scrolls still read", _t_room_sealed_items)
	await _test("graph: floors 1-20 hide commit hashes and show HEAD as a bookmark, not a label", _t_graph_story_mode)
	await _test("graph: clicking a commit on floors 1-20 casts nothing (no hash leaks to the terminal)", _t_graph_story_click)
	await _test("fragment ceremony: the TOTAL-slot row fits on screen and stays centred", _t_fragment_ceremony_slots)
	await _test("answers typed into the terminal are recognised, spells and typos are left to Git", _t_misplaced_answer)
	await _test("result card: ignores presses until it is fully shown, then continues or retries once", _t_result_card)

	FsUtil.delete_recursive(_test_root)
	if not _failures.is_empty():
		printerr("FAIL %d of %d tests failed:" % [_failures.size(), _total])
		for failure in _failures:
			printerr("  " + failure)
		quit(1)
		return
	print("\n%d/%d real-Git integration tests passed" % [_passed, _total])
	quit(0)


func _t_hint_levels() -> void:
	_equal(1, LevelMission.act_for_level(1))
	_equal(1, LevelMission.act_for_level(15))
	_equal(2, LevelMission.act_for_level(16))
	_equal(2, LevelMission.act_for_level(20))
	_equal(3, LevelMission.act_for_level(21))
	_equal(3, LevelMission.act_for_level(24))
	var multi := {"id": "x", "hints": ["ผลในโลก", "ชื่อคาถา", "คำสั่งจริง"]}
	_equal(["ผลในโลก", "ชื่อคาถา", "คำสั่งจริง"], Array(LevelMission.hint_levels(multi, 3)))
	_equal(["ผลในโลก", "ชื่อคาถา"], Array(LevelMission.hint_levels(multi, 17)))
	_equal(["ผลในโลก", "ชื่อคาถา"], Array(LevelMission.hint_levels(multi, 22)))
	_equal(["เดิม"], Array(LevelMission.hint_levels({"hint": "เดิม"}, 5)))
	_equal(["ใหม่"], Array(LevelMission.hint_levels({"hints": ["", "ใหม่"], "hint": "เดิม"}, 5)))
	_check(LevelMission.hint_levels({"id": "none"}, 1).is_empty(), "no hint gives no levels")
	_check(LevelMission.auto_help_enabled(15) and LevelMission.auto_help_enabled(20), "auto-help on in Acts 1-2")
	_check(not LevelMission.auto_help_enabled(21), "Miura's auto-help is off in Act 3")
	var act1 := LevelMission.prepare_hints(multi, 2)
	_equal("ผลในโลก", str(act1.get("hint", "")))
	_check(not multi.has("hint"), "the level file's objective must not be modified")
	_equal("ผลในโลก", str(LevelMission.prepare_hints(multi, 18).get("hint", "")))
	var act3 := LevelMission.prepare_hints({"id": "y", "hint": "เดิม"}, 23)
	_check(not act3.has("hint"), "Act 3 objectives carry no auto-help hint")
	_equal(["เดิม"], Array(act3.get("hints", [])))

	var mission := LevelMission.create(1, 1)
	if not _check(mission != null, "level 1 step 1 should exist"):
		return
	var legacy := str(LevelDataLoader.get_gameplay_step(1, 1)["objectives"][0]["hints"][0])
	_equal(legacy, mission.auto_hint())
	_equal(legacy, str(mission.current_objective().get("hint", "")))
	mission.objectives[0]["hints"] = ["หนึ่ง", "สอง", "สาม"]
	var panel := LevelMissionPanel.new()
	panel.setup(mission)
	_equal(0, panel.hint_level())
	panel.reveal_next_hint()
	_equal(1, panel.hint_level())
	panel.reveal_next_hint()
	panel.reveal_next_hint()
	_equal(3, panel.hint_level())
	_equal(3, panel.max_hint_level_opened())
	panel.reveal_next_hint()
	_check(panel.hint_level() == 0, "pressing after the last level hides the hint")
	panel.reveal_next_hint()
	mission.on_command("git --version", true, "git version 2.39.5")
	panel.refresh()
	_check(panel.hint_level() == 0, "a new objective starts back at level 0")
	_equal(3, panel.max_hint_level_opened())
	panel.free()


func _t_misplaced_answer() -> void:
	_equal("2.39.5", SandboxGameView.misplaced_answer("2.39.5"))
	_equal("2.39.5", SandboxGameView.misplaced_answer("2.39.5 (Apple Git-154)"))
	_equal("aurora", SandboxGameView.misplaced_answer("aurora"))
	_equal("aurora", SandboxGameView.misplaced_answer("say aurora"))
	for spell in ["git --version", "git--version", "git", "GIT log", "gti log --oneline", "files", "exit", "cat a.txt", "\"\"", ""]:
		_check(SandboxGameView.misplaced_answer(spell).is_empty(), "'%s' is not an answer" % spell)


func _t_result_card() -> void:
	var card := MissionResultCard.new()
	root.add_child(card)
	var presses := {"continue": 0, "retry": 0}
	card.continue_pressed.connect(func() -> void: presses["continue"] += 1)
	card.retry_pressed.connect(func() -> void:
		presses["retry"] += 1
		card.dismiss())
	card.activate()
	card.show_complete("ผ่าน", 0.2)
	card.activate()
	_check(presses["continue"] == 0, "the Enter that cast the last spell must not skip the card")
	await create_timer(1.2).timeout
	_check(card.is_armed(), "the card should accept presses once shown")
	card.activate()
	_equal(1, presses["continue"])
	card.show_failed("แพ้")
	await create_timer(1.0).timeout
	card.activate()
	card.activate()
	_equal(1, presses["retry"])
	_equal(1, presses["continue"])
	_check(not card.visible, "retrying hides the card")
	# ผู้รับปฏิเสธ (เช่น โลกยังสร้างไม่เสร็จ) = การ์ดยังอยู่ และต้องกดใหม่ได้ ไม่ค้าง
	card.show_complete("ผ่าน")
	await create_timer(1.0).timeout
	card.activate()
	_check(card.visible and card.is_armed(), "a refused press leaves the card usable")
	card.free()


func _t_level_select_cards() -> void:
	var stages: Array[Dictionary] = LevelSelectView.TOWER_STAGES
	_check(stages.size() == 24, "level select should have 24 cards, got %d" % stages.size())
	var per_act := {1: 0, 2: 0, 3: 0}
	for i in range(stages.size()):
		var stg: Dictionary = stages[i]
		_check(int(stg["id"]) == i + 1, "card %d has id %s" % [i + 1, stg["id"]])
		per_act[int(stg["act"])] += 1
		for key in ["title", "cmd", "desc"]:
			var text := str(stg[key])
			for banned in ["git ", "--", "Squash", "PR", "Merge", "rebase", "grep"]:
				_check(not text.contains(banned), "card %d %s should use magic-world words, got '%s'" % [i + 1, key, text])
	_check(per_act[1] == 15 and per_act[2] == 5 and per_act[3] == 4, "cards per act should be 15/5/4, got %s" % per_act)
	_check(str(stages[0]["title"]) == "ปลุกวงเวท" and str(stages[0]["cmd"]) == "คาถาวัดพลัง · คาถาประกาศนาม")
	_check(str(stages[23]["title"]).contains("FINAL"), "the final card (ending follows it) should be the last Act 3 card")


func _t_fragment_ledger() -> void:
	# ตัวสมุดเอง: ครบ 1..TOTAL, ด่านเรียงขึ้น, ข้อความไม่ว่าง (12 Act 1 + 4 Act 2 + 4 Act 3)
	_equal(20, FragmentLedger.TOTAL)
	_equal(FragmentLedger.TOTAL, FragmentLedger.FRAGMENTS.size())
	var last_level := 0
	for number in range(1, FragmentLedger.TOTAL + 1):
		_check(FragmentLedger.FRAGMENTS.has(number), "ledger is missing fragment %d" % number)
		var level := int((FragmentLedger.FRAGMENTS.get(number, {}) as Dictionary).get("level", 0))
		_check(level > last_level, "fragment %d's level %d must come after %d" % [number, level, last_level])
		last_level = level
		_check(not FragmentLedger.text_of(number).is_empty(), "fragment %d has no text" % number)
		_equal(number, FragmentLedger.for_level(level))
		_equal(number - 1, FragmentLedger.collected_before(level))
	_equal(FragmentLedger.TOTAL, FragmentLedger.collected_before(last_level + 1))
	# ไฟล์ด่านที่มีอยู่จริง: ให้เศษตรงสมุด (ชั้นที่ยังไม่สร้าง ข้ามไปก่อน)
	var seen := {}
	var expected_seen := {}
	for level in range(1, last_level + 1):
		if not LevelDataLoader.has_level(level):
			continue
		if FragmentLedger.for_level(level) > 0:
			expected_seen[FragmentLedger.for_level(level)] = true
		var data := LevelDataLoader.load_data(level)
		var expected := FragmentLedger.for_level(level)
		var announced := {}
		for step in (data.get("gameplay", {}) as Dictionary).values():
			var texts: Array[String] = [str(step.get("success_text", ""))]
			for objective in step.get("objectives", []):
				texts.append(str(objective.get("world", "")))
			for text in texts:
				var number := FragmentLedger.announced(text)
				if number > 0:
					announced[number] = true
		if expected == 0:
			_check(announced.is_empty(), "level %d should not award a fragment, got %s" % [level, announced.keys()])
			continue
		_check(announced.keys() == [expected], "level %d should award fragment %d, got %s" % [level, expected, announced.keys()])
		_check(var_to_str(data).contains(FragmentLedger.text_of(expected)),
				"level %d no longer contains fragment %d's words" % [level, expected])
		seen[expected] = true
		_equal(expected - 1, FragmentLedger.collected_before(level))
	_check(seen.size() >= 12, "Act 1 (levels 4-15) should award fragments 1-12, saw %d" % seen.size())
	_equal(expected_seen.size(), seen.size())


func _test(test_name: String, body: Callable) -> void:
	_total += 1
	_current = test_name
	var before := _failures.size()
	await body.call()
	if _failures.size() == before:
		_passed += 1
		print("PASS " + test_name)
	else:
		print("FAIL " + test_name)


# ───────────── ตัวช่วย assert ─────────────


func _check(condition: bool, message: String = "Expected true.") -> bool:
	if not condition:
		_failures.append("%s: %s" % [_current, message])
	return condition


func _equal(expected: Variant, actual: Variant) -> bool:
	return _check(expected == actual, "Expected '%s', got '%s'." % [expected, actual])


func _contains(actual: String, expected: String) -> bool:
	return _check(actual.to_lower().contains(expected.to_lower()),
			"Expected text containing '%s', got '%s'." % [expected, actual])


# ───────────── ตัวช่วยสร้าง session / รันคำสั่ง ─────────────


func _create(mission: String, attempt: String, remote_seed: RemoteSeed = null,
		factory: RealGitGameSessionFactory = null) -> GitGameSession:
	var result: OpResult = await (factory if factory != null else _factory).create(mission, attempt, remote_seed)
	if not result.ok:
		_failures.append("could not create session %s/%s: %s" % [mission, attempt, result.message])
		return null
	return result.value


func _run_git(command: String, session: GitGameSession = null) -> GitCommandResult:
	var target := session if session != null else _session
	var result := await target.execute(command)
	_check(result.success, "%s\n%s" % [command, result.output])
	return result


func _reject(command: String, expected_message: String) -> void:
	var result := await _session.execute(command)
	_check(not result.success, "Expected '%s' to be rejected." % command)
	_equal(-1, result.exit_code)
	_contains(result.output, expected_message)


func _write(path: String, content: String, session: GitGameSession = null) -> void:
	var result := (session if session != null else _session).files.write_all_text(path, content)
	_check(result.ok, "write %s: %s" % [path, result.message])


func _read(path: String, session: GitGameSession = null) -> Variant:
	var result := (session if session != null else _session).files.read_all_text(path)
	_check(result.ok, "read %s: %s" % [path, result.message])
	return result.value


func _commit_file(session: GitGameSession, path: String, content: String, message: String) -> void:
	_write(path, content, session)
	await _run_git("git add " + path, session)
	await _run_git("git commit -m \"%s\"" % message, session)


## ตั้งชื่อ, git init, commit แรก แล้ว push main ขึ้น origin เหมือนที่ผู้เล่นทำในเกม
func _publish_main(session: GitGameSession) -> void:
	await _run_git("git config --global user.name \"Git Diwaa Player\"", session)
	await _run_git("git config --global user.email player@git-diwaa.local", session)
	await _run_git("git init", session)
	await _commit_file(session, "README.md", "# my-project\n", "first commit")
	await _run_git("git remote add origin " + session.info.remote_url, session)
	await _run_git("git push -u origin main", session)


## repo ตัวอย่างสำหรับเทสต์: main มี 2 commit และ feature/login อีก 1 commit
func _sample_seed(now: float, rules: RemoteRules = null) -> RemoteSeed:
	var commits: Array[SeedCommit] = [
		SeedCommit.new("main", "user", "Initial commit", now - 2 * 86400.0, {
			"README.md": "# my-project\n\nA sample project.\n",
			"app.py": "print('hello')\n",
		}),
		SeedCommit.new("main", "user", "Update README", now - 2 * 86400.0 + 3 * 3600.0, {
			"README.md": "# my-project\n\nA sample project.\nSee notes.md.\n",
			"notes.md": "# Notes\n",
		}),
		SeedCommit.new("feature/login", "teammate", "Add login draft", now - 86400.0, {
			"login.py": "print('login')\n",
		}),
	]
	var remote_seed := RemoteSeed.new("user", "my-project", "", commits)
	remote_seed.rules = rules if rules != null else RemoteRules.new()
	return remote_seed


# ───────────── เทสต์ ─────────────


func _t_outside_repository() -> void:
	var snapshot := await _session.inspect()
	_check(not snapshot.is_initialized)
	_equal("act1", _session.info.mission_id)
	_equal("player", _session.info.attempt_id)
	_equal("https://magic-vault.com/user/my-project.git", _session.info.remote_url)


func _t_version_and_config() -> void:
	_contains((await _run_git("git --version")).output, "git version")
	_contains((await _run_git("git version")).output, "git version")
	await _run_git("git config --global user.name \"Git Diwaa Player\"")
	await _run_git("git config --global user.email player@git-diwaa.local")
	_equal("Git Diwaa Player", (await _run_git("git config --global user.name")).output)
	_equal("player@git-diwaa.local", (await _run_git("git config --global user.email")).output)


func _t_unsafe_commands() -> void:
	await _reject("pwd", "start with 'git'")
	await _reject("git help", GitCommandPolicy.NOT_TAUGHT_REJECTION % "help")
	await _reject("git add ../outside.txt", "escapes")
	await _reject("git --git-dir=/tmp status", GitCommandPolicy.NOT_TAUGHT_REJECTION % "--git-dir=/tmp")
	await _reject("git checkout main", GitCommandPolicy.CHECKOUT_REJECTION)
	for command in ["stash", "rebase main", "cherry-pick abc", "revert HEAD", "tag v1"]:
		await _reject("git " + command, "ไม่อยู่ในตำราของหอคอยนี้")
	await _reject("git remote add origin https://example.com/repo.git", "https://magic-vault.com/user/my-project.git")
	await _reject("git remote add origin https://git-diwaa.local/other.git", "registered")


func _t_init_add_commit() -> void:
	await _run_git("git init")
	_write("README.md", "hello Git-Diwaa\n")

	var untracked := await _session.inspect()
	_check(untracked.is_initialized)
	_equal("main", untracked.current_branch)
	_check(untracked.files.any(func(file: GitFileStatus) -> bool:
		return file.path == "README.md" and file.index_state == GitFileState.UNTRACKED))

	await _run_git("git add README.md")
	var staged := await _session.inspect()
	_check(staged.files.any(func(file: GitFileStatus) -> bool:
		return file.path == "README.md" and file.index_state == GitFileState.ADDED))

	await _run_git("git commit -m \"initial commit\"")
	var committed := await _session.inspect()
	_equal(0, committed.files.size())
	_check(committed.branches.any(func(branch: GitBranchInfo) -> bool:
		return branch.name == "main" and branch.is_current))
	if _equal(1, committed.commits.size()):
		_equal("initial commit", committed.commits[0].subject)
		_equal("Git Diwaa Player", committed.commits[0].author)


func _t_branch_merge() -> void:
	await _run_git("git switch -c feature/demo")
	_write("feature.txt", "feature\n")
	await _run_git("git add feature.txt")
	await _run_git("git commit -m \"feature work\"")

	await _run_git("git switch main")
	_write("main.txt", "main\n")
	await _run_git("git add main.txt")
	await _run_git("git commit -m \"main work\"")
	await _run_git("git merge --no-ff feature/demo")

	var snapshot := await _session.inspect()
	_check(snapshot.branches.any(func(branch: GitBranchInfo) -> bool: return branch.name == "feature/demo"))
	_check(snapshot.commits.any(func(commit: GitCommitNode) -> bool: return commit.parent_ids.size() == 2))
	var all_parents_known := true
	for commit in snapshot.commits:
		for parent in commit.parent_ids:
			all_parents_known = all_parents_known and snapshot.commits.any(
					func(other: GitCommitNode) -> bool: return other.id == parent)
	_check(all_parents_known)


func _t_diff_restore_reset() -> void:
	_write("README.md", "temporary change\n")
	_contains((await _run_git("git diff")).output, "+temporary change")
	await _run_git("git restore README.md")
	_equal("hello Git-Diwaa\n", _read("README.md"))

	_write("reset.txt", "reset me\n")
	await _run_git("git add reset.txt")
	await _run_git("git commit -m \"reset target\"")
	await _run_git("git reset --hard HEAD~1")
	_check(not _session.files.list_files().has("reset.txt"))


func _t_push_fetch_pull() -> void:
	await _run_git("git remote add origin " + _session.info.remote_url)
	_contains((await _run_git("git remote -v")).output, _session.info.remote_url)
	await _run_git("git push -u origin main")
	await _run_git("git fetch origin")

	_write("remote.txt", "from pushed commit\n")
	await _run_git("git add remote.txt")
	await _run_git("git commit -m \"remote update\"")
	await _run_git("git push")
	await _run_git("git reset --hard HEAD~1")
	_check(not _session.files.list_files().has("remote.txt"))
	await _run_git("git pull")
	_equal("from pushed commit\n", _read("remote.txt"))


func _t_clone() -> void:
	var clone_session := await _create("clone", "player", RemoteSeed.empty())
	var clone := await clone_session.execute("git clone " + clone_session.info.remote_url)
	_check(clone.success, clone.output)
	_check((await clone_session.inspect()).is_initialized)


func _t_empty_remote() -> void:
	var empty := await _create("act1-empty", "player", RemoteSeed.empty())
	_equal("https://magic-vault.com/user/my-project.git", empty.info.remote_url)

	var host := empty.remote_host
	var repo := await host.get_repository()
	_equal("user", repo.owner)
	_equal("my-project", repo.name)
	_equal("https://magic-vault.com/user/my-project.git", repo.clone_url)
	_check(repo.is_empty)
	_equal(0, repo.commit_count)
	_equal(0, (await host.list_branches()).size())
	_equal(0, (await host.list_commits("main")).size())
	_equal(0, (await host.list_files("main")).size())
	_check(await host.read_file("main", "README.md") == null)
	_equal(0, host.list_pull_requests().size())


func _t_no_repository() -> void:
	var fresh := await _create("act1-none", "player")
	_equal("", fresh.info.remote_url)
	_check(fresh.remote_host == null)

	var account := fresh.remote_account
	_equal("user", account.owner)
	_equal(0, (await account.list_repositories()).size())
	_check(account.open_repository("my-project") == null)

	var rejected := await fresh.execute("git remote add origin https://magic-vault.com/user/my-project.git")
	_check(not rejected.success)
	_contains(rejected.output, "Create a repository")

	var created: OpResult = await account.create_repository("first", "")
	if not _check(created.ok, created.message):
		return
	_equal("https://magic-vault.com/user/first.git", (created.value as RemoteRepositoryInfo).clone_url)
	_equal(1, (await account.list_repositories()).size())
	var clone := await fresh.execute("git clone https://magic-vault.com/user/first.git")
	_check(clone.success, clone.output)


func _t_publish() -> void:
	var player := await _create("act1-publish", "player", RemoteSeed.empty())
	await _publish_main(player)

	var host := player.remote_host
	var repo := await host.get_repository()
	_check(not repo.is_empty)
	_equal("main", repo.default_branch)
	_equal(1, repo.commit_count)

	var commits := await host.list_commits("main")
	if _equal(1, commits.size()):
		_equal("first commit", commits[0].subject)
		_equal("Git Diwaa Player", commits[0].author)
	var files := await host.list_files("main")
	if _equal(1, files.size()):
		_equal("README.md", files[0].name)
	_contains(str(await host.read_file("main", "README.md")), "my-project")


func _t_player_owner() -> void:
	var alice_factory := RealGitGameSessionFactory.new(_test_root, "alice")
	var alice := await _create("act1-alice", "player", RemoteSeed.empty("alice"), alice_factory)
	_equal("https://magic-vault.com/alice/my-project.git", alice.info.remote_url)
	_equal("alice", (await alice.remote_host.get_repository()).owner)
	_check(not RealGitGameSessionFactory.new(_test_root, "../evil").validation_error.is_empty())


func _t_seeded_clone() -> void:
	var github := await _create("act1-clone", "player", _sample_seed(GitTime.now()))
	_equal("https://magic-vault.com/user/my-project.git", github.info.remote_url)

	var real := await github.execute("git clone https://github.com/torvalds/linux.git")
	_check(not real.success)
	_contains(real.output, "registered")

	var clone := await github.execute("git clone " + github.info.remote_url)
	_check(clone.success, clone.output)
	_contains((await github.execute("git remote -v")).output, "magic-vault.com/user/my-project.git")
	_check((await github.inspect()).commits.any(func(commit: GitCommitNode) -> bool: return commit.subject == "Initial commit"))
	_check(not (await github.execute("git remote set-url origin https://github.com/torvalds/linux.git")).success)


func _t_account_repositories() -> void:
	var session := await _create("act1-account", "player", RemoteSeed.empty())
	var account := session.remote_account
	_equal(1, (await account.list_repositories()).size())

	var created: OpResult = await account.create_repository("notes", "my notes")
	if not _check(created.ok, created.message):
		return
	var info: RemoteRepositoryInfo = created.value
	_equal("https://magic-vault.com/user/notes.git", info.clone_url)
	_check(info.is_empty)
	_equal(2, (await account.list_repositories()).size())
	_check(not (await account.create_repository("NOTES", "")).ok)
	_check(not (await account.create_repository("bad name", "")).ok)

	# สร้างชื่อเดียวกันพร้อมกัน: สำเร็จได้แค่ครั้งเดียว
	var racing: Array[bool] = []
	var attempt := func() -> void:
		var result: OpResult = await account.create_repository("race", "")
		racing.append(result.ok)
	for _index in 3:
		attempt.call()
	while racing.size() < 3:
		await process_frame
	_equal(1, racing.count(true))
	_equal(3, (await account.list_repositories()).size())

	await _run_git("git config --global user.name \"Git Diwaa Player\"", session)
	await _run_git("git config --global user.email player@git-diwaa.local", session)
	await _run_git("git init", session)
	_write("a.txt", "hello", session)
	await _run_git("git add .", session)
	await _run_git("git commit -m first", session)
	await _run_git("git remote add origin https://magic-vault.com/user/notes.git", session)
	await _run_git("git push -u origin main", session)

	var notes := account.open_repository("notes")
	_equal(1, (await notes.get_repository()).commit_count)
	_check((await account.open_repository("my-project").get_repository()).is_empty)
	_check(not (await session.execute("git remote set-url origin https://magic-vault.com/user/other.git")).success)


func _t_host_listing() -> void:
	var github := await _create("act1-host", "player", _sample_seed(GitTime.now()))
	var host := github.remote_host

	var repo := await host.get_repository()
	_equal("user", repo.owner)
	_equal("main", repo.default_branch)
	_equal(2, repo.branch_count)
	_equal(2, repo.commit_count)

	var branches := await host.list_branches()
	_check(branches.any(func(branch: RemoteBranchInfo) -> bool: return branch.name == "feature/login"))
	var defaults := branches.filter(func(branch: RemoteBranchInfo) -> bool: return branch.is_default)
	if _equal(1, defaults.size()):
		_equal("main", defaults[0].name)

	var commits := await host.list_commits("main")
	if _equal(2, commits.size()):
		_equal("Update README", commits[0].subject)
		_check(commits[0].authored_at > commits[1].authored_at)

	var files := await host.list_files("main")
	_check(files.any(func(file: RemoteFileEntry) -> bool: return file.name == "README.md" and file.last_commit != null))
	_contains(str(await host.read_file("main", "README.md")), "sample project")
	_check(await host.read_file("main", "../etc/passwd") == null)


func _t_pull_requests() -> void:
	var strict := RemoteRules.new(true, false)
	var github := await _create("act1-pr", "player", _sample_seed(GitTime.now(), strict))
	var host := github.remote_host

	var login: RemoteBranchInfo = null
	for branch in await host.list_branches():
		if branch.name == "feature/login":
			login = branch
	if not _check(login != null, "feature/login branch missing"):
		return
	_equal(1, login.ahead)
	_equal(0, login.behind)

	_check(not (await host.open_pull_request("same", "", "teammate", "main", "main")).ok)
	var opened: OpResult = await host.open_pull_request("Add login", "login body", "teammate", "feature/login", "main")
	if not _check(opened.ok, opened.message):
		return
	var pr: PullRequestInfo = opened.value
	_equal(1, pr.number)
	_check(not (await host.open_pull_request("again", "", "teammate", "feature/login", "main")).ok)

	var detail := await host.get_pull_request(pr.number)
	_equal(1, detail.commits.size())
	if _equal(1, detail.files.size()):
		_equal("login.py", detail.files[0].path)
		_equal("A", detail.files[0].status)
	_contains(detail.diff, "+print('login')")
	_check(not detail.has_conflicts)
	_contains(str(detail.merge_blocked_reason if detail.merge_blocked_reason != null else ""), "Review required")

	var blocked := await host.merge_pull_request(pr.number)
	_check(not blocked.success)
	_contains(blocked.message, "Review required")

	var own := host.review_pull_request(pr.number, "teammate", ReviewVerdict.APPROVED)
	_check(not own.success)
	_contains(own.message, "own pull request")
	_check(host.review_pull_request(pr.number, "teammate", ReviewVerdict.COMMENTED, "self note").success)
	_check(host.review_pull_request(pr.number, "user", ReviewVerdict.APPROVED).success)
	_check(host.list_pull_requests()[0].is_approved)
	_check(host.review_pull_request(pr.number, "user", ReviewVerdict.CHANGES_REQUESTED, "rename file").success)
	_check(not host.list_pull_requests()[0].is_approved)
	host.review_pull_request(pr.number, "user", ReviewVerdict.APPROVED)
	_check((await host.get_pull_request(pr.number)).merge_blocked_reason == null)

	_check(not await host.delete_branch("feature/login"))
	var merged := await host.merge_pull_request(pr.number)
	_check(merged.success, merged.message)
	_equal(PullRequestState.MERGED, host.list_pull_requests()[0].state)
	_check(await host.read_file("main", "login.py") != null)

	var after := await host.get_pull_request(pr.number) # merge แล้วยังเห็น commit/ไฟล์/diff ที่เข้าไป
	_equal(PullRequestState.MERGED, after.pull.state)
	_equal(1, after.commits.size())
	if _equal(1, after.files.size()):
		_equal("login.py", after.files[0].path)
	_contains(after.diff, "+print('login')")
	_check(after.merge_blocked_reason == null)
	_check(not (await host.merge_pull_request(pr.number)).success)
	_check(not await host.delete_branch("main"))
	_check(await host.delete_branch("feature/login"))
	_equal(1, (await host.list_branches()).size())

	_check(not (await host.open_pull_request("bad", "", "teammate", "nope", "main")).ok)


func _t_pull_request_conflicts() -> void:
	var now := GitTime.now()
	var remote_seed := _sample_seed(now)
	remote_seed.commits.append(SeedCommit.new("feature/login", "teammate", "Edit README on feature", now,
			{"README.md": "feature version\n"}))
	remote_seed.commits.append(SeedCommit.new("main", "user", "Edit README on main", now,
			{"README.md": "main version\n"}))
	var github := await _create("act1-conflict", "player", remote_seed)
	var host := github.remote_host
	var opened: OpResult = await host.open_pull_request("Conflicting", "", "teammate", "feature/login", "main")
	if not _check(opened.ok, opened.message):
		return
	var pr: PullRequestInfo = opened.value
	var detail := await host.get_pull_request(pr.number)
	_check(detail.has_conflicts)
	_contains(str(detail.merge_blocked_reason), "conflicts")
	host.review_pull_request(pr.number, "user", ReviewVerdict.APPROVED)
	var merge := await host.merge_pull_request(pr.number)
	_check(not merge.success)
	_contains(merge.message, "conflicts")

	var closed := host.close_pull_request(pr.number)
	_check(closed.success)
	_equal(PullRequestState.CLOSED, closed.pull_request.state)
	_check(not host.close_pull_request(pr.number).success)


func _t_line_comments() -> void:
	var lines := await _create("act1-lines", "player", RemoteSeed.empty())
	await _publish_main(lines)
	var host := lines.remote_host
	await _run_git("git switch -c feature/lines", lines)
	await _commit_file(lines, "lines.txt", "a\nb\n", "add lines")
	await _run_git("git push -u origin feature/lines", lines)
	var opened: OpResult = await host.open_pull_request("Lines", "", "user", "feature/lines", "main")
	if not _check(opened.ok, opened.message):
		return
	var pr: PullRequestInfo = opened.value

	_check(host.add_line_comment(pr.number, "user", "lines.txt", 2, true, "single", false).success)
	_check(host.add_line_comment(pr.number, "user", "lines.txt", 1, true, "draft", true).success)
	_check(not host.add_line_comment(pr.number, "user", "lines.txt", 1, true, "  ", false).success)
	_check(not host.add_line_comment(pr.number, "user", "lines.txt", 0, true, "bad line", false).success)

	var before := (await host.get_pull_request(pr.number)).line_comments
	if _equal(2, before.size()):
		_check(not _comment_with_body(before, "single").is_pending)
		_check(_comment_with_body(before, "draft").is_pending)

	# คอมเมนต์ทั่วไปบน PR ต้องไม่ส่ง pending review ไปด้วย
	_check(not host.comment_on_pull_request(pr.number, "user", "  ").success)
	_check(host.comment_on_pull_request(pr.number, "user", "general").success)
	_check(_comment_with_body((await host.get_pull_request(pr.number)).line_comments, "draft").is_pending)

	_check(host.review_pull_request(pr.number, "user", ReviewVerdict.COMMENTED).success)
	_check((await host.get_pull_request(pr.number)).line_comments.all(
			func(comment: PullRequestLineComment) -> bool: return not comment.is_pending))

	_check(host.close_pull_request(pr.number).success)
	_check(not host.add_line_comment(pr.number, "user", "lines.txt", 1, true, "late", false).success)


func _comment_with_body(comments: Array[PullRequestLineComment], body: String) -> PullRequestLineComment:
	for comment in comments:
		if comment.body == body:
			return comment
	_check(false, "comment '%s' not found" % body)
	return PullRequestLineComment.new()


func _t_thai_paths() -> void:
	var thai := await _create("act1-thai", "player", RemoteSeed.empty())
	await _publish_main(thai)
	var host := thai.remote_host
	await _run_git("git switch -c feature/thai", thai)
	await _commit_file(thai, "บันทึก.txt", "สวัสดี\n", "add thai file")
	await _run_git("git push -u origin feature/thai", thai)
	var opened: OpResult = await host.open_pull_request("Thai", "", "user", "feature/thai", "main")
	if not _check(opened.ok, opened.message):
		return
	var pr: PullRequestInfo = opened.value

	var detail := await host.get_pull_request(pr.number)
	if _equal(1, detail.files.size()):
		_equal("บันทึก.txt", detail.files[0].path)
	_contains(detail.diff, "+++ b/บันทึก.txt")


func _t_solo_player() -> void:
	var solo := await _create("act1-solo", "player", RemoteSeed.empty())
	await _publish_main(solo)
	var host := solo.remote_host

	await _run_git("git switch -c feature/one", solo)
	await _commit_file(solo, "one.txt", "one\n", "work one")
	await _run_git("git push -u origin feature/one", solo)
	var first: PullRequestInfo = (await host.open_pull_request("One", "", "user", "feature/one", "main")).value
	_check((await host.get_pull_request(first.number)).merge_blocked_reason == null) # review เป็นทางเลือก
	_check(host.review_pull_request(first.number, "user", ReviewVerdict.APPROVED).success) # รีวิวของตัวเองได้
	var merged := await host.merge_pull_request(first.number)
	_check(merged.success, merged.message)
	_check(await host.read_file("main", "one.txt") != null)

	await _run_git("git switch main", solo)
	await _run_git("git switch -c feature/two", solo)
	await _commit_file(solo, "two.txt", "two\n", "work two")
	await _run_git("git push -u origin feature/two", solo)
	var second: PullRequestInfo = (await host.open_pull_request("Two", "", "user", "feature/two", "main")).value
	var unreviewed := await host.merge_pull_request(second.number) # merge ได้แม้ยังไม่ได้รีวิว
	_check(unreviewed.success, unreviewed.message)
	_check(await host.read_file("main", "two.txt") != null)


func _t_pull_request_base() -> void:
	var player := await _create("act1-pr-base", "player", RemoteSeed.empty())
	await _publish_main(player)
	await _run_git("git switch -c feature/a", player)
	await _commit_file(player, "a.txt", "a\n", "work on a")
	await _run_git("git push -u origin feature/a", player)
	await _run_git("git switch -c feature/b", player) # แตกจาก feature/a ยังไม่มี commit ใหม่
	await _run_git("git push -u origin feature/b", player)

	var host := player.remote_host
	_check(not (await host.open_pull_request("a into b", "", "user", "feature/a", "feature/b")).ok)
	var opened: OpResult = await host.open_pull_request("b into main", "", "user", "feature/b", "main")
	if _check(opened.ok, opened.message):
		_equal(1, (opened.value as PullRequestInfo).number)


func _t_file_api_blocks() -> void:
	_check(not _session.files.write_all_text("../outside.txt", "blocked").ok)
	_check(not _session.files.write_all_text(".git/config", "blocked").ok)


func _t_workspace_api() -> void:
	_check(_session.files.create_directory("quests/act-1").ok)
	_write("quests/act-1/brief.txt", "Find the branch\n")

	var entries := _session.files.list_entries()
	_check(entries.any(func(entry: PlayerWorkspaceEntry) -> bool: return entry.path == "quests" and entry.is_directory))
	_check(entries.any(func(entry: PlayerWorkspaceEntry) -> bool: return entry.path == "quests/act-1" and entry.is_directory))
	_check(entries.any(func(entry: PlayerWorkspaceEntry) -> bool:
		return entry.path == "quests/act-1/brief.txt" and not entry.is_directory))

	_check(_session.files.move("quests/act-1/brief.txt", "quests/act-1/renamed.txt").ok)
	_equal("Find the branch\n", _read("quests/act-1/renamed.txt"))
	_check(not _session.files.list_files().has("quests/act-1/brief.txt"))

	_check(not _session.files.create_directory("../outside-folder").ok)
	_check(not _session.files.move("quests", ".git/quests").ok)

	var removed := _session.files.delete_directory("quests", true)
	_check(removed.ok and removed.value == true)
	_check(not _session.files.list_entries().any(func(entry: PlayerWorkspaceEntry) -> bool: return entry.path.begins_with("quests")))


func _t_attempt_identifiers() -> void:
	_check(not (await _factory.create("../bad", "attempt")).ok)
	_check(not (await _factory.create("act1", "player")).ok)


func _t_level1_step1() -> void:
	var mission := LevelMission.create(1, 1)
	if not _check(mission != null, "level 1 step 1 should exist"):
		return
	_check(LevelMission.create(1, 3) == null)
	_check(mission.current_asker().is_empty(), "nobody asks before the spell is cast")
	mission.on_command("git -version", false, "")
	_check(not mission.is_complete())
	_check(not mission.mistake_message("git -version").is_empty())
	mission.on_command("git --version", false, "")
	_check(not mission.is_complete(), "a failed command must not count")
	mission.on_command("git   --version", true, "git version 2.39.5 (Apple Git-154)")
	_check(mission.done_count() == 1 and not mission.is_complete(), "the circle then asks for the power level")
	_check(str(mission.current_asker().get("name", "")) == "มิวรา", "Mewla asks for the power level in the room")
	mission.on_command("say 9.9.9", true, "")
	_check(not mission.is_complete(), "a made-up version must not count")
	mission.on_command("say 2.39.5", true, "")
	_check(mission.is_complete(), "the version read from the real output opens the circle")


func _t_level1_step2() -> void:
	var mission := LevelMission.create(1, 2)
	if not _check(mission != null, "level 1 step 2 should exist"):
		return
	_equal(["git", "config", "--global", "user.name", "Vel Hero"], Array(LevelMission.tokenize("git config --global user.name \"Vel Hero\"")))
	mission.on_command("git config --global user.name \"\"", true, "")
	_check(mission.done_count() == 0, "empty name must not count")
	mission.on_command("git config --global user.email \"vel\"", true, "")
	_check(mission.done_count() == 0, "email without @ must not count")
	mission.on_command("git config --global user.name", true, "")
	_check(mission.done_count() == 0, "name check before a name is set must not count")
	mission.on_command("git config --global user.name \"Vel\"", true, "")
	mission.on_command("git config --global user.email \"vel@magic-tower.local\"", true, "")
	_check(mission.done_count() == 2 and not mission.is_complete())
	mission.on_command("git config --global user.name", true, "Vel\n")
	_check(mission.is_complete())


func _t_clear_scoring() -> void:
	_check(GameProgressManager.stars_for_score(80) == 3 and GameProgressManager.stars_for_score(65) == 2 and GameProgressManager.stars_for_score(64) == 1)
	_check(GameProgressManager.calculate_score(-1.0, 130.0) == 85, "missing timer (-1) must not count as a timeout")
	_check(GameProgressManager.calculate_score(0.0, 130.0) == 65, "expired timer gives 2 stars")
	_check(GameProgressManager.calculate_score(130.0, 130.0) == 100)


## รัน body โดยให้ระบบเซฟใช้โฟลเดอร์ทดสอบ แล้วคืนค่าเดิม (ไม่แตะเซฟจริงของเครื่อง)
func _with_test_saves(folder: String, body: Callable) -> void:
	var root := GameProgressManager._save_root
	var slot := GameProgressManager._player_slot
	GameProgressManager._save_root = _test_root.path_join(folder)
	GameProgressManager._cached_cfg = null
	body.call()
	GameProgressManager._save_root = root
	GameProgressManager._player_slot = slot
	GameProgressManager._cached_cfg = null


func _open_stages() -> Array:
	return range(1, 25).filter(func(id: int) -> bool: return LevelSelectView._is_stage_unlocked(id))


func _t_save_per_player() -> void:
	_check(GameProgressManager.default_save_root(true) != GameProgressManager.default_save_root(false), "editor runs must not share saves with the released game")
	var mew := GuestStore.save_slot_for("Mew")
	_equal(mew, GuestStore.save_slot_for("  mew "))
	_check(mew != GuestStore.save_slot_for("Vel"))
	_equal("", GuestStore.save_slot_for(" "))
	_check(GuestStore.save_slot_for("../../x").is_valid_filename(), "a name must never become a path")
	_with_test_saves("saves-per-player", func() -> void:
		GameProgressManager.set_player_slot(mew)
		_equal([1], _open_stages())
		GameProgressManager.set_intro_cutscene_seen()
		GameProgressManager.record_level_clear(1, 50.0, 130.0)
		GameProgressManager.record_level_clear(2, 50.0, 130.0)
		GameProgressManager.set_selected_level_number(3)
		GameProgressManager.set_player_slot(mew)
		_equal(3, GameProgressManager.get_selected_level_number())
		_equal([1, 2, 3], _open_stages())

		GameProgressManager.set_player_slot(GuestStore.save_slot_for("Vel"))
		_equal([1], _open_stages())
		_check(not GameProgressManager.has_seen_intro_cutscene(), "a new player must see the intro")
		_equal(1, GameProgressManager.get_selected_level_number())
		_equal(-1, int(GameProgressManager.get_last_run_result()["level"]))

		GameProgressManager.set_player_slot("")
		GameProgressManager.set_player_slot(mew)
		_equal([1, 2, 3], _open_stages()))


func _t_legacy_save_import() -> void:
	var legacy_path := _test_root.path_join("legacy_progress.cfg")
	var legacy := ConfigFile.new()
	legacy.set_value("progress", "has_seen_intro_cutscene", true)
	for i in range(1, 15):
		legacy.set_value("levels_cleared", "level_%d" % i, true)
	for i in range(1, 5):
		legacy.set_value("level_stars", "level_%d" % i, 3)
		legacy.set_value("level_scores", "level_%d" % i, 90)
	FsUtil.make_dirs(_test_root)
	_equal(OK, legacy.save(legacy_path))
	var before := FileAccess.get_file_as_string(legacy_path)
	var owner_slot := GuestStore.save_slot_for("Mew")
	var other_slot := GuestStore.save_slot_for("Vel")

	_with_test_saves("saves-import", func() -> void:
		GameProgressManager.import_legacy_save(owner_slot, legacy_path, true)
		GameProgressManager.import_legacy_save(other_slot, legacy_path, true)
		GameProgressManager.set_player_slot(owner_slot)
		_equal([1, 2, 3, 4, 5], _open_stages())
		_equal(90, GameProgressManager.get_level_score(4))
		_check(GameProgressManager.has_seen_intro_cutscene())
		GameProgressManager.set_player_slot(other_slot)
		_equal([1], _open_stages()))
	# เครื่องที่ไม่เคยมีชื่อ guest: เซฟเก่ามาจากการพัฒนาเท่านั้น ไม่มีใครได้ไป
	_with_test_saves("saves-no-owner", func() -> void:
		GameProgressManager.import_legacy_save("", legacy_path, true)
		GameProgressManager.import_legacy_save(owner_slot, legacy_path, true)
		GameProgressManager.set_player_slot(owner_slot)
		_equal([1], _open_stages()))
	_with_test_saves("saves-debug", func() -> void:
		GameProgressManager.import_legacy_save(owner_slot, legacy_path, false)
		GameProgressManager.set_player_slot(owner_slot)
		_equal(15, _open_stages().size()))
	_equal(before, FileAccess.get_file_as_string(legacy_path))


func _fresh_session(mission_id: String, remote_seed: RemoteSeed = null) -> GitGameSession:
	var created: OpResult = await _factory.create(mission_id, "attempt-%d" % Time.get_ticks_usec(), remote_seed)
	return created.value if created.ok else null


func _t_state_objectives() -> void:
	var session := await _fresh_session("state-check")
	if not _check(session != null, "session should start"):
		return
	await session.execute("git config --global user.name \"Vel\"")
	await session.execute("git config --global user.email \"vel@magic-tower.local\"")
	_check(not LevelMission.evaluate_state({"check": "repo_initialized"}, await session.inspect()))
	await session.execute("git init")
	_check(LevelMission.evaluate_state({"check": "repo_initialized"}, await session.inspect()))

	session.files.write_all_text("a.txt", "a\n")
	session.files.write_all_text("b.txt", "b\n")
	var both := {"check": "staged", "paths": ["a.txt", "b.txt"]}
	await session.execute("git add a.txt")
	_check(not LevelMission.evaluate_state(both, await session.inspect()), "only one file is staged")
	await session.execute("git add .")
	_check(LevelMission.evaluate_state(both, await session.inspect()), "both files staged")

	await session.execute("git commit -m \"first\"")
	var snapshot := await session.inspect()
	_check(LevelMission.evaluate_state({"check": "committed", "paths": ["a.txt", "b.txt"], "count": 1}, snapshot))
	_check(LevelMission.evaluate_state({"check": "clean"}, snapshot))
	_check(LevelMission.evaluate_state({"check": "current_branch", "branch": "main"}, snapshot))

	await session.execute("git switch -c experiment")
	session.files.write_all_text("a.txt", "fire\n")
	await session.execute("git commit -am \"fire\"")
	await session.execute("git switch main")
	session.files.write_all_text("b.txt", "ice\n")
	await session.execute("git commit -am \"ice\"")
	_check(not LevelMission.evaluate_state({"check": "merge_commit"}, await session.inspect()))
	var merged := await session.execute("git merge experiment")
	_check(merged.success, "merge failed: " + merged.output)
	snapshot = await session.inspect()
	_check(LevelMission.evaluate_state({"check": "branch_exists", "branch": "experiment"}, snapshot))
	_check(LevelMission.evaluate_state({"check": "merge_commit"}, snapshot), "HEAD should be the merge commit")
	session.dispose()


func _t_state_objective_order() -> void:
	var session := await _fresh_session("state-order")
	if not _check(session != null, "session should start"):
		return
	var mission := LevelMission.new()
	mission.objectives.append({"id": "tome", "type": "state", "check": "repo_initialized", "world": "คัมภีร์ถือกำเนิด"})
	mission.objectives.append({"id": "altar", "type": "state", "check": "staged", "paths": ["f.txt"], "spell": "add"})
	session.files.write_all_text("f.txt", "rune\n")

	var result := await session.execute("git status")
	_check(mission.on_command("git status", result.success, result.standard_output, await session.inspect()).is_empty())
	result = await session.execute("git init")
	_equal(["tome"], Array(mission.on_command("git init", result.success, result.standard_output, await session.inspect())))
	_equal("คัมภีร์ถือกำเนิด", mission.world_text("tome"))

	# Staging via a non-add command must not satisfy a goal that requires the add spell.
	await session.execute("git add f.txt")
	_check(mission.on_command("git status", true, "", await session.inspect()).is_empty(), "spell add is required")
	_check(not mission.on_command("git add f.txt", true, "", await session.inspect()).is_empty())
	_check(mission.is_complete())
	session.dispose()


func _t_spell_effects() -> void:
	var session := await _fresh_session("spell-effects")
	if not _check(session != null, "session should start"):
		return
	await session.execute("git config --global user.name \"Vel\"")
	await session.execute("git config --global user.email \"vel@magic-tower.local\"")
	var cast := func(command: String) -> Array:
		var before := await session.inspect()
		var result := await session.execute(command)
		var effects := SpellEffectDetector.detect(before, await session.inspect(), command, result.success)
		return effects.map(func(effect: Dictionary) -> int: return effect["kind"])

	_check((await cast.call("git init")).has(SpellEffectDetector.Kind.TOME_CREATED), "init")
	session.files.write_all_text("scroll.txt", "rune\n")
	_check((await cast.call("git status")).has(SpellEffectDetector.Kind.REVEALED), "status reveals")
	_check((await cast.call("git add scroll.txt")).has(SpellEffectDetector.Kind.TO_ALTAR), "add")
	_check((await cast.call("git commit -m \"one\"")).has(SpellEffectDetector.Kind.INSCRIBED), "commit")
	session.files.write_all_text("scroll.txt", "rune 2\n")
	await session.execute("git commit -am \"two\"")
	_check((await cast.call("git reset --soft HEAD~1")).has(SpellEffectDetector.Kind.TIME_REWIND), "reset rewinds time")
	_check((await cast.call("git restore --staged scroll.txt")).has(SpellEffectDetector.Kind.FROM_ALTAR), "unstage")
	_check((await cast.call("git restore scroll.txt")).has(SpellEffectDetector.Kind.CURSE_LIFTED), "restore")
	_check((await cast.call("git branch experiment")).has(SpellEffectDetector.Kind.DIMENSION_SPLIT), "branch")
	_check((await cast.call("git switch experiment")).has(SpellEffectDetector.Kind.DIMENSION_STEP), "switch")
	_check((await cast.call("git frobnicate")).has(SpellEffectDetector.Kind.FIZZLE), "bad spell fizzles")

	session.files.write_all_text("scroll.txt", "fire\n")
	await session.execute("git commit -am \"fire\"")
	await session.execute("git switch main")
	session.files.write_all_text("scroll.txt", "ice\n")
	await session.execute("git commit -am \"ice\"")
	_check((await cast.call("git merge experiment")).has(SpellEffectDetector.Kind.DIMENSION_CLASH), "conflict clashes")
	session.dispose()


func _t_spell_meaning_first_use() -> void:
	SpellEffectDetector.reset_seen_meanings()
	var first := SpellEffectDetector.detect(null, null, "git frobnicate", false)
	_equal(1, first.size())
	_equal(SpellEffectDetector.MEANINGS[SpellEffectDetector.Kind.FIZZLE], str(first[0]["meaning"]))
	_check(not SpellEffectOverlay._meaning_line(first[0]).is_empty(), "first cast shows the real meaning")
	var again := SpellEffectDetector.detect(null, null, "git frobnicate", false)
	_equal(SpellEffectDetector.TITLES[SpellEffectDetector.Kind.FIZZLE], str(again[0]["title"]))
	_equal("", str(again[0]["meaning"]))
	_equal("", SpellEffectOverlay._meaning_line(again[0]))
	_equal("", SpellEffectOverlay._meaning_line({"kind": SpellEffectDetector.Kind.TO_ALTAR, "meaning": "", "detail": "scroll.txt"}))
	_equal("เพิ่มเข้า staging area · scroll.txt", SpellEffectOverlay._meaning_line(
			{"kind": SpellEffectDetector.Kind.TO_ALTAR, "meaning": "เพิ่มเข้า staging area", "detail": "scroll.txt"}))
	SpellEffectDetector.reset_seen_meanings()
	_equal(SpellEffectDetector.MEANINGS[SpellEffectDetector.Kind.FIZZLE],
			str(SpellEffectDetector.detect(null, null, "git frobnicate", false)[0]["meaning"]))
	SpellEffectDetector.reset_seen_meanings()


## เล่นขั้นหนึ่งของด่านแบบเดียวกับ SandboxGameView: setup เงียบ ๆ → ห้องตั้งต้น → ทุกการกระทำเดินโลกหนึ่งจังหวะ
## คืน {"mission", "room"} (room = null เมื่อด่านไม่มีมินิเกม)
func _play_level(level: int, step: int, commands: Array[String]) -> Dictionary:
	var mission := LevelMission.create(level, step)
	if not _check(mission != null, "level %d step %d should exist" % [level, step]):
		return {}
	var session := await _fresh_session("level-%02d-%d" % [level, step], LevelMission.build_remote_seed(mission.remote))
	# เหมือน SandboxGameView: เป้าหมายแบบ state อ่านไฟล์จริง (content / exclude) ผ่านพื้นที่ทำงานของ session
	mission.file_reader = func(path: String) -> Variant:
		var read := session.files.read_all_text(path)
		return read.value if read.ok else null
	for action in mission.setup:
		await _world_action(session, action, level)
	var room: RoomGame = RoomGame.from_config(mission.room) if not mission.room.is_empty() else null
	if room != null:
		for action in room.initial_actions():
			await _world_action(session, action, level)
		var present: Array[String] = []
		for entry in session.files.list_entries():
			if not entry.is_directory:
				present.append(entry.path)
		room.set_present(present)
		for path in room.items.keys():
			var read := session.files.read_all_text(str(path))
			if read.ok and read.value != null:
				room.remember_content(str(path), str(read.value))
	for command in commands:
		var output := ""
		var success := true
		if command.begins_with("cat "):
			var read := session.files.read_all_text(command.substr(4))
			success = read.ok and read.value != null
		elif command.begins_with("write "):
			var parts := command.split(" ", false, 2)
			session.files.write_all_text(parts[1], parts[2].replace("\\n", "\n") + "\n")
		elif command.begins_with("say "):
			pass
		else:
			# commit ที่ไม่มี -m: ในเกมเปิดหน้าจารึก (editor) — เทสต์จำลองการเขียนคำจารึกหลายบรรทัด
			var executed := CommitEditor.to_command(command, "จารึกผ่านหน้าคัมภีร์\n\nรายละเอียดของการจารึก") \
					if CommitEditor.needs_editor(command) else command
			var result := await session.execute(executed)
			success = result.success
			output = result.standard_output
		if command.contains("{answer}"):
			# คำตอบที่อ่านได้จากผลจริงของคำสั่ง (เช่น เลขเวอร์ชันของ git ในเครื่องที่รันเทสต์)
			var answers := mission.accepted_words(mission.current_objective())
			command = command.replace("{answer}", str(answers.back()) if not answers.is_empty() else "?")
		var expected_say := mission.expects_say()
		var before := mission.done_count()
		# บันทึกในผ้าปูเวทไม่ส่งให้ภารกิจตัดสิน (ในเกมแค่รีเฟรชสถานะและเดินห้อง)
		var done: Array[String] = []
		if not command.begins_with("write "):
			done = mission.on_command(command, success, output, await session.inspect())
		if room != null:
			for done_id in done:
				room.on_objective_done(mission.objective(done_id), command, mission.is_complete())
		for done_id in done:
			for action in mission.spawn_actions(done_id):
				await _world_action(session, action, level)
		if room != null and not mission.is_complete():
			if command.begins_with("say ") and expected_say and mission.done_count() == before:
				room.on_wrong_say()
			else:
				await _room_turn(session, room, command, false)
		if room != null and room.is_failed():
			break
	session.dispose()
	return {"mission": mission, "room": room}


func _world_action(session: GitGameSession, action: Dictionary, level: int) -> void:
	if action.has("write"):
		_check(session.files.write_all_text(str(action["write"]), str(action.get("content", ""))).ok, "L%d write %s" % [level, action["write"]])
	elif action.has("delete"):
		session.files.delete(str(action["delete"]))
	else:
		var result := await session.execute(str(action["run"]))
		_check(result.success, "L%d '%s' failed: %s" % [level, action["run"], result.output])


## เส้นทางที่ตั้งใจของแต่ละขั้น (ใช้ทั้งในเทสต์และเป็นเฉลยอ้างอิงของทีม)
const SOLUTIONS := [
	[1, 1, ["git --version", "say {answer}"]],
	[1, 2, ["git config --global user.name \"Vel\"", "git config --global user.email \"vel@magic-tower.local\"", "git config --global user.name"]],
	[2, 1, ["git init"]],
	[3, 1, ["git status", "cat scroll-d.txt", "cat scroll-b.txt"]],
	[4, 1, ["git add fragment-1a.txt", "git add fragment-1b.txt fragment-1c.txt"]],
	[4, 2, ["git add ."]],
	[5, 1, ["git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 1\""]],
	[5, 2, ["git commit -am \"เศษคัมภีร์ชิ้นที่ 2\""]],
	[6, 1, ["git log --oneline", "say aurora", "git add fragment-3.txt", "git commit -m \"เศษคัมภีร์ชิ้นที่ 3\""]],
	[7, 1, ["git diff", "say lumina", "git diff --staged", "say ignis"]],
	[8, 1, ["git restore fragment-5.txt", "git restore --staged curse.txt"]],
	[9, 1, ["git reset --mixed HEAD~1", "git add fragment-6.txt", "git commit -m \"เศษคัมภีร์ชิ้นที่ 6\""]],
	[9, 1, ["git reset --soft HEAD~1", "git restore --staged curse.txt", "git commit -m \"เศษคัมภีร์ชิ้นที่ 6\""]],
	[10, 1, ["git branch", "git branch -d phantom", "git branch -d hollow", "git branch experiment"]],
	[11, 1, ["git switch experiment", "git add key-moon.txt", "git commit -m \"ครึ่งกุญแจจันทรา\"", "git switch main", "git switch -c trial"]],
	# write = แก้ไฟล์ในแผงผ้าปูเวท (ในเกมไม่ใช่คำสั่งของวงร่ายเวท) — แกนต้องตรงกฎในคำจารึกแรก: ไอน้ำ
	[12, 1, ["git merge experiment", "write altar-core.txt แกนแท่นบูชา: ไอน้ำ", "git add altar-core.txt", "git commit -m \"หลอมมิติ\""]],
	# ในเกมการเปิดแกนในผ้าปูเวทก็เป็นหนึ่งจังหวะของห้อง (cat) — คลื่นลูกแรกมาตอนวางขึ้นแท่น แต่ของบนแท่นปลอดภัย
	[12, 1, ["git merge experiment", "cat altar-core.txt", "write altar-core.txt แกนแท่นบูชา: ไอน้ำ", "git add altar-core.txt", "git commit -m \"หลอมมิติ\""]],
	# ทาง B: จารึกรอยปะทะไปก่อน แล้วเปิดแกน แก้ วางขึ้นแท่น จารึกซ้ำ — จบได้โดยไม่ต้องเริ่มขั้นใหม่
	[12, 1, ["git merge experiment", "git add altar-core.txt", "git commit -m \"หลอม\"", "cat altar-core.txt", "write altar-core.txt แกนแท่นบูชา: ไอน้ำ", "git add altar-core.txt", "git commit -m \"หลอมมิติ\""]],
	# ทาง A: วางรอยปะทะขึ้นแท่น แก้แกนบนผ้าปูแล้วจารึกโดยไม่วางซ้ำ — วางแกนที่แก้ขึ้นแท่นแล้วจารึกอีกครั้งก็จบ
	[12, 1, ["git merge experiment", "git status", "git add altar-core.txt", "cat altar-core.txt", "write altar-core.txt แกนแท่นบูชา: ไอน้ำ", "git commit -m \"หลอม\"", "git add altar-core.txt", "git commit -m \"หลอมมิติ\""]],
	# ทาง C: แก้แกนบนผ้าปูแล้วจารึกทุกสิ่งที่คัมภีร์รู้จักในคาถาเดียว (-am จากชั้น 5) — Git ปิดพิธีหลอมได้ ตัดสินและจารึกพร้อมกัน
	[12, 1, ["git merge experiment", "write altar-core.txt แกนแท่นบูชา: ไอน้ำ", "git commit -am \"หลอม\""]],
	[12, 1, ["git merge experiment", "cat altar-core.txt", "write altar-core.txt แกนแท่นบูชา: ไอน้ำ", "git commit -am \"หลอม\""]],
	[13, 1, ["git clone https://magic-vault.com/user/light-tome.git", "git remote -v"]],
	[14, 1, ["git fetch", "git log --all --oneline", "say aster"]],
	[14, 2, ["git pull"]],
	[15, 1, ["git remote add origin https://magic-vault.com/user/apprentice-tome.git", "git push -u origin main"]],
	[5, 3, ["git add fragment-2-seal.txt", "git commit --amend --no-edit"]],
	[5, 3, ["git add fragment-2-seal.txt", "git commit --amend"]],
	[5, 4, ["git commit"]],
	[6, 2, ["git log -n 3 --oneline", "say lumen"]],
	[6, 3, ["git log --graph --all --oneline", "say nyx"]],
	[7, 2, ["git diff HEAD", "say solaris"]],
	[12, 2, ["git merge echo", "cat key-whole.txt", "git merge --abort"]],
	[13, 2, ["git remote -v", "git remote set-url origin https://magic-vault.com/user/light-tome.git", "git remote remove shadow"]],
	[13, 2, ["git remote -v", "git remote remove shadow", "git remote set-url origin https://magic-vault.com/user/light-tome.git"]],
	[15, 2, ["git add fragment-12.txt", "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 12\"", "git push"]],
	[15, 2, ["git add fragment-12.txt", "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 12\"", "git push origin main"]],
]


func _t_levels_2_to_5() -> void:
	for play in SOLUTIONS:
		var commands: Array[String] = []
		commands.assign(play[2])
		var outcome := await _play_level(play[0], play[1], commands)
		if outcome.is_empty():
			continue
		var mission: LevelMission = outcome["mission"]
		var room: RoomGame = outcome["room"]
		_check(mission.is_complete(), "level %d step %d not cleared; stuck at '%s'" % [play[0], play[1], mission.current_objective().get("id", "")])
		_check(room == null or room.hearts == room.max_hearts, "level %d step %d: the intended play should not lose hearts" % [play[0], play[1]])
		_check(mission.objectives.all(func(o: Dictionary) -> bool: return not str(o.get("world", "")).is_empty()),
				"level %d step %d: every goal should have a world reaction" % [play[0], play[1]])


func _t_levels_wrong_spells() -> void:
	# ด่าน 1 ขั้น 1: ร่ายผิดซ้ำ ภูตคลานถึงตัว / คาถาวัดพลังเผาภูตทั้งหมด
	var level1 := await _play_level(1, 1, ["git -version", "git -version", "git -version"])
	_check(level1["room"].hearts == 1, "level 1: imps reach Vel while the spell is miscast (hearts %d)" % level1["room"].hearts)
	var level1b := await _play_level(1, 1, ["git -version", "git --version"])
	_check(level1b["room"].banished_total == 2 and not level1b["room"].imps.has(1), "level 1: the light of git --version burns every imp")
	_check(level1b["room"].hearts == 3, "level 1: banishing in time costs nothing")
	# ด่าน 1 ขั้น 2: ผู้เฝ้าประตูสลักนาม/ตราประทับที่ตั้งด้วย git config แล้วเปิดประตูเมื่อขานนามกลับ
	var gate := await _play_level(1, 2, ["git config --global user.name \"Vel\"", "git config --global user.email \"vel@magic-tower.local\""])
	_check(gate["room"].engraved.get("user.name") == "Vel" and gate["room"].engraved.get("user.email") == "vel@magic-tower.local",
			"level 1: the gatekeeper engraves the name and seal that git config set")
	_check(not gate["room"].gate_open, "level 1: the gate stays shut until the name is read back")
	var opened := await _play_level(1, 2, ["git config --global user.name \"Vel\"", "git config --global user.email \"vel@magic-tower.local\"", "git config --global user.name"])
	_check(opened["mission"].is_complete() and opened["room"].gate_open, "level 1: reading the name back opens the gate")
	var idle := await _play_level(1, 2, ["git status", "git status", "git status", "git status"])
	_check(idle["room"].engraved.is_empty() and not idle["room"].gate_open and idle["room"].hearts == 3,
			"level 1: the gatekeeper only listens to naming spells and never attacks")
	# ด่าน 2: ประตูมิติที่หลับพ่นคลื่นทุก 3 การกระทำใส่ห้องที่ยังไม่มีคัมภีร์ — พิมพ์ผิด 2 ครั้งยังไม่เสียหัวใจ ครั้งที่ 3 คลื่นซัด
	var level2_typos := await _play_level(2, 1, ["git inti", "git int"])
	_check(level2_typos["room"].portal and level2_typos["room"].has_waves() and not level2_typos["room"].has_battle(),
			"level 2: a sealed dimension portal that spits chaos waves, no monsters")
	_check(level2_typos["room"].hearts == 3, "level 2: two typos cost nothing yet")
	var level2 := await _play_level(2, 1, ["git inti", "git int", "git create", "git init"])
	_check(level2["room"].hearts == 2 and level2["mission"].is_complete(),
			"level 2: the third miss lets the wave hit a room with no tome (hearts %d); git init still opens the portal" % level2["room"].hearts)
	_check(LevelMission.create(2, 1).time_limit <= 0.0, "level 2: no timer")
	# ด่าน 3: อ่านก่อนหยั่งสถานะไม่นับข้ามลำดับ
	var level3 := await _play_level(3, 1, ["cat scroll-b.txt"])
	_check(level3["mission"].done_count() == 0, "level 3 needs status first")
	var level3_swapped := await _play_level(3, 1, ["git status", "cat scroll-b.txt", "cat scroll-d.txt"])
	_check(level3_swapped["mission"].is_complete(), "level 3: the two scrolls can be read in either order")
	# ด่าน 4: git add . ลากม้วนคำสาปขึ้นแท่น → ไม่ผ่าน และระเบิดเมื่อคลื่นมา
	# ด่าน 4 ขั้น 2: วางประกายทีละดวง ไม่ทันคลื่น — ต้องยกทั้งผืนในคาถาเดียว
	var level4_slow := await _play_level(4, 2, ["git add spark-1.txt", "git add spark-2.txt"])
	_check(level4_slow["room"].is_failed(), "level 4 step 2: one spark at a time loses to the wave")
	var level4 := await _play_level(4, 1, ["git add .", "git status", "git status"])
	_check(not level4["mission"].is_complete(), "level 4: add . must not clear")
	_check(level4["room"].hearts < level4["room"].max_hearts, "level 4: the cursed altar explodes")
	# ด่าน 5 ขั้น 1: ลังเลจนคลื่นกวาดแท่นเตรียม
	var level5 := await _play_level(5, 1, ["git status", "git status"])
	_check(level5["room"].hearts < 3, "level 5: the altar is not safe any more")
	# ด่าน 5 ขั้น 2: add . แล้ว commit = ลากคำสาปเข้าคัมภีร์
	var level5b := await _play_level(5, 2, ["git add .", "git commit -m \"ทุกอย่าง\""])
	_check(not level5b["mission"].is_complete(), "level 5 step 2: the curse must stay out of the tome")

## ทำ actions ของ RoomGame กับ session จริง แล้วคืน path ที่อยู่ในพื้นที่ทำงาน
func _apply_room(session: GitGameSession, room: RoomGame, outcome: Dictionary) -> void:
	for action in outcome["actions"]:
		if action.has("delete"):
			session.files.delete(str(action["delete"]))
		else:
			session.files.write_all_text(str(action["write"]), str(action["content"]))


func _room_turn(session: GitGameSession, room: RoomGame, command: String, execute := true) -> Dictionary:
	if execute and command.begins_with("git "):
		await session.execute(command)
	var paths: Array[String] = []
	for entry in session.files.list_entries():
		if not entry.is_directory:
			paths.append(entry.path)
	room.set_present(paths)
	var outcome := room.on_turn(await session.inspect(), command)
	_apply_room(session, room, outcome)
	return outcome


func _t_room_waves() -> void:
	var session := await _fresh_session("room-waves")
	await session.execute("git config --global user.name \"Vel\"")
	await session.execute("git config --global user.email \"vel@magic-tower.local\"")
	await session.execute("git init")
	var room := RoomGame.from_config({
		"hearts": 3, "wave_every": 3,
		"spawns": [
			{"turn": 0, "path": "safe.txt", "content": "A\n", "kind": "fragment", "name": "เศษ A"},
			{"turn": 0, "path": "lost.txt", "content": "B\n", "kind": "fragment", "name": "เศษ B"},
			{"turn": 2, "path": "late.txt", "content": "C\n", "kind": "fragment", "name": "เศษ C"},
		],
	})
	_apply_room(session, room, {"actions": room.initial_actions()})
	_equal(3, room.turns_until_wave())

	await _room_turn(session, room, "git add safe.txt")
	var spawned := await _room_turn(session, room, "git commit -m \"เก็บเศษ A\"")
	_check(spawned["events"].any(func(e: Dictionary) -> bool: return e["type"] == "spawn"), "late.txt should spawn on turn 2")
	_check(session.files.read_all_text("late.txt").value == "C\n")

	var wave := await _room_turn(session, room, "git status")
	_check(wave["wave"], "turn 3 is a wave")
	_equal(1, room.hearts) # lost.txt + late.txt were never inscribed
	_check(session.files.read_all_text("safe.txt").value == "A\n", "inscribed scroll survives")
	_check(session.files.read_all_text("lost.txt").value == null, "uninscribed scroll is destroyed")
	_equal(3, room.turns_until_wave())

	room.wave_every = 1
	var defeat := await _room_turn(session, room, "git status")
	_check(defeat["events"].any(func(e: Dictionary) -> bool: return e["type"] == "defeat") == false, "nothing left to lose")
	session.files.write_all_text("lost.txt", "B again\n")
	defeat = await _room_turn(session, room, "git status")
	_check(room.is_failed() and defeat["events"].any(func(e: Dictionary) -> bool: return e["type"] == "defeat"), "hearts reach zero")
	session.dispose()


func _t_room_rules() -> void:
	var session := await _fresh_session("room-rules")
	await session.execute("git config --global user.name \"Vel\"")
	await session.execute("git config --global user.email \"vel@magic-tower.local\"")
	await session.execute("git init")
	session.files.write_all_text("old.txt", "เดิม\n")
	session.files.write_all_text("curse.txt", "สาป\n")
	session.files.write_all_text("shield.txt", "โล่\n")
	await session.execute("git add old.txt curse.txt")
	await session.execute("git commit -m \"เผลอจารึกคำสาป\"")
	await session.execute("git branch ghost")
	await session.execute("git add shield.txt")

	var room := RoomGame.from_config({
		"hearts": 9, "wave_every": 1, "safe": "staged", "phantoms": ["ghost"],
		"items": {
			"old.txt": {"kind": "fragment", "name": "เศษเก่า"},
			"curse.txt": {"kind": "curse", "name": "ม้วนคำสาป"},
			"shield.txt": {"kind": "fragment", "name": "เศษบนแท่น"},
		},
	})
	session.files.write_all_text("old.txt", "แก้ไว้แต่ไม่จารึก\n")
	var wave := await _room_turn(session, room, "git status")
	_check(wave["events"].any(func(e: Dictionary) -> bool: return e["type"] == "shielded"), "altar shield protects staged scroll")
	_check(session.files.read_all_text("old.txt").value == RoomGame.CORRUPTED_TEXT, "edited inscription gets cursed")
	_equal(6, room.hearts) # cursed old.txt + committed curse + phantom dimension

	var described := room.describe(await session.inspect(), ["old.txt", "curse.txt", "shield.txt"])
	_equal(RoomGame.STATE_CURSED, described[0]["state"])
	_equal(RoomGame.STATE_TOME, described[1]["state"])
	_equal(RoomGame.STATE_ALTAR, described[2]["state"])

	await session.execute("git restore old.txt")
	await session.execute("git branch -d ghost")
	await session.execute("git commit -m \"เก็บเศษบนแท่น\"")
	session.files.delete("curse.txt")
	await session.execute("git add curse.txt")
	await session.execute("git commit -m \"ทิ้งคำสาป\"")
	wave = await _room_turn(session, room, "git status")
	_equal(6, room.hearts) # restored, phantom closed, curse gone: nothing hurts any more
	_check(session.files.read_all_text("old.txt").value == "เดิม\n", "restore brings the inscribed text back")
	_equal(0, room.on_wrong_say().size() - 1) # one damage event
	_equal(5, room.hearts)
	session.dispose()


func _t_room_rules_v2() -> void:
	var session := await _fresh_session("room-rules-v2")
	await session.execute("git config --global user.name \"Vel\"")
	await session.execute("git config --global user.email \"vel@magic-tower.local\"")
	var room := RoomGame.from_config({"hearts": 5, "wave_every": 1, "needs_tome": true, "safe": "staged",
		"essential": ["six.txt"],
		"items": {"curse.txt": {"kind": "curse", "name": "คำสาป"}, "a.txt": {"kind": "fragment", "name": "A"}}})
	await _room_turn(session, room, "git status")
	_equal(4, room.hearts) # no tome yet

	await session.execute("git init")
	session.files.write_all_text("six.txt", "6\n")
	await session.execute("git add six.txt")
	await session.execute("git commit -m \"หก\"")
	session.files.write_all_text("a.txt", "a\n")
	session.files.write_all_text("curse.txt", "x\n")
	await session.execute("git add .")
	var snapshot := await session.inspect()
	_check(not LevelMission.evaluate_state({"check": "staged", "paths": ["a.txt"], "exclude": ["curse.txt"]}, snapshot), "curse on altar breaks exclusion")
	await _room_turn(session, room, "git status")
	_equal(3, room.hearts) # the cursed scroll on the altar explodes

	await session.execute("git restore --staged curse.txt")
	snapshot = await session.inspect()
	_check(LevelMission.evaluate_state({"check": "staged", "paths": ["a.txt"], "exclude": ["curse.txt"]}, snapshot))
	_check(LevelMission.evaluate_state({"check": "not_staged", "paths": ["curse.txt"]}, snapshot))
	_check(LevelMission.evaluate_state({"check": "not_committed", "paths": ["curse.txt", "a.txt"]}, snapshot))
	await session.execute("git commit -m \"เก็บ\"")
	snapshot = await session.inspect()
	_check(LevelMission.evaluate_state({"check": "committed", "paths": ["a.txt", "six.txt"], "exclude": ["curse.txt"]}, snapshot))
	await session.execute("git branch phantom")
	await session.execute("git branch -d phantom")
	_check(LevelMission.evaluate_state({"check": "branch_absent", "branch": "phantom"}, await session.inspect()))

	session.files.delete("six.txt")
	await _room_turn(session, room, "git status")
	_check(room.is_failed(), "losing an essential scroll is a defeat")
	session.dispose()


func _t_levels_6_to_9_wrong() -> void:
	var level6 := await _play_level(6, 1, ["say lumos", "say open", "git log"])
	_check(level6["room"].hearts == 1 and level6["mission"].done_count() == 0, "level 6: guessing the seal costs hearts")
	var level7 := await _play_level(7, 1, ["cat fragment-4.txt", "say umbra"])
	_check(level7["room"].hearts == 2 and level7["mission"].done_count() == 0, "level 7: the forged rune backfires")
	var level8 := await _play_level(8, 1, ["git add .", "git commit -m \"ทับคำสาป\""])
	_check(not level8["mission"].is_complete(), "level 8: inscribing over the curse is not a cure")
	# ด่าน 6 ขั้น 2: คลี่ม้วนประวัติทั้งม้วน = ฝุ่นโกลาหลฟุ้ง
	var level6b := await _play_level(6, 2, ["git log --oneline", "git log -n 3"])
	_check(level6b["room"].hearts == 2 and level6b["mission"].done_count() == 1, "level 6 step 2: unrolling the whole scroll costs a heart")
	# ด่าน 6 ขั้น 3: log ธรรมดาไม่เห็นมิติที่ซ่อน
	var level6c := await _play_level(6, 3, ["git log --oneline"])
	_check(level6c["mission"].done_count() == 0, "level 6 step 3: a plain log does not map other dimensions")
	# ด่าน 7 ขั้น 2: เทียบรอยทีละครึ่ง = เสียพลัง
	var level7b := await _play_level(7, 2, ["git diff", "git diff --staged"])
	_check(level7b["room"].hearts == 1 and level7b["mission"].done_count() == 0, "level 7 step 2: half comparisons backfire")
	# ด่าน 5 ขั้น 3: จารึกหน้าใหม่ = เกินกำลังคัมภีร์ / ขั้น 4: -m บรรทัดเดียวไม่ผ่านม้วนพิธี
	var level5c := await _play_level(5, 4, ["git commit -m \"สั้น ๆ\""])
	_check(not level5c["mission"].is_complete(), "level 5 step 4: a one-line -m does not satisfy the ritual scroll")
	var level5d := await _play_level(5, 3, ["git add fragment-2-seal.txt", "git commit -m \"ตรา\""])
	_check(not level5d["mission"].is_complete() and level5d["room"].hearts == 2, "level 5 step 3: a new page overloads the tome")
	var level9 := await _play_level(9, 1, ["git reset --hard HEAD~1"])
	_check(level9["room"].is_failed(), "level 9: --hard destroys fragment 6 and loses the floor")


func _t_levels_10_to_12_wrong() -> void:
	var level10 := await _play_level(10, 1, ["git status", "git branch", "git status", "git status"])
	_check(level10["room"].hearts == 1, "level 10: both ghost dimensions drain on the wave (hearts %d)" % level10["room"].hearts)
	var level11 := await _play_level(11, 1, ["git switch experiment"])
	_check(level11["mission"].done_count() == 1, "level 11: entering the dimension does not also inscribe the key")
	var level11b := await _play_level(11, 1, ["git switch experiment", "git status", "git status"])
	_check(level11b["room"].hearts == 2, "level 11: an uninscribed key is swept away by the wave")
	# ด่าน 12 ขั้น 2: จารึกผลการหลอมกับมิติเงา = รับคำสาปเข้าคัมภีร์
	var level12b := await _play_level(12, 2, ["git merge echo", "git add .", "git commit -m \"หลอม\""])
	_check(not level12b["mission"].is_complete() and level12b["room"].hearts == 2, "level 12 step 2: sealing the shadow merge is a trap")
	var level12 := await _play_level(12, 1, ["git merge experiment", "write altar-core.txt แกนแท่นบูชา: ไอน้ำ", "git add altar-core.txt"])
	_check(level12["mission"].done_count() == 2 and not level12["mission"].is_complete(), "level 12: the ritual is not sealed until it is inscribed")


func _t_vault_sync() -> void:
	var seed := LevelMission.build_remote_seed({"name": "light-tome", "commits": [
		{"author": "Guardian", "message": "หนึ่ง", "files": {"a.txt": "1\n"}},
		{"author": "Guardian", "message": "สอง", "files": {"b.txt": "2\n"}},
	]})
	_equal("https://magic-vault.com/user/light-tome.git", seed.clone_url)
	var session := await _fresh_session("vault-sync", seed)
	await session.execute("git config --global user.name \"Vel\"")
	await session.execute("git config --global user.email \"vel@magic-tower.local\"")
	var cloned := await session.execute("git clone " + seed.clone_url)
	_check(cloned.success, "clone: " + cloned.output)
	var in_sync := {"check": "in_sync", "upstream": "origin/main"}
	var snapshot := await session.inspect()
	_check(LevelMission.evaluate_state(in_sync, snapshot), "fresh clone is in sync")
	_equal("", RoomGame.sync_drift(snapshot))

	await session.execute("git reset --hard HEAD~1")
	snapshot = await session.inspect()
	_check(not LevelMission.evaluate_state(in_sync, snapshot))
	_check(RoomGame.sync_drift(snapshot).contains("ล้าหลัง"), "behind the vault")
	await session.execute("git pull")
	_check(LevelMission.evaluate_state(in_sync, await session.inspect()), "pull brings it back in sync")

	session.files.write_all_text("c.txt", "3\n")
	await session.execute("git add c.txt")
	await session.execute("git commit -m \"สาม\"")
	snapshot = await session.inspect()
	_check(RoomGame.sync_drift(snapshot).contains("ยังไม่ได้รับ"), "ahead of the vault")
	var pushed := await session.execute("git push")
	_check(pushed.success, "push: " + pushed.output)
	_check(LevelMission.evaluate_state(in_sync, await session.inspect()), "push brings it back in sync")
	session.dispose()


func _t_levels_13_to_15_wrong() -> void:
	var level13 := await _play_level(13, 1, ["git status", "git status", "git status"])
	_check(level13["room"].hearts == 2, "level 13: waves hit while there is no tome")
	# ด่าน 14 ขั้น 2: ส่องแล้วแต่ยังไม่เรียกลงมา = คัมภีร์ล้าหลัง ความรู้เก่ากัดกินทุกคลื่น
	var level14 := await _play_level(14, 2, ["git status", "git fetch", "git status"])
	_check(level14["room"].hearts == 2 and level14["mission"].done_count() == 0, "level 14 step 2: fetch alone leaves the tome stale")
	var level14_guess := await _play_level(14, 1, ["git fetch", "say lumen"])
	_check(level14_guess["room"].hearts == 2 and not level14_guess["mission"].is_complete(), "level 14 step 1: a guessed seal backfires")
	# ด่าน 13 ขั้น 2: ที่อยู่เก่าร้างแล้ว ส่องคลังไม่ได้ / สายเงาดูดพลังทุกคลื่น
	var level13b := await _play_level(13, 2, ["git fetch origin", "git status", "git status"])
	_check(level13b["room"].hearts == 2 and level13b["mission"].done_count() == 0, "level 13 step 2: the old address is a ruin and the shadow drains")
	# ด่าน 15 ขั้น 2: ส่งก่อนจารึกเศษชิ้นที่ 12 = ไม่มีหน้าใหม่ไปถึงคลัง
	var level15b := await _play_level(15, 2, ["git push"])
	_check(not level15b["mission"].is_complete(), "level 15 step 2: pushing before inscribing fragment 12 sends nothing new")
	var level15 := await _play_level(15, 1, ["git remote add origin https://magic-vault.com/user/apprentice-tome.git", "git push origin main", "git status"])
	_check(not level15["mission"].is_complete() and level15["room"].hearts == 2, "level 15: a push without -u leaves the path unbound")


func _t_resume_phase() -> void:
	_equal(2, LevelMission.resume_phase_after(1, 1)) # ด่านขั้นเดียว (เช่น ด่าน 2) → outro
	_equal(1, LevelMission.resume_phase_after(1, 2)) # ด่านสองขั้น → part 2 ก่อน
	_equal(2, LevelMission.resume_phase_after(2, 2))
	_equal(3, LevelMission.resume_phase_after(2, 4)) # ด่านสี่ขั้น: หลังขั้น 2 → part3_intro
	_equal(4, LevelMission.resume_phase_after(3, 4))
	_equal(2, LevelMission.resume_phase_after(4, 4))
	for level in range(1, 16):
		var data := LevelDataLoader.load_data(level)
		_check(not data.is_empty(), "level %d data" % level)
		_check(not (data.get("outro_sequence", []) as Array).is_empty(), "level %d needs an outro to be cleared" % level)
		var steps := LevelDataLoader.get_gameplay_step_count(level)
		if steps >= 2:
			_check(not (data.get("part2_intro_sequence", []) as Array).is_empty(), "level %d has step 2 but no part 2 dialogue" % level)
		for step in range(3, steps + 1):
			_check(not (data.get("part%d_intro_sequence" % step, []) as Array).is_empty(), "level %d has step %d but no part %d dialogue" % [level, step, step])


func _t_spellbook() -> void:
	for level in range(1, 16):
		for step in range(1, LevelDataLoader.get_gameplay_step_count(level) + 1):
			var taught := SpellCatalog.taught_in(level, step)
			_check(not taught.is_empty(), "level %d step %d should hand out a spell scroll" % [level, step])
			for id in taught:
				_check(SpellCatalog.has_spell(id), "level %d step %d teaches unknown spell '%s'" % [level, step, id])
	var learned := SpellCatalog.learned_until(15, LevelDataLoader.get_gameplay_step_count(15))
	_equal(SpellCatalog.SPELLS.size(), learned.size())
	_check(SpellCatalog.learned_until(4, 1).has("add") and not SpellCatalog.learned_until(4, 1).has("commit"), "spells unlock in story order")
	# เฉลยทุกขั้นใช้เฉพาะคาถาที่ได้เรียนมาแล้ว (ไม่มีด่านที่ต้องรู้คำสั่งที่เกมยังไม่สอน)
	var spell_of := {"--version": "version", "config": "config", "init": "init", "status": "status", "add": "add",
		"log": "log", "restore": "restore", "reset": "reset", "branch": "branch", "switch": "switch", "merge": "merge",
		"clone": "clone", "remote": "remote", "fetch": "fetch", "pull": "pull", "push": "push", "diff": "diff", "commit": "commit"}
	_check(not SpellCatalog.has_spell("cat"), "reading is an in-world action (click), not a spell to learn")
	_check(not SpellCatalog.has_spell("say"), "speaking is an in-world action (the room's speak field), not a terminal spell")
	for play in SOLUTIONS:
		var known := SpellCatalog.learned_until(play[0], play[1])
		for command: String in play[2]:
			if command.begins_with("cat ") or command.begins_with("say ") or command.begins_with("write "):
				continue # ในเทสต์จำลองการคลิกกระดาษ (cat) และการแก้ไฟล์ในแผงผ้าปูเวท (write) — ในเกมเป็นการกระทำในห้อง ไม่ใช่คาถา
			var tokens := LevelMission.tokenize(command)
			var id := ""
			if tokens[0] == "git":
				id = spell_of.get(tokens[1], "")
				if tokens[1] == "add" and (tokens.has(".") or tokens.has("-A") or tokens.has("--all")):
					id = "add_all"
				elif tokens[1] == "commit" and (tokens.has("-am") or tokens.has("-a")):
					id = "commit_all"
				elif tokens[1] == "diff" and tokens.has("--staged"):
					id = "diff_staged"
				elif tokens[1] == "restore" and tokens.has("--staged"):
					id = "restore_staged"
				elif tokens[1] == "branch" and tokens.has("-d"):
					id = "branch_delete"
				elif tokens[1] == "switch" and tokens.has("-c"):
					id = "switch_create"
				elif tokens[1] == "remote" and tokens.has("add"):
					id = "remote_add"
				elif tokens[1] == "remote" and tokens.has("set-url"):
					id = "remote_set_url"
				elif tokens[1] == "remote" and tokens.has("remove"):
					id = "remote_remove"
				elif tokens[1] == "commit" and tokens.has("--amend"):
					id = "amend"
				elif tokens[1] == "commit" and CommitEditor.needs_editor(command):
					id = "commit_editor"
				elif tokens[1] == "log" and LevelMission.has_flag(tokens, "-n*"):
					id = "log_n"
				elif tokens[1] == "log" and tokens.has("--graph"):
					id = "log_graph"
				elif tokens[1] == "diff" and tokens.has("HEAD"):
					id = "diff_head"
				elif tokens[1] == "merge" and tokens.has("--abort"):
					id = "merge_abort"
				elif tokens[1] == "push" and not tokens.has("-u"):
					id = "push_named"
			else:
				id = tokens[0]
			_check(known.has(id), "level %d step %d uses '%s' before it is taught" % [play[0], play[1], command])


func _t_room_notes_safe() -> void:
	var outcome := await _play_level(3, 1, ["git status", "git status", "git status", "git status", "cat scroll-b.txt"])
	_check(outcome["mission"].done_count() >= 1, "status completes")
	var session := await _fresh_session("notes-safe")
	await session.execute("git config --global user.name \"Vel\"")
	await session.execute("git config --global user.email \"vel@magic-tower.local\"")
	await session.execute("git init")
	session.files.write_all_text("clue.txt", "เบาะแส\n")
	await session.execute("git add clue.txt")
	await session.execute("git commit -m \"เบาะแส\"")
	session.files.write_all_text("clue.txt", "เบาะแสที่ถูกแก้\n")
	var room := RoomGame.from_config({"wave_every": 1, "items": {"clue.txt": {"kind": "note", "name": "เบาะแส"}}})
	await _room_turn(session, room, "git status")
	_equal("เบาะแสที่ถูกแก้\n", session.files.read_all_text("clue.txt").value)
	_equal(room.max_hearts, room.hearts)
	# ข้อความคำสาปต้องอ่านได้: ไม่มีอักขระประกอบซ้อน (combining marks) ที่ทำให้ภาษาไทยเพี้ยน
	for index in RoomGame.CORRUPTED_TEXT.length():
		var code := RoomGame.CORRUPTED_TEXT.unicode_at(index)
		_check(code < 0x0300 or code > 0x036F, "cursed text must not use combining diacritical marks")
	session.dispose()


func _t_status_labels() -> void:
	var session := await _fresh_session("status-labels")
	await session.execute("git config --global user.name \"Vel\"")
	await session.execute("git config --global user.email \"vel@magic-tower.local\"")
	_check(StatusTranslator.explain(await session.inspect())[0].contains("ยังไม่มีคัมภีร์"))
	await session.execute("git init")
	for path in ["rules.txt", "kept.txt", "altar.txt"]:
		session.files.write_all_text(path, "a\n")
	await session.execute("git add .")
	await session.execute("git commit -m \"เริ่ม\"")
	session.files.write_all_text("rules.txt", "แก้\n")
	session.files.write_all_text("note.txt", "ใหม่\n")
	session.files.write_all_text("altar.txt", "บนแท่น\n")
	await session.execute("git add altar.txt")
	var snapshot := await session.inspect()
	var room := RoomGame.from_config({"items": {"note.txt": {"kind": "fragment", "name": "บันทึกของปรมาจารย์"}}})
	var described := {}
	for item in room.describe(snapshot, ["rules.txt", "kept.txt", "altar.txt", "note.txt"]):
		described[item["path"]] = item
	_equal("modified", described["rules.txt"]["git"])
	_equal("committed", described["kept.txt"]["git"])
	_equal("staged", described["altar.txt"]["git"])
	_equal("untracked", described["note.txt"]["git"])
	_equal("ไร้ตรา (untracked)", described["note.txt"]["label"])
	var text := "\n".join(StatusTranslator.explain(snapshot, room.items))
	_check(text.contains("ไร้ตรา (untracked): บันทึกของปรมาจารย์ [note.txt]"), text)
	_check(text.contains("ถูกแก้ (modified): rules.txt"), text)
	_check(text.contains("บนแท่น (staged): altar.txt"), text)
	_check(not text.contains("kept.txt"), "inscribed scrolls are not listed")
	session.dispose()


func _t_dimension_clash() -> void:
	var session := await _fresh_session("dimension-clash")
	if not _check(session != null, "session should start"):
		return
	await session.execute("git config --global user.name \"Vel\"")
	await session.execute("git config --global user.email \"vel@magic-tower.local\"")
	await session.execute("git init")
	await _commit_file(session, "altar.txt", "core\n", "base")
	await _run_git("git switch -c ice", session)
	await _commit_file(session, "altar.txt", "ice\n", "ice core")
	await _run_git("git switch main", session)
	await _commit_file(session, "altar.txt", "fire\n", "fire core")
	var clash := await session.execute("git merge ice")
	_check(not clash.success, "conflicting merge should fail")
	_check(SandboxGameView.is_dimension_clash(clash), "merge conflict should be a dimension clash")
	_check(not SandboxGameView.is_dimension_clash(await session.execute("git switch no-such-dimension")),
			"an ordinary failure is not a dimension clash")


func _t_graph_story_mode() -> void:
	var canvas := CommitGraphCanvas.new()
	var head := CommitGraphDisplayNode.new("b720085aaaa", "b720085", [], ["main"] as Array[String], true, "เริ่ม", "Vel")
	var plain := CommitGraphDisplayNode.new("c0ffee1bbbb", "c0ffee1", [], [] as Array[String], false, "ก่อนหน้า", "Vel")
	_check(not canvas.story_mode, "unknown floor keeps the full graph")
	_check(canvas.metadata_text(head).contains("b720085"), canvas.metadata_text(head))
	_check(canvas.metadata_text(head).contains("HEAD"), canvas.metadata_text(head))
	for floor_number in [1, 9, 10, 20]:
		canvas.set_floor(floor_number)
		_check(canvas.story_mode, "floor %d is story mode" % floor_number)
		_equal("main", canvas.metadata_text(head))
		_equal("Vel", canvas.metadata_text(plain))
	canvas.set_floor(21)
	_check(not canvas.story_mode, "Act 3 shows hashes again")
	_equal("b720085   HEAD · main", canvas.metadata_text(head))
	_equal("c0ffee1   Vel", canvas.metadata_text(plain))
	canvas.free()


func _t_graph_story_click() -> void:
	var panel: GitGraphPanel = load("res://features/sandbox/git_graph_panel.tscn").instantiate()
	root.add_child(panel)
	var emitted: Array[String] = []
	panel.commit_selected.connect(func(commit_id: String) -> void: emitted.append(commit_id))
	var commit := CommitGraphDisplayNode.new("b720085aaaa", "b720085", [], ["main"] as Array[String], true, "เริ่ม", "Vel")
	for floor_number in [1, 9, 10, 20]:
		panel.set_floor(floor_number)
		panel._canvas.selected.emit(commit)
		_check(emitted.is_empty(), "floor %d must not emit commit_selected" % floor_number)
		_check(not panel._details.text.contains("b720085"), panel._details.text)
	panel.set_floor(21)
	panel._canvas.selected.emit(commit)
	_equal(["b720085aaaa"] as Array[String], emitted)
	panel.queue_free()


func _t_fragment_ceremony_slots() -> void:
	var host := Control.new()
	host.size = Vector2(1280, 720)
	root.add_child(host)
	var ceremony := FragmentCeremony.play(host, 1, FragmentLedger.TOTAL)
	# รอให้ _run ผ่าน await แรกไปก่อน จะได้ไม่ค้าง coroutine ตอน free
	await create_timer(0.5).timeout
	_equal(FragmentLedger.TOTAL, ceremony._slots.size())
	var row := ceremony._slots[0].get_parent() as Control
	var rect := row.get_global_rect()
	var host_rect := host.get_global_rect()
	_check(rect.size.x >= row.get_combined_minimum_size().x - 0.5, "row narrower than its slots: %s" % rect)
	_check(rect.position.x >= host_rect.position.x and rect.end.x <= host_rect.end.x, "slot row overflows: %s in %s" % [rect, host_rect])
	_check(absf(rect.get_center().x - host_rect.get_center().x) <= 1.0, "slot row off-centre: %s" % rect)
	var first := ceremony._slots[0].get_global_rect()
	var last := ceremony._slots[ceremony._slots.size() - 1].get_global_rect()
	_check(first.position.x >= host_rect.position.x and last.end.x <= host_rect.end.x, "slots leave the screen: %s .. %s" % [first, last])
	_check(absf((first.position.x + last.end.x) * 0.5 - host_rect.get_center().x) <= 1.0, "slots off-centre: %s .. %s" % [first, last])
	host.free()


# ───────────── R2: ความปลอดภัยของ sandbox ─────────────


func _t_sandbox_escape_guards() -> void:
	# repo จริงชั้นบน (outer) ที่ครอบ workspace ทั้งก้อน — คาถาของผู้เล่นต้องไม่ไปแตะมันเลย
	var runner := GitProcessRunner.new()
	var tools := _test_root.path_join("escape-tools")
	var outer := _test_root.path_join("escape-outer")
	FsUtil.make_dirs(tools.path_join("hooks"))
	FsUtil.make_dirs(outer)
	FsUtil.write_text(tools.path_join("gitconfig"),
			"[init]\n\tdefaultBranch = main\n[user]\n\tname = Outer\n\temail = outer@git-diwaa.local\n")
	var outer_box := GitSandbox.new("outer", "outer", outer, outer, tools, tools.path_join("gitconfig"),
			tools.path_join("hooks"))
	_check((await runner.run(outer_box, outer, ["init"] as Array[String])).success, "outer repository init")
	FsUtil.write_text(outer.path_join("treasure.txt"), "outer data\n")
	await runner.run(outer_box, outer, ["add", "treasure.txt"] as Array[String])
	var outer_commit := await runner.run(outer_box, outer, ["commit", "-m", "outer treasure"] as Array[String])
	if not _check(outer_commit.success, "outer commit: " + outer_commit.output):
		return

	var session := await _create("escape", "player", RemoteSeed.empty(),
			RealGitGameSessionFactory.new(outer.path_join("workspaces")))
	if session == null:
		return
	_write("note.txt", "player note\n", session)
	# ก่อนมีคัมภีร์: คาถาที่ต้องใช้ repo ไม่รัน git เลย
	for command: String in ["git status", "git add .", "git commit -m x", "git log --oneline", "git diff"]:
		var result := await session.execute(command)
		_check(not result.success, "'%s' must not run before the tome exists" % command)
		_equal(RealGitGameSession.NO_TOME_MESSAGE, result.output)

	# เพดานการค้นหา repo: git ที่รันใน sandbox (เช่น ตัวตรวจ repo, clone ที่รันใน attempt root) มองไม่เห็น repo ชั้นบน
	var attempt_root := session.info.repository_path.get_base_dir()
	var box := GitSandbox.new("escape", "player", attempt_root, session.info.repository_path,
			attempt_root.path_join("remotes"), attempt_root.path_join("config").path_join("gitconfig"),
			attempt_root.path_join("disabled-hooks"))
	for directory: String in [box.player_repository_path, box.attempt_root]:
		var probe := await runner.run(box, directory, ["rev-parse", "--show-toplevel"] as Array[String])
		_check(not probe.success, "git in %s must not discover the outer repository, got '%s'" % [directory, probe.output])

	# คาถาที่ไม่ต้องมี repo ยังใช้ได้ก่อนสร้างคัมภีร์
	_contains((await _run_git("git --version", session)).output, "git version")
	await _run_git("git config --global user.name X", session)
	await _run_git("git config --global user.email x@git-diwaa.local", session)

	# GIT_DIR / GIT_COMMON_DIR / GIT_CONFIG ที่สืบทอดมาจากเครื่องต้องไม่พาคาถาไปเขียน repo อื่น (คืนค่า env เดิมหลังเทสต์)
	var inherited := {"GIT_DIR": outer.path_join(".git"), "GIT_COMMON_DIR": outer.path_join(".git"),
			"GIT_CONFIG": outer.path_join(".git").path_join("config")}
	var previous_env := {}
	for key: String in inherited:
		previous_env[key] = OS.get_environment(key) if OS.has_environment(key) else null
		OS.set_environment(key, inherited[key])
	var configured := await session.execute("git config --global user.name X")
	var init := await session.execute("git init")
	var add := await session.execute("git add .")
	var commit := await session.execute("git commit -m inside")
	for key: String in previous_env:
		if previous_env[key] == null:
			OS.unset_environment(key)
		else:
			OS.set_environment(key, previous_env[key])
	_check(configured.success and init.success and add.success and commit.success,
			"config/init/add/commit with inherited GIT_* set: %s | %s | %s | %s"
			% [configured.output, init.output, add.output, commit.output])
	var snapshot := await session.inspect()
	if _check(snapshot.is_initialized and snapshot.commits.size() == 1, "the commit lands in the player repository"):
		_equal("inside", snapshot.commits[0].subject)

	# repo ชั้นบนยังมี commit เดียวและไม่มีไฟล์บนแท่นเพิ่ม
	_equal("1", (await runner.run(outer_box, outer, ["rev-list", "--count", "HEAD"] as Array[String])).output)
	_equal("", (await runner.run(outer_box, outer, ["diff", "--cached", "--name-only"] as Array[String])).output)
	session.dispose()
	FsUtil.delete_recursive(outer)
	FsUtil.delete_recursive(tools)


func _t_remote_arg_guards() -> void:
	var session := await _fresh_session("remote-guards", RemoteSeed.empty())
	var other := await _fresh_session("remote-guards-other", RemoteSeed.empty())
	if not _check(session != null and other != null, "remote guard sessions should be created"):
		return
	await _publish_main(session)
	# คลังของ session อื่น = ที่อยู่ในเครื่อง (absolute path) นอก sandbox นี้
	var other_vault := other.info.repository_path.get_base_dir().path_join("remotes").path_join("origin.git")
	_check(FsUtil.dir_exists(other_vault), "the other session's vault should exist at " + other_vault)
	# คลังปลอมที่ผู้เล่นเขียนเองในห้อง: ชื่อที่ไม่ได้ผูกเป็นสายเชื่อม Git จะตีความเป็น path ข้างคัมภีร์
	var marker := _test_root.path_join("remote-guards-ran")
	_write("evil/HEAD", "ref: refs/heads/main\n", session)
	_write("evil/refs/heads/.keep", "", session)
	_write("evil/objects/info/alternates",
			session.info.repository_path.path_join(".git").path_join("objects") + "\n", session)
	_write("evil/config", "[core]\n\trepositoryformatversion = 0\n\tbare = true\n\talternateRefsCommand = \"touch '%s'; false\"\n" % marker, session)
	_write("decoy.git/HEAD", "ref: refs/heads/main\n", session)

	var path_rejection := GitCommandPolicy.REMOTE_PATH_REJECTION
	var force_rejection := GitCommandPolicy.FORCE_REJECTION
	var rejected := {
		"git push \"%s\" main" % other_vault: path_rejection,
		"git fetch \"%s\"" % other_vault: path_rejection,
		"git push /abs/x.git main": path_rejection,
		"git fetch ../x": path_rejection,
		"git pull C:\\x main": path_rejection,
		"git fetch ~/x": path_rejection,
		"git push origin /tmp/x": path_rejection,
		"git push origin main:/tmp/x": path_rejection,
		"git push evil main": path_rejection,
		"git fetch evil": path_rejection,
		"git pull decoy main": path_rejection,
		"git push -f origin main": force_rejection,
		"git push --force origin main": force_rejection,
		"git push --force-with-lease origin main": force_rejection,
		"git pull --rebase": force_rejection,
		"git pull -r origin main": force_rejection,
	}
	for command: String in rejected:
		var result := await session.execute(command)
		_check(not result.success and result.exit_code == -1, "'%s' must be rejected by the policy" % command)
		_equal(rejected[command], result.output)
	_check(not FsUtil.file_exists(marker), "a fake vault written in the room must never run its config")
	_equal(0, (await other.remote_host.list_branches()).size())

	# สายเชื่อมที่ผูกไว้ยังใช้ได้ตามปกติ
	await _run_git("git remote add shadow " + session.info.remote_url, session)
	for command: String in ["git push origin main", "git push -u origin main", "git fetch", "git pull",
			"git fetch shadow", "git pull origin main"]:
		var result := await _run_git(command, session)
		_check(result.exit_code != -1, "'%s' must pass the policy: %s" % [command, result.output])
	session.dispose()
	other.dispose()


func _t_git_metadata_case() -> void:
	var session := await _fresh_session("metadata-case")
	if not _check(session != null, "metadata session should be created"):
		return
	await _run_git("git config --global user.name \"Vel\"", session)
	await _run_git("git config --global user.email vel@magic-tower.local", session)
	await _run_git("git init", session)
	await _commit_file(session, "scroll.txt", "scroll\n", "first scroll")
	var config_path := session.info.repository_path.path_join(".git").path_join("config")
	var original_config: Variant = FsUtil.read_text(config_path)
	var marker := _test_root.path_join("metadata-case-ran")
	var payload := "[core]\n\tfsmonitor = \"touch '%s'; false\"\n" % marker

	# ทุก segment ที่ระบบไฟล์อาจพาไปถึง .git (ตัวพิมพ์ใหญ่/เล็ก, จุดหรือช่องว่างท้าย, ชื่อย่อ 8.3, stream ของ NTFS)
	for path: String in [".GIT/config", ".Git/hooks/post-commit", "sub/.git/config", ".git./config",
			".git /config", "git~1/config", "GIT~2/config", ".git::$INDEX_ALLOCATION/config",
			".g\u200cit/config", "a\\.GIT\\config"]:
		_check(not session.files.write_all_text(path, payload).ok, "writing %s must be rejected" % path)
	_equal(original_config, FsUtil.read_text(config_path))
	for path: String in [".GIT", "sub/.Git", "deep/GIT~1", ".git."]:
		_check(not session.files.create_directory(path).ok, "creating %s must be rejected" % path)
	_write("plain.txt", "plain\n", session)
	for destination: String in [".GIT", "sub/.Git", "git~1", ".GIT/plain.txt"]:
		_check(not session.files.move("plain.txt", destination).ok, "renaming to %s must be rejected" % destination)
	_check(not session.files.move(".GIT/config", "stolen.txt").ok, "moving Git metadata out must be rejected")
	_check(not session.files.read_all_text(".GIT/config").ok, "reading Git metadata must be rejected")

	# ชื่อไฟล์ปกติที่มีคำว่า git ยังเขียนได้
	for path: String in ["gitnote.txt", "my.git.txt", ".gitignore", "notes/git~draft.txt", "docs/.github/readme.md"]:
		_write(path, "fine\n", session)
		_equal("fine\n", _read(path, session))
	_check(session.files.list_files().has("plain.txt"), "the scroll that failed to move stays where it was")

	# กันอีกชั้น: ต่อให้ .git/config ถูกแก้ได้ core.fsmonitor ก็ถูกปิดด้วย config ระดับคำสั่ง
	FsUtil.write_text(config_path, str(original_config) + payload)
	await _run_git("git status", session)
	_check(not FsUtil.file_exists(marker), "core.fsmonitor from .git/config must never run")

	_check(not session.files.delete(".GIT/config").ok, "deleting Git metadata must be rejected")
	_check(not session.files.delete_directory(".Git", true).ok, "deleting the Git folder must be rejected")
	_check(FsUtil.file_exists(config_path), ".git/config must still exist")
	session.dispose()


func _t_attempt_cleanup() -> void:
	var root := _test_root.path_join("cleanup-workspaces")
	var factory := RealGitGameSessionFactory.new(root)
	var first := await _create("cleanup", "first", RemoteSeed.empty(), factory)
	var second := await _create("cleanup", "second", RemoteSeed.empty(), factory)
	if first == null or second == null:
		return
	await _run_git("git init", first)
	_write("note.txt", "note\n", first)
	var first_attempt := first.info.repository_path.get_base_dir()
	_check(FsUtil.dir_exists(first_attempt.path_join("remotes").path_join("origin.git")), "the attempt has its own vault")
	first.dispose()
	_check(not FsUtil.dir_exists(first_attempt), "dispose should remove " + first_attempt)
	first.dispose()
	_check(FsUtil.dir_exists(second.info.repository_path), "other attempts stay")
	_check(FsUtil.dir_exists(root), "the workspace root stays")

	# sandbox ที่ชี้ออกนอก workspace root (หรือเป็นตัว root เอง) ต้องไม่ถูกลบแม้สั่ง dispose
	var outside := _test_root.path_join("cleanup-outside")
	var twin := root + "-twin"
	for folder: String in [outside, twin.path_join("cleanup").path_join("x")]:
		FsUtil.make_dirs(folder)
		FsUtil.write_text(folder.path_join("keep.txt"), "keep\n")
	var workspace := GitWorkspaceManager.new(root)
	for attempt_root: String in [outside, root, root.path_join("..").path_join("cleanup-outside"),
			twin.path_join("cleanup").path_join("x"), ""]:
		var stray := GitSandbox.new("cleanup", "stray", attempt_root, attempt_root.path_join("player-repo"))
		RealGitGameSession.new(stray, workspace, null, GitProcessRunner.new(), RemoteSeed.empty()).dispose()
	_check(FsUtil.file_exists(outside.path_join("keep.txt")), "a folder outside the workspace root is never deleted")
	_check(FsUtil.file_exists(twin.path_join("cleanup").path_join("x").path_join("keep.txt")),
			"a sibling folder that only shares the root's name prefix is never deleted")
	_check(FsUtil.dir_exists(root) and FsUtil.dir_exists(second.info.repository_path), "the root itself is never deleted")

	second.dispose()
	_check(not FsUtil.dir_exists(second.info.repository_path.get_base_dir()), "the second attempt is removed too")
	FsUtil.delete_recursive(outside)
	FsUtil.delete_recursive(twin)


# ───────────── R3: เครื่องตรวจภารกิจและวงร่ายเวทในด่าน ─────────────


## modifier/check ใหม่ของ LevelMission ตรวจกับ repo จริงด้วย objective สังเคราะห์ (ไม่พึ่งไฟล์ด่าน)
func _t_v1_state_checks() -> void:
	_equal(LevelMission.FILES_MODE_FULL, LevelMission.create(1, 1).files_mode)
	var session := await _fresh_session("v1-state-checks")
	if not _check(session != null, "session should start"):
		return
	var reader := func(path: String) -> Variant:
		var read := session.files.read_all_text(path)
		return read.value if read.ok else null
	await _run_git("git config --global user.name \"Vel\"", session)
	await _run_git("git config --global user.email \"vel@magic-tower.local\"", session)
	await _run_git("git init", session)

	# content: เส้นปะทะยังอยู่ = ไม่ผ่าน · แก้ตามกฎในคำจารึก = ผ่าน · ไม่มี reader = ไม่ผ่าน
	await _commit_file(session, "altar-core.txt", "แกนแท่นบูชา: ไฟ\n", "ไฟ")
	await _run_git("git switch -c experiment", session)
	await _commit_file(session, "altar-core.txt", "แกนแท่นบูชา: น้ำ\n", "น้ำ")
	await _run_git("git switch main", session)
	await _commit_file(session, "altar-core.txt", "แกนแท่นบูชา: ลม\n", "ลม")
	var clash := await session.execute("git merge experiment")
	_check(SandboxGameView.is_dimension_clash(clash), "the merge should clash: " + clash.output)
	var judged := {"check": "staged", "paths": ["altar-core.txt"],
			"content": {"altar-core.txt": {"has": ["แกนแท่นบูชา: ไอน้ำ"], "lacks": ["<<<<<<<", "=======", ">>>>>>>"]}}}
	await _run_git("git add altar-core.txt", session)
	_check(not LevelMission.evaluate_state(judged, await session.inspect(), reader), "conflict markers are still in the file")
	_write("altar-core.txt", "แกนแท่นบูชา: ไอน้ำ\n", session)
	await _run_git("git add altar-core.txt", session)
	var snapshot := await session.inspect()
	_check(LevelMission.evaluate_state(judged, snapshot, reader), "the file follows the inscription's rule")
	_check(not LevelMission.evaluate_state(judged, snapshot), "without a reader content cannot pass")
	var mission := LevelMission.new()
	var goal := judged.duplicate(true)
	goal["id"] = "judge"
	goal["type"] = "state"
	mission.objectives.append(goal)
	_check(mission.on_command("git status", true, "", snapshot).is_empty(), "a mission without a reader cannot judge content")
	mission.file_reader = reader
	_equal(["judge"], Array(mission.on_command("git status", true, "", snapshot)))
	await _run_git("git commit -m \"หลอม\"", session)

	# on_branch: จารึกกุญแจบน main ไม่นับ · จารึกในมิติ experiment จึงนับ
	var key_on_experiment := {"check": "committed", "paths": ["key.txt"], "on_branch": "experiment"}
	await _commit_file(session, "key.txt", "กุญแจ\n", "กุญแจบน main")
	snapshot = await session.inspect()
	_check(LevelMission.evaluate_state({"check": "committed", "paths": ["key.txt"]}, snapshot), "inscribed on main")
	_check(not LevelMission.evaluate_state(key_on_experiment, snapshot), "inscribed in the wrong dimension")
	await _run_git("git switch experiment", session)
	await _commit_file(session, "key.txt", "กุญแจ\n", "กุญแจบน experiment")
	_check(LevelMission.evaluate_state(key_on_experiment, await session.inspect()), "inscribed in the experiment dimension")
	await _run_git("git switch main", session)

	# branch_absent + branches: ทุกชื่อต้องหาย
	await _run_git("git branch phantom-a", session)
	await _run_git("git branch phantom-b", session)
	var both_gone := {"check": "branch_absent", "branches": ["phantom-a", "phantom-b"]}
	_check(not LevelMission.evaluate_state(both_gone, await session.inspect()), "both phantoms are still there")
	await _run_git("git branch -d phantom-a", session)
	snapshot = await session.inspect()
	_check(not LevelMission.evaluate_state(both_gone, snapshot), "one phantom is still there")
	_check(LevelMission.evaluate_state({"check": "branch_absent", "branch": "phantom-a"}, snapshot), "the single-branch form still works")
	await _run_git("git branch -d phantom-b", session)
	snapshot = await session.inspect()
	_check(LevelMission.evaluate_state(both_gone, snapshot), "both phantoms are gone")
	_check(not LevelMission.evaluate_state({"check": "branch_absent", "branch": "main", "branches": ["phantom-a"]}, snapshot),
			"branch and branches combine: main still exists")

	# exclude: ม้วนคำสาปไร้ตรา/ถูกลบ = ผ่าน · บนแท่น/ในคัมภีร์ = ไม่ผ่าน
	var curse_free := {"check": "cast", "exclude": ["curse.txt"]}
	_write("curse.txt", "[ม้วนคำสาป]\n", session)
	_check(LevelMission.evaluate_state(curse_free, await session.inspect(), reader), "an untracked curse is outside the tome")
	_check(session.files.delete("curse.txt").ok, "delete curse.txt")
	_check(LevelMission.evaluate_state(curse_free, await session.inspect(), reader), "a deleted curse must not block the goal")
	_write("curse.txt", "[ม้วนคำสาป]\n", session)
	await _run_git("git add curse.txt", session)
	_check(not LevelMission.evaluate_state(curse_free, await session.inspect(), reader), "the curse is on the altar")
	await _run_git("git commit -m \"คำสาป\"", session)
	snapshot = await session.inspect()
	_check(not LevelMission.evaluate_state(curse_free, snapshot, reader), "the curse is inscribed in the tome")
	_check(not LevelMission.evaluate_state(curse_free, snapshot), "without a reader a clean tracked file counts as inscribed")
	session.dispose()

	# fetched: ข่าวใหม่ของคลังต้องมาถึงเครื่อง (origin/main ขยับ) — fetch หรือ pull ก็ผ่าน ไม่มีทางตัน
	for spell in ["git fetch", "git pull"]:
		var seed := LevelMission.build_remote_seed({"name": "news-tome", "commits": [
			{"message": "หนึ่ง", "files": {"a.txt": "1\n"}},
			{"message": "สอง", "files": {"b.txt": "2\n"}},
			{"branch": "news", "message": "ข่าวใหม่", "files": {"news.txt": "3\n"}},
		]})
		var vault := await _fresh_session("v1-fetched", seed)
		if not _check(vault != null, "vault session should start"):
			return
		await _run_git("git config --global user.name \"Vel\"", vault)
		await _run_git("git config --global user.email \"vel@magic-tower.local\"", vault)
		await _run_git("git clone " + seed.clone_url, vault)
		await _run_git("git reset --hard HEAD~1", vault)
		var fetched := {"check": "fetched", "count": 3}
		_check(not LevelMission.evaluate_state(fetched, await vault.inspect()), "%s: origin/main has not moved yet" % spell)
		var opened: OpResult = await vault.remote_host.open_pull_request("ข่าว", "", "user", "news", "main")
		if _check(opened.ok, opened.message):
			var merged := await vault.remote_host.merge_pull_request((opened.value as PullRequestInfo).number)
			_check(merged.success, merged.message)
		_check(not LevelMission.evaluate_state(fetched, await vault.inspect()), "%s: the vault moved but the tome has not heard yet" % spell)
		await _run_git(spell, vault)
		_check(LevelMission.evaluate_state(fetched, await vault.inspect()), "%s brings the vault's news" % spell)
		vault.dispose()


## วงร่ายเวทในภารกิจรับเฉพาะคาถา Git (P9), คำสั่งทดสอบมีเฉพาะ debug build นอกภารกิจ, ไม่มี Git = ไม่ใช้ Mock ในภารกิจ,
## ปุ่ม ↺ เริ่มขั้นนี้ใหม่ระหว่างเล่น และแผงผ้าปูเวทแบบ edit_only
func _t_mission_terminal_git_only() -> void:
	for line in ["git status", "help", "clear", "  git   log --oneline "]:
		_check(SandboxGameView.mission_command_allowed(line, true, false), "a mission should accept '%s'" % line)
	for line in ["write a b", "cat a", "delete a", "say x", "files", "spells", "sandbox-reset", "exit",
			"level 16", "ending", "cutscene ending", "cutscene central", "cutscene", "gitstatus", "hello"]:
		for is_debug in [false, true]:
			_check(not SandboxGameView.mission_command_allowed(line, true, is_debug),
					"a mission should refuse '%s' (debug=%s)" % [line, is_debug])
	for line in ["write a b", "cat a", "say x", "files", "sandbox-reset", "exit", "git status", "help"]:
		_check(SandboxGameView.mission_command_allowed(line, false, false), "the free sandbox keeps '%s'" % line)
	for line in ["level 16", "ending", "cutscene ending", "cutscene central", "cutscene"]:
		_check(SandboxGameView.mission_command_allowed(line, false, true), "debug sandbox keeps the dev command '%s'" % line)
		_check(not SandboxGameView.mission_command_allowed(line, false, false), "release has no dev command '%s'" % line)

	_equal(SandboxGameView.MISSION_HELP_TEXT, SandboxGameView.help_text(true, true))
	for in_mission in [true, false]:
		var text := SandboxGameView.help_text(in_mission, false)
		for dev in ["cutscene", "level 16"]:
			_check(not text.contains(dev), "release help (mission=%s) mentions '%s'" % [in_mission, dev])
	for word in ["write", "cat ", "delete", "sandbox-reset"]:
		_check(not SandboxGameView.help_text(true, false).contains(word), "mission help mentions '%s'" % word)
	_check(SandboxGameView.help_text(false, true).contains("cutscene"), "debug sandbox help lists the dev commands")

	_check(not SandboxGameView.should_fallback_to_mock(true, false), "a release mission never falls back to Mock")
	_check(not SandboxGameView.should_fallback_to_mock(true, true), "a mission never falls back to Mock")
	_check(not SandboxGameView.should_fallback_to_mock(false, false), "release sandbox never falls back to Mock")
	_check(SandboxGameView.should_fallback_to_mock(false, true), "debug free sandbox may use Mock")

	# ปุ่ม ↺ เริ่มขั้นนี้ใหม่: มีตลอดระหว่างเล่น ไม่ใช่เฉพาะตอนแพ้
	var mission := LevelMission.new()
	mission.objectives.append({"id": "look", "type": "command", "commands": ["git status"], "text": "ส่อง"})
	var panel := LevelMissionPanel.new()
	root.add_child(panel)
	panel.setup(mission)
	_check(panel.is_restart_available(), "restart is offered while the step is in play")
	panel.show_failed("แพ้")
	_check(not panel.is_restart_available(), "defeat shows its own retry button instead")
	panel.setup(mission)
	_check(panel.is_restart_available(), "restart is back after retrying")
	mission.on_command("git status", true, "")
	panel.refresh()
	_check(not panel.is_restart_available(), "no restart once the step is cleared")
	panel.queue_free()

	# เริ่มขั้นใหม่ซ้อนกันไม่ได้: ระหว่างที่ reset ค้างอยู่ การเรียกซ้ำไม่ reset อีก (ปุ่มลองใหม่ตอนแพ้อยู่ใน _t_result_card)
	var step := LevelMission.new()
	step.objectives.append({"id": "look", "type": "command", "commands": ["git status"], "text": "ส่อง"})
	var lost := LevelMissionPanel.new()
	root.add_child(lost)
	lost.setup(step)
	lost.show_failed("แพ้")

	var slow := _SlowResetService.new()
	var terminal := (load("res://features/sandbox/terminal_panel.tscn") as PackedScene).instantiate() as TerminalPanel
	root.add_child(terminal)
	var view := SandboxGameView.new()
	view.set_sandbox_service(slow)
	view._terminal_panel = terminal
	view._mission_panel = lost
	var view_bar := TopBarPanel.new()
	var view_card := MissionResultCard.new()
	root.add_child(view_bar)
	root.add_child(view_card)
	view._top_bar = view_bar
	view._result_card = view_card
	view._mission = step
	view._is_initialized = true
	view._on_room_retry()
	_equal(0, slow.resets) # โลกแรกยังสร้างไม่เสร็จ — ↺ ยังกดไม่ได้
	view._world_ready = true
	# แพ้อยู่ (หัวใจหมด): ช่องพิมพ์ล็อกแต่ยังลองใหม่ได้ — เคสที่กดซ้ำแล้วเคย reset ซ้อนสองรอบ
	view._room = RoomGame.from_config({"hearts": 1})
	view._room.hearts = 0
	terminal.set_executing(true)
	view._on_room_retry() # ค้างอยู่ใน reset
	view._on_room_retry() # ดับเบิลคลิก/Enter ระหว่างนั้น
	_equal(1, slow.resets)
	_check(view._retrying, "the first restart is still running")
	slow.released.emit()
	_check(not view._retrying, "the restart flag clears on every exit")
	view._on_room_retry()
	_equal(2, slow.resets)
	slow.released.emit()
	_check(not view._retrying, "the restart flag clears again")
	view.free()
	terminal.queue_free()
	lost.queue_free()

	# แผงผ้าปูเวท edit_only: เหลือเปิด/แก้/บันทึก
	var files := (load("res://features/sandbox/files_panel.tscn") as PackedScene).instantiate() as FilesPanel
	root.add_child(files)
	files.set_edit_only(true)
	_check(files.is_edit_only())
	for button in ["%NewFileButton", "%NewFolderButton", "%RenameButton", "%DeleteButton"]:
		_check(not (files.get_node(button) as Control).is_visible_in_tree(), "edit_only hides %s" % button)
	_check((files.get_node("%OpenButton") as Control).visible, "edit_only keeps the open button")
	files.set_edit_only(false)
	for button in ["%NewFileButton", "%RenameButton", "%DeleteButton"]:
		_check((files.get_node(button) as Control).visible, "full mode shows %s again" % button)
	files.queue_free()


## service ปลอมที่ reset ค้างจนกว่าเทสต์จะปล่อย (จำลองการสร้างโลกใหม่ที่ใช้เวลาหลายเฟรม)
class _SlowResetService extends GitSandboxService:
	signal released
	var resets := 0

	func reset() -> OpResult:
		resets += 1
		await released
		return OpResult.failure("released by the test")


## R4: กติกาห้องสำหรับ v1.0 — needs_tome "pages", hidden_dimensions และห้องประตูมิติที่มีคลื่น
func _t_room_v1_rules() -> void:
	_check(not RoomGame.from_config({"wave_every": 1}).needs_tome, "no needs_tome key = no tome rule")
	_check(RoomGame.from_config({"phantoms": ["phantom"]}).dimensions_revealed, "no hidden_dimensions key = names shown")

	# needs_tome: true (เดิม) คัมภีร์ว่างก็รองรับคลื่นได้ · "pages" ต้องมีหน้าในคัมภีร์ก่อน
	var session := await _fresh_session("room-v1-tome")
	if not _check(session != null, "session should start"):
		return
	await session.execute("git config --global user.name \"Vel\"")
	await session.execute("git config --global user.email \"vel@magic-tower.local\"")
	var tome := RoomGame.from_config({"hearts": 5, "wave_every": 1, "needs_tome": true})
	var pages := RoomGame.from_config({"hearts": 5, "wave_every": 1, "needs_tome": "pages"})
	_check(tome.needs_tome and not tome.tome_needs_pages, "needs_tome true keeps the old rule")
	_check(pages.needs_tome and pages.tome_needs_pages, "needs_tome \"pages\" is parsed")
	await _room_turn(session, tome, "git status", false)
	await _room_turn(session, pages, "git status", false)
	_equal(4, tome.hearts) # ยังไม่มีคัมภีร์
	_equal(4, pages.hearts)

	await _run_git("git init", session)
	await _room_turn(session, tome, "git status")
	await _room_turn(session, pages, "git status", false)
	_equal(4, tome.hearts) # true: คัมภีร์ว่างจาก init รองรับคลื่นได้ (พฤติกรรมเดิม)
	_equal(3, pages.hearts) # "pages": คัมภีร์ว่างจาก init = ยังไม่มีคัมภีร์ คลื่นยังทำร้าย
	var lane := ChaosLaneView.new()
	root.add_child(lane)
	var described := pages.describe(await session.inspect(), [])
	_check(pages.has_tome and not pages.tome_ready, "an empty tome from init is not ready for \"pages\"")
	_equal(1, pages.threat_count(described))
	lane.update_lane(pages, described)
	_check(lane._bare, "the lane shows Vel unprotected while the tome is empty")
	_contains(lane.caption(), "ว่างเปล่า")

	await _commit_file(session, "page.txt", "หน้าแรก\n", "หน้าแรก")
	await _room_turn(session, pages, "git status")
	_equal(3, pages.hearts) # มีหน้าแรกแล้ว คลื่นไม่ทำร้าย
	described = pages.describe(await session.inspect(), ["page.txt"])
	_check(pages.tome_ready, "a tome with a page is ready")
	_equal(0, pages.threat_count(described))
	lane.update_lane(pages, described)
	_check(not lane._bare, "the lane stops warning once the tome has a page")
	lane.queue_free()
	session.dispose()

	# hidden_dimensions: ไม่มีชื่อมิติในห้องจนกว่าจะสำรวจมิติเอง
	var dims := await _fresh_session("room-v1-dims")
	if not _check(dims != null, "session should start"):
		return
	await dims.execute("git config --global user.name \"Vel\"")
	await dims.execute("git config --global user.email \"vel@magic-tower.local\"")
	await _run_git("git init", dims)
	await _commit_file(dims, "page.txt", "หน้าแรก\n", "หน้าแรก")
	for branch in ["phantom", "hollow", "lantern"]:
		await _run_git("git branch " + branch, dims)
	var room := RoomGame.from_config({"hearts": 9, "wave_every": 1, "phantoms": ["phantom", "hollow"], "hidden_dimensions": true})
	_check(room.hidden_dimensions and not room.dimensions_revealed, "hidden_dimensions starts hidden")
	var dim_lane := ChaosLaneView.new()
	root.add_child(dim_lane)
	var wave := await _room_turn(dims, room, "git status")
	_equal(7, room.hearts) # มิติผีสองตนยังดูดพลังแม้ไม่รู้ชื่อ
	described = room.describe(await dims.inspect(), ["page.txt"])
	dim_lane.update_lane(room, described)
	var shown := "%s | %s | %s | %s" % [dim_lane.caption(), " ".join(dim_lane.rift_labels()), JSON.stringify(described),
			" ".join(PackedStringArray(wave["events"].map(func(e: Dictionary) -> String: return str(e.get("text", "")))))]
	for branch in ["phantom", "hollow", "lantern"]:
		_check(not shown.contains(branch), "hidden room names '%s' before the player explores: %s" % [branch, shown])
	_equal("มิติผี 2 ตนดูดพลัง…", dim_lane.caption())
	_equal(3, dim_lane.rift_labels().size())
	_check(dim_lane.rift_labels().all(func(label: String) -> bool: return label == "?"), "rift labels are '?' while hidden")

	await _room_turn(dims, room, "git branch experiment") # สร้างมิติใหม่ไม่ใช่การสำรวจ
	await _room_turn(dims, room, "git log --oneline")
	_check(not room.dimensions_revealed, "only exploring every dimension reveals them")
	await _room_turn(dims, room, "git branch")
	_check(room.dimensions_revealed, "git branch reveals the dimensions")
	described = room.describe(await dims.inspect(), ["page.txt"])
	dim_lane.update_lane(room, described)
	_contains(dim_lane.caption(), "phantom")
	_contains(dim_lane.caption(), "hollow")
	_check(dim_lane.rift_labels().has("lantern") and not dim_lane.rift_labels().has("?"), "names shown after exploring: %s" % [dim_lane.rift_labels()])
	dim_lane.queue_free()
	dims.dispose()
	for command in ["git branch -a", "git branch --all", "git log --all --oneline", "git log --graph --all --oneline"]:
		_check(RoomGame.reveals_dimensions(command), "'%s' explores every dimension" % command)
	for command in ["git branch -d phantom", "git branch experiment", "git log --oneline", "git status"]:
		_check(not RoomGame.reveals_dimensions(command), "'%s' does not explore every dimension" % command)

	# ห้องประตูมิติที่มีคลื่น (portal + wave_every): ประตู คลื่น และภูตอยู่ร่วมกัน
	var gate := await _fresh_session("room-v1-portal")
	if not _check(gate != null, "session should start"):
		return
	await gate.execute("git config --global user.name \"Vel\"")
	await gate.execute("git config --global user.email \"vel@magic-tower.local\"")
	var portal := RoomGame.from_config({"hearts": 3, "portal": true, "needs_tome": true, "wave_every": 3})
	_check(portal.portal and portal.has_waves(), "portal room with waves is created")
	var gate_lane := ChaosLaneView.new()
	root.add_child(gate_lane)
	gate_lane.update_lane(portal, portal.describe(await gate.inspect(), []))
	_check(gate_lane.is_portal_room() and gate_lane.has_waves(), "the dimension gate and the chaos waves share the lane")
	_equal("ประตูมิติหลับ คลื่นโกลาหลซัดเข้ามาเพราะห้องนี้ยังไม่มีคัมภีร์", gate_lane.caption())
	_check(gate_lane._imps.size() >= 1, "imps crawl out of the sleeping gate")
	await _room_turn(gate, portal, "git status", false)
	await _room_turn(gate, portal, "git status", false)
	var portal_wave := await _room_turn(gate, portal, "git status", false)
	_check(portal_wave["wave"], "turn 3 is a wave")
	_equal(2, portal.hearts)
	await _run_git("git init", gate)
	for _i in 3:
		await _room_turn(gate, portal, "git status")
	_equal(2, portal.hearts) # มีคัมภีร์แล้ว คลื่นไม่ทำร้าย
	gate_lane.update_lane(portal, portal.describe(await gate.inspect(), []))
	_contains(gate_lane.caption(), "ตื่นแล้ว")
	gate_lane.queue_free()
	gate.dispose()

	# ห้องประตูมิติแบบเดิม (ไม่มีคลื่น) ยังสงบเหมือนเดิม
	var calm_lane := ChaosLaneView.new()
	root.add_child(calm_lane)
	var calm := RoomGame.from_config({"hearts": 3, "portal": true})
	calm_lane.update_lane(calm, calm.describe(null, []))
	_equal("ประตูมิติยังหลับ — ไม่มีอะไรไล่ล่า ร่ายคาถาได้ตามใจ", calm_lane.caption())
	_equal(0, calm_lane._imps.size())
	calm_lane.queue_free()


## R4: ส่องคลัง (fetch) เป็นภาพของตัวเอง — หน้าใหม่รอที่ประตูคลัง คัมภีร์และผ้าปูไม่เปลี่ยน · pull ยังรับความรู้ลงคัมภีร์
func _t_spell_effect_fetch_peek() -> void:
	var seed := LevelMission.build_remote_seed({"name": "peek-tome", "commits": [
		{"author": "Guardian", "message": "หนึ่ง", "files": {"a.txt": "1\n"}},
		{"author": "Guardian", "message": "สอง", "files": {"b.txt": "2\n"}},
	]})
	var session := await _fresh_session("spell-fetch-peek", seed)
	if not _check(session != null, "session should start"):
		return
	await session.execute("git config --global user.name \"Vel\"")
	await session.execute("git config --global user.email \"vel@magic-tower.local\"")
	await _run_git("git clone " + seed.clone_url, session)
	var cast := func(command: String) -> Array:
		var snapshot := await session.inspect()
		var result := await session.execute(command)
		_check(result.success, "%s\n%s" % [command, result.output])
		var effects := SpellEffectDetector.detect(snapshot, await session.inspect(), command, result.success)
		return effects.map(func(effect: Dictionary) -> int: return effect["kind"])
	# คลังได้หน้าใหม่ทีหลัง (ผ่านสายเชื่อมชั่วคราว) ส่วนคัมภีร์และ origin/main ยังอยู่ที่หน้าเดิม
	var vault_gains_page := func(path: String, message: String) -> void:
		await _commit_file(session, path, message + "\n", message)
		await _run_git("git remote add guardian " + seed.clone_url, session)
		await _run_git("git push guardian main", session)
		await _run_git("git remote remove guardian", session)
		await _run_git("git reset --hard HEAD~1", session)

	await vault_gains_page.call("c.txt", "สาม")
	var before := await session.inspect()
	_equal(2, RoomGame.local_page_count(before))
	var fetched: Array = await cast.call("git fetch")
	_check(fetched.has(SpellEffectDetector.Kind.PORTAL_PEEK), "fetch peeks into the vault: %s" % [fetched])
	_check(not fetched.has(SpellEffectDetector.Kind.PORTAL_RECEIVE), "fetch does not pour pages into the tome")
	var after := await session.inspect()
	_equal(SpellEffectDetector.head_id(before), SpellEffectDetector.head_id(after)) # คัมภีร์ไม่เปลี่ยน
	_equal(2, RoomGame.local_page_count(after)) # หน้าใหม่รออยู่ที่ประตู ยังไม่นับเป็นหน้าในคัมภีร์
	_check(after.commits.size() > before.commits.size(), "the new page is visible in the vault history")
	_check(session.files.read_all_text("c.txt").value == null, "the desk is untouched by fetch")

	var pulled: Array = await cast.call("git pull")
	_check(pulled.has(SpellEffectDetector.Kind.PORTAL_RECEIVE), "pull receives the waiting page: %s" % [pulled])
	_check(not pulled.has(SpellEffectDetector.Kind.PORTAL_PEEK), "pull after fetch is not a peek")
	_equal(3, RoomGame.local_page_count(await session.inspect()))

	await vault_gains_page.call("d.txt", "สี่")
	pulled = await cast.call("git pull")
	_check(pulled.has(SpellEffectDetector.Kind.PORTAL_RECEIVE) and not pulled.has(SpellEffectDetector.Kind.PORTAL_PEEK),
			"pull straight from the vault receives: %s" % [pulled])
	session.dispose()

	_contains(str(SpellEffectDetector.MEANINGS[SpellEffectDetector.Kind.PORTAL_PEEK]), "ส่องคลัง")
	_check(SpellEffectDetector.TITLES.has(SpellEffectDetector.Kind.PORTAL_PEEK), "peek has a world title")
	_check(SpellEffectOverlay.COLORS[SpellEffectDetector.Kind.PORTAL_PEEK] != SpellEffectOverlay.COLORS[SpellEffectDetector.Kind.PORTAL_RECEIVE],
			"peek and receive look different")
	var lifted := str(SpellEffectDetector.MEANINGS[SpellEffectDetector.Kind.CURSE_LIFTED])
	_check(not lifted.contains("คัมภีร์"), "restore heals from the staging altar, not the tome: %s" % lifted)
	_contains(lifted, "แท่นเตรียม")


# ───────────── R5: ด่าน 1–15 เล่นด้วยคาถา ไม่ใช่ด้วยสูตร ─────────────


## โลกตั้งต้นของขั้นหนึ่ง (setup เหมือน _play_level แต่ไม่มีห้อง) สำหรับตรวจผลจริงของคาถา — ผู้เรียก dispose session เอง
func _level_world(level: int, step: int) -> Dictionary:
	var mission := LevelMission.create(level, step)
	if not _check(mission != null, "level %d step %d should exist" % [level, step]):
		return {}
	var session := await _fresh_session("r5-level-%02d-%d" % [level, step], LevelMission.build_remote_seed(mission.remote))
	if not _check(session != null, "level %d step %d: session should start" % [level, step]):
		return {}
	mission.file_reader = func(path: String) -> Variant:
		var read := session.files.read_all_text(path)
		return read.value if read.ok else null
	for action in mission.setup:
		await _world_action(session, action, level)
	return {"mission": mission, "session": session}


## หนึ่งการกระทำในโลกของ _level_world: คาถา Git / say (เอ่ยคำ) / write (แก้ไฟล์ในผ้าปูเวท)
## ให้ภารกิจตัดสินจากสถานะจริง แล้วทำของที่ปรากฏเมื่อเป้าหมายสำเร็จ (spawn) — คืนผลของคาถา
func _level_cast(world: Dictionary, command: String) -> GitCommandResult:
	var mission: LevelMission = world["mission"]
	var session: GitGameSession = world["session"]
	var result := GitCommandResult.new(true, 0, "", "")
	if command.begins_with("write "):
		# บันทึกในผ้าปูเวทแค่รีเฟรชสถานะ ไม่ส่งให้ภารกิจตัดสิน (เหมือน sandbox_game_view._on_save_file_requested)
		var parts := command.split(" ", false, 2)
		session.files.write_all_text(parts[1], parts[2] + "\n")
		return result
	elif not command.begins_with("say "):
		result = await session.execute(command)
	var done := mission.on_command(command, result.success, result.standard_output, await session.inspect())
	for done_id in done:
		for action in mission.spawn_actions(done_id):
			await _world_action(session, action, mission.level_number)
	return result


## P3/G2/G3: บทพูดของตัวละครไม่มีคำสั่ง git หรือ flag (ยกเว้น .git ท้าย URL) และเป้าหมายชั้น 6–15 บอกแค่ผลในโลก
func _t_speaker_lines_world_terms() -> void:
	var git_word := RegEx.create_from_string("(?i)\\bgit\\s+[a-z]")
	var flag := RegEx.create_from_string("(^|[\\s(\\[])--?[a-zA-Z]")
	var url := RegEx.create_from_string("https?://\\S+?\\.git\\b")
	for level in range(1, 16):
		var data := LevelDataLoader.load_data(level)
		for key in data.keys():
			if not str(key).ends_with("_sequence"):
				continue
			for beat in data[key]:
				if not (beat is Dictionary) or not (beat as Dictionary).has("speaker"):
					continue
				var line := url.sub(str(beat.get("text", "")), "<url>", true)
				_check(git_word.search(line) == null and flag.search(line) == null,
						"level %d %s: a character speaks a git command or flag: '%s'" % [level, key, beat.get("text", "")])
		for step in range(1, LevelDataLoader.get_gameplay_step_count(level) + 1):
			for objective in LevelDataLoader.get_gameplay_step(level, step).get("objectives", []):
				var texts: Array[String] = []
				for field in ["text", "short", "world"]:
					texts.append(str(objective.get(field, "")))
				for near_miss in objective.get("near_miss", []):
					texts.append(str(near_miss.get("message", "")))
				for text in texts:
					var clean := url.sub(text, "<url>", true)
					# ชั้น 1–5 บอกชื่อคาถาแบบโลกเวทได้แต่ห้ามคำสั่งเต็ม · ชั้น 6–15 ห้ามทั้งคำสั่งและ flag
					_check(git_word.search(clean) == null,
							"level %d step %d '%s': goal text spells a git command: '%s'" % [level, step, objective.get("id", ""), text])
					if level >= 6:
						_check(flag.search(clean) == null,
								"level %d step %d '%s': goal text names a flag: '%s'" % [level, step, objective.get("id", ""), text])


## §4.7: ทุกเป้าหมายมีคำใบ้ 3 ระดับ (ผลในโลก → ชื่อคาถา → คำสั่งจริง) และม้วนคาถาไม่เฉลยคำตอบของชั้น 6–15
func _t_level_hint_shape() -> void:
	var git_word := RegEx.create_from_string("(?i)\\bgit\\b")
	var flag := RegEx.create_from_string("(^|[\\s(\\[])--?[a-zA-Z]")
	for level in range(1, 16):
		for step in range(1, LevelDataLoader.get_gameplay_step_count(level) + 1):
			_check(not SpellCatalog.taught_in(level, step).has("write"), "level %d step %d teaches write" % [level, step])
			for objective in LevelDataLoader.get_gameplay_step(level, step).get("objectives", []):
				var where := "level %d step %d '%s'" % [level, step, objective.get("id", "")]
				_check(not objective.has("hint"), where + ": a raw single hint is left")
				var hints: Variant = objective.get("hints", [])
				if not _check(hints is Array and (hints as Array).size() == 3, where + ": needs hints [world, spell name, command]"):
					continue
				for index in 2:
					var hint := str(hints[index]).strip_edges()
					_check(not hint.is_empty() and git_word.search(hint) == null and flag.search(hint) == null,
							where + ": hint L%d must use world terms only: '%s'" % [index + 1, hint])
				_check(not str(hints[2]).strip_edges().is_empty(), where + ": hint L3 (the real spell) is empty")
	_check(not SpellCatalog.has_spell("write"), "editing a file is a room action (the magic cloth), not a spell")

	# ตัวอย่างในม้วนคาถาต้องไม่ตรงกับบรรทัดใดในเฉลยชั้น 6–15 ยกเว้นคาถาที่มีรูปเดียว (ตัวอย่าง = รูปคาถาเอง เช่น log --oneline)
	var normalize := func(command: String) -> String: return " ".join(LevelMission.tokenize(command))
	var single_form := ["status", "log", "log_graph", "diff", "diff_staged", "diff_head", "merge_abort", "remote", "fetch", "pull", "init", "version"]
	var answers := {}
	for play in SOLUTIONS:
		if int(play[0]) >= 6:
			for command: String in play[2]:
				answers[normalize.call(command)] = "level %d step %d" % [play[0], play[1]]
	for id in SpellCatalog.SPELLS.keys():
		var entry: Dictionary = SpellCatalog.SPELLS[id]
		var example: String = normalize.call(str(entry.get("example", "")))
		if single_form.has(id):
			continue
		_check(not answers.has(example), "spell '%s' example gives away the answer of %s: %s" % [id, answers.get(example, ""), example])
	_equal("git branch -d old-rift", str(SpellCatalog.SPELLS["branch_delete"]["example"]))


## ปริศนาของ v1.0 ต้องผ่านด้วยคาถาที่ใช่เท่านั้น (เกณฑ์ข้อ 4) และไม่มีทางลัดที่ข้ามคาถา
func _t_level_v1_puzzles() -> void:
	# ชั้น 5 ขั้น 3: ตราที่คลื่นกวาดไปแล้วไม่นับว่าเติมลงหน้าล่าสุด (ตราก่อตัวใหม่แล้วค่อยเติมได้)
	var lost_seal := await _play_level(5, 3, ["git status", "git status", "git commit --amend --no-edit"])
	_check(not lost_seal["mission"].is_complete(), "floor 5 step 3: amending after the wave ate the seal does not clear")
	# ชั้น 5 ขั้น 4: แก้หน้าล่าสุดทับม้วนพิธีมีคำเตือนของมันเอง (กด ↺) ไม่ใช่คำเตือนเรื่องคำจารึกบรรทัดเดียว
	var ritual := LevelMission.create(5, 4)
	var amend_warning := ritual.mistake_message("git commit --amend")
	_check(amend_warning.contains("↺") and not amend_warning.contains("บรรทัดเดียว"), "floor 5 step 4: amend gets its own warning: " + amend_warning)
	_equal(amend_warning, ritual.mistake_message("git commit --amend --no-edit"))
	var one_line := ritual.mistake_message("git commit -m \"พิธี\"")
	_check(one_line.contains("บรรทัดเดียว"), "floor 5 step 4: a one-line inscription is refused: " + one_line)
	_equal(one_line, ritual.mistake_message("git commit -am \"พิธี\""))
	_equal("", ritual.mistake_message("git commit"))
	_check(one_line.contains("แก้หน้าล่าสุด"), "floor 5 step 4: the one-line warning points at the amend spell: " + one_line)
	var rewritten := await _play_level(5, 4, ["git commit -m \"พิธี\"", "git commit --amend"])
	_check(rewritten["mission"].is_complete(), "floor 5 step 4: a one-line inscription rewritten with the amend spell clears the step")
	# §4.4 / §8 ข้อ 4: ชั้น 6 ไม่เปิดผ้าปู (อ่านในห้อง) และชั้น 15 ไม่มีแผงไฟล์
	for step in [1, 2, 3]:
		_equal(["terminal"], Array(LevelMission.create(6, step).panels))
	for step in [1, 2]:
		_equal(["terminal", "graph"], Array(LevelMission.create(15, step).panels))

	# ชั้น 7: หลัง lumina นามแท้แผ่นใหม่อยู่บนแท่นเท่านั้น — เทียบผ้าปูกับแท่นไม่เห็น ต้องเทียบแท่นกับคัมภีร์
	_equal(["terminal"], Array(LevelMission.create(7, 1).panels))
	# นามแท้ยังลอยอยู่ในห้องแต่ถูกผนึก (room key "sealed") — การคลิก/อ่านแผ่นที่ถูกผนึกทดสอบใน _t_room_sealed_items
	var room7 := RoomGame.from_config(LevelMission.create(7, 1).room)
	_check(room7.is_sealed("true-name.txt") and not room7.is_sealed("fragment-4.txt"), "floor 7: the room built from its config seals true-name.txt only")
	var floor7 := await _level_world(7, 1)
	if not floor7.is_empty():
		await _level_cast(floor7, "git diff")
		await _level_cast(floor7, "say lumina")
		_check(floor7["mission"].is_done("key_rune"), "floor 7: lumina wakes fragment 4")
		var present7: Array[String] = []
		for entry in floor7["session"].files.list_entries():
			if not entry.is_directory:
				present7.append(entry.path)
		var listed7 := room7.describe(await floor7["session"].inspect(), present7)
		var true_name: Array = listed7.filter(func(item: Dictionary) -> bool: return item["path"] == "true-name.txt")
		_check(true_name.size() == 1 and bool(true_name[0].get("sealed", false)) and not str(true_name[0]).contains("ignis"),
				"floor 7: the true name is listed in the room as sealed, without its text: %s" % [true_name])
		var plain := await _level_cast(floor7, "git diff")
		var staged := await _level_cast(floor7, "git diff --staged")
		_check(not plain.output.contains("ignis"), "floor 7: a plain diff must not show the true name: " + plain.output)
		_check(staged.output.contains("ignis"), "floor 7: the staged diff shows the true name: " + staged.output)
		floor7["session"].dispose()

	# ชั้น 10: ไม่บอกชื่อมิติผีก่อนสำรวจ · มิติ lantern ที่มีงานค้างปิดด้วย -d ไม่ได้
	var level10 := LevelMission.create(10, 1)
	_equal(["terminal"], Array(level10.panels))
	_check(bool(level10.room.get("hidden_dimensions", false)), "floor 10: the room hides dimension names until surveyed")
	var visible_before_survey: Array[String] = [level10.story]
	for beat in LevelDataLoader.load_data(10).get("intro_sequence", []):
		visible_before_survey.append(str(beat.get("text", "")))
	for objective in level10.objectives:
		for field in ["text", "short", "world"]:
			visible_before_survey.append(str(objective.get(field, "")))
		var hints: Array = objective.get("hints", [])
		for hint in hints.slice(0, 2):
			visible_before_survey.append(str(hint))
		for near_miss in objective.get("near_miss", []):
			visible_before_survey.append(str(near_miss.get("message", "")))
	for text in visible_before_survey:
		for ghost in ["phantom", "hollow"]:
			_check(not text.contains(ghost), "floor 10: '%s' names the hidden dimension %s" % [text, ghost])
	var floor10 := await _level_world(10, 1)
	if not floor10.is_empty():
		var mission10: LevelMission = floor10["mission"]
		await _level_cast(floor10, "git branch")
		var lantern := await _level_cast(floor10, "git branch -d lantern")
		_check(not lantern.success, "floor 10: -d refuses the lantern dimension with unmerged work")
		_check(not mission10.is_done("ghosts"), "floor 10: closing the lantern is not closing a ghost")
		_check(not mission10.mistake_message("git branch -d lantern").is_empty(), "floor 10: the lantern refusal is explained in world terms")
		await _level_cast(floor10, "git branch -d phantom")
		_check(not mission10.is_done("ghosts"), "floor 10: one ghost is still draining")
		await _level_cast(floor10, "git branch -d hollow")
		_check(mission10.is_done("ghosts"), "floor 10: both ghosts closed")
		floor10["session"].dispose()

	# ชั้น 11: จารึกกุญแจที่ main (ของไม่จารึกติดตัวข้ามมิติมา) ไม่นับ — ต้องจารึกในมิติ experiment
	var floor11 := await _level_world(11, 1)
	if not floor11.is_empty():
		var mission11: LevelMission = floor11["mission"]
		await _level_cast(floor11, "git switch experiment")
		await _level_cast(floor11, "git switch main")
		await _level_cast(floor11, "git add key-moon.txt")
		var inscribed := await _level_cast(floor11, "git commit -m \"กุญแจบน main\"")
		_check(inscribed.success, "floor 11: the key can be inscribed on main: " + inscribed.output)
		_check(mission11.is_done("cross") and not mission11.is_done("keep_key"), "floor 11: a key inscribed on main does not count")
		# เดินกลับเข้ามิติ experiment: กุญแจที่จารึกไว้ที่ main ไม่ได้ตามมา จึงยังไม่นับ
		await _level_cast(floor11, "git switch experiment")
		await _level_cast(floor11, "git status")
		_check(not mission11.is_done("keep_key"), "floor 11: walking back to experiment with the key left on main does not count")
		floor11["session"].dispose()
	# ปล่อยให้คลื่นกวาดกุญแจในมิติ experiment แล้วเดินต่อ = ไม่ใช่การจารึก
	var swept_key := await _play_level(11, 1, ["git switch experiment", "git status", "git status", "git status", "git status", "git switch main", "git switch -c trial"])
	_check(not swept_key["mission"].is_done("keep_key") and not swept_key["mission"].is_complete(), "floor 11: a key swept away by the wave is not inscribed")

	# §9.2: คำตอบที่ซ่อนไว้ (คำที่ต้องเอ่ย ชื่อมิติผี แกนไอน้ำ) ไม่โผล่ในเรื่องย่อหรือรายการเป้าหมายที่เห็นตั้งแต่เริ่มขั้น
	var hidden := {"12/1": ["ไอน้ำ"], "10/1": ["phantom", "hollow"]}
	for play in SOLUTIONS:
		for command: String in play[2]:
			if command.begins_with("say ") and not command.contains("{answer}"):
				var key := "%d/%d" % [play[0], play[1]]
				var words: Array = hidden.get(key, [])
				if not words.has(command.substr(4)):
					words.append(command.substr(4))
				hidden[key] = words
	for key: String in hidden:
		var parts := key.split("/")
		var shown := LevelMission.create(int(parts[0]), int(parts[1]))
		var texts: Array[String] = [shown.story]
		for objective in shown.objectives:
			texts.append(str(objective.get("text", "")))
			texts.append(str(objective.get("short", "")))
		for text in texts:
			for word in hidden[key]:
				_check(not text.to_lower().contains(str(word).to_lower()),
						"level %s: '%s' gives away the hidden answer '%s'" % [key, text, word])

	# ชั้น 12: แกนต้องเป็น ไอน้ำ ตามกฎในคำจารึกแรก และห้ามเหลือเส้นปะทะ · แก้ไฟล์ในแผงผ้าปูเวทแบบแก้ได้อย่างเดียว
	for step in [1, 2]:
		var level12 := LevelMission.create(12, step)
		_equal(LevelMission.FILES_MODE_EDIT_ONLY, level12.files_mode)
		_check(level12.shows_panel("files"), "floor 12 step %d: the magic cloth is where the core is edited" % step)
	# ทาง B: จารึกรอยปะทะไปก่อน (กับดัก) — ยังไม่จบ แต่แก้แกน วางขึ้นแท่น แล้วจารึกซ้ำก็จบได้โดยไม่ต้องเริ่มใหม่
	var markers := await _level_world(12, 1)
	if not markers.is_empty():
		var mission_b: LevelMission = markers["mission"]
		await _level_cast(markers, "git merge experiment")
		await _level_cast(markers, "git add altar-core.txt")
		_check(not mission_b.is_done("judge"), "floor 12: staging the clash markers is not a judgement")
		var sealed := await _level_cast(markers, "git commit -m \"หลอม\"")
		_check(sealed.success, "floor 12: git lets the marked file be committed: " + sealed.output)
		_check(not mission_b.is_done("seal") and not mission_b.is_complete(), "floor 12: a merge sealed with <<<<<<< does not clear")
		await _level_cast(markers, "write altar-core.txt แกนแท่นบูชา: ไอน้ำ")
		await _level_cast(markers, "git add altar-core.txt")
		_check(mission_b.is_done("judge") and not mission_b.is_complete(), "floor 12 path B: the fixed core is judged but not inscribed yet")
		await _level_cast(markers, "git commit -m \"หลอมมิติ\"")
		_check(mission_b.is_complete(), "floor 12 path B: re-staging and inscribing the steam core clears the floor")
		markers["session"].dispose()
	var wrong_core := await _level_world(12, 1)
	if not wrong_core.is_empty():
		await _level_cast(wrong_core, "git merge experiment")
		await _level_cast(wrong_core, "write altar-core.txt แกนแท่นบูชา: เปลวไฟ")
		await _level_cast(wrong_core, "git add altar-core.txt")
		_check(not wrong_core["mission"].is_done("judge"), "floor 12: fire alone breaks the core's rule")
		await _level_cast(wrong_core, "write altar-core.txt แกนแท่นบูชา: ไอน้ำ")
		await _level_cast(wrong_core, "git add altar-core.txt")
		_check(wrong_core["mission"].is_done("judge"), "floor 12: steam follows the rule in the first inscription")
		wrong_core["session"].dispose()
	# ทาง A: วางรอยปะทะขึ้นแท่น แก้ผ้าปูทีหลังโดยไม่วางซ้ำ แล้วจารึก — หน้าที่จารึกยังมีรอยปะทะ จึงยังไม่จบ
	# วางแกนที่แก้ขึ้นแท่นแล้วจารึกซ้ำ จึงจบ (ไม่ต้องกด ↺)
	var shortcut := await _level_world(12, 1)
	if not shortcut.is_empty():
		var mission_a: LevelMission = shortcut["mission"]
		await _level_cast(shortcut, "git merge experiment")
		await _level_cast(shortcut, "git add altar-core.txt")
		await _level_cast(shortcut, "write altar-core.txt แกนแท่นบูชา: ไอน้ำ")
		await _level_cast(shortcut, "git commit -m \"หลอม\"")
		await _level_cast(shortcut, "git status")
		_check(not mission_a.is_done("seal") and not mission_a.is_complete(), "floor 12 path A: a merge inscribed with the markers on the altar does not clear")
		await _level_cast(shortcut, "git add altar-core.txt")
		_check(not mission_a.is_complete(), "floor 12 path A: the fixed core on the altar is not inscribed yet")
		await _level_cast(shortcut, "git commit -m \"หลอมมิติ\"")
		_check(mission_a.is_complete(), "floor 12 path A: inscribing the steam core clears the floor")
		shortcut["session"].dispose()
	# ทางลัด: เริ่มพิธี ถอยกลับ แล้วไปจารึกแกนไอน้ำในมิติ experiment — main ไม่เคยถูกหลอม จึงไม่จบ
	var elsewhere := await _level_world(12, 1)
	if not elsewhere.is_empty():
		var mission_x: LevelMission = elsewhere["mission"]
		await _level_cast(elsewhere, "git merge experiment")
		await _level_cast(elsewhere, "git reset --hard")
		await _level_cast(elsewhere, "git switch experiment")
		await _level_cast(elsewhere, "write altar-core.txt แกนแท่นบูชา: ไอน้ำ")
		await _level_cast(elsewhere, "git add altar-core.txt")
		await _level_cast(elsewhere, "git commit -m \"exp\"")
		await _level_cast(elsewhere, "git status")
		_check(not mission_x.is_done("seal") and not mission_x.is_complete(), "floor 12: inscribing the steam core in experiment without merging into main does not clear")
		elsewhere["session"].dispose()
	var steam := await _play_level(12, 1, ["git merge experiment", "write altar-core.txt แกนแท่นบูชา: ไอน้ำ", "git add altar-core.txt", "git commit -m \"หลอมมิติ\""])
	_check(steam["mission"].is_complete() and steam["room"].hearts == 3,
			"floor 12: the intended merge clears with full hearts (hearts %d)" % steam["room"].hearts)
	# check resolved = นิเสธของ has_conflict: คัมภีร์มีอยู่และไม่มีไฟล์ใดค้างการปะทะ (UNMERGED ทั้งฝั่งแท่นหรือฝั่งผ้าปู)
	var resolved := {"check": "resolved"}
	var calm_files: Array[GitFileStatus] = [GitFileStatus.new("altar-core.txt", GitFileState.MODIFIED, GitFileState.MODIFIED)]
	var clash_index: Array[GitFileStatus] = [GitFileStatus.new("key-moon.txt", GitFileState.ADDED),
			GitFileStatus.new("altar-core.txt", GitFileState.UNMERGED, GitFileState.UNMERGED)]
	var clash_tree: Array[GitFileStatus] = [GitFileStatus.new("altar-core.txt", GitFileState.UNCHANGED, GitFileState.UNMERGED)]
	_check(not LevelMission.evaluate_state(resolved, GitRepositorySnapshot.new(false)), "resolved: no tome yet is not a resolved merge")
	_check(LevelMission.evaluate_state(resolved, GitRepositorySnapshot.new(true, "main")), "resolved: a clean tome has no clash")
	_check(LevelMission.evaluate_state(resolved, GitRepositorySnapshot.new(true, "main", calm_files)), "resolved: changed files are not a clash")
	_check(not LevelMission.evaluate_state(resolved, GitRepositorySnapshot.new(true, "main", clash_index)), "resolved: an unmerged file is a clash")
	_check(not LevelMission.evaluate_state(resolved, GitRepositorySnapshot.new(true, "main", clash_tree)), "resolved: an unmerged working tree is a clash")
	# ทาง C (F1): แก้แกนบนผ้าปูแล้วจารึกทุกสิ่งที่คัมภีร์รู้จักในคาถาเดียว (-am) — Git ปิดพิธีหลอมด้วยหน้าหลอมรวม
	# เป้าหมายตัดสินและจารึกต้องผ่านพร้อมกันในการกระทำนั้น ไม่ค้างรอการวางขึ้นแท่นที่ไม่มีวันเกิดขึ้นอีก
	var all_at_once := await _level_world(12, 1)
	if not all_at_once.is_empty():
		var mission_c: LevelMission = all_at_once["mission"]
		var session_c: GitGameSession = all_at_once["session"]
		# ก่อนหลอม: ไม่มีการปะทะ แต่แกนใน main คือน้ำแข็ง (ไม่ตรงกฎ) — judge ผ่านไม่ได้แม้ไม่นับลำดับเรื่อง
		var before_merge := await session_c.inspect()
		_check(LevelMission.evaluate_state(resolved, before_merge), "resolved: main before the merge has no clash")
		_check(not LevelMission.evaluate_state(mission_c.objective("judge"), before_merge, mission_c.file_reader),
				"floor 12: before the merge the core on main breaks the rule, so judge cannot pass")
		await _level_cast(all_at_once, "git merge experiment")
		_check(mission_c.is_done("ritual"), "floor 12 path C: the merge starts the clash")
		_check(not LevelMission.evaluate_state(resolved, await session_c.inspect()), "resolved: the clashing core is unmerged in a real merge")
		await _level_cast(all_at_once, "write altar-core.txt แกนแท่นบูชา: ไอน้ำ")
		await _level_cast(all_at_once, "git status")
		_check(not mission_c.is_done("judge"), "floor 12 path C: fixing the core on the cloth alone does not end the clash")
		var concluded := await _level_cast(all_at_once, "git commit -am \"หลอม\"")
		_check(concluded.success, "floor 12 path C: git concludes the merge with -am: " + concluded.output)
		var merged := await session_c.inspect()
		_check(LevelMission.evaluate_state({"check": "merge_commit"}, merged), "floor 12 path C: the inscription is a real merge page")
		_check(LevelMission.evaluate_state(resolved, merged), "resolved: the concluded merge has no clash left")
		_check(mission_c.is_done("judge") and mission_c.is_done("seal") and mission_c.is_complete(),
				"floor 12 path C: inscribing everything the tome knows with the steam core clears the floor (done %d)" % mission_c.done_count())
		session_c.dispose()
	# -am ทั้งที่แกนยังมีรอยปะทะ: Git ยอมจารึก แต่ไม่ใช่การตัดสิน — แก้แกนแล้วจารึกด้วย -am อีกครั้งก็จบ
	var marked_all := await _level_world(12, 1)
	if not marked_all.is_empty():
		var mission_m: LevelMission = marked_all["mission"]
		await _level_cast(marked_all, "git merge experiment")
		var rushed := await _level_cast(marked_all, "git commit -am \"หลอม\"")
		_check(rushed.success, "floor 12: git lets -am inscribe the marked core: " + rushed.output)
		_check(not mission_m.is_done("judge") and not mission_m.is_done("seal"), "floor 12: a merge inscribed with <<<<<<< by -am is neither judged nor sealed")
		await _level_cast(marked_all, "write altar-core.txt แกนแท่นบูชา: ไอน้ำ")
		await _level_cast(marked_all, "git commit -am \"หลอมมิติ\"")
		_check(mission_m.is_complete(), "floor 12: fixing the core and inscribing again with -am clears the floor")
		marked_all["session"].dispose()
	var steam_all := await _play_level(12, 1, ["git merge experiment", "write altar-core.txt แกนแท่นบูชา: ไอน้ำ", "git commit -am \"หลอม\""])
	_check(steam_all["mission"].is_complete() and steam_all["room"].hearts == 3,
			"floor 12 path C: concluding the merge with -am clears with full hearts (hearts %d)" % steam_all["room"].hearts)

	# ชั้น 13: สร้างคัมภีร์ว่างก่อนคัดลอก = clone ทับไม่ได้ (ต้องเริ่มขั้นใหม่) และคัมภีร์ว่างไม่รองรับคลื่น
	_equal(["terminal"], Array(LevelMission.create(13, 1).panels))
	var floor13 := await _level_world(13, 1)
	if not floor13.is_empty():
		var mission13: LevelMission = floor13["mission"]
		await _level_cast(floor13, "git init")
		_check(not mission13.mistake_message("git init").is_empty(), "floor 13: an empty tome is explained in world terms")
		var clone := await _level_cast(floor13, "git clone " + Level13Dialogue.URL)
		_check(not clone.success and not mission13.is_done("copy"), "floor 13: clone over a tome is refused")
		_contains(clone.output, "เริ่มขั้นนี้ใหม่")
		floor13["session"].dispose()
	var empty_tome := await _play_level(13, 1, ["git init", "git clone " + Level13Dialogue.URL, "git status"])
	_check(empty_tome["room"].hearts == 2, "floor 13: waves still hit an empty tome (hearts %d)" % empty_tome["room"].hearts)

	# ชั้น 14 ขั้น 1: ก่อนส่อง คัมภีร์ดูไม่ล้าหลัง · ส่องแล้วหน้าใหม่ยังไม่ลงผ้าปู · ตราผนึกอยู่ในคำจารึกของหน้าใหม่
	var floor14 := await _level_world(14, 1)
	if not floor14.is_empty():
		var mission14: LevelMission = floor14["mission"]
		var session14: GitGameSession = floor14["session"]
		var before := await _level_cast(floor14, "git status")
		_check(not before.output.contains("behind"), "floor 14: before fetch the tome does not know it is behind: " + before.output)
		_check(not mission14.is_done("peek"), "floor 14: nothing peeked yet")
		await _level_cast(floor14, "git fetch")
		_check(mission14.is_done("peek"), "floor 14: fetch peeks at the vault")
		var desk := session14.files.read_all_text("fragment-11.txt")
		_check(not desk.ok or desk.value == null, "floor 14: fetch leaves the magic cloth unchanged")
		_contains((await _level_cast(floor14, "git status")).output, "behind")
		_contains((await _level_cast(floor14, "git log --all --oneline")).output, "aster")
		session14.dispose()
	var pulled := await _play_level(14, 1, ["git pull", "say aster"])
	_check(pulled["room"].hearts == 2 and pulled["mission"].is_complete(),
			"floor 14: pulling before peeking costs one heart but the step still clears (hearts %d)" % pulled["room"].hearts)
	# §8 ข้อ 1: ทางที่ตั้งใจไม่เสียหัวใจ — และการส่อง/ดูเพิ่มก็ไม่เสีย เพราะขั้นนี้ไม่มีคลื่นของคัมภีร์ล้าหลัง
	var intended := await _play_level(14, 1, ["git fetch", "git log --all --oneline", "say aster"])
	_check(intended["room"].hearts == 3 and intended["mission"].is_complete(),
			"floor 14: fetch, log --all, say aster clears with no heart lost (hearts %d)" % intended["room"].hearts)
	var careful := await _play_level(14, 1, ["git status", "git fetch", "git status", "git log --oneline", "git log --all --oneline", "git status", "say aster"])
	_check(careful["room"].hearts == 3 and careful["mission"].is_complete(),
			"floor 14: peeking and looking around never hurts (hearts %d)" % careful["room"].hearts)
	_check(not bool(LevelMission.create(14, 1).room.get("sync_required", false)), "floor 14 step 1: no stale-tome rule while pull is forbidden")
	_equal(["fetch"], Array(SpellCatalog.taught_in(14, 1)))
	_equal(["pull"], Array(SpellCatalog.taught_in(14, 2)))

	# ชั้น 15 ขั้น 1: ส่งครั้งแรกโดยไม่มีสายเชื่อมถูกปฏิเสธ · ส่งโดยไม่ผูกเส้นทางยังไม่ผ่าน
	var floor15 := await _level_world(15, 1)
	if not floor15.is_empty():
		var first := await _level_cast(floor15, "git push -u origin main")
		_check(not first.success and not floor15["mission"].is_complete(), "floor 15: no origin yet, the gate refuses")
		floor15["session"].dispose()
	var unbound := await _play_level(15, 1, ["git remote add origin " + Level15Dialogue.URL, "git push origin main"])
	_check(not unbound["mission"].is_complete(), "floor 15: a push without binding the path does not clear step 1")
	# ชั้น 15 ขั้น 2: ปล่อยให้คลื่นกวาดเศษชิ้นที่ 12 ไม่ใช่การจารึก
	var idle15 := await _play_level(15, 2, ["git status", "git status", "git status", "git status", "git status", "git status"])
	_check(not idle15["mission"].is_done("inscribe") and not idle15["mission"].is_complete(), "floor 15 step 2: a fragment swept away by the wave is not inscribed")
	var gone15 := await _level_world(15, 2)
	if not gone15.is_empty():
		gone15["session"].files.delete("fragment-12.txt")
		await _level_cast(gone15, "git status")
		await _level_cast(gone15, "git status")
		_check(gone15["mission"].done_count() == 0 and not gone15["mission"].is_complete(), "floor 15 step 2: a deleted fragment is not inscribed")
		gone15["session"].dispose()



func _t_act1_closure() -> void:
	const ClearModal := preload("res://features/dialogue/level_clear_modal.gd")
	var closure := ClearModal.act_closure_text(15)
	_check(not closure.is_empty() and closure.contains("ภาค 1"), "floor 15 should close Act 1, got '%s'" % closure)
	_check(closure.contains("12/20") and closure.contains("เร็ว ๆ นี้"), "closure should count 12/20 fragments and tease Act 2: '%s'" % closure)
	_check(not closure.contains("git ") and not closure.contains("--"), closure)
	for level in [1, 14, 16, 24]:
		_equal("", ClearModal.act_closure_text(level))
	# การ์ด 16–24: ล็อกเพราะยังสร้างไม่เสร็จ ไม่ใช่เพราะยังไม่ผ่านด่านก่อนหน้า
	_equal(15, LevelSelectView.MAX_OPEN_STAGE_ID)
	for stg in LevelSelectView.TOWER_STAGES:
		var id := int(stg["id"])
		var message := LevelSelectView._locked_message(stg)
		if id <= LevelSelectView.MAX_OPEN_STAGE_ID:
			_check(not LevelSelectView.IN_DEVELOPMENT_STAGE_IDS.has(id), "Act 1 card %d must not be marked in development" % id)
			_equal("ยังไม่ปลดล็อก", LevelSelectView._locked_button_text(id))
			continue
		_check(LevelSelectView.IN_DEVELOPMENT_STAGE_IDS.has(id), "card %d should be in development" % id)
		_equal("เร็ว ๆ นี้", LevelSelectView._locked_button_text(id))
		_check(message.contains("เร็ว ๆ นี้"), "card %d lock text should say coming soon, got '%s'" % [id, message])
		_check(not message.contains("ต้องผ่านด่านก่อนหน้า"), "card %d lock text must not ask to clear the previous floor" % id)
		_check(not LevelSelectView._is_stage_unlocked(id), "card %d must stay locked" % id)
	# แท็บภาค 2–3: ภาคที่ยังสร้างไม่เสร็จบอก "เร็ว ๆ นี้" ไม่ใช่ให้ผ่านบทก่อนหน้า
	_check(not LevelSelectView._is_act_in_development(1), "Act 1 is playable")
	for act in [2, 3]:
		_check(LevelSelectView._is_act_in_development(act), "Act %d should be in development" % act)
		_equal(LevelSelectView.COMING_SOON_MESSAGE, LevelSelectView._act_locked_message(act))
	# หน้าสรุปชั้น 15: หัว "จบภาค 1" แผงปิดภาค ปุ่มกลับหน้าเลือกด่านปุ่มเดียว และไม่มีแถวเหรียญ / ชั้น 14 คงเดิม
	var previous := GameProgressManager.get_selected_level_number()
	for level in [15, 14]:
		GameProgressManager.set_selected_level_number(level)
		var modal: Control = load("res://features/dialogue/level_clear_modal.tscn").instantiate()
		root.add_child(modal)
		# รอให้ _celebrate ผ่าน await ไปก่อน จะได้ไม่ค้าง coroutine ตอน free
		await create_timer(0.5).timeout
		var column := modal.get_node("WindowPanel/VBoxMain/Margin/VBox")
		var next_label := modal.get_node("WindowPanel/VBoxMain/Margin/VBox/HBoxButtons/BtnNextLevel/VBoxContent/Label") as Label
		var panel := column.get_node_or_null("ActClosurePanel") as Control
		var window_title := (modal.get_node("WindowPanel/VBoxMain/TitleBar/TitleLabel") as Label).text
		var select_icon := (modal.get_node("WindowPanel/VBoxMain/Margin/VBox/HBoxButtons/BtnLevelSelect/VBoxContent/Icon") as TextureRect).texture
		var next_icon := (modal.get_node("WindowPanel/VBoxMain/Margin/VBox/HBoxButtons/BtnNextLevel/VBoxContent/Icon") as TextureRect).texture
		var visible_buttons: Array[String] = []
		var to_level_select := 0
		for button in column.get_node("HBoxButtons").get_children():
			if button is Button and (button as Button).visible:
				var text := (button.get_node("VBoxContent/Label") as Label).text
				visible_buttons.append(text)
				if text.contains("หน้าเลือกด่าน"):
					to_level_select += 1
		_equal(1, to_level_select)
		for label in modal.find_children("*", "Label", true, false):
			_check(not (label as Label).text.contains("เหรียญ"), "no coin system yet (P8), got '%s'" % (label as Label).text)
		if level == 15:
			if _check(panel != null, "floor 15 should show the Act 1 closure panel"):
				_equal(column.get_node("HBoxButtons").get_index() - 1, panel.get_index())
				var title := panel.find_child("Title", true, false) as Label
				_equal("จบภาค 1 — หอคอยเวทมนตร์", title.text if title else "")
			_equal("กลับหน้าเลือกด่าน", next_label.text)
			_equal("จบภาค 1", window_title)
			_equal(["เล่นอีกครั้ง", "กลับหน้าเลือกด่าน"] as Array[String], visible_buttons)
			_check(next_icon == select_icon, "the back-to-level-select button should use the level-select icon")
			var window := modal.get_node("WindowPanel") as Control
			_check(window.size.y <= 1080.0, "floor 15 summary should fit a 1080p screen, got %s" % window.size)
		else:
			_check(panel == null, "floor 14 must not show the Act 1 closure panel")
			_equal("ด่านต่อไป", next_label.text)
			_equal("ผ่านด่านสำเร็จ", window_title)
			_equal(["เล่นอีกครั้ง", "กลับไปหน้าเลือกด่าน", "ด่านต่อไป"] as Array[String], visible_buttons)
			_check(next_icon != select_icon, "floor 14's next button keeps its own icon")
		modal.free()
	GameProgressManager.set_selected_level_number(previous)


## R7: ของที่ถูกผนึก (room "sealed") — ห้องยังแสดงแผ่นนั้น แต่ทุกทางอ่าน (คลิกในห้อง, ทางอ่านของ SandboxGameView,
## แผงผ้าปูเวท) ไม่เปิดเนื้อหา ส่วนแผ่นที่ไม่ถูกผนึกยังอ่านได้ตามปกติ
func _t_room_sealed_items() -> void:
	const SECRET := "นามแท้: ignis\n"
	const FRAGMENT := "จงสังเกตทุกรอยที่เปลี่ยนไป\nอักขระกุญแจ: lumina\n"
	_check(not RoomGame.from_config({}).is_sealed("true-name.txt"), "no sealed key = every scroll is readable")
	var room := RoomGame.from_config({"hearts": 3, "sealed": ["true-name.txt"],
			"items": {"fragment-4.txt": {"kind": "fragment", "name": "เศษคัมภีร์ชิ้นที่ 4"}}})
	_check(room.is_sealed("true-name.txt"), "a path in sealed is sealed")
	_check(not room.is_sealed("fragment-4.txt"), "a path outside sealed stays readable")
	_check(not RoomGame.SEALED_TEXT.contains("git ") and not RoomGame.SEALED_TEXT.contains("--"),
			"the sealed message speaks the world's language: %s" % RoomGame.SEALED_TEXT)

	# ห้องยังแสดงแผ่นที่ถูกผนึกบนแท่นเตรียม (รู้ว่ามีบางอย่างแอบขึ้นแท่น) โดยไม่มีอักขระของจริงหลุดออกมา
	var session := await _fresh_session("room-sealed")
	if not _check(session != null, "session should start"):
		return
	await session.execute("git config --global user.name \"Vel\"")
	await session.execute("git config --global user.email \"vel@magic-tower.local\"")
	await _run_git("git init", session)
	await _commit_file(session, "fragment-4.txt", FRAGMENT, "fragment 4")
	_write("true-name.txt", SECRET, session)
	await _run_git("git add true-name.txt", session)
	var paths: Array[String] = ["fragment-4.txt", "true-name.txt"]
	var listed := room.describe(await session.inspect(), paths)
	session.dispose()
	var described := {}
	for item in listed:
		described[item["path"]] = item
	if not _check(described.has("true-name.txt") and described.has("fragment-4.txt"), "both scrolls are listed: %s" % [described.keys()]):
		return
	_equal(RoomGame.STATE_ALTAR, described["true-name.txt"]["state"])
	_check(bool(described["true-name.txt"]["sealed"]), "the sealed scroll is marked sealed")
	_check(not bool(described["fragment-4.txt"]["sealed"]), "the fragment is not marked sealed")
	_check(not str(described["true-name.txt"]).contains("ignis"), "the room description never carries sealed text")

	# คลิกในห้อง: แผ่นที่ถูกผนึกไม่ส่งคำขออ่าน (โลกไม่เดิน) และห้องบอกว่าต้องเทียบรอย · แผ่นอื่นส่งคำขออ่านตามปกติ
	var room_view := RoomView.new()
	root.add_child(room_view)
	room_view.update_room(room, listed, "main")
	var pressed: Array[String] = []
	room_view.item_pressed.connect(func(path: String) -> void: pressed.append(path))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	for path in paths:
		var row: Control = room_view._rows.get(path, null)
		if _check(row != null, "the room draws a row for %s" % path):
			row.gui_input.emit(click)
	_equal(["fragment-4.txt"] as Array[String], pressed)
	_equal(RoomGame.SEALED_TEXT, room_view._event_label.text)
	var sealed_row: Control = room_view._rows.get("true-name.txt", null)
	if sealed_row != null:
		_equal(RoomGame.SEALED_TEXT, sealed_row.tooltip_text)
		var shown: Array[String] = []
		for label in sealed_row.find_children("*", "Label", true, false):
			shown.append((label as Label).text)
		_check(" ".join(shown).contains("true-name.txt"), "the sealed row still names the scroll: %s" % [shown])
		_check(not " ".join(shown).contains("ignis"), "the sealed row never shows its text")

	# ทางอ่านของ SandboxGameView ปฏิเสธแผ่นที่ถูกผนึกเองด้วย (กันไว้อีกชั้น) — แผ่นอื่นยังเปิดอ่านได้
	var service := MockGitSandboxService.new()
	service.write_file("fragment-4.txt", FRAGMENT)
	service.write_file("true-name.txt", SECRET)
	var terminal := (load("res://features/sandbox/terminal_panel.tscn") as PackedScene).instantiate() as TerminalPanel
	root.add_child(terminal)
	var files := (load("res://features/sandbox/files_panel.tscn") as PackedScene).instantiate() as FilesPanel
	root.add_child(files)
	var reader := ScrollReaderView.new()
	root.add_child(reader)
	var view := SandboxGameView.new()
	view.set_sandbox_service(service)
	view._terminal_panel = terminal
	view._files_panel = files
	view._scroll_reader = reader
	view._room = room
	view._room_view = room_view
	view._is_initialized = true
	room_view._event_label.text = ""
	await view._read_scroll_action("true-name.txt")
	_check(not reader.visible, "a sealed scroll never opens in the reader")
	_check(not "\n".join(reader._pages).contains("ignis"), "the reader never receives sealed text")
	_equal(RoomGame.SEALED_TEXT, room_view._event_label.text)
	_check(not terminal.is_executing(), "refusing a sealed scroll does not lock the casting circle")
	await view._read_scroll_action("fragment-4.txt")
	_check(reader.visible, "an unsealed scroll still opens")
	_contains("\n".join(reader._pages), "lumina")
	view._on_open_file_requested("true-name.txt")
	_check(not files._editor.text.contains("ignis"), "the files panel never opens a sealed scroll")
	view._on_open_file_requested("fragment-4.txt")
	_contains(files._editor.text, "lumina")
	view.free()
	reader.queue_free()
	files.queue_free()
	terminal.queue_free()
	room_view.queue_free()
