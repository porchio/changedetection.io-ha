#!/bin/bash
set -e

# Home Assistant add-on mode.
# The Supervisor always gives add-ons SUPERVISOR_TOKEN and writes the add-on's options to /data/options.json
# (/data is the add-on's persistent, backed-up folder). Both are checked so a plain Docker run that happens to
# mount /data is not affected.
if [ -n "$SUPERVISOR_TOKEN" ] && [ -f /data/options.json ]; then
    echo "Running as a Home Assistant add-on"
    # Options -> environment. Empty/unset options are left out so the app keeps its own defaults.
    eval "$(python3 - <<'EOF'
import json, shlex

with open('/data/options.json') as f:
    o = json.load(f)

env = {
    'LOGGER_LEVEL': o.get('log_level'),
    'BASE_URL': o.get('base_url'),
    'PLAYWRIGHT_DRIVER_URL': o.get('playwright_driver_url'),
    'EXTRA_PACKAGES': o.get('extra_packages'),
    'FETCH_WORKERS': o.get('fetch_workers'),
    'HIDE_REFERER': 'true' if o.get('hide_referer') else None,
    'ALLOW_IANA_RESTRICTED_ADDRESSES': 'true' if o.get('allow_private_addresses') else None,
    'ALLOW_NOTIFICATION_DESTINATION_IANA_PRIVATE': 'true' if o.get('allow_private_notifications') else None,
}
for k, v in env.items():
    if v not in (None, ''):
        print(f'export {k}={shlex.quote(str(v))}')
EOF
)"
    # Ingress (the sidebar panel): the app is served under /api/hassio_ingress/<token>/ by the Supervisor's proxy
    export HA_INGRESS=1
    export USE_X_SETTINGS=1
    export USE_X_SETTINGS_TRUSTED_PROXIES="${HA_INGRESS_PROXY:-172.30.32.2}"

    mkdir -p /data/datastore
    # Ignore the image's CMD (which uses /datastore), keep the data in the add-on's /data so HA backs it up
    set -- python ./changedetection.py -d /data/datastore
fi

# Install additional Python packages from the EXTRA_PACKAGES env var.
#
# Why no marker / skip-cache:
# A previous version of this script wrote a marker file to
# /datastore/.extra_packages_installed and skipped pip when it was present.
# That marker lived on the persistent /datastore volume, but the pip-installed
# packages live in the container's writable layer — so after a `docker compose
# down && up` (or any container recreation) the packages were gone while the
# marker remained, and the script wrongly believed everything was installed.
# See: https://github.com/dgtlmoon/changedetection.io/issues/4140
#
# Running pip on every start is correct by construction: when the requirements
# are already satisfied, pip is a fast no-op ("Requirement already satisfied"),
# adding ~1s per package. That's a small price for not lying about the install
# state — and pip's own resolver is the authoritative check, not a flat file.
if [ -n "$EXTRA_PACKAGES" ]; then
    echo "Ensuring extra packages installed: $EXTRA_PACKAGES"
    pip3 install --no-cache-dir $EXTRA_PACKAGES
fi

# Execute the main command
exec "$@"
