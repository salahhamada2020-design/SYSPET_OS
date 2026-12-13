# SysPet - Bug Stories

## Bug 1: Dashboard Waiting for System Readings

Problem: The dashboard displayed "Waiting for the first system reading" instead of showing live system information.

Initial thought: The Collector might not be running or generating data.

Actual cause: The JavaScript dashboard was requesting JSON files using incorrect relative paths.

Fix: Updated the file paths in `web/app.js` to access the data folder correctly.

Verification: Refreshed the browser and confirmed that the live metrics appeared.

## Bug 2: Missing First Sample in JSON History

Problem: The JSON history could skip the first data sample when displaying the latest 120 records.

Initial thought: The Collector might not be recording all measurements.

Actual cause: The script used `NR>1` after applying `tail -n 120`. If the CSV header was no longer included, the first actual data row was incorrectly skipped.

Fix: Replaced the condition with `$1 ~ /^[0-9]+$/` to process rows with numeric timestamps.

Verification: Ran `bash -n collector/collect.sh` and confirmed that the script had no syntax errors.

## Bug 3: Repeated Authentication Alerts

Problem: Guard-Dog repeatedly generated the same authentication alert.

Initial thought: New authentication failures might be happening every time the script checked the logs.

Actual cause: The script scanned the same log entries repeatedly, so old matching events could trigger duplicate alerts.

Fix: Identified the need to track previously processed log entries so that the same event is not reported repeatedly. Record the final implementation here after testing it.

Verification: Test the Guard-Dog again and record whether duplicate alerts have stopped.