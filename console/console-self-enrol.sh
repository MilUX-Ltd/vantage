#!/usr/bin/env bash
# console-self-enrol - let the console on this box act on this box, and on nothing else.
#
# A console installed on a box could watch it and not run a single action: it held no keys.
# This gives it its own keys, allows them on this box alone, and names the box as its one
# target. Run as root by the box console installer; safe to run again.
#
# Three keys are never allowed here, whatever the console is later told: erasing this box,
# and the two that hand a box to another console. Those belong to the estate console.
set -euo pipefail

die() { echo "ERR $*" >&2; exit 2; }

SERVE=/usr/local/lib/vantage-console/vantage-console-serve.py
ACTIONS=/etc/vantage-console/actions.json
LABEL=self

[[ "$(id -u)" == 0 ]] || die "run as root"
[[ -f "$SERVE" ]] || die "this box runs no Vantage console"
id takadmin >/dev/null 2>&1 || die "this box is not enrolled in an estate, so it has no actions to run"
for s in tak-console-admin-priv tak-authorize-console-priv; do
    [[ -x "/usr/local/bin/$s" ]] || die "missing /usr/local/bin/$s: enrol this box again from the estate console"
done

# which script each key runs is held in one place, the console's own list of actions
map=$(python3 "$SERVE" --key-scripts) || die "the console could not list its actions"
keys=$(/usr/local/bin/tak-console-admin-priv keys) || die "could not make this console's keys"

lines=""
while read -r name type data; do
    [[ "$type" == "ssh-ed25519" ]] || continue
    script=$(awk -v k="$name" '$1 == k {print $2}' <<< "$map")
    [[ -n "$script" ]] || continue
    case "$script" in
        tak-health|tak-destroy|tak-authorize-console|tak-console-admin) continue ;;
    esac
    # a box enrolled by an older console may lack a newer action; it does without that one
    [[ -x "/usr/local/bin/$script" ]] || continue
    lines+="command=\"/usr/local/bin/$script\",restrict $type $data vantage-admin:$LABEL:$name"$'\n'
done <<< "$keys"
[[ -n "$lines" ]] || die "no action could be allowed on this box"

/usr/local/bin/tak-authorize-console-priv remove "$LABEL" >/dev/null
printf '%s' "$lines" | /usr/local/bin/tak-authorize-console-priv add "$LABEL"

# Building a server, updating the health checker and installing a console push files that only
# the estate console carries, so they are not offered here.
python3 - "$ACTIONS" <<'PY'
import json, os, sys
p = sys.argv[1]
try:
    with open(p) as fh:
        a = json.load(fh)
except FileNotFoundError:
    a = {"enabled": ["tail-logs", "list-certs", "le-renew", "restart-service", "update-cloudtak",
                     "load-images", "upgrade-server", "harden-plan", "harden-apply",
                     "harden-revert", "firewall-plan", "firewall-apply", "issue-cert",
                     "enrol-device", "estate-ca", "vpn-status", "vpn-join", "vpn-leave",
                     "show-cert-password", "set-loadout", "list-credentials", "fetch-credential",
                     "view-coreconfig", "backup-coreconfig", "set-group", "revoke-cert",
                     "federation-ca", "federation-enable", "federation-connect",
                     "federation-groups"]}
a.setdefault("targets", {})["self"] = "takadmin@127.0.0.1"
tmp = p + ".tmp"
with open(tmp, "w") as fh:
    json.dump(a, fh, indent=2)
os.chmod(tmp, 0o644)
os.replace(tmp, p)
PY
echo "OK this box's console can act on this box"
