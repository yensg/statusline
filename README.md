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

## Usage

Once installed, the statusline renders automatically at the bottom of every
Claude Code session — no commands to run. Each segment:

| Segment | Example | Meaning |
|---|---|---|
| Model + context | `Opus 4.8 (1M context)` | Active model and its context-window size |
| Context bar | `[███░░░░░░░░░] ctx:33%` | How much of the context window is used |
| Session timer | `1h20m` | Elapsed time since this session started |
| 5h limit | `5h:11% ↻4:20PM` | 5-hour rate-limit usage and reset clock time |
| 7d limit | `7d:1% ↻Jul1·4AM` | 7-day rate-limit usage and reset date + time |
| Caveman badge | `caveman` | Shown only if the caveman skill is active (optional) |
| Project | `project:/path/...` | Working directory of the session |

Segments whose data the harness doesn't provide (e.g. rate limits on some
plans) are skipped — the line stays clean.

### Customizing

Edit `~/.claude/statusline-command.sh`:

- **Colors** — change the ANSI vars near the top (`BRIGHT_YELLOW`, `GREEN`,
  `DIM`, `WHITE`).
- **Reset-time format** — edit the `fmt_epoch` format strings: 5h uses
  `'+%-I:%M%p'` (clock time), 7d uses `'+%b%-d·%-I%p'` (date + time). Any
  `strftime` format works (e.g. `'+%H:%M'` for 24-hour).
- **Bar width** — change `12` in the context-bar loop.
- **Drop a segment** — delete its block in the "Assemble line 1" section.

Changes take effect on the next statusline render (no restart needed).

## Notes

- **Caveman badge** only appears if `~/.claude/.caveman-active` exists (part of a
  separate caveman skill). Without that file, the badge is simply omitted — no
  action needed.
- Reset times use your machine's local timezone. 5h shows clock time
  (`4:20PM`); 7d shows date + time (`Jul1·4AM`).
- If a field (rate limits, etc.) is missing from the harness, that segment is
  skipped gracefully.
