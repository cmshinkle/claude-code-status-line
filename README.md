# Claude Code Custom Status Line

A custom status line script for [Claude Code](https://docs.anthropic.com/en/docs/claude-code) that displays model info, context window usage, session cost, git branch, and project name.

## Example Output

```
Opus 4.6 [====                ] 22% | 44.4K / 200K | $0.94 | main | my-project
```

## Layout

The status line displays seven elements separated by grey `|` dividers:

| # | Element | Color | Description |
|---|---------|-------|-------------|
| 1 | **Model name** | Bold Yellow | The active Claude model (e.g., `Opus 4.6`, `Sonnet 4.6`) |
| 2 | **Progress bar** | Green / Yellow / Red | 20-character bar showing context window fill level |
| 3 | **Percentage** | Green / Yellow / Red | Numeric percentage matching the progress bar |
| 4 | **Tokens** | Bright Magenta | Current context window tokens used vs. window size (e.g., `44.4K / 200K`) |
| 5 | **Cost** | Cyan | Cumulative API cost for the session in USD (e.g., `$0.94`) |
| 6 | **Git branch** | Bright Green | Current branch name, short SHA if detached, or `no-git` |
| 7 | **Project name** | Bright Blue | Basename of the project directory |

## How Each Value Is Calculated

### Context Window Percentage (elements 2 & 3)

Uses `context_window.used_percentage` provided directly by Claude Code. This represents how full the context window currently is — not cumulative session usage. As the conversation grows and older messages get compressed, this value reflects the current state. The progress bar color changes based on usage:

- **Green** — under 50%
- **Yellow** — 50% to 75%
- **Red** — over 75%

### Token Count (element 4)

Calculated from `context_window.current_usage` fields:

```
tokens_used = input_tokens + cache_creation_input_tokens + cache_read_input_tokens
```

This matches what the percentage represents — the actual tokens occupying the context window right now. Output tokens are excluded because they don't consume context window space. Values are formatted with `K` (thousands) or `M` (millions) suffixes for readability.

**Note:** This is different from the cumulative `total_input_tokens` and `total_output_tokens` fields, which accumulate across all API calls in a session and can exceed the context window size. Those values would not correspond to the percentage.

### Cost (element 5)

Uses `cost.total_cost_usd` — the cumulative API spend for the session, calculated by Claude Code based on actual token usage and per-token pricing for the active model. Different token types have different rates:

- **Input tokens** — standard rate
- **Output tokens** — higher rate (typically 5x input)
- **Cache read tokens** — discounted vs. regular input
- **Cache creation tokens** — slightly higher than regular input

### Git Branch (element 6)

Detected from the current working directory using `git branch --show-current`. Falls back to a short commit SHA for detached HEAD state, or displays `no-git` outside a repository.

### Project Name (element 7)

The basename of `workspace.project_dir` provided by Claude Code.

## Installation

1. Copy `statusline.sh` to `~/.claude/statusline.sh`
2. Make it executable:
   ```bash
   chmod +x ~/.claude/statusline.sh
   ```
3. Add to `~/.claude/settings.json`:
   ```json
   {
     "statusLine": {
       "type": "command",
       "command": "~/.claude/statusline.sh"
     }
   }
   ```

## Requirements

- `jq` for JSON parsing
- `git` (optional, for branch display)

## JSON Input Reference

Claude Code pipes a JSON object to the script's stdin on each refresh. The fields used by this script:

```json
{
  "model": {
    "display_name": "Opus 4.6"
  },
  "cost": {
    "total_cost_usd": 0.94
  },
  "context_window": {
    "context_window_size": 200000,
    "used_percentage": 22,
    "current_usage": {
      "input_tokens": 3,
      "cache_creation_input_tokens": 178,
      "cache_read_input_tokens": 44214
    }
  },
  "workspace": {
    "project_dir": "/path/to/project",
    "current_dir": "/path/to/project"
  }
}
```
