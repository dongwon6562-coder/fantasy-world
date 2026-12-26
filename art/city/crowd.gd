extends SceneTree
## crowd_maker.gd를 돌린다. 게임의 설정과 날씨가 자리를 잡은 다음에 불러와야 한다.


func _initialize() -> void:
	await process_frame
	var maker: Node = load("res://../art/city/crowd_maker.gd").new()
	root.add_child(maker)
	await maker.work(OS.get_cmdline_user_args())
	quit()
