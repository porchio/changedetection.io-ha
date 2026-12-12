# changedetection.io (Home Assistant add-on)

Monitors web pages for changes and sends notifications. The UI opens in the Home Assistant sidebar
("Change Detection"), behind Home Assistant's own login.

## Installing (local add-on)

1. Install the **Samba share** or **Advanced SSH & Web Terminal** add-on so you can reach the `/addons` folder.
2. Copy this whole project folder to `/addons/changedetection` (with Samba: `\\homeassistant.local\addons\changedetection`).
   `config.yaml`, `Dockerfile` and `docker-entrypoint.sh` must sit directly in that folder.
3. In Home Assistant: **Settings → Add-ons → Add-on Store → ⋮ → Check for updates**. The add-on appears under
   **Local add-ons**.
4. Install it. Home Assistant builds the image on the device: allow 10–30 minutes, longer on a Raspberry Pi.
5. Start it and turn on **Show in sidebar**.

Data is kept in the add-on's `/data/datastore` and is included in Home Assistant backups.

## Options

| Option | Effect |
| --- | --- |
| `log_level` | Log detail shown in the add-on's Log tab. |
| `base_url` | The URL put into notification links, e.g. `https://ha.example.com/<ingress path>` or `http://192.168.1.10:5000` if you enabled the port. |
| `playwright_driver_url` | A remote Chrome for JavaScript-heavy pages, e.g. `ws://<host>:3000` from a browserless/sockpuppetbrowser container. |
| `fetch_workers` | How many pages are checked at the same time. |
| `hide_referer` | Don't send a Referer header when you click links to watched sites. |
| `allow_private_addresses` | Allow watching LAN addresses (192.168.x.x, 10.x.x.x, router pages, other devices). Off by default for safety. |
| `allow_private_notifications` | Allow notifications to LAN addresses, including Home Assistant itself. On by default; affects notifications only. |
| `extra_packages` | Extra pip packages (plugins) installed at every start, separated by spaces. |

## Network port

The `5000/tcp` port is disabled by default. The sidebar doesn't need it. Enable it under **Configuration → Network**
only if you want to use the REST API or open the UI directly. Requests on that port skip Home Assistant's login,
so set a password in changedetection.io's **Settings** first.

## Notifications to Home Assistant

changedetection.io uses Apprise URLs. To send to Home Assistant, create a long-lived access token
(your profile → Security) and use `hassio://homeassistant.local:8123/<token>`. To trigger an automation,
use a webhook trigger instead: `json://homeassistant.local:8123/api/webhook/<webhook_id>`.
