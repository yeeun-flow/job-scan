#!/usr/bin/env bash
# Blocks commits that contain secrets or forbidden files.
# Usage: scripts/check_secrets.sh            (checks staged changes)
#        scripts/check_secrets.sh --all      (checks every tracked file)
set -euo pipefail

mode="${1:-staged}"
fail=0

if [ "$mode" = "--all" ]; then
  files=$(git ls-files)
else
  files=$(git diff --cached --name-only --diff-filter=ACMR)
fi

[ -z "$files" ] && exit 0

# 1) Forbidden file names
forbidden='(^|/)\.env($|\.)|(^|/)\.envrc$|(^|/)secrets/|(^|/)credentials|\.pem$|\.key$|\.p12$|\.pfx$|cookies.*\.json$|storage-state.*\.json$|auth-state.*\.json$|service-account.*\.json$'
while IFS= read -r f; do
  case "$f" in
    *.env.example|*.env.*.example) continue ;;
  esac
  if printf '%s\n' "$f" | grep -Eq "$forbidden"; then
    echo "BLOCKED file: $f (secret/credential file must not be committed)"
    fail=1
  fi
done <<< "$files"

# 2) Secret patterns in content
patterns=(
  'sk-ant-[A-Za-z0-9_-]{20,}'                         # Anthropic
  'sk-(proj-)?[A-Za-z0-9_-]{32,}'                     # OpenAI
  'pa-[A-Za-z0-9_-]{30,}'                             # Voyage
  'sbp_[A-Za-z0-9]{30,}'                              # Supabase access token
  'sb_(secret|publishable)_[A-Za-z0-9_-]{20,}'        # Supabase new API keys
  'eyJ[A-Za-z0-9_-]{20,}\.eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{10,}'  # JWT (Supabase anon/service_role)
  'postgres(ql)?://[^:@/ ]+:[^@/ ]+@'                 # DB URL with password
  'gh[pousr]_[A-Za-z0-9]{30,}'                        # GitHub token
  'github_pat_[A-Za-z0-9_]{30,}'                      # GitHub fine-grained token
  'AKIA[0-9A-Z]{16}'                                  # AWS access key
  'xox[abposr]-[A-Za-z0-9-]{10,}'                     # Slack token
  'discord(app)?\.com/api/webhooks/[0-9]+/[A-Za-z0-9_-]+'  # Discord webhook
  'hooks\.slack\.com/services/[A-Za-z0-9/]+'          # Slack webhook
  '-----BEGIN [A-Z ]*PRIVATE KEY-----'                # private keys
  '(api[_-]?key|secret|password|token)["'"'"' ]*[:=]["'"'"' ]*[A-Za-z0-9_\-]{24,}'  # generic assignment
)

while IFS= read -r f; do
  [ -f "$f" ] || continue
  case "$f" in
    scripts/check_secrets.sh) continue ;;  # this file holds the patterns themselves
  esac
  if [ "$mode" = "--all" ]; then
    content=$(cat "$f" 2>/dev/null || true)
  else
    content=$(git show ":$f" 2>/dev/null || true)
  fi
  for p in "${patterns[@]}"; do
    if printf '%s' "$content" | grep -Eiq -- "$p"; then
      echo "BLOCKED secret pattern in: $f  (pattern: ${p:0:30}...)"
      fail=1
    fi
  done
done <<< "$files"

if [ "$fail" -ne 0 ]; then
  echo ""
  echo "Commit blocked. Remove the secret, move the value to .env, and if it was ever pushed, revoke the key first."
  echo "Do not bypass with --no-verify. See AGENTS.md section 1."
  exit 1
fi
