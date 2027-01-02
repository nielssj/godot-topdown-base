extends GutTest

const LobbyScript = preload("res://core/Lobby.gd")


func after_each() -> void:
	Lobby.leave_game()
	Lobby.status = ""
	Lobby.loaded_peers.clear()
	Lobby._last_alive.clear()
	Lobby._away_peers.clear()


func test_parses_arguments() -> void:
	var options := LobbyScript.parse_arguments(["--server", "--port=7001"])
	assert_eq(options, {"server": "", "port": "7001"} as Dictionary[String, String])


func test_address_becomes_a_url() -> void:
	assert_eq(LobbyScript.to_url(""), "ws://127.0.0.1:7000")
	assert_eq(LobbyScript.to_url("example.com"), "ws://example.com:7000")
	assert_eq(LobbyScript.to_url(" example.com:7001 "), "ws://example.com:7001")
	assert_eq(LobbyScript.to_url("::1"), "ws://[::1]:7000")
	assert_eq(LobbyScript.to_url("[::1]:7001"), "ws://[::1]:7001")
	assert_eq(LobbyScript.to_url("wss://example.com/game"), "wss://example.com/game")


func test_failure_explains_secure_pages_only_in_a_browser() -> void:
	assert_string_contains(LobbyScript.failure_text("ws://example.com:7000", true), "wss://")
	assert_eq(LobbyScript.failure_text("ws://example.com:7000", false), "Could not connect to ws://example.com:7000")
	assert_eq(LobbyScript.failure_text("wss://example.com", true), "Could not connect to wss://example.com")


func test_takes_out_only_the_clients_that_are_silent() -> void:
	watch_signals(Lobby)
	Lobby.loaded_peers.assign([2, 3])
	Lobby._last_alive.assign({2: 1000, 3: 1000 + LobbyScript.AWAY_MSEC})
	Lobby.take_out_silent_peers(1001 + LobbyScript.AWAY_MSEC)
	assert_eq(Lobby.loaded_peers, [3] as Array[int])
	assert_signal_emitted_with_parameters(Lobby.player_left, [2])


func test_single_player_is_offline_but_counts_as_the_server() -> void:
	assert_false(Lobby.is_online())
	assert_false(Lobby.is_hosting())
	assert_true(multiplayer.is_server())


func test_joining_reports_the_server_and_can_be_cancelled() -> void:
	Lobby.join_game("127.0.0.1:7999")
	assert_true(Lobby.is_online())
	assert_false(Lobby.is_hosting())
	assert_eq(Lobby.status, "Connecting to ws://127.0.0.1:7999...")
	Lobby.leave_game()
	assert_false(Lobby.is_online())
	assert_eq(Lobby.status, "")
