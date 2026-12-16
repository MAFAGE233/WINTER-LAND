extends RefCounted

var game: Node

func mouse(p: Vector2,held := true) -> void:
	var event := InputEventMouseButton.new()
	event.position = p
	event.global_position = p
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = held
	game.get_viewport().push_input(event,true)

func step() -> void:
	await game.get_tree().create_timer(.2).timeout

func run(client: Node) -> void:
	game = client
	await game.walk()
	game.resume()
	game.offline_items = ["orange"]
	game.offline_look = {"body":"woman"}
	game.offline_balance = 0
	game.api.config.set_value("game","bonus",false)
	game.settings()
	game.portal.settings(3)
	await game.bonus()
	var ui: Control = game.overlay
	ui.shop_page()
	await step()
	var o := (ui.size-Vector2(1190,666))/2
	mouse(o+Vector2(320,304))
	mouse(o+Vector2(320,304),false)
	await step()
	assert(ui.inspect_item=="varsity")
	assert(game.balance()==1000000)
	var pos: Vector2 = ui.fitting.get_rect().get_center()
	var before: float = ui.fitting.angle
	mouse(pos)
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(102,0)
	drag.position = pos+drag.relative
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	game.get_viewport().push_input(drag,true)
	mouse(drag.position,false)
	await step()
	print("ROTATE ",before," -> ",ui.fitting.angle)
	assert(before!=ui.fitting.angle)
	var buy: Vector2 = ui.size/2+Vector2(115,162)
	mouse(buy)
	mouse(buy,false)
	await step()
	assert(game.balance()==999150 and game.gear().top=="varsity")
	for id: String in game.Closet.ITEMS:
		await game.wear(id)
		assert(id in game.offline_items and id in ui.slots)
	game.store()
	await step()
	assert(ui.slots.count("")==1)
	assert(ui.fitting.model.look==game.gear())
	game.resume()
	game.action("throw")
	await step()
	assert(game.view.spheres[0].get_meta("style")=="nova")
	game.action("map")
	await step()
	ui.finder.text = "каток"
	assert(ui.places().size()==1)
	ui.select_place(ui.places()[0])
	assert(ui.location_target==game.view.Layout.LAKE)
	print("PASS rotation, purchase, 26 items, inventory, caster, map search")
	game.get_tree().quit()
