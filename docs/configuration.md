<sub>REFERENCE&ensp;·&ensp;CONFIGURATION</sub>

# Configuration

### Your secrets live in one directory, your preferences in another, and the proxy password in neither JSON file.

This page covers where White Noise keeps its files, which settings survive a restart, the SOCKS5 proxy, and the few environment variables worth knowing. Nothing here needs a config file to get started.

<picture>
  <source media="(max-width: 600px) and (prefers-color-scheme: dark)" srcset="../assets/docs/configuration-files-narrow-dark.svg">
  <source media="(max-width: 600px)" srcset="../assets/docs/configuration-files-narrow-light.svg">
  <source media="(prefers-color-scheme: dark)" srcset="../assets/docs/configuration-files-dark.svg">
  <img alt="What lives where. The data directory, ~/.local/share/whitenoise/ unless the first argument names another, holds the vault with your keys and proxy login, the media cache, the offline queue and themes/*.toml packs. Settings, $XDG_CONFIG_HOME/whitenoise/settings.json, holds theme, accent, locale, notification toggles, nicknames, and prefs.socks5_proxy and prefs.socks5_auth: plain JSON with no secrets. Observability, $XDG_CONFIG_HOME/whitenoise/observability.toml, optionally overrides the telemetry and audit log endpoints, and the built-in endpoints apply without it; nothing is sent until you enable it." src="../assets/docs/configuration-files-light.svg" width="880">
</picture>

## The data directory and settings.json hold different things

| Location | Default | Holds |
| --- | --- | --- |
| Data directory | `~/.local/share/whitenoise`, or the app's first argument | The vault, the media cache, the offline queue, encrypted private contact details, and any custom theme packs you drop in `themes/` |
| UI preferences | `$XDG_CONFIG_HOME/whitenoise/settings.json` | Theme, accent, locale, notification toggles, nicknames |

## What comes back after a restart

The app restores your last page, the last Settings category, the chat list's **Unread** filter, and the window size after a restart. Wide windows reopen Settings on the last category. Narrow windows open the category list when you enter Settings.

The **Restore last selected chat on launch** toggle under **Startup** in **Settings > Advanced** applies only to the selected conversation. When enabled, it reopens the conversation you left even if the chat list changes order after startup.

## Relay fields refuse bad input without losing it

- **Add fields start empty.** Relay fields under **Connection** ask for a relay URL. Choosing Add with an empty or whitespace-only field focuses it and shows a correction without changing your relay lists.
- **Event fetch relays need a `ws://` or `wss://` URL with a host.** Local addresses, IPv6, ports, paths, and query strings are supported.
- **Malformed input stays put.** It remains in the field with a correction message and is not saved.

## Routing through a SOCKS5 proxy

Open **Network Settings** from Welcome or sign-in, or open **Settings > Connection**. Choose a mode:

- **Off** connects directly.
- **Preferred** uses the proxy first. If the proxy is unreachable, Marmot can connect directly to clearnet destinations. Onion destinations never fall back to direct connections.
- **Required** never falls back. Existing proxy settings keep this behavior when you upgrade.

Enter a numeric address and port, such as `127.0.0.1:9050`, `192.168.1.20:9050`, or `[::1]:9050`. Hostnames and proxy URLs are not accepted. If Tor runs on another device, its SOCKS port must accept connections from this device.

**Separate Circuit per Profile** uses random SOCKS5 credentials to isolate Marmot traffic on Tor. For proxies that require a fixed username and password, turn circuit isolation off and enter both credentials after unlocking the vault. Each accepts 1–255 UTF-8 bytes. Mode, address and options are saved in `settings.json`; credentials are saved only in the encrypted vault.

**Test Connection** checks the current form without applying it. With a proxy enabled, the check contacts the Tor Project through that proxy only. With the proxy off, it makes no connection.

On first-run Welcome, save an unauthenticated proxy and continue; the saved settings are used for the first account connection. After the app has started networking, save and restart before doing any more account setup. The status beside your relay status reports the current route, not the draft form.

Marmot hands destination hostnames to the proxy rather than resolving them locally. Desktop helpers that use the proxy do not take the Preferred direct fallback or share Marmot's circuit isolation. External browsers and other apps do not use this setting. In-app update checks start only after sign-in and are disabled with an active proxy; see [Install](install.md#how-each-build-updates-itself).

## Telemetry endpoints, if you want your own

Telemetry and audit logs use built-in endpoints. To override them, create `$XDG_CONFIG_HOME/whitenoise/observability.toml` (or `~/.config/whitenoise/observability.toml` when `XDG_CONFIG_HOME` is unset). Usage sharing is in **Privacy & storage**. Audit logging is in **Advanced**. Both are opt-in.

## Environment variables for automation

| Variable | Effect |
| --- | --- |
| `WN_VAULT_PW` | Unlocks (or creates) the vault without showing the gate. |
| `WN_SHOT` / `WN_SHOT_FRAME` | Capture a screenshot after N frames, then exit. |
| `WN_TEST_*` | Drive the app into a given pane or action on boot; see `app/main.odin`. |

## Deep links (`marmot://`)

Profile QR codes encode `marmot://profile/<npub>?from=qr`, the scheme shared by all Marmot clients. The app handles these when they arrive as a command-line argument or are pasted into **Add contact**. To have your desktop hand `marmot://` links to White Noise:

```sh
scripts/install-scheme.sh
```

<sub>[Back to the README](../README.md#further-reading)</sub>
