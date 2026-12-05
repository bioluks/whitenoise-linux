package main

import "core:os"
import "core:sync"
import "core:strings"
import "core:testing"
import marmot "../marmot"

@(test)
socks5_welcome_save_preserves_existing_drafts :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	sync.lock(&test_home_lock)
	defer sync.unlock(&test_home_lock)
	home, err := os.make_directory_temp("", "wn-welcome-network", context.temp_allocator)
	if !testing.expect_value(t, err, nil) {return}
	defer os.remove_all(home)
	previous := settings_test_dir
	settings_test_dir = home
	defer {settings_test_dir = previous}
	path := settings_path()
	if !testing.expect_value(t, os.make_directory(path[:len(path)-len("/settings.json")]), nil) {return}
	if !testing.expect_value(t, os.write_entire_file(path, `{"drafts":{"room":"keep me"},"prefs":{"socks5_proxy":"127.0.0.1:9050"}}`), nil) {return}
	ui: Ui_State
	load_settings(&ui, .Preferences)
	testing.expect_value(t, socks5_mode(&ui.prefs), marmot.Network_Mode.Required)
	ui.prefs.socks5_proxy = "192.0.2.1:9050"
	ui.prefs.socks5_mode = "Preferred"
	if !testing.expect(t, save_settings(&ui, preserve_session = true)) {return}
	load_session_settings(&ui)
	testing.expect_value(t, ui.drafts["room"], "keep me")
	reopened: Ui_State
	load_settings(&reopened, .Preferences)
	testing.expect_value(t, socks5_mode(&reopened.prefs), marmot.Network_Mode.Preferred)
	testing.expect_value(t, reopened.prefs.socks5_proxy, "192.0.2.1:9050")
}

@(test)
socks5_legacy_proxy_stays_required :: proc(t: ^testing.T) {
	prefs := Prefs{socks5_proxy = "127.0.0.1:9050", socks5_auth = true}
	testing.expect_value(t, socks5_mode(&prefs), marmot.Network_Mode.Required)
	prefs.socks5_mode = "Off"
	testing.expect_value(t, socks5_mode(&prefs), marmot.Network_Mode.Off)
	prefs.socks5_mode = "Preferred"
	testing.expect_value(t, socks5_mode(&prefs), marmot.Network_Mode.Preferred)
}

@(test)
socks5_pending_save_blocks_account_actions :: proc(t: ^testing.T) {
	ui: Ui_State
	job: Socks5_Work
	ui.socks5_job = &job
	testing.expect(t, socks5_account_blocked(&ui))
	ui.socks5_job = nil
	ui.socks5_restart_needed = true
	testing.expect(t, socks5_account_blocked(&ui))
}

@(test)
socks5_updater_waits_for_account_and_direct_route :: proc(t: ^testing.T) {
	ui: Ui_State
	testing.expect(t, !socks5_updater_allowed(&ui))
	ui.account_ref = "account"
	testing.expect(t, socks5_updater_allowed(&ui))
	ui.prefs.socks5_proxy = "127.0.0.1:9050"
	testing.expect(t, !socks5_updater_allowed(&ui))
	ui.prefs.socks5_mode = "Preferred"
	testing.expect(t, !socks5_updater_allowed(&ui))
	ui.prefs.socks5_mode = "Off"
	ui.socks5_restart_needed = true
	testing.expect(t, !socks5_updater_allowed(&ui))
}

@(test)
socks5_credentials_are_bound_to_endpoint :: proc(t: ^testing.T) {
	credentials := Socks5_Credentials{username = "user", password = "pass", endpoint = "127.0.0.1:9050"}
	testing.expect(t, socks5_credentials_valid(credentials, "127.0.0.1:9050"))
	testing.expect(t, !socks5_credentials_valid(credentials, "192.0.2.2:9050"))
	credentials.endpoint = "" // old vault record
	testing.expect(t, socks5_credentials_valid(credentials, "127.0.0.1:9050"))
}

@(test)
socks5_numeric_endpoints :: proc(t: ^testing.T) {
	for endpoint in ([]string{"127.0.0.1:9050", "0.0.0.0:1", "255.255.255.255:65535", "[::1]:9050", "[::]:1", "[2001:db8::abcd]:65535", "[::ffff:192.0.2.1]:1080", "[1:2:3:4:5:6:7:8]:1080"}) {
		testing.expect(t, socks5_proxy_valid(endpoint), endpoint)
	}
}

@(test)
socks5_credential_limits :: proc(t: ^testing.T) {
	limit := strings.repeat("a", 255, context.temp_allocator)
	too_long := strings.repeat("a", 256, context.temp_allocator)
	unicode_limit := strings.repeat("é", 127, context.temp_allocator)
	unicode_too_long := strings.repeat("é", 128, context.temp_allocator)
	for pair in ([][2]string{{"user:@/%", "päss:@/%"}, {limit, limit}, {unicode_limit, unicode_limit}}) {
		testing.expect(t, socks5_auth_valid(pair[0], pair[1]))
	}
	for pair in ([][2]string{{"", ""}, {"user", ""}, {"", "pass"}, {too_long, "pass"}, {"user", too_long}, {unicode_too_long, "pass"}, {"user", unicode_too_long}, {"user\x00name", "pass"}, {"user", "pass\x00word"}, {"\xff", "pass"}, {"user", "\xff"}}) {
		testing.expect(t, !socks5_auth_valid(pair[0], pair[1]))
	}
}

@(test)
socks5_invalid_endpoints :: proc(t: ^testing.T) {
	for endpoint in ([]string{"", "127.0.0.1", "127.0.0.1:0", "127.0.0.1:65536", "127.0.0.1:-1", "127.0.0.1:+9050", "127.0.0.1:", "127.0.0.1:9050/path", " 127.0.0.1:9050", "127.0.0.1:9050 ", "localhost:9050", "socks5://127.0.0.1:9050", "user:pass@127.0.0.1:9050", "256.0.0.1:9050", "127.1:9050", "127.0.00.1:9050", "[127.0.0.1]:9050", "::1:9050", "[::1]", "[::1]:0", "[::1]:65536", "[::1]:-1", "[fe80::1%eth0]:9050", "[1:2:3:4:5:6:7:8:9]:9050", "[2001:db8::g]:9050", "[::ffff:192.00.2.1]:9050", "[::ffff:256.0.0.1]:9050"}) {
		testing.expect(t, !socks5_proxy_valid(endpoint), endpoint)
	}
}
