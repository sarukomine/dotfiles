#!/usr/bin/env bash
# Install Setapp apps listed in an AppList using Setapp's own URL scheme.
# No third-party tools: uses only Setapp's local catalog (sqlite3) and `open`.

set -uo pipefail

APP_LIST="${1:-$HOME/.dotfiles/apps/setapp/AppList}"
SETAPP_DB="$HOME/Library/Application Support/Setapp/Default/Databases/Apps.sqlite"
SETAPP_LOG_DIR="$HOME/Library/Logs/Setapp"

if [[ ! -f "$SETAPP_DB" ]]; then
    echo "Setapp 尚未完成設定：找不到 ${SETAPP_DB}。"
    echo "請開啟 Setapp 並登入，然後再次執行此指令碼："
    echo "  $0 \"${APP_LIST}\""

    exit 1
fi

# Make sure Setapp is running so its install confirmation window is visible
open -a Setapp
sleep 2

installed=0

if grep -Eq '^[[:space:]]*[^#[:space:]]' "$APP_LIST" 2>/dev/null; then
    echo "請在 Setapp 彈出的視窗確認安裝。"
fi

while IFS= read -r line || [[ -n "$line" ]]; do
    name="${line%%#*}"
    name="$(printf '%s' "$name" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

    [[ -z "$name" ]] && continue

    escaped="${name//\'/\'\'}"

    public_id="$(sqlite3 -readonly "$SETAPP_DB" \
        "SELECT lower(hex(ZPUBLICID)) FROM ZAPP WHERE LOWER(ZNAME) = LOWER('$escaped') AND ZBUNDLEIDENTIFIER IS NOT NULL AND ZPUBLICID IS NOT NULL LIMIT 1;")"

    if [[ -z "$public_id" || ${#public_id} -ne 32 ]]; then
        echo "警告：在 Setapp 目錄中找不到「${name}」或缺少有效 App ID。" >&2

        continue
    fi

    app_id="${public_id:0:8}-${public_id:8:4}-${public_id:12:4}-${public_id:16:4}-${public_id:20:12}"
    app_id_upper="$(printf '%s' "${app_id}" | tr '[:lower:]' '[:upper:]')"

    latest_log="$(ls -t "$SETAPP_LOG_DIR"/*.log 2>/dev/null | head -1)"
    log_offset=0

    if [[ -n "$latest_log" ]]; then
        log_offset="$(wc -l < "$latest_log" | tr -d ' ')"
    fi

    echo "正在安裝 ${name}（App ID：${app_id}）…"
    echo "等待在 Setapp 視窗確認 ${name}…"

    open "setapp://install?app_id=${app_id}"

    installed=$((installed + 1))

    # Wait for Setapp's confirmation/install flow to finish before sending the next app
    deadline=$(( $(date +%s) + 600 ))
    flow_finished=0

    while (( $(date +%s) < deadline )); do
        latest_log="$(ls -t "$SETAPP_LOG_DIR"/*.log 2>/dev/null | head -1)"

        if [[ -n "$latest_log" ]] && awk -v start="$log_offset" -v needle="Install flow finished for appID=${app_id_upper}" '
            NR > start && index($0, needle) { found = 1; exit }
            END { exit(found ? 0 : 1) }
        ' "$latest_log"; then
            flow_finished=1
            break
        fi

        sleep 1
    done

    if (( flow_finished == 0 )); then
        echo "警告：等待 ${name} 的 Setapp 確認或安裝逾時。" >&2
    fi
done < "$APP_LIST"

if (( installed == 0 )); then
    echo "${APP_LIST} 中沒有列出任何 Setapp 內的應用程式。"
fi
