#!/bin/bash
# install.sh — install the agent-skills skills into the skills directory of
# every supported agent found in $HOME (~/.claude, ~/.agents, ~/.codex,
# ~/.copilot, ~/.cursor, ~/.gemini, ~/.gemini/config, ~/.junie, ~/.pi/agent,
# ~/.qwen, ~/.config/opencode).
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/bopbi/agent-skills/HEAD/install.sh | bash
#   ./install.sh                      # run from a repo checkout
#
# Output mirrors `android init`: one "Skill '<name>' installed to <path>" line
# per installed skill. Safe to re-run — same-named copies are merged over the
# installed version. Skills already present in the target directories that are
# not from this repo are left alone.
#
# Runtime dependencies: bash, plus curl and tar only in the piped mode (the
# one-liner fetches the repo as a tarball; running from a checkout needs
# neither).
set -euo pipefail

# Overridable for testing or mirrors; the default tracks the latest release.
: "${TARBALL_URL:=https://github.com/bopbi/agent-skills/releases/latest/download/agent-skills-main.tar.gz}"

print_phase() {
  printf '\n== %s ==\n' "$1"
}

print_item() {
  printf '  - %s: %s\n' "$1" "$2"
}

cleanup_work_dir() {
  local status=$?
  if [ -n "${WORK_DIR:-}" ]; then
    if [ "$status" -ne 0 ] || [ -n "${AGENT_SKILLS_KEEP:-}" ]; then
      printf '\nTemporary files remain: %s\n' "$WORK_DIR"
      printf 'Remove them: rm -rf -- "%s"\n' "$WORK_DIR"
    else
      rm -rf -- "$WORK_DIR"
    fi
  fi
}

print_phase "agent-skills installer"

# --- Locate the skill source -------------------------------------------------
# Prefer the copy next to this script (a repo checkout). When piped into bash,
# fetch the repo tarball into a temp dir instead; the temp dir is auto-removed
# on success, and kept on failure or when AGENT_SKILLS_KEEP=1.
SOURCE_ROOT=""
SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)"
if [ -n "$SELF_DIR" ] && [ -f "$SELF_DIR/ask/SKILL.md" ]; then
  print_phase "Acquire skills"
  print_item "Source" "local checkout"
  if [ ! -f "$SELF_DIR/MODEL_TIERS.md" ]; then
    echo "error: model-tier policy not found beside local skills" >&2
    exit 1
  fi
  SOURCE_ROOT="$SELF_DIR"
else
  print_phase "Acquire skills"
  print_item "Source" "release tarball"
  command -v curl >/dev/null 2>&1 || { echo "error: curl is required to fetch the skills tarball" >&2; exit 1; }
  command -v tar  >/dev/null 2>&1 || { echo "error: tar is required to unpack the skills tarball" >&2; exit 1; }
  WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/agent-skills-install.XXXXXX")"
  trap cleanup_work_dir EXIT
  curl -fsSL "$TARBALL_URL" | tar -xz --strip-components 1 -C "$WORK_DIR"
  if [ ! -f "$WORK_DIR/ask/SKILL.md" ] || [ ! -f "$WORK_DIR/MODEL_TIERS.md" ]; then
    echo "error: skills or model-tier policy not found after unpacking (is $TARBALL_URL valid?)" >&2
    exit 1
  fi
  SOURCE_ROOT="$WORK_DIR"
fi

# --- Discover skills: top-level directories containing SKILL.md --------------
skills=""
for skill_path in "$SOURCE_ROOT"/*/; do
  [ -f "$skill_path/SKILL.md" ] || continue
  skill_name="${skill_path%/}"
  skill_name="${skill_name##*/}"
  skills="$skills $skill_name"
done
if [ -z "$skills" ]; then
  echo "error: no skills (directories containing SKILL.md) found in $SOURCE_ROOT" >&2
  exit 1
fi

# --- Install into each detected agent ----------------------------------------
# name:home[:markers] — skills always go in <home>/skills/.
# Markers are comma-separated $HOME-relative directories that can identify an
# agent before its skills home exists.
# claude      → ~/.claude/skills                  Claude Code
# agents      → ~/.agents/skills                 shared convention
# codex       → ~/.codex/skills                  OpenAI Codex CLI
# copilot     → ~/.copilot/skills                GitHub Copilot CLI
# cursor      → ~/.cursor/skills                 Cursor
# gemini      → ~/.gemini/skills                 Gemini CLI
# antigravity → ~/.gemini/config/skills          Google Antigravity
# junie       → ~/.junie/skills                  JetBrains Junie
# pi          → ~/.pi/agent/skills               Pi
# qwen        → ~/.qwen/skills                   Qwen Code (best-known path)
# opencode    → ~/.config/opencode/skills        opencode
PROVIDERS="claude:.claude agents:.agents codex:.codex copilot:.copilot cursor:.cursor gemini:.gemini antigravity:.gemini/config:.gemini/antigravity,.gemini/antigravity-cli,.antigravity-ide junie:.junie pi:.pi/agent qwen:.qwen opencode:.config/opencode"

installed=0
targets=0
print_phase "Install skills"
for entry in $PROVIDERS; do
  provider="${entry%%:*}"
  rest="${entry#*:}"
  case "$rest" in
    *:*)
      provider_home="${rest%%:*}"
      markers="${rest#*:}"
      ;;
    *)
      provider_home="$rest"
      markers=""
      ;;
  esac
  agent_home="$HOME/$provider_home"
  detected=0
  [ -d "$agent_home" ] && detected=1
  if [ "$detected" -eq 0 ] && [ -n "$markers" ]; then
    old_ifs="$IFS"
    IFS=","
    for marker in $markers; do
      [ -d "$HOME/$marker" ] && detected=1 && break
    done
    IFS="$old_ifs"
  fi
  [ "$detected" -eq 1 ] || continue
  targets=$((targets + 1))
  skills_dir="$agent_home/skills"
  mkdir -p "$skills_dir"
  mkdir -p "$skills_dir/model-tier-data"
  cp -p "$SOURCE_ROOT/MODEL_TIERS.md" "$skills_dir/model-tier-data/MODEL_TIERS.md"
  rm -f "$skills_dir/MODEL_TIERS.md"
  print_item "Model tier policy" "$skills_dir/model-tier-data/MODEL_TIERS.md"
  for skill_name in $skills; do
    cp -Rp "$SOURCE_ROOT/$skill_name" "$skills_dir/"
    print_item "Skill '$skill_name'" "$skills_dir/$skill_name"
    installed=$((installed + 1))
  done
done

if [ "$installed" -eq 0 ]; then
  printf '\nNo installation performed: no supported agent directories found in %s\n' "$HOME" >&2
  exit 0
fi

# --- Optional dependency note ------------------------------------------------
# pr-triage and pr-resolve shell out to gh and jq at run time (see README).
if ! command -v gh >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1; then
  echo "Warning: pr-triage and pr-resolve need 'gh' (GitHub CLI, authenticated) and 'jq' on PATH." >&2
fi
if ! command -v rex >/dev/null 2>&1 || ! command -v copilot >/dev/null 2>&1; then
  echo "Warning: review-loop needs 'rex' and an authenticated 'copilot' on PATH, Rex skill guidance, and a live Rex server/session. The Rex app is optional." >&2
fi

print_phase "Complete"
printf 'Installed %d skills to %d detected targets.\n' "$installed" "$targets"
