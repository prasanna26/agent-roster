# Running the weekly review on a schedule

`roster review` runs the Chief of Staff headlessly (`claude -p`, or `agy -p` with `roster review agy`) inside `~/agents`, with file edits auto-approved there. Read the prompt in `bin/roster` (`cmd_review`) before scheduling it.

If you don't schedule it, the Chief of Staff will mention once per session when the last review is more than 7 days old.

## macOS (launchd) — Mondays 09:00

Save as `~/Library/LaunchAgents/dev.agent-roster.review.plist` (replace `YOU` and the path to `roster`):

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>dev.agent-roster.review</string>
  <key>ProgramArguments</key>
  <array><string>/bin/bash</string><string>-lc</string><string>/Users/YOU/.local/bin/roster review</string></array>
  <key>StartCalendarInterval</key>
  <dict><key>Weekday</key><integer>1</integer><key>Hour</key><integer>9</integer><key>Minute</key><integer>0</integer></dict>
  <key>StandardOutPath</key><string>/Users/YOU/agents/reviews/last-run.log</string>
  <key>StandardErrorPath</key><string>/Users/YOU/agents/reviews/last-run.log</string>
</dict>
</plist>
```

```bash
launchctl load ~/Library/LaunchAgents/dev.agent-roster.review.plist
launchctl unload ~/Library/LaunchAgents/dev.agent-roster.review.plist   # to stop
```

## Linux (cron) — Mondays 09:00

```cron
0 9 * * 1 bash -lc 'roster review' >> ~/agents/reviews/last-run.log 2>&1
```
