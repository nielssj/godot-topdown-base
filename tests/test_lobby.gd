extends GutTest

const LobbyScript = preload("res://core/Lobby.gd")


func after_each() -> void:
	Lobby.leave_game()
	Lobby.status = ""


func test_parses_arguments() -> void:
	var options := LobbyScript.parse_arguments(["--server", "--port=7001"])
	assert_eq(options, {"server": "", "port": "7001"} as Dictionary[String, String])


func test_address_and_port_are_optional() -> void:
	assert_eq(LobbyScript.parse_address(" example.com:7001 "), ["example.com", 7001])
	assert_eq(LobbyScript.parse_address("example.com"), ["example.com", LobbyScript.DEFAULT_PORT])
	assert_eq(LobbyScript.parse_address(""), [LobbyScript.DEFAULT_SERVER_IP, LobbyScript.DEFAULT_PORT])
	assert_eq(LobbyScript.parse_address("::1"), ["::1", LobbyScript.DEFAULT_PORT])


func test_single_player_is_offline_but_counts_as_the_server() -> void:
	assert_false(Lobby.is_online())
	assert_false(Lobby.is_hosting())
	assert_true(multiplayer.is_server())


func test_joining_reports_the_server_and_can_be_cancelled() -> void:
	Lobby.join_game("127.0.0.1:7999")
	assert_true(Lobby.is_online())
	assert_false(Lobby.is_hosting())
	assert_eq(Lobby.status, "Connecting to 127.0.0.1:7999...")
	Lobby.leave_game()
	assert_false(Lobby.is_online())
	assert_eq(Lobby.status, "")
