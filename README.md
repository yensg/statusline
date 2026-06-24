# Claude Code Custom Statusline

Two-line statusline:

![statusline screenshot](docs/statusline.png)

```
Opus 4.8 (1M context) | [███░░░░░░░░░] ctx:33% | 1h20m | 5h:11% ↻4:20PM | 7d:1% ↻Jul1·4AM | caveman
project:/path/to/your/project
```

Shows: model + context window size, live context-usage bar, session elapsed
time, 5-hour & 7-day rate-limit usage **with reset time**, optional caveman
badge, and the project path.

## Requirements

- `jq` — `brew install jq` (macOS) or `sudo apt install jq` (Linux)
- bash. Works on macOS (BSD) and Linux (GNU); `date`/`stat` are auto-detected.

## Install (automatic)

```bash
bash install.sh
```

Copies the script to `~/.claude/statusline-command.sh` and adds/merges the
`statusLine` block into `~/.claude/settings.json`. Restart Claude Code.

## Install (manual)

1. Copy `statusline-command.sh` to `~/.claude/statusline-command.sh`
2. `chmod +x ~/.claude/statusline-command.sh`
3. Add to `~/.claude/settings.json`:
   ```json
   {
     "statusLine": { "type": "command", "command": "bash ~/.claude/statusline-command.sh" }
   }
   ```
4. Restart Claude Code.

## Notes

- **Caveman badge** only appears if `~/.claude/.caveman-active` exists (part of a
  separate caveman skill). Without that file, the badge is simply omitted — no
  action needed.
- Reset times use your machine's local timezone. 5h shows clock time
  (`4:20PM`); 7d shows date + time (`Jul1·4AM`).
- If a field (rate limits, etc.) is missing from the harness, that segment is
  skipped gracefully.
