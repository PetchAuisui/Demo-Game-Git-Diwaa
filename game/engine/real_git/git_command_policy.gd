class_name GitCommandPolicy
extends RefCounted
## ตรวจคำสั่ง git ของผู้เล่นก่อนรันจริง: อนุญาตเฉพาะคำสั่งและ option ที่เกมเปิดไว้

const ALLOWED_COMMANDS: Array[String] = [
	"init", "status", "add", "commit", "log", "diff", "restore", "reset",
	"branch", "switch", "merge", "clone", "remote", "fetch", "pull", "push",
]

## ข้อความปฏิเสธภาษาโลกเวท (plan §4.2.1, §4.6) — ข้อผิดพลาดจริงจาก Git ไม่ผ่านตรงนี้ จึงคงเดิม
const CHECKOUT_REJECTION := "คาถาเก่า checkout ถูกแยกเป็นประตูมิติ (switch) กับฟื้นคืน (restore) แล้ว"
const NOT_TAUGHT_REJECTION := "คาถา %s ไม่อยู่ในตำราของหอคอยนี้ — ใช้ได้เฉพาะคาถาที่เรียนมาแล้ว"
## fetch/pull/push ชี้ไปที่อยู่ในเครื่อง (path) แทนชื่อสายเชื่อมที่ผูกไว้
const REMOTE_PATH_REJECTION := "ส่ง/ดึงได้เฉพาะผ่านสายเชื่อมที่ผูกไว้ (เช่น origin) ไม่ใช่ที่อยู่ในเครื่อง"
## push --force / pull --rebase ยังไม่ได้สอน (plan §4.6)
const FORCE_REJECTION := "คาถาบังคับส่ง/ดึงแบบเรียงใหม่ยังไม่ได้สอนในหอคอยนี้"
## ป้าย "↺ เริ่มขั้นนี้ใหม่" ต้องตรงกับปุ่มในแผงภารกิจ
const CLONE_NOT_EMPTY_REJECTION := "ห้องนี้มีคัมภีร์อยู่แล้ว คัดลอกคัมภีร์จากคลังทับลงไปไม่ได้ — กด ↺ เริ่มขั้นนี้ใหม่ แล้วคัดลอกก่อนสร้างคัมภีร์เอง"
const FETCH_USAGE := "รูปแบบคาถา: git fetch หรือ git fetch <สายเชื่อม>"
const PULL_USAGE := "รูปแบบคาถา: git pull หรือ git pull <สายเชื่อม> <มิติ>"
const PUSH_USAGE := "รูปแบบคาถา: git push, git push <สายเชื่อม> <มิติ> หรือ git push -u <สายเชื่อม> <มิติ>"

var _sandbox: GitSandbox
var _remotes: RemoteRegistry


func _init(sandbox: GitSandbox, remotes: RemoteRegistry) -> void:
	_sandbox = sandbox
	_remotes = remotes


## คืนข้อความข้อผิดพลาด หรือ "" เมื่อคำสั่งใช้ได้
func validate(arguments: Array[String]) -> String:
	if arguments.is_empty():
		return "Missing Git command."
	if arguments.size() == 1 and (arguments[0] == "--version" or arguments[0] == "version"):
		return ""
	if arguments[0] == "config":
		return _validate_config(arguments)
	if not ALLOWED_COMMANDS.has(arguments[0]):
		return _not_taught_message(arguments[0])

	for argument in arguments:
		if _is_process_escape_option(argument):
			return "Changing Git's executable, config, hooks, or working directory is not allowed."

	match arguments[0]:
		"init":
			return "" if arguments.size() == 1 else "Use: git init"
		"status":
			return "" if arguments.size() == 1 else "Use: git status"
		"add":
			return _validate_path_command(arguments, ["-A", "--all"])
		"commit":
			return _validate_commit(arguments)
		"log":
			return _validate_log(arguments)
		"diff":
			return _validate_diff(arguments)
		"restore":
			return _validate_path_command(arguments, ["--staged"])
		"reset":
			return _validate_reset(arguments)
		"branch":
			return _validate_branch(arguments)
		"switch":
			return _validate_switch(arguments)
		"merge":
			return _validate_merge(arguments)
		"clone":
			return _validate_clone(arguments)
		"remote":
			return _validate_remote(arguments)
		"fetch":
			return _validate_fetch(arguments)
		"pull":
			return _validate_pull(arguments)
		"push":
			return _validate_push(arguments)
	return "Unsupported command."


## ข้อความปฏิเสธคาถาที่เกมไม่สอน (stash, rebase, cherry-pick, revert, tag, checkout ฯลฯ)
static func _not_taught_message(command: String) -> String:
	if command == "checkout":
		return CHECKOUT_REJECTION
	return NOT_TAUGHT_REJECTION % command


static func _validate_config(arguments: Array[String]) -> String:
	if arguments.size() < 3 or arguments.size() > 4 or arguments[1] != "--global":
		return "Only sandboxed global user.name and user.email settings are allowed."
	if arguments[2] == "user.name" or arguments[2] == "user.email":
		return ""
	return "Only user.name and user.email may be configured."


static func _validate_commit(arguments: Array[String]) -> String:
	var index := 1
	while index < arguments.size():
		if arguments[index] == "-a" or arguments[index] == "--amend" or arguments[index] == "--no-edit":
			index += 1
			continue
		# -am "ข้อความ" เป็นรูปแบบย่อที่ใช้กันทั่วไป (= -a -m)
		if (arguments[index] == "-m" or arguments[index] == "-am") and index + 1 < arguments.size() \
				and not arguments[index + 1].strip_edges().is_empty():
			index += 2
			continue
		return "Git-Diwaa supports commit with -a, -m, -am, --amend and --no-edit only."
	return ""


static func _validate_log(arguments: Array[String]) -> String:
	var index := 1
	while index < arguments.size():
		var value := arguments[index]
		if value == "--oneline" or value == "--graph" or value == "--all" or value == "--decorate":
			index += 1
			continue
		if value == "-n" and index + 1 < arguments.size() \
				and arguments[index + 1].is_valid_int() and arguments[index + 1].to_int() > 0:
			index += 2
			continue
		if value.begins_with("-n") and value.substr(2).is_valid_int() and value.substr(2).to_int() > 0:
			index += 1
			continue
		return "Git-Diwaa supports log with --oneline, --graph, --all, --decorate and -n only."
	return ""


static func _validate_diff(arguments: Array[String]) -> String:
	for index in range(1, arguments.size()):
		if arguments[index] != "--staged" and arguments[index] != "HEAD":
			return "Use: git diff [--staged] or git diff HEAD"
	return ""


static func _validate_reset(arguments: Array[String]) -> String:
	if arguments.size() > 3:
		return "Use one reset mode and one revision."
	for index in range(1, arguments.size()):
		var value := arguments[index]
		if value.begins_with("-") and value != "--soft" and value != "--mixed" and value != "--hard":
			return "Reset mode must be --soft, --mixed or --hard."
	for index in range(1, arguments.size()):
		var value := arguments[index]
		if not value.begins_with("-") and not _is_safe_revision(value):
			return "Invalid reset revision."
	return ""


static func _validate_branch(arguments: Array[String]) -> String:
	if arguments.size() == 1:
		return ""
	if arguments.size() == 2 and (arguments[1] == "-a" or arguments[1] == "--all"):
		return ""
	if arguments.size() == 2 and _is_safe_ref(arguments[1]):
		return ""
	if arguments.size() == 3 and arguments[1] == "-d" and _is_safe_ref(arguments[2]):
		return ""
	return "Use: git branch, git branch --all, git branch <name>, or git branch -d <name>."


static func _validate_switch(arguments: Array[String]) -> String:
	if arguments.size() == 2 and _is_safe_ref(arguments[1]):
		return ""
	if arguments.size() == 3 and arguments[1] == "-c" and _is_safe_ref(arguments[2]):
		return ""
	return "Use: git switch <branch> or git switch -c <branch>."


static func _validate_merge(arguments: Array[String]) -> String:
	if arguments.size() == 2 and (arguments[1] == "--abort" or _is_safe_ref(arguments[1])):
		return ""
	if arguments.size() == 3 and arguments[1] == "--no-ff" and _is_safe_ref(arguments[2]):
		return ""
	return "Use: git merge <branch>, git merge --no-ff <branch>, or git merge --abort."


func _validate_clone(arguments: Array[String]) -> String:
	if arguments.size() != 2:
		return "Use: git clone <game-remote-url>."
	if FsUtil.dir_has_entries(_sandbox.player_repository_path):
		return CLONE_NOT_EMPTY_REJECTION
	return _validate_remote_url(arguments[1])


func _validate_remote(arguments: Array[String]) -> String:
	if arguments.size() == 2 and arguments[1] == "-v":
		return ""
	if arguments.size() == 4 and arguments[1] == "add" and _is_safe_ref(arguments[2]):
		return _validate_remote_url(arguments[3])
	if arguments.size() == 4 and arguments[1] == "set-url" and _is_safe_ref(arguments[2]):
		return _validate_remote_url(arguments[3])
	if arguments.size() == 3 and arguments[1] == "remove" and _is_safe_ref(arguments[2]):
		return ""
	return "Git-Diwaa supports remote -v, add, set-url and remove."


func _validate_fetch(arguments: Array[String]) -> String:
	return _validate_transfer(arguments, [], 1, FETCH_USAGE)


func _validate_pull(arguments: Array[String]) -> String:
	for index in range(1, arguments.size()):
		var value := arguments[index]
		if value == "--rebase" or value == "-r" or value.begins_with("--rebase="):
			return FORCE_REJECTION
	return _validate_transfer(arguments, [], 2, PULL_USAGE)


func _validate_push(arguments: Array[String]) -> String:
	for index in range(1, arguments.size()):
		var value := arguments[index]
		if value == "-f" or value == "--force" or value.begins_with("--force-with-lease"):
			return FORCE_REJECTION
	return _validate_transfer(arguments, ["-u", "--set-upstream"], 2, PUSH_USAGE)


## fetch/pull/push: ตัด option ที่อนุญาตออกแล้ว เหลือได้ไม่เกิน max_positional ตัว (ชื่อสายเชื่อม แล้วตามด้วยมิติ)
## สายเชื่อมต้องเป็นชื่อ ไม่ใช่ path และมิติต้องไม่ชี้ไปที่อยู่ในเครื่อง
func _validate_transfer(arguments: Array[String], allowed_options: Array[String], max_positional: int,
		usage: String) -> String:
	var remaining := _without(arguments, allowed_options)
	if remaining.size() > max_positional or remaining.any(func(value: String) -> bool: return value.begins_with("-")):
		return usage
	if not remaining.is_empty() and (not _is_remote_name(remaining[0]) or _names_local_entry(remaining[0])):
		return REMOTE_PATH_REJECTION
	for index in range(1, remaining.size()):
		if _looks_like_local_path(remaining[index]):
			return REMOTE_PATH_REJECTION
	if not remaining.all(_is_safe_ref):
		return usage
	return ""


## ชื่อสายเชื่อม: ^[A-Za-z0-9][A-Za-z0-9._-]*$ (ไม่มี / \ หรือ : จึงเป็น path หรือ URL ไม่ได้)
static func _is_remote_name(value: String) -> bool:
	if value.is_empty() or value == "." or value == ".." or not _is_ascii_alphanumeric(value[0]):
		return false
	for index in value.length():
		var character := value[index]
		if not _is_ascii_alphanumeric(character) and not "._-".contains(character):
			return false
	return true


## ชื่อที่ไม่ได้ผูกเป็นสายเชื่อม Git จะตีความเป็น path ข้าง ๆ คัมภีร์ (<ชื่อ> หรือ <ชื่อ>.git)
## ถ้ามีของชื่อนั้นอยู่ในห้อง อาจเป็นคลังปลอมที่ผู้เล่นเขียนขึ้นเอง จึงไม่ยอม
func _names_local_entry(remote_name: String) -> bool:
	for candidate in [remote_name, remote_name + ".git"]:
		var path := _sandbox.player_repository_path.path_join(candidate)
		if FsUtil.dir_exists(path) or FsUtil.file_exists(path):
			return true
	return false


## มิติ (refspec) ที่หน้าตาเป็นที่อยู่ในเครื่อง: ขึ้นต้นด้วย / \ ~, มี .. หรือ :, หรือเป็นรูปไดรฟ์ C:
static func _looks_like_local_path(value: String) -> bool:
	if value.begins_with("/") or value.begins_with("\\") or value.begins_with("~"):
		return true
	return value.contains("..") or value.contains(":")


## อาร์กิวเมนต์หลังชื่อคำสั่ง ตัด option ที่ระบุออก
static func _without(arguments: Array[String], removed: Array[String]) -> Array[String]:
	var remaining: Array[String] = []
	for index in range(1, arguments.size()):
		if not removed.has(arguments[index]):
			remaining.append(arguments[index])
	return remaining


static func _validate_path_command(arguments: Array[String], allowed_options: Array[String]) -> String:
	if arguments.size() < 2:
		return "git %s requires a file path." % arguments[0]
	for index in range(1, arguments.size()):
		var value := arguments[index]
		if value.begins_with("-") and not allowed_options.has(value):
			return "Option '%s' is not enabled." % value
		if not value.begins_with("-") and value != "." and not _is_safe_relative_path(value):
			return "File path escapes the repository or targets Git metadata."
	return ""


func _validate_remote_url(url: String) -> String:
	for remote in _remotes.retired:
		if url == remote.alias_url:
			return ""
	for remote in _remotes.remotes:
		if url == remote.alias_url:
			return ""
		if FsUtil.is_rooted(url) and FsUtil.same_path(FsUtil.full_path(url), FsUtil.full_path(remote.bare_repository_path)):
			return ""

	if _remotes.remotes.is_empty():
		return "No remotes are registered for this Git-Diwaa session yet. Create a repository from the Magic Vault page first."

	var aliases: Array[String] = []
	for remote in _remotes.remotes:
		aliases.append(remote.alias_url)
	return "Only the remotes registered for this Git-Diwaa session are allowed: " + ", ".join(aliases)


static func _is_process_escape_option(value: String) -> bool:
	return value == "-C" or value == "--exec-path" or value == "--git-dir" or value == "--work-tree" \
			or value == "--config-env" \
			or value.begins_with("--exec-path=") or value.begins_with("--git-dir=") \
			or value.begins_with("--work-tree=") or value.begins_with("--config-env=") \
			or value.begins_with("--upload-pack=") or value.begins_with("--receive-pack=")


static func _path_segments(value: String) -> PackedStringArray:
	var segments: PackedStringArray = []
	for part in value.replace("\\", "/").split("/", false):
		segments.append(part)
	return segments


static func _is_safe_relative_path(value: String) -> bool:
	if FsUtil.is_rooted(value):
		return false
	for segment in _path_segments(value):
		if segment == ".." or segment.to_lower() == ".git":
			return false
	return true


static func _is_ascii_alphanumeric(character: String) -> bool:
	var code := character.unicode_at(0)
	return (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122)


static func _is_safe_revision(value: String) -> bool:
	if value.strip_edges().is_empty() or value.begins_with("-"):
		return false
	for index in value.length():
		var character := value[index]
		if not _is_ascii_alphanumeric(character) and not "-_/.~^".contains(character):
			return false
	return true


static func _is_safe_ref(value: String) -> bool:
	if value.strip_edges().is_empty() or value.begins_with("-") or value.contains("..") or value.ends_with("."):
		return false
	for index in value.length():
		var character := value[index]
		if not _is_ascii_alphanumeric(character) and not "-_/.".contains(character):
			return false
	return true
