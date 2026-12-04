#!/usr/bin/env bash
# PreToolUse(Bash): forces a prompt on machine-wide installs, even in auto mode,
# so the one-off vs dotfiles choice can't be skipped.
set -euo pipefail

jq -c '
  def patterns: [
    "\\bbrew\\s+(install|reinstall)\\b",
    "\\bbrew\\s+tap\\s+\\w",
    "\\bmas\\s+install\\b",
    "\\brustup\\s+((target|component)\\s+add|(toolchain\\s+)?install)\\b",
    "\\bcargo\\s+b?install\\b",
    "\\bvolta\\s+install\\b",
    "\\byarn\\s+global\\s+add\\b",
    "\\bpipx\\s+install\\b",
    "\\buv\\s+tool\\s+install\\b",
    "\\bgo\\s+install\\b",
    "\\bgem\\s+install\\b",
    "\\bclaude\\s+plugins?\\s+install\\b",
    "\\bskills\\s+add\\b"
  ];
  def global_js: test("\\b(npm|pnpm|bun)\\s+(.*\\s)?(i|install|add)\\b") and test("(^|\\s)(-g|--global)(\\s|$)");
  def install: . as $s | any(patterns[]; . as $p | $s | test($p)) or global_js;

  select(.tool_input.command // "" | [splits("&&|\\|\\||[;|\\n]")] | any(install))
  | {hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "ask",
      permissionDecisionReason: "Machine-wide install: one-off or add to dotfiles?"
    }}
'
