#!/usr/bin/env bash
# Deploy the Bingie FanFilm skin from this repo into the local Kodi install.
#
# Safe by design:
#   * backs up Kodi userdata to ~/kodi-backups/<timestamp>/userdata first
#   * backs up an existing skin.bingiefanfilm addon to the same folder
#   * only writes to addons/skin.bingiefanfilm (never edits userdata directly)
#
# Usage:
#   ./deploy.sh            # backup + rsync
#   ./deploy.sh --no-backup  # skip the userdata backup (not recommended)
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KODI_HOME="${KODI_HOME:-$HOME/Library/Application Support/Kodi}"
ADDON_DIR="$KODI_HOME/addons/skin.bingiefanfilm"
BACKUP_ROOT="${BACKUP_ROOT:-$HOME/kodi-backups}"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$BACKUP_ROOT/$STAMP"
DO_BACKUP=1

for arg in "$@"; do
    case "$arg" in
        --no-backup) DO_BACKUP=0 ;;
        -h|--help)
            sed -n '2,14p' "$0"
            exit 0
            ;;
        *)
            echo "Unknown argument: $arg" >&2
            exit 2
            ;;
    esac
done

if [[ ! -d "$KODI_HOME" ]]; then
    echo "Kodi home not found: $KODI_HOME" >&2
    exit 1
fi

if [[ "$DO_BACKUP" -eq 1 ]]; then
    mkdir -p "$BACKUP_DIR"
    if [[ -d "$KODI_HOME/userdata" ]]; then
        echo "Backing up userdata -> $BACKUP_DIR/userdata"
        rsync -a "$KODI_HOME/userdata/" "$BACKUP_DIR/userdata/"
    else
        echo "No userdata folder to back up (unexpected)."
    fi
    if [[ -d "$ADDON_DIR" ]]; then
        echo "Backing up installed skin -> $BACKUP_DIR/skin.bingiefanfilm"
        rsync -a "$ADDON_DIR/" "$BACKUP_DIR/skin.bingiefanfilm/"
    fi
    echo "Backup complete: $BACKUP_DIR"
else
    echo "Skipping backup (--no-backup)."
fi

mkdir -p "$ADDON_DIR"
echo "Deploying $REPO_DIR -> $ADDON_DIR"
rsync -a --delete \
    --exclude '/.git/' \
    --exclude '/deploy.sh' \
    --exclude '/replace_paths*.py' \
    --exclude '/remove_bingie_calls.py' \
    --exclude '/fix_ampersands.py' \
    --exclude '/1080i/script-skinshortcuts-includes.xml' \
    --exclude '*.log' \
    --exclude '.DS_Store' \
    --exclude '*.zip' \
    "$REPO_DIR/" "$ADDON_DIR/"

echo
echo "Deployed. Restart Kodi, then check:"
echo "  grep -n 'skin.bingiefanfilm' \"$KODI_HOME/kodi.log\" | tail"
echo "  grep -nE 'ERROR|Parse error|failed to load' \"$KODI_HOME/kodi.log\" | tail -50"
