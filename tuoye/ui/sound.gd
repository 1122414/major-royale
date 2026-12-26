extends Node
## 顺序与 Journey.WORLDS 一致。按原始循环版的整体响度（LUFS）补偿地图之间的音量差。
const MUSIC := [
	["chinatown","Chinatown",-7.8],
	["ohayashi2","Ohayashi2A",-12.4],
	["wuxia","Wuxia",-7.1],
	["shenxian","Shenxian",-7.1],
	["amenoshita2","Amenoshita2",-8.8],
	["ametsuchi","Ametsuchi",-8.9],
]
const FADE_SECONDS := 1.15
const RETRY_WAIT_MS := [4000,16000,60000]
var world := -1
var playing_world := -1
var requests := {}
var retries := {}
var downloaded := {}
var current := 0
var blend := 1.0
var volume := -22.5
var tracks: Array[AudioStreamPlayer] = []
var pool: Array[AudioStreamPlayer] = []
var samples := {}
var damp := 0.0
var music_on := true
var enabled := true
var pool_index := 0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	for bus in ["Music","Effects"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter := AudioEffectLimiter.new()
		limiter.ceiling_db = -1.0
		AudioServer.add_bus_effect(0,limiter)
	for i in 2:
		var player := _player("Music")
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		player.volume_db = -60.0
		tracks.append(player)
	for i in 10: pool.append(_player("Effects"))


func _player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.bus = bus
	return player


func mix(options: Dictionary, battle: bool, next_world: int) -> void:
	enabled = options.sound
	if music_on and not options.music: _cancel_requests()
	music_on = options.music
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Effects"),not enabled)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"),not music_on)
	volume = -20.5 if battle else -22.5
	world = next_world
	if playing_world == world: return
	var path := "res://music/%s.ogg" % MUSIC[world][0]
	if ResourceLoader.exists(path):
		_switch_to(world,load(path) as AudioStreamOggVorbis)
	elif world in downloaded:
		_switch_to(world,downloaded[world])
	else:
		prepare(world)


# 网页首包只含两首首幕曲。到达首领时预取下一幕的两条航线，静音时不请求。
func prepare(index: int) -> void:
	if not OS.has_feature("web") or not music_on or index<2 or index>=MUSIC.size(): return
	if index in requests or index in downloaded: return
	if index in retries and Time.get_ticks_msec()<retries[index].at: return
	var music = JavaScriptBridge.get_interface("window").tuoyeMusic
	if music == null: return
	# 在下载完成或取消前持有回调。浏览器负责实际中止连接和过滤迟到的结果。
	requests[index] = JavaScriptBridge.create_callback(_web_music.bind(index))
	music.load(MUSIC[index][0],requests[index])


func _web_music(args: Array, index: int) -> void:
	_received(index,JavaScriptBridge.js_buffer_to_packed_byte_array(args[0]))


func _received(index: int, body: PackedByteArray) -> void:
	requests.erase(index)
	var stream: AudioStreamOggVorbis
	if body.slice(0,4).get_string_from_ascii()=="OggS":
		stream = AudioStreamOggVorbis.load_from_buffer(body)
	if stream == null:
		var step := mini(retries.get(index,{}).get("attempts",0),RETRY_WAIT_MS.size()-1)
		retries[index] = {"attempts":step+1,"at":Time.get_ticks_msec()+RETRY_WAIT_MS[step]}
		return
	retries.erase(index)
	downloaded[index] = stream
	if index==world and music_on and playing_world!=index: _switch_to(index,stream)


func _switch_to(index: int, stream: AudioStreamOggVorbis) -> void:
	playing_world = index
	current = 1-current
	var player := tracks[current]
	player.stop()
	stream.loop = true
	player.stream = stream
	player.volume_db = -60.0
	player.set_meta("lufs",MUSIC[index][2])
	player.play()
	blend = 0.0


func cue(id: String) -> void:
	if not enabled: return
	if not samples.has(id): samples[id] = load("res://sound/%s.wav" % id)
	if id in ["heavy","hurt","win","loss"]: damp = 0.44
	for i in pool.size():
		if not pool[pool_index].playing: break
		pool_index = (pool_index+1)%pool.size()
	var p := pool[pool_index]
	if p.playing and id not in ["heavy","win","loss","hurt"]: return
	pool_index = (pool_index+1)%pool.size()
	if p.playing: p.stop()
	p.stream = samples[id]
	p.pitch_scale = 1.0 if id in ["open","win","loss"] else rng.randf_range(0.97,1.035)
	p.volume_db = (-14.0 if id in ["play","ui"] else -7.5) + rng.randf_range(-1.0,0.3)
	p.play()


func _process(delta: float) -> void:
	# 当前地图最多自动重试两次。预取失败等选中地图后再试。
	if world in retries and world not in requests and retries[world].attempts<RETRY_WAIT_MS.size():
		if Time.get_ticks_msec()>=retries[world].at: prepare(world)
	damp = maxf(0.0,damp - delta)
	blend = minf(1.0,blend + delta / FADE_SECONDS)
	for i in tracks.size():
		var player := tracks[i]
		if player.stream == null: continue
		if i != current and blend >= 1.0:
			player.stop()
			player.stream = null
			continue
		var weight := sin(blend*PI/2) if i == current else cos(blend*PI/2)
		var base_db: float = volume - player.get_meta("lufs")
		var target := base_db + linear_to_db(maxf(0.001,weight)) - 5.0*damp/0.44
		player.volume_db = move_toward(player.volume_db,target,delta*120.0)


func _cancel_requests() -> void:
	if OS.has_feature("web") and not requests.is_empty():
		JavaScriptBridge.get_interface("window").tuoyeMusic.cancel()
	requests.clear()
	retries.clear()


func silence() -> void:
	set_process(false)
	enabled = false
	_cancel_requests()
	downloaded.clear()
	var ending: Array[WeakRef] = []
	for player in tracks + pool:
		if player.stream != null: ending.append(weakref(player.stream))
		player.stop()
		player.stream = null
	samples.clear()
	# 音频线程先停止混音，主线程再释放资源。低帧率时这两步会跨好几帧。
	var deadline := Time.get_ticks_msec()+800
	while not ending.is_empty() and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
		ending = ending.filter(func(ref): return ref.get_ref()!=null)
