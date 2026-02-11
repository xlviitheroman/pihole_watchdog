# pihole_watchdog:
# Pi-hole DNS Watchdog Script
===========================

This Bash script monitors your Pi-hole server by checking the most recent DNS query timestamp in the Pi-hole long-term database (`/etc/pihole/pihole-FTL.db`). If no DNS queries have been recorded in the last 3 hours, and pihole-FTL is either not running or the database shows prolonged inactivity, the script reboots the system.

Purpose
-------
- Detects when Pi-hole's DNS resolver (pihole-FTL) has silently stopped serving queries (common on Raspberry Pi due to memory pressure, SD card issues, etc.).
- Prevents the need for manual intervention when the service hangs but the process still appears running.
- Skips reboot on fresh installs or when the long-term query database is empty (no queries ever logged).

Features
--------
- Reads the actual database instead of relying on the web UI or in-memory stats
- Handles cases where timestamp returns as float (e.g. 1770779008.99168)
- Gracefully skips action if no queries have ever been logged but FTL is running
- Logs every check to `/var/log/pihole-watchdog.log`
- Safe: won't reboot unnecessarily on new setups

Script Location (example)
-------------------------
/opt/pihole-watchdog/pihole_watchdog_reboot.sh

Recommended Cron Setup
----------------------
Run the script every hour at :20 past the hour (e.g. 1:20, 2:20, ..., 23:20).

Edit root's crontab:

    sudo crontab -e

Add this line:

    20 * * * *   /opt/pihole-watchdog/pihole_watchdog_reboot.sh >> /var/log/pihole-watchdog.log 2>&1

Alternative (daytime hours only, 7:20–23:20):

    20 7-23 * * *   /opt/pihole-watchdog/pihole_watchdog_reboot.sh >> /var/log/pihole-watchdog.log 2>&1

Quick Setup Summary
-------------------
1. Place the script in /opt/pihole-watchdog/pihole_watchdog_reboot.sh (or your preferred path)
2. Make it executable:

    sudo chmod +x /opt/pihole-watchdog/pihole_watchdog_reboot.sh

3. Test it manually:

    sudo /opt/pihole-watchdog/pihole_watchdog_reboot.sh

4. Add the cron line as shown above
5. Check logs after a few runs:

    tail -f /var/log/pihole-watchdog.log

Customization Options
---------------------
- Change threshold (e.g. 6 hours):

      THRESHOLD_SECONDS=$((6 * 3600))

- Restart pihole-FTL instead of full reboot (lighter touch):

      Replace /sbin/reboot with:
      systemctl restart pihole-FTL

      or
      pihole restartdns

Notes
-----
- Requires pihole-FTL sqlite3 access (standard on Pi-hole v5.0+)
- Database must be at /etc/pihole/pihole-FTL.db (default)
- All times use the server's local timezone
- Log file is appended to; consider logrotate if needed

This watchdog has saved many Pi-hole setups from unnoticed outages.
