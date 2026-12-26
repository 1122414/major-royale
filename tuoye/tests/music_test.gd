extends SceneTree
const Sound := preload("res://ui/sound.gd")
const Journey := preload("res://core/journey.gd")
var failures := 0
var checks := 0


func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		printerr("FAIL ",label)
		failures += 1


func _initialize() -> void:
	call_deferred("_listen")


func _listen() -> void:
	var mixer := Sound.new()
	root.add_child(mixer)
	var options := {"music":true,"sound":true}
	var paths := []
	check(Sound.MUSIC.size() == Journey.WORLDS.size(),"六张地图均有音乐")
	for i in Journey.WORLDS.size():
		mixer.mix(options,false,i)
		var player := mixer.tracks[mixer.current]
		check(player.playing and player.stream.loop and player.stream.get_length() > 30,"可播放且无缝循环")
		check(player.stream.resource_path not in paths,"地图独享一首曲子")
		paths.append(player.stream.resource_path)
		mixer._process(0.5)
		if i > 0:
			check(mixer.tracks[1 - mixer.current].playing,"新旧曲目交叉淡入")
		var before := mixer.blend
		mixer.mix(options,true,i)
		check(mixer.blend == before and mixer.tracks[mixer.current] == player,"切战斗时不重播")
		mixer._process(1.0)
		check(not mixer.tracks[1 - mixer.current].playing,"换场后释放旧曲")
		check(absf(player.volume_db + Sound.MUSIC[i][2] + 20.5) < 0.01,"播放响度补偿")
		mixer.cue("heavy")
		mixer._process(0.1)
		check(player.volume_db + Sound.MUSIC[i][2] < -23,"重击避让")
		await process_frame
	options.music = false
	mixer.mix(options,false,0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")),"换地图仍保持静音")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")),"音乐静音时音效保持")
	mixer.mix(options,true,3)
	mixer.mix(options,false,1)
	mixer._process(2.0)
	check(mixer.tracks[mixer.current].stream.resource_path == paths[1],"快速切换保留最后选择")
	options.music = true
	mixer.mix(options,true,1)
	mixer._received(3,PackedByteArray())
	check(mixer.downloaded.is_empty() and mixer.playing_world==1,"错误响应不替换当前曲目")
	var first: int = mixer.retries[3].at
	check(first>Time.get_ticks_msec() and mixer.retries[3].attempts==1,"首次错误后等待重试")
	mixer._received(3,"html".to_ascii_buffer())
	check(mixer.downloaded.is_empty() and mixer.retries[3].at>first,"错误内容不送解码且延长等待")
	mixer._received(3,PackedByteArray())
	check(mixer.retries[3].attempts==Sound.RETRY_WAIT_MS.size(),"连续三次失败后停止自动重试")
	mixer.requests[2] = true
	options.music = false
	mixer.mix(options,false,1)
	check(mixer.requests.is_empty() and mixer.retries.is_empty(),"关闭音乐同时取消预取和等待")
	options.music = true
	mixer.mix(options,false,1)
	mixer.requests[2] = true
	mixer._received(2,PackedByteArray())
	check(mixer.requests.is_empty() and 2 in mixer.retries,"只释放本次请求")
	for index in range(2,6):
		var body := FileAccess.get_file_as_bytes(paths[index])
		mixer._received(index,body)
		check(mixer.playing_world==1 and mixer.downloaded[index].get_length()>30,"预取不打断当前曲目")
		check(index not in mixer.retries,"恢复后清除重试状态")
		mixer.world = index
		mixer._received(index,body)
		check(mixer.playing_world==index and mixer.tracks[mixer.current].stream.loop,"选择后续地图开始循环")
		mixer.mix(options,false,1)
	await mixer.silence()
	for player in mixer.tracks + mixer.pool:
		check(not player.playing and player.stream == null,"退出释放混音流")
	print("MUSIC checks=%d failures=%d" % [checks,failures])
	quit(int(failures > 0))
