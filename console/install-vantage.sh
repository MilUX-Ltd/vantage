#!/usr/bin/env bash
#
# install-vantage.sh - stand up Vantage, the estate console, on a fresh Ubuntu server.
#
# THE PRODUCT'S FIRST-RUN PATH. Run as root on the box that will BE the console:
#
#     git clone <the vantage repo> && cd vantage/console
#     sudo ./install-vantage.sh
#
# Ten minutes later there is a running, empty, branded console: sign in, set your
# password, and grow an estate from the browser - enrol existing TAK servers, deploy
# new ones from bare boxes, install components from the Modules panel, manage files,
# credentials and federation. No MilUX assumptions: identity comes from the instance
# file (Customize page), servers from enrolment. This installer touches nothing beyond
# its own directories and firewall rule.
#
#   sudo ./install-vantage.sh [--bind <addr>] [--port <n>]
#
# Reinstalling over an existing console keeps that box's address and port unless
# you give them again, so an upgrade can be pushed to a box without moving it.
#
# --bind defaults to 127.0.0.1: choose your exposure deliberately. A tailnet or VPN
# address is the intended posture; 0.0.0.0 is accepted but you are told what it means.
# Idempotent: re-running updates code and leaves state and config alone.
set -euo pipefail
umask 022
die() { echo "ERROR: $*" >&2; exit 2; }
[[ $EUID -eq 0 ]] || die "run as root (sudo ./install-vantage.sh)"

# An install over an existing one KEEPS that box's own address and port unless it is told
# otherwise. This is what makes a console upgrade safe to push to a box you cannot see: the
# old behaviour defaulted to 127.0.0.1, so a remote reinstall rebound the box to localhost and
# took it off the network - a working box goes quiet and nothing says why. That single fault
# is why the estate update pushed the checker and nothing else for so long.
#
# The values are read back from the unit this script wrote, and validated exactly as a
# command-line argument is: the unit is operator-editable, so nothing from it is trusted.
UNIT_DIR="${UNIT_DIR:-/etc/systemd/system}"
BIND=""; PORT=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --bind) BIND="${2:-}"; shift 2 ;;
    --port) PORT="${2:-}"; shift 2 ;;
    *) die "unknown option: $1" ;;
  esac
done
EXISTING_UNIT="$UNIT_DIR/vantage-console.service"
# `|| true` on each read: under set -e a unit that records no such setting would end the
# install here, before the fallback below (an internal card; the deployed installer had the same).
if [[ -r "$EXISTING_UNIT" ]]; then
    if [[ -z "$BIND" ]]; then
        was=$(grep -m1 '^Environment=VANTAGE_CONSOLE_BIND=' "$EXISTING_UNIT" 2>/dev/null | cut -d= -f3- || true)
        if [[ -n "$was" ]]; then
            [[ "$was" =~ ^[A-Za-z0-9.:-]+$ ]] || die "the installed unit records an address or name this \
script will not accept ($was). Reinstall with an explicit --bind."
            BIND="$was"
            echo "==> keeping this box's address: $BIND"
        fi
    fi
    if [[ -z "$PORT" ]]; then
        wasp=$(grep -m1 '^Environment=VANTAGE_CONSOLE_PORT=' "$EXISTING_UNIT" 2>/dev/null | cut -d= -f3- || true)
        if [[ -n "$wasp" ]]; then
            [[ "$wasp" =~ ^[0-9]{2,5}$ ]] || die "the installed unit records a port this script \
will not accept ($wasp). Reinstall with an explicit --port."
            PORT="$wasp"
        fi
    fi
fi
BIND="${BIND:-127.0.0.1}"; PORT="${PORT:-8090}"
[[ "$BIND" =~ ^[A-Za-z0-9.:-]+$ ]] || die "bad --bind"
[[ "$PORT" =~ ^[0-9]{2,5}$ ]] || die "bad --port"

USER_NAME=vantage-console
LIB=/usr/local/lib/vantage-console
ETC=/etc/vantage-console
VAR=/var/lib/vantage-console
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

for f in vantage-console-serve.py vantage-console-collect.py console-enrol-server.sh console-self-enrol.sh \
         actions/console-setup-priv actions/console-sync-priv sync-pair-payload.sh pins.sh provision/vantage-tak-provision.sh; do
    [[ -r "$SRC/$f" ]] || die "missing source file: $SRC/$f - run from the console/ directory"
done
command -v python3 >/dev/null || die "python3 not found (apt-get install -y python3)"
command -v ssh >/dev/null || die "openssh-client not found"

echo "==> [1/8] user"
id "$USER_NAME" >/dev/null 2>&1 || useradd --system --home-dir "$VAR" --create-home \
    --shell /usr/sbin/nologin "$USER_NAME"

echo "==> [2/8] directories"
install -d -m 0755 "$LIB" "$ETC"
install -d -m 0750 -o "$USER_NAME" -g "$USER_NAME" "$VAR" "$VAR/agent" "$VAR/agent/jobs" \
    "$VAR/agent/store" "$VAR/artifacts"
install -d -m 0700 -o "$USER_NAME" -g "$USER_NAME" "$VAR/.ssh"
# the Knowledge Vault: without this, the console's first template click dies on
# a root-owned /srv with a raw permission error
install -d -m 0775 -o "$USER_NAME" -g "$USER_NAME" /srv/vault /srv/vault/Deployed
# a stub state so the very first browser hit renders instead of 503ing while the
# collector's first minute ticks over
[ -f "$VAR/state.json" ] || cat > "$VAR/state.json" <<'SEOF'
{"generated_at": "", "estate_result": "UNKNOWN", "targets": []}
SEOF
chown "$USER_NAME:$USER_NAME" "$VAR/state.json"
for d in tak-server mission-packs map-packs software updates; do
    install -d -m 0750 -o "$USER_NAME" -g "$USER_NAME" "$VAR/agent/store/$d"
done
# The pinned sync engine ships INSIDE the release, at ../third-party. The software shelf is
# where the console looks for it when it pairs a box, so if nothing copies it there, Pair can
# never work and the page tells the operator it "ships with every Vantage release" while there
# is no way to reach it. Found on the NUC, 4 Sep 2026, with an empty shelf.
for _tp in "$SRC/../third-party"/*.tar.gz; do
    [[ -r "$_tp" ]] || continue
    install -m 0640 -o "$USER_NAME" -g "$USER_NAME" "$_tp" "$VAR/agent/store/software/$(basename "$_tp")"
    echo "    shelved $(basename "$_tp")"
done

echo "==> [3/8] code + helpers"
install -m 0755 "$SRC/vantage-console-serve.py"   "$LIB/"
install -m 0644 "$SRC/sync-pair-payload.sh"       "$LIB/"
install -m 0755 "$SRC/console-self-enrol.sh"      "$LIB/"
install -m 0644 "$SRC/pins.sh"                    "$LIB/"
install -m 0755 "$SRC/vantage-console-collect.py" "$LIB/"
install -m 0755 "$SRC/console-enrol-server.sh"  /usr/local/bin/console-enrol-server
install -m 0755 "$SRC/actions/console-setup-priv" /usr/local/bin/console-setup-priv
install -m 0755 "$SRC/actions/console-sync-priv" /usr/local/bin/console-sync-priv
install -d -m 0750 /var/lib/vantage-sync
[[ -f /var/lib/vantage-sync/sync-paths.json ]] || printf '{"vault": "/srv/vault/Deployed"}\n' > /var/lib/vantage-sync/sync-paths.json
# The engine's API key, held for the helper at 0600 root and never by the console. Taken once
# from the running engine's own config where one exists; an existing key file is never touched.
install -d -m 0750 /etc/vantage
if [[ ! -s /etc/vantage/sync-api.key ]]; then
    for cfg in /var/lib/vaultsync/syncthing/config.xml /home/vaultsync/.local/state/syncthing/config.xml \
               /home/vaultsync/.config/syncthing/config.xml; do
        [[ -r "$cfg" ]] || continue
        key=$(sed -n 's/.*<apikey>\([^<]*\)<\/apikey>.*/\1/p' "$cfg" | head -1)
        if [[ -n "$key" ]]; then
            printf '%s\n' "$key" | install -m 0600 -o root -g root /dev/stdin /etc/vantage/sync-api.key
            echo "sync engine key taken from $cfg into /etc/vantage/sync-api.key (0600 root)"
            break
        fi
    done
    [[ -s /etc/vantage/sync-api.key ]] || echo "no sync engine config found here; the Sync page will say the key is missing until one exists"
fi
# the update helper runs DETACHED from the console (it restarts it), so it lives in
# /usr/local/bin rather than the console library
install -m 0755 "$SRC/vantage-apply-release" /usr/local/bin/vantage-apply-release
# Returns a box to the state a fresh build expects. It lives here rather than in the
# action catalogue because it is run BY A PERSON, on the box, with the box named on the
# command line: tearing a box down over the estate channel is how the wrong one goes.
install -m 0755 "$SRC/vantage-teardown" /usr/local/bin/vantage-teardown
# Builds the enrolment data package. It lives in /usr/local/bin because console-enrol-server
# tars this directory to push the action scripts to a box, and tak-enrol-device-priv shells
# out to it there. Without it a private box hands out a QR no device can act on.
# the certificate-bearing package: the device joins with an identity it already
# holds, so there is nothing to log in to and one scan is the whole join
[[ -r "$SRC/../common/build-enrollment-dp.py" ]] && \
    install -m 0755 "$SRC/../common/build-enrollment-dp.py" /usr/local/bin/
install -m 0755 "$SRC/vantage-build-offline-bundle" /usr/local/bin/vantage-build-offline-bundle
# what this release is built on. Generated by the cut (the provisioner sources are not laid
# out here the way they are in the repo, so the console reads the fact rather than deriving
# it) and served to operators and agents through baseline_status.
[[ -r "$SRC/third-party.json" ]] && install -m 0644 "$SRC/third-party.json" "$LIB/"
# The build planner, served by the console at /planner. One self-contained file that
# fetches nothing, so a box with no route out still has it and every update refreshes it.
[[ -r "$SRC/../PRE-INSTALL-PLANNER.html" ]] && \
    install -m 0644 "$SRC/../PRE-INSTALL-PLANNER.html" "$LIB/planner.html"
install -m 0755 "$SRC/vantage-baseline" /usr/local/bin/vantage-baseline 2>/dev/null || true
# the full action catalogue lives on the console as the SOURCE enrolment pushes to
# every box it manages - the whole gated-management surface travels from here
for a in "$SRC"/actions/tak-*; do
    install -m 0755 "$a" "/usr/local/bin/$(basename "$a")"
done
install -m 0755 "$SRC/provision/vantage-tak-provision.sh" "$VAR/artifacts/vantage-tak-provision.sh"
# Stamp the release these artifacts came from. The console compares it against its own and
# says so when they differ, because a console can otherwise run a months-old provisioner
# while honestly reporting a current version - which it did, for weeks, unnoticed.
grep -m1 '^VANTAGE_RELEASE = ' "$SRC/vantage-console-serve.py" | cut -d\" -f2 \
    > "$VAR/artifacts/.release" 2>/dev/null || true
[[ -r "$SRC/provision/vantage-infratak-provision.sh" ]] && \
    install -m 0755 "$SRC/provision/vantage-infratak-provision.sh" "$VAR/artifacts/vantage-infratak-provision.sh"
[[ -r "$SRC/../common/tak-health.sh" ]] && \
    install -m 0755 "$SRC/../common/tak-health.sh" "$VAR/artifacts/tak-health.sh"

# This box is now A CONSOLE. The marker is what console-side tooling (enrolment above
# all) checks before acting - the product's replacement for a hard-coded hostname guard.
date -u +"installed=%Y-%m-%dT%H:%M:%SZ" > "$ETC/console-host"
chmod 0644 "$ETC/console-host"

echo "==> [4/8] sudoers for the setup helper"
cat > /etc/sudoers.d/vantage-console-setup <<EOF
$USER_NAME ALL=(root) NOPASSWD: /usr/local/bin/console-setup-priv
$USER_NAME ALL=(root) NOPASSWD: /usr/local/bin/console-sync-priv
EOF
chmod 440 /etc/sudoers.d/vantage-console-setup
visudo -c >/dev/null || die "sudoers validation failed"

echo "==> [5/8] empty estate config (kept if present)"
# Every everyday action is on from the start. Three stay off until the operator turns them on
# (Customisation, Actions): erasing a box, and the two that hand this estate to another console.
[[ -f "$ETC/targets.json" ]] || printf '{ "targets": [] }\n' > "$ETC/targets.json"
[[ -f "$ETC/actions.json" ]] || cat > "$ETC/actions.json" <<'EOF'
{
  "enabled": ["tail-logs", "list-certs", "le-renew", "restart-service", "push-checker",
              "provision-server", "update-cloudtak", "load-images", "console-mode", "kiosk",
              "upgrade-server", "provision-infratak", "harden-plan", "harden-apply",
              "harden-revert", "firewall-plan", "firewall-apply", "issue-cert", "enrol-device",
              "estate-ca", "deploy-console", "vpn-status", "vpn-join", "vpn-leave",
              "show-cert-password", "set-loadout", "list-credentials", "fetch-credential",
              "view-coreconfig", "backup-coreconfig", "set-group", "revoke-cert",
              "federation-ca", "federation-enable", "federation-connect", "federation-groups"],
  "targets": {}
}
EOF

echo "==> [6/8] services"
cat > "$UNIT_DIR/vantage-console.service" <<EOF
[Unit]
Description=Vantage estate console
After=network-online.target
[Service]
Type=simple
User=$USER_NAME
Group=$USER_NAME
ExecStart=/usr/bin/python3 $LIB/vantage-console-serve.py
Environment=VANTAGE_CONSOLE_BIND=$BIND
Environment=VANTAGE_CONSOLE_PORT=$PORT
Restart=always
RestartSec=5
NoNewPrivileges=no
PrivateTmp=yes
ProtectHome=yes
[Install]
WantedBy=multi-user.target
EOF
cat > /etc/systemd/system/vantage-console-collect.service <<EOF
[Unit]
Description=Vantage estate console - health poll
[Service]
Type=oneshot
User=$USER_NAME
Group=$USER_NAME
ExecStart=/usr/bin/python3 $LIB/vantage-console-collect.py
EOF
cat > /etc/systemd/system/vantage-console-collect.timer <<'EOF'
[Unit]
Description=Vantage estate console - poll every minute
[Timer]
OnBootSec=20
OnUnitActiveSec=60
[Install]
WantedBy=timers.target
EOF
systemctl daemon-reload
systemctl enable --now vantage-console-collect.timer
# enable, then RESTART. `enable --now` starts a stopped service and does nothing at all to a
# running one, so on an upgrade the new files landed and the old process carried on serving the
# previous version from memory, with no error anywhere. The operator saw the old version on a
# box that had just reported a successful update. Restart covers both cases: it starts a stopped
# service and replaces a running one, and it happens after the new files are in place.
systemctl enable vantage-console.service
systemctl restart vantage-console.service

echo "==> [7/8] firewall"
# The rule is added even while ufw is INACTIVE: ufw stores it, and whatever later
# enables the firewall (the TAK provisioner's hardening stage, above all) then cannot
# silently wall off the console - the exact way the first-run page went deaf mid-build.
if [[ "$BIND" != "127.0.0.1" && "$BIND" != "::1" ]] && command -v ufw >/dev/null; then
    ufw allow "$PORT/tcp" >/dev/null 2>&1 || true
    echo "    allowed $PORT/tcp (stored; applies whenever ufw is enabled)"
fi

echo "==> [8/8] done"
sleep 2
if systemctl is-active --quiet vantage-console; then
    echo
    echo "Vantage is running on http://$BIND:$PORT"
    echo
    echo "Open that address in a browser. The console walks you through the rest:"
    echo "  1. Set the operator password (the first screen - nothing else opens until"
    echo "     it is done)."
    echo "  2. The empty Overview IS the build screen: upload the TAK Server .deb from"
    echo "     your own tak.gov account, fill in the server's public name, press Build server."
    echo "  3. When it finishes you get a QR code - scan it with ATAK and the device"
    echo "     joins the map."
    if [[ "$BIND" == "127.0.0.1" ]]; then
        echo
        echo "Bound to loopback. To serve your VPN or tailnet address, re-run:"
        echo "  sudo ./install-vantage.sh --bind <that-address>"
    fi
else
    die "the console service did not start - journalctl -u vantage-console"
fi
