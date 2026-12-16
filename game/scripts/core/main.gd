extends Node3D
const Wire = preload("res://scripts/networking/wire.gd")
const Api = preload("res://scripts/networking/api.gd")
const Server = preload("res://scripts/server/server.gd")
const Probe = preload("res://tests/client.gd")
var wire := Wire.new()
var api := Api.new()

func _ready() -> void:
	wire.name = "Wire"
	add_child(wire)
	add_child(api)
	var args := OS.get_cmdline_user_args()
	if "--server" in args or OS.has_feature("dedicated_server"):
		var server := Server.new()
		add_child(server)
		server.launch(wire,api)
	elif "--vps-loopback-test" in args:
		var t := await api.login("","","",true,"winter_vps_https_test_225")
		if t.has("ticket") and t.port==24680 and api.profile.has("profile"):
			print("PASS HTTPS, account, profile, ticket")
			get_tree().quit()
		else:
			print("FAIL HTTPS ",api.error)
			get_tree().quit(1)
	elif "--reconnect-test" in args:
		var tester := preload("res://tests/reconnect.gd").new()
		add_child(tester)
		tester.launch(wire,api)
	elif "--rescue-test" in args:
		var rescue := preload("res://tests/rescue.gd").new()
		add_child(rescue)
		rescue.run(wire,api,int(args[args.find("--rescue-test")+1]))
	elif "--probe" in args:
		var probe := Probe.new()
		add_child(probe)
		probe.run(wire,api,args[args.find("--probe")+1])
	else:
		var client := preload("res://scripts/ui/client.gd").new()
		add_child(client)
		client.launch(wire,api)
