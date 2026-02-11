#!/usr/bin/env bash

# Paths and settings
DB="/etc/pihole/pihole-FTL.db"
THRESHOLD_SECONDS=$((3 * 3600))  # 3 hours
LOGFILE="/var/log/pihole-watchdog.log"

# Helper: log to file and stdout
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $*" | tee -a "$LOGFILE"
}

if [[ ! -f "$DB" ]]; then
    log "Database file $DB missing → assuming dead, rebooting"
    /sbin/reboot
    exit 0
fi

# Get last timestamp (may come back as float like 1770779008.99168)
last_ts_raw=$(sudo pihole-FTL sqlite3 "$DB" "SELECT MAX(timestamp) FROM queries LIMIT 1;" 2>/dev/null)

now=$(date +%s)

if [[ -z "$last_ts_raw" || "$last_ts_raw" = "NULL" ]]; then
    # No queries ever logged
    if pgrep -x "pihole-FTL" > /dev/null; then
        log "No queries ever logged (empty DB), but pihole-FTL is running → skipping reboot for now"
        exit 0
    else
        log "No queries logged AND pihole-FTL not running → rebooting"
        /sbin/reboot
        exit 0
    fi
fi

# Handle possible float → take floor to get integer seconds
# Use awk for safe flooring/trimming (handles both int and float strings)
last_ts=$(echo "$last_ts_raw" | awk '{print int($1)}')

# Validate it's now a clean integer
if ! [[ "$last_ts" =~ ^[0-9]+$ ]]; then
    log "Unexpected/non-numeric output from DB query after processing: '$last_ts_raw' (→ '$last_ts') → skipping this check"
    exit 1
fi

age=$((now - last_ts))

if (( age > THRESHOLD_SECONDS )); then
    log "No DNS queries in over 3 hours (last: $((age / 3600))h $(( (age % 3600) / 60 ))min ago) → rebooting"
    /sbin/reboot
else
    log "OK - last query was $((age / 60)) minutes ago (timestamp ~$last_ts)"
fi