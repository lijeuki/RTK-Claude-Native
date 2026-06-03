# RTK Claude Native Hook

A `PreToolUse` hook for [Claude Code](https://claude.ai/code) that intercepts the **native Read, Grep, and Glob tools** and routes them through [RTK (Rust Token Killer)](https://github.com/rtk-ai/rtk) for compact output.

RTK's built-in Bash hook already rewrites shell commands — but Claude Code's native tools (Read, Grep, Glob) bypass it entirely. This hook fills that gap.

## Token savings

| Tool intercepted | RTK command used       | Typical savings |
|------------------|------------------------|-----------------|
| `Read`           | `rtk read <file>`      | ~60%            |
| `Grep`           | `rtk grep <pat> <path>`| ~75%            |
| `Glob`           | `rtk find <path> -name`| ~70%            |

## Prerequisites

- [Claude Code](https://claude.ai/code) installed
- [RTK v0.27+](https://github.com/rtk-ai/rtk/releases) on your `PATH`
- `bash` and `python3` available in your shell

### Install RTK

**macOS / Linux:**
```bash
curl -sSL https://github.com/rtk-ai/rtk/releases/latest/download/install.sh | bash
```

**Windows (Git Bash):**

Download the latest `rtk-x86_64-pc-windows-msvc.zip` from [RTK releases](https://github.com/rtk-ai/rtk/releases), extract `rtk.exe`, and place it somewhere on your `PATH` (e.g. `~/.local/bin/`).

## Installation

### 1. Copy the hook script

```bash
mkdir -p ~/.claude/scripts
curl -sSL https://raw.githubusercontent.com/lijeuki/RTK-Claude-Native/main/rtk-native-hook.sh \
  -o ~/.claude/scripts/rtk-native-hook.sh
chmod +x ~/.claude/scripts/rtk-native-hook.sh
```

### 2. Wire it into Claude Code settings

Add the following to `~/.claude/settings.json` (merge with your existing `hooks` block if you already have one):

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "command": "rtk hook claude"
          }
        ]
      },
      {
        "matcher": "Read|Grep|Glob",
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/scripts/rtk-native-hook.sh"
          }
        ]
      }
    ]
  }
}
```

> **Windows users:** replace `~` with the full path, e.g.  
> `"command": "bash /c/Users/<you>/.claude/scripts/rtk-native-hook.sh"`

### 3. (Optional) Also add the RTK Bash hook

If you haven't already, the `"matcher": "Bash"` entry above routes all Bash tool calls through `rtk hook claude`, which auto-rewrites commands like `git log`, `grep`, `docker ps`, etc. Both hooks stack cleanly.

## How it works

Claude Code fires a `PreToolUse` event before every tool call. The hook reads the JSON payload from stdin, identifies the tool name, runs the RTK equivalent, then **exits with code 2** to block the native tool — Claude receives the compact RTK output instead.

```
Claude wants to run: Read { file_path: "src/app.ts" }
         ↓
Hook intercepts → runs: rtk read src/app.ts
         ↓
Exit 2 → native Read is blocked
Claude sees: compact file content (60% fewer tokens)
```

Non-matching tools (`Edit`, `Write`, `Bash`, etc.) exit 0 and pass through untouched.

## Partial reads

When Claude requests a byte range (`offset` + `limit` on Read), the hook falls back to `sed` line slicing since RTK doesn't support partial reads. The full RTK filter is still applied when no range is specified.

## Limitations

- The hook intercepts at the **PreToolUse** stage — it cannot modify output from tools that have already run.
- Claude Code's built-in Read/Grep/Glob see a **"blocked"** result, not a "success". Claude handles this gracefully (it receives and uses the content), but you may occasionally see "the tool was blocked" framing in verbose mode.
- `Glob` pattern conversion strips `**/` prefixes and uses `-name` matching. Very complex nested glob patterns may not translate perfectly.

## Uninstall

Remove the `"matcher": "Read|Grep|Glob"` block from `~/.claude/settings.json` and delete the script:

```bash
rm ~/.claude/scripts/rtk-native-hook.sh
```

## Credits

Built on top of [RTK by rtk-ai](https://github.com/rtk-ai/rtk). This repo only provides the Claude Code hook bridge for native tools.

## License

MIT
