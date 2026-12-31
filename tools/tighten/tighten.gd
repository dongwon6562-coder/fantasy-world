extends SceneTree
## 다 만든 게임 데이터(.pck)를 더 촘촘히 담는다. 내용은 한 글자도 바뀌지 않는다.
## 쓰는 법: godot --headless --path tools/tighten -s tighten.gd -- <파일.pck의 절대 경로>
##
## Godot은 모형을 4KB씩 끊어 빠르게 압축한다. 여기서는 256KB씩 끊어 가장 세게 다시 압축한다.
## 읽는 쪽은 파일에 적힌 크기를 따르므로 게임은 고칠 것이 없다. 압축되지 않은 목소리도 압축해 담고,
## 내용이 똑같은 파일은 한 벌만 남긴다.

const BLOCK := 256 * 1024
const ALIGN := 32
const ENCRYPTED := 1

var _jobs: Array[Dictionary] = []


func _init() -> void:
	var path := OS.get_cmdline_user_args()[0]
	var error := _tighten(path)
	if error != "":
		printerr("묶음을 줄이지 못했습니다: ", error)
	quit(0 if error == "" else 1)


func _tighten(path: String) -> String:
	var from := FileAccess.open(path, FileAccess.READ)
	if from == null:
		return "열 수 없음"
	if from.get_32() != 0x43504447:
		return "pck가 아님"
	var version := from.get_32()
	from.seek(20)
	var flags := from.get_32()
	var base := from.get_64()
	var list_at := from.get_64()
	if version not in [3, 4] or flags & ENCRYPTED or base > list_at:
		return "모르는 모양의 pck (%d판, %d)" % [version, flags]
	var head := base
	from.seek(list_at)
	for i in from.get_32():
		var name := from.get_buffer(from.get_32())
		var one := {name = name, at = base + from.get_64(), size = from.get_64(), md5 = from.get_buffer(16), flags = from.get_32()}
		if one.flags & ENCRYPTED:
			return "잠긴 파일이 있음"
		_jobs.append(one)
	from.seek(0)
	var top := from.get_buffer(head)

	var to := FileAccess.open(path + ".new", FileAccess.WRITE)
	to.store_buffer(top)
	var kept := {}
	var before := 0
	var group := maxi(OS.get_processor_count() * 4, 8)
	for start in range(0, _jobs.size(), group):
		var part := _jobs.slice(start, start + group)
		for one in part:
			from.seek(one.at)
			one.data = from.get_buffer(one.size)
			before += one.size
			if one.name.get_string_from_utf8().ends_with(".oggvorbisstr"):
				_press_sound(one)
		var task := WorkerThreadPool.add_group_task(func(i: int) -> void: _press(part[i]), part.size())
		WorkerThreadPool.wait_for_group_task_completion(task)
		for one in part:
			if one.has("bad"):
				return "다시 풀었을 때 달라짐: " + one.name.get_string_from_utf8()
			var key: PackedByteArray = one.md5
			if not kept.has(key) or one.data.is_empty():
				while to.get_position() % ALIGN:
					to.store_8(0)
				kept[key] = to.get_position() - base
				to.store_buffer(one.data)
			one.at = kept[key]
			one.size = one.data.size()
			one.erase("data")
	while to.get_position() % ALIGN:
		to.store_8(0)
	var new_list := to.get_position()
	to.store_32(_jobs.size())
	for one in _jobs:
		to.store_32(one.name.size())
		to.store_buffer(one.name)
		to.store_64(one.at)
		to.store_64(one.size)
		to.store_buffer(one.md5)
		to.store_32(one.flags)
	to.seek(32)
	to.store_64(new_list)
	var failed := to.get_error()
	to.close()
	from.close()
	if failed != OK:
		return "쓰지 못함(%d)" % failed
	DirAccess.remove_absolute(path)
	if DirAccess.rename_absolute(path + ".new", path) != OK:
		return "이름을 바꾸지 못함"
	print("게임 데이터를 다시 담음: %.1f -> %.1f MiB, 파일 %d개 (같은 내용 %d개)" % [before / 1048576.0, FileAccess.get_size(path) / 1048576.0, _jobs.size(), _jobs.size() - kept.size()])
	return ""


func _press(one: Dictionary) -> void:
	var data: PackedByteArray = one.data
	if data.size() < 64:
		return
	var kind := data.slice(0, 4).get_string_from_ascii()
	var plain := data
	if kind == "RSCC":
		plain = _open(data)
	else:
		return
	var tight := _close(plain)
	if tight.size() >= data.size() * 0.99:
		return
	if _open(tight) != plain:
		one.bad = true
		return
	_keep(one, tight)


## 소리는 압축하지 않고 담겨 있다. 안에 적힌 자리들이 어긋나지 않게, 엔진이 읽어서 압축해 다시 적게 한다
func _press_sound(one: Dictionary) -> void:
	var data: PackedByteArray = one.data
	if data.slice(0, 4).get_string_from_ascii() != "RSRC":
		return
	var file := FileAccess.open("user://in.res", FileAccess.WRITE)
	file.store_buffer(data)
	file.close()
	var sound := ResourceLoader.load("user://in.res", "", ResourceLoader.CACHE_MODE_IGNORE) as AudioStreamOggVorbis
	if sound == null or ResourceSaver.save(sound, "user://out.res", ResourceSaver.FLAG_COMPRESS) != OK:
		one.bad = true
		return
	var again := ResourceLoader.load("user://out.res", "", ResourceLoader.CACHE_MODE_IGNORE) as AudioStreamOggVorbis
	if again == null or _notes(again) != _notes(sound):
		one.bad = true
		return
	_keep(one, FileAccess.get_file_as_bytes("user://out.res"))


func _notes(sound: AudioStreamOggVorbis) -> Array:
	var lines := sound.packet_sequence
	return [lines.packet_data, lines.granule_positions, lines.sampling_rate, sound.loop, sound.loop_offset, sound.bpm, sound.beat_count, sound.bar_beats]


func _keep(one: Dictionary, data: PackedByteArray) -> void:
	if data.size() >= one.data.size():
		return
	one.data = data
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_MD5)
	hash.update(data)
	one.md5 = hash.finish()


## 압축된 파일을 푼다. 짜임은 엔진의 FileAccessCompressed와 같다.
func _open(data: PackedByteArray) -> PackedByteArray:
	var mode := data.decode_u32(4)
	var block := data.decode_u32(8)
	var total := data.decode_u32(12)
	var count := total / block + 1
	var at := 16 + count * 4
	var out := PackedByteArray()
	for i in count:
		var size := data.decode_u32(16 + i * 4)
		var want := block if i < count - 1 else total % block
		if want > 0:
			out.append_array(data.slice(at, at + size).decompress(want, mode))
		at += size
	return out


func _close(plain: PackedByteArray) -> PackedByteArray:
	var count := plain.size() / BLOCK + 1
	var head := PackedByteArray()
	head.resize(16 + count * 4)
	for i in 4:
		head[i] = "RSCC".unicode_at(i)
	head.encode_u32(4, FileAccess.COMPRESSION_ZSTD)
	head.encode_u32(8, BLOCK)
	head.encode_u32(12, plain.size())
	var body := PackedByteArray()
	for i in count:
		var piece := plain.slice(i * BLOCK, mini((i + 1) * BLOCK, plain.size()))
		var small := piece.compress(FileAccess.COMPRESSION_ZSTD) if piece.size() > 0 else PackedByteArray()
		head.encode_u32(16 + i * 4, small.size())
		body.append_array(small)
	head.append_array(body)
	head.append_array("RSCC".to_ascii_buffer())
	return head
