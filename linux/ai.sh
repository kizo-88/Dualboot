#!/usr/bin/env bash
# Small Gemini API client used by the dual-boot scripts. Advice only: it never runs commands.
#
#   export GEMINI_API_KEY=...            # free key: https://aistudio.google.com/apikey
#   export GEMINI_MODEL=...              # optional, default: gemini-flash-latest
#
#   ai.sh ask "why does GRUB not show Windows?"
#   ai.sh review  < plan.txt             second opinion on an install plan
#   ai.sh explain CMD EXIT_CODE LOGFILE  explain a failed step
set -euo pipefail

MODEL=${GEMINI_MODEL:-gemini-flash-latest}
ENDPOINT="https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent"

SYSTEM_PROMPT='You help a user install Arch Linux next to Windows on a UEFI PC (GRUB, os-prober, Windows EFI partition shared and mounted at /boot/efi), working from the Arch live USB as root. Answer briefly and concretely, using commands the user can copy. Never suggest formatting, deleting, moving or resizing an existing partition, and never suggest writing to the EFI partition other than mounting it or running grub-install. If something in the input looks dangerous or wrong, start your answer with "STOP:" and explain why.'

# stdin: the user prompt. stdout: the model's answer.
gemini() {
  if [[ -z ${GEMINI_API_KEY:-} ]]; then
    echo "GEMINI_API_KEY is not set. Get a key at https://aistudio.google.com/apikey and run: export GEMINI_API_KEY=..." >&2
    return 2
  fi
  command -v python3 >/dev/null || { echo "python3 is needed for ai.sh" >&2; return 2; }

  local body resp
  body=$(SYSTEM_PROMPT="$SYSTEM_PROMPT" python3 -I -c '
import json, os, sys
print(json.dumps({
    "systemInstruction": {"parts": [{"text": os.environ["SYSTEM_PROMPT"]}]},
    "contents": [{"role": "user", "parts": [{"text": sys.stdin.read()}]}],
    "generationConfig": {"temperature": 0.2},
}))')

  # The key goes in a header read from a pipe, so it never shows up in `ps`.
  resp=$(curl -sS --max-time 120 -X POST "$ENDPOINT" \
    -H "Content-Type: application/json" \
    -H @<(printf 'x-goog-api-key: %s\n' "$GEMINI_API_KEY") \
    --data-binary @- <<<"$body")

  python3 -I -c '
import json, sys
try:
    r = json.loads(sys.stdin.read())
except ValueError:
    sys.exit("Gemini returned something that is not JSON.")
if "error" in r:
    sys.exit("Gemini error: " + str(r["error"].get("message", r["error"])))
try:
    parts = r["candidates"][0]["content"]["parts"]
except (KeyError, IndexError):
    sys.exit("Unexpected Gemini response: " + json.dumps(r)[:400])
print("".join(p.get("text", "") for p in parts if not p.get("thought")).strip())
' <<<"$resp"
}

show() {
  local answer
  answer=$(gemini) || return $?
  printf '\n----- Gemini (%s) -----\n%s\n----- AI advice: check it before running anything -----\n\n' "$MODEL" "$answer"
}

strip_colors() { sed 's/\x1b\[[0-9;]*[A-Za-z]//g'; }

case ${1:-} in
  ask)
    shift
    [[ $# -gt 0 ]] || { echo "usage: ai.sh ask \"question\"" >&2; exit 2; }
    printf '%s\n' "$*" | show
    ;;
  review)
    {
      echo "Review this Arch Linux dual-boot install plan before it runs."
      echo "Check: is the free space really unallocated, is the EFI partition the one with Windows Boot Manager,"
      echo "will any Windows/recovery partition be touched, is anything likely to fail (BitLocker, RAID/VMD, small ESP)?"
      echo "Reply with OK or STOP on the first line, then at most 8 short bullet points."
      echo
      strip_colors
    } | show
    ;;
  explain)
    [[ $# -ge 4 ]] || { echo "usage: ai.sh explain CMD EXIT_CODE LOGFILE" >&2; exit 2; }
    {
      echo "A step of the Arch Linux dual-boot installer failed."
      echo "Failed command: $2"
      echo "Exit code: $3"
      echo "Explain the most likely cause and the exact commands to fix it, then how to resume."
      echo
      echo "Last 80 lines of the log:"
      tail -n 80 "$4" | strip_colors
    } | show
    ;;
  *)
    sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
    exit 2
    ;;
esac
