# OpenCode Server for Home Assistant

A minimal Home Assistant app that runs the **official OpenCode server** so you
can use the OpenCode mobile app, desktop app and CLI against one always-on
instance.

It is intentionally **not** a Home Assistant assistant:

- No Home Assistant API access (`homeassistant_api` / `hassio_api` are not set).
- `/homeassistant` is not mounted.
- No Ingress/sidebar panel.
- Just the upstream image, a persistent `/data` volume and outbound network.

Not affiliated with Anomaly (the makers of OpenCode) or Home Assistant.

## Install

[![Open your Home Assistant instance and show the app store with a specific repository URL.](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fslvvn%2Fopencode-ha-addon)

Or in Home Assistant: **Settings → Apps → App store → ⋮ → Repositories** and
add:

```text
https://github.com/slvvn/opencode-ha-addon
```

Then install **OpenCode Server**, optionally set a password in its
**Configuration** tab, and start it.

## Configuration

| Option            | Required | Description                                                                 |
| ----------------- | -------- | --------------------------------------------------------------------------- |
| `server_password` | no       | Fixed server password. Leave empty to generate one on first start and reuse it (stored in `/data/server_password`). |
| `cors_origins`    | no       | Comma-separated browser origins allowed to call the server, e.g. `https://opencode.example.com`. Use origin only, no path or trailing slash. |

No LAN port is published: the server is reachable only from other add-ons on
the internal Docker network (e.g. the Cloudflare tunnel connector at
`http://0ad2d6c0-opencode-server:4096`). The generated password is stored in
`/data/server_password` and is no longer echoed to the log.

Changing the password signs out every paired device.

## Connect your devices

### Web UI

Open `http://<home-assistant-ip>:4096` in a browser on your local network and
sign in with the server password. Connect your model provider there (same as
the desktop app).

### Pair the mobile/desktop app

Generate a one-time pairing code (valid for 5 minutes):

```sh
curl -u opencode:<server-password> -X POST http://<home-assistant-ip>:4096/api/pair
# {"code":"...","expires_in":300}
```

Then either scan/open the link or paste it into the OpenCode app's server
address field:

```text
http://<home-assistant-ip>:4096/auth/connect/<code>
```

Each code works once — generate a new one for each device.

### CLI / desktop

```sh
OPENCODE_PASSWORD='<server-password>' opencode --server http://<home-assistant-ip>:4096
```

## Remote access

The app only exposes plain HTTP. Do **not** forward port 4096 directly to the
internet; put HTTPS/VPN in front. Options:

- **Existing Cloudflare Tunnel** (e.g. the `Cloudflared` app): in the Cloudflare
  Zero Trust dashboard, open your tunnel → **Configure** → **Public Hostname**
  → add e.g. `opencode.example.com` with service type `HTTP` and URL
  `http://<home-assistant-ip>:4096`. Cloudflare creates the DNS record.
  Then set `cors_origins` in the app's Configuration to
  `https://opencode.example.com` and restart the app. Use
  `https://opencode.example.com` for the web UI and pairing links. Cloudflare
  terminates TLS and can see the traffic; do not put Cloudflare Access in front
  of this hostname if you want to use the OpenCode mobile app, because its API
  requests cannot complete an interactive browser login.
- **Tailscale / WireGuard** — reach `http://<home-assistant-ip>:4096` over your
  private VPN without exposing anything publicly.

## Data & backups

Everything persistent lives in the add-on's `/data` volume:

- `/data/.local/share/opencode` — sessions database, provider credentials
- `/data/.config/opencode` — global config
- `/data/workspace` — working directory for the agent
- `/data/server_password` — generated password when no option is set

Include the add-on in Home Assistant backups; it contains chat history and
provider credentials.

## Security notes

- The container has no Home Assistant token or config files, by design.
- It is still a Docker container on Home Assistant OS with outbound network
  access through the host, so it can reach LAN services. It is not a VLAN or
  firewall boundary.
- The agent in `/data/workspace` can run shell commands and access the internet
  as part of doing tasks. Keep the server password private and rotate it if you
  lose a paired device.

## Updates

The upstream version is pinned in two places:

1. `ARG OPENCODE_VERSION=2.6.3` in `opencode/Dockerfile`
2. `version:` in `opencode/config.yaml` (must be bumped so Supervisor offers an update)

Update both, commit, and refresh/update the app in Home Assistant.

## License

MIT — see [LICENSE](LICENSE).
