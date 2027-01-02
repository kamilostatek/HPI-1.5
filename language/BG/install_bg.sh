#!/usr/bin/env bash
# NanoHPi 1.5: install Bulgarian translation in the PL (default) or EN slot.
set -Eeuo pipefail
umask 077
DEFAULT_URL='https://raw.githubusercontent.com/kamilostatek/HPI-1.5/main/language/BG/translation_bg.json'
EXPECTED_SHA256='b1b5b5ed4e7bb1dc9a4e47fc72f34a65ced4990e7a0e40ea1bd93d9284a426fd'
ACTION=install
SLOT=pl
URL="$DEFAULT_URL"
if [[ ${1:-} == --restore ]]; then ACTION=restore; shift; fi
if [[ $# -gt 0 ]]; then SLOT="$1"; shift; fi
if [[ $# -gt 0 && "$ACTION" == install ]]; then URL="$1"; shift; fi
if [[ $# -gt 0 || ! "$SLOT" =~ ^(pl|en)$ ]]; then
    echo 'Usage: sudo bash install_bg.sh [pl|en] [HTTPS_URL]' >&2
    echo '       sudo bash install_bg.sh --restore [pl|en]' >&2
    exit 2
fi
if [[ $EUID -ne 0 ]]; then echo 'Run as root (sudo).' >&2; exit 1; fi
LOCALES=/opt/haier/static/locales
TARGET="$LOCALES/$SLOT/translation.json"
BACKUP_DIR=/var/backups/nanohpi-translations
BACKUP="$BACKUP_DIR/translation.$SLOT.original.json"
if [[ ! -f "$TARGET" || -L "$TARGET" ]]; then
    echo "NanoHPi translation file not found or is a symlink: $TARGET" >&2; exit 1
fi
for tool in python3 sha256sum mktemp cp mv chmod chown; do
    command -v "$tool" >/dev/null || { echo "Missing command: $tool" >&2; exit 1; }
done
TMP=$(mktemp "${TARGET}.tmp.XXXXXXXX")
trap 'rm -f -- "$TMP"' EXIT
if [[ "$ACTION" == restore ]]; then
    [[ -f "$BACKUP" && ! -L "$BACKUP" ]] || { echo "Backup not found: $BACKUP" >&2; exit 1; }
    cp -- "$BACKUP" "$TMP"
    python3 -m json.tool "$TMP" >/dev/null
else
    [[ "$URL" == https://* ]] || { echo 'Only HTTPS downloads are allowed.' >&2; exit 1; }
    command -v curl >/dev/null || { echo 'Missing curl.' >&2; exit 1; }
    echo "Downloading Bulgarian translation for slot $SLOT..."
    curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
        --connect-timeout 15 --max-time 120 --retry 2 --output "$TMP" "$URL"
    printf '%s  %s\n' "$EXPECTED_SHA256" "$TMP" | sha256sum --check --status || {
        echo 'SHA256 mismatch. Existing translation unchanged.' >&2; exit 1;
    }
    # Check compatibility against the installed target and the English dictionary.
    python3 - "$TMP" "$TARGET" "$LOCALES/en/translation.json" <<'PY'
import json, sys
from pathlib import Path

def load(path):
    def no_duplicates(pairs):
        result = {}
        for k, v in pairs:
            if k in result:
                raise ValueError(f'Duplicate key: {k!r}')
            result[k] = v
        return result
    with open(path, encoding='utf-8') as f:
        return json.load(f, object_pairs_hook=no_duplicates)

def shape(obj, path=()):
    if not isinstance(obj, dict):
        raise ValueError(f'Expected an object at {path!r}')
    result = {}
    for key, value in obj.items():
        p = path + (key,)
        if isinstance(value, dict):
            result[p] = 'object'
            result.update(shape(value, p))
        elif isinstance(value, str):
            result[p] = 'string'
        else:
            raise ValueError(f'Unexpected value type at {p!r}')
    return result

try:
    translated = shape(load(sys.argv[1]))
    for path in dict.fromkeys(sys.argv[2:]):
        if not Path(path).is_file():
            raise ValueError(f'Missing reference file: {path}')
        reference = shape(load(path))
        missing = [k for k, v in reference.items() if translated.get(k) != v]
        if missing:
            print(f'Incompatible translation: {len(missing)} missing/type-mismatched keys in {path}', file=sys.stderr)
            for k in missing[:10]:
                print('  ' + repr(k), file=sys.stderr)
            raise ValueError('Use a translation matching the installed version.')
    print('JSON and compatibility checks passed.')
except (OSError, ValueError, TypeError) as exc:
    sys.exit(str(exc))
PY
    # Keep the first original file; repeated installations must not overwrite it.
    mkdir -p -- "$BACKUP_DIR"
    chmod 700 "$BACKUP_DIR"
    if [[ -e "$BACKUP" || -L "$BACKUP" ]]; then
        [[ -f "$BACKUP" && ! -L "$BACKUP" ]] || { echo 'Unsafe backup path.' >&2; exit 1; }
    else
        BACKUP_TMP=$(mktemp "$BACKUP_DIR/.translation.$SLOT.XXXXXXXX")
        cp -- "$TARGET" "$BACKUP_TMP"
        chmod 600 "$BACKUP_TMP"
        mv -n -- "$BACKUP_TMP" "$BACKUP"
        rm -f -- "$BACKUP_TMP"
    fi
fi
chmod --reference="$TARGET" "$TMP"
chown --reference="$TARGET" "$TMP"
# Atomic replacement in the same directory.
mv -fT -- "$TMP" "$TARGET"
echo "Done: $TARGET"
echo "Original backup: $BACKUP"
echo 'No service restart was performed.'
if [[ "$SLOT" == en ]]; then
    echo 'For server-rendered pages, restart haier.service manually when the heat pump is idle.'
fi
echo 'Select the corresponding language in NanoHPi and hard-refresh your browser.'
