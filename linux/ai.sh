#!/usr/bin/env bash
# Small Gemini API client used by the dual-boot scripts.
# Gemini can SUGGEST commands; each one runs only after you press y, and a safety
# check blocks anything that partitions, formats, deletes, reboots or touches passwords.
#
#   export GEMINI_API_KEY=...            # free key: https://aistudio.google.com/apikey
#   export GEMINI_MODEL=...              # optional, default: gemini-flash-latest
#   export AI_RUN=0                      # optional: advice only, never offer to run commands
#
#   ai.sh ask "why does GRUB not show Windows?"     answer only
#   ai.sh solve "no Wi-Fi after first boot"         suggests commands, runs each after y
#   ai.sh review  < plan.txt                        second opinion on an install plan
#   ai.sh fix CMD EXIT_CODE LOGFILE                 explain a failed step + suggest fix commands
#   ai.sh explain CMD EXIT_CODE LOGFILE             explain a failed step (no commands)
#   ai.sh check "command"                           test the safety check on a command
set -euo pipefail

MODEL=${GEMINI_MODEL:-gemini-flash-latest}
ENDPOINT="https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent"
MAX_ROUNDS=3

ALLOWED_TOOLS="lsblk blkid findmnt df du ls cat head tail grep wc stat file uname free lspci lsusb dmesg journalctl ip ping ss resolvectl iwctl nmcli rfkill dhcpcd systemctl timedatectl hwclock pacman pacman-key reflector efibootmgr os-prober grub-install grub-mkconfig mkinitcpio locale-gen mount umount modprobe sync sleep echo true"

SYSTEM_PROMPT='You help a user install Arch Linux next to Windows on a UEFI PC (GRUB, os-prober, Windows EFI partition shared and mounted at /boot/efi), usually from the Arch live USB as root. Answer briefly and concretely. Never suggest formatting, deleting, moving or resizing an existing partition, and never suggest writing to the EFI partition other than mounting it or running grub-install. If something in the input looks dangerous or wrong, start your answer with "STOP:" and explain why.'

# stdin: the user prompt. stdout: the model's answer (text, or JSON when JSON_MODE=1).
gemini() {
  if [[ -z ${GEMINI_API_KEY:-} ]]; then
    echo "GEMINI_API_KEY is not set. Get a key at https://aistudio.google.com/apikey and run: export GEMINI_API_KEY=..." >&2
    return 2
  fi
  command -v python3 >/dev/null || { echo "python3 is needed for ai.sh" >&2; return 2; }

  local body resp
  body=$(SYSTEM_PROMPT="$SYSTEM_PROMPT" JSON_MODE="${JSON_MODE:-0}" python3 -I -c '
import json, os, sys
gen = {"temperature": 0.2}
if os.environ["JSON_MODE"] == "1":
    gen["responseMimeType"] = "application/json"
    gen["responseSchema"] = {
        "type": "OBJECT",
        "properties": {
            "explanation": {"type": "STRING"},
            "commands": {"type": "ARRAY", "items": {"type": "STRING"}},
        },
        "required": ["explanation", "commands"],
    }
print(json.dumps({
    "systemInstruction": {"parts": [{"text": os.environ["SYSTEM_PROMPT"]}]},
    "contents": [{"role": "user", "parts": [{"text": sys.stdin.read()}]}],
    "generationConfig": gen,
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

# check_cmd "command" -> prints "OK" or "BLOCKED: reason"; exit 0 only if OK
check_cmd() {
  ALLOWED_TOOLS="$ALLOWED_TOOLS" python3 -I - "$1" <<'PY'
import os, re, shlex, sys

cmd = sys.argv[1].strip()
allowed = set(os.environ["ALLOWED_TOOLS"].split())

def blocked(reason):
    print("BLOCKED: " + reason)
    sys.exit(1)

if not cmd:
    blocked("empty command")
if "\n" in cmd:
    blocked("more than one line")

# Which programs may run is decided by the allowlist below. These patterns catch
# dangerous uses of allowed programs and tricks that would hide another program.
deny = [
    (r"\$\(|`|<\(|>\(|\beval\b|\bexec\b|\bxargs\b|\bsource\b|(^|[\s;&|])\.\s", "it hides or runs other code"),
    (r"systemctl\s+(\S+\s+)*(reboot|poweroff|halt|kexec|isolate|rescue|emergency|suspend|hibernate|kill)\b",
     "it restarts, stops or kills things"),
    (r"efibootmgr\b.*(\s-B\b|--delete-bootnum|\s-c\b|--create|\s-b\b|--bootnum|\s-A\b|--inactive|\s-a\b|--active)",
     "it creates, deletes or changes UEFI boot entries (only reading and reordering is allowed)"),
    (r"pacman\b.*(\s-R\w*|\s-U\w*|--remove|--upgrade|--dbpath|--root|\s-r\b)", "it removes packages or installs from files"),
    (r"mount\b.*(--bind|--move|--rbind|remount)", "it remounts or moves mounts"),
    (r"grub-install\b.*--removable", "it overwrites the firmware's fallback boot file"),
    (r"grub-install\b.*--bootloader-id[=\s]+\S*(microsoft|boot\b)", "it would write into the Windows or fallback boot folder"),
    (r"mkinitcpio\b.*(\s-g\b|--generate|\s-c\b|--config|\s-d\b|--generatedir)", "it writes the image to a custom path"),
    (r"(\s-o|--output)[=\s]*\S*(efi|EFI|Microsoft)", "it writes output into the EFI partition"),
]
for pattern, reason in deny:
    if re.search(pattern, cmd, re.IGNORECASE):
        blocked(reason)
# Tools that write a file may only write their normal file.
if re.search(r"grub-mkconfig\b", cmd) and not re.search(r"grub-mkconfig\s+(-o|--output=?)\s*/boot/grub/grub\.cfg(\s|$)", cmd):
    blocked("grub-mkconfig may only write /boot/grub/grub.cfg")
if re.search(r"reflector\b.*--save", cmd) and not re.search(r"--save[=\s]+/etc/pacman\.d/mirrorlist(\s|$)", cmd):
    blocked("reflector may only save to /etc/pacman.d/mirrorlist")

# Only harmless redirections are allowed.
stripped = re.sub(r"(\d?>&\d|&?>\s*/dev/null|\d?>\s*/dev/null)", "", cmd)
if ">" in stripped or "<" in stripped:
    blocked("it reads or writes files with < or >")

for segment in re.split(r"&&|\|\||;|\|", cmd):
    try:
        words = shlex.split(segment)
    except ValueError:
        blocked("it has unbalanced quotes")
    while words and re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*=\S*", words[0]):
        words = words[1:]                       # LANG=C cmd
    while words and words[0] in ("sudo", "env", "command", "time"):
        words = words[1:]
    if words and words[0] == "arch-chroot":
        if len(words) < 3 or words[1] != "/mnt":
            blocked("arch-chroot is only allowed as: arch-chroot /mnt <command>")
        words = words[2:]
    if not words:
        continue
    tool = os.path.basename(words[0])
    if tool not in allowed:
        blocked(f"'{tool}' is not on the list of allowed tools")
print("OK")
PY
}

# run_suggestions JSON -> prints explanation, runs each allowed command after y.
# Writes a summary of what ran to $RESULTS (for the next round).
run_suggestions() {
  local json=$1 n i cmd verdict answer rc out
  python3 -I -c 'import json,sys; d=json.loads(sys.argv[1]); print(d.get("explanation","").strip())' "$json" |
    sed 's/^/  /'
  n=$(python3 -I -c 'import json,sys; print(len(json.loads(sys.argv[1]).get("commands",[])))' "$json")
  : >"$RESULTS"
  if ((n == 0)); then echo "  (no commands suggested)"; return 0; fi
  if [[ ${AI_RUN:-1} == 0 ]]; then
    echo "  Suggested commands (AI_RUN=0, so not offered to run):"
  fi
  for ((i = 0; i < n; i++)); do
    cmd=$(python3 -I -c 'import json,sys; print(json.loads(sys.argv[1])["commands"][int(sys.argv[2])])' "$json" "$i")
    printf '\n  [%d/%d] %s\n' $((i + 1)) "$n" "$cmd"
    if [[ ${AI_RUN:-1} == 0 ]]; then continue; fi
    if ! verdict=$(check_cmd "$cmd"); then
      printf '        %s. Not run. If you are sure, type it yourself.\n' "$verdict"
      printf 'Command: %s\nResult: blocked by safety check (%s)\n\n' "$cmd" "$verdict" >>"$RESULTS"
      continue
    fi
    read -r -p "        Run it? [y/N/q] " answer </dev/tty
    case $answer in
      [Yy]) ;;
      [Qq]) printf 'Command: %s\nResult: user stopped here\n\n' "$cmd" >>"$RESULTS"; break ;;
      *) printf 'Command: %s\nResult: user skipped it\n\n' "$cmd" >>"$RESULTS"; continue ;;
    esac
    out=$(mktemp)
    set +e
    bash -c "$cmd" 2>&1 | tee "$out"
    rc=${PIPESTATUS[0]}
    set -e
    printf '        -> exit %d\n' "$rc"
    { printf 'Command: %s\nExit code: %d\nOutput (last 30 lines):\n' "$cmd" "$rc"; tail -n 30 "$out" | strip_colors; echo; } >>"$RESULTS"
    rm -f "$out"
  done
}

# agent_loop PROMPT_FILE -> up to MAX_ROUNDS of: ask Gemini, run approved commands, send results back
agent_loop() {
  local prompt_file=$1 round json
  RESULTS=$(mktemp)
  trap 'rm -f "$RESULTS"' RETURN
  for ((round = 1; round <= MAX_ROUNDS; round++)); do
    json=$(JSON_MODE=1 gemini <"$prompt_file") || return $?
    if ! python3 -I -c 'import json,sys; json.loads(sys.argv[1])' "$json" 2>/dev/null; then
      printf '\n----- Gemini (%s) -----\n%s\n' "$MODEL" "$json"
      return 0
    fi
    printf '\n----- Gemini (%s), round %d/%d -----\n' "$MODEL" "$round" "$MAX_ROUNDS"
    run_suggestions "$json"
    echo "----- AI suggestions: each command only ran if you pressed y -----"
    [[ -s $RESULTS ]] || break
    [[ ${AI_RUN:-1} != 0 ]] || break
    ((round < MAX_ROUNDS)) || break
    read -r -p "Send the results back to Gemini for the next step? [y/N] " answer </dev/tty
    [[ $answer =~ ^[Yy]$ ]] || break
    { cat "$prompt_file"; echo; echo "Results of round $round:"; cat "$RESULTS"; } >"$prompt_file.next"
    mv "$prompt_file.next" "$prompt_file"
  done
}

command_rules() {
  cat <<EOF
Reply as JSON with "explanation" (at most 6 short lines: the likely cause, and what your commands do)
and "commands" (0 to 5 shell commands, one per item, run in order as root, one line each).
Start with read-only checks when the cause is unclear. Only use these tools: $ALLOWED_TOOLS.
Never partition, format, delete, move or copy files, reboot, change passwords or download anything.
No pipes into a shell, no \$(...), no backticks, no > or < redirection except 2>&1 and >/dev/null.
${AI_CONTEXT:-If the new Arch system is mounted at /mnt, run commands for it as: arch-chroot /mnt <command>.}
If the fix needs something outside these rules, return no commands and explain what the user should do by hand.
EOF
}

system_snapshot() {
  echo "Live USB: $([[ -d /run/archiso ]] && echo yes || echo no)"
  echo "Kernel: $(uname -r)"
  echo; echo "Disks:"; lsblk -o NAME,SIZE,FSTYPE,PARTTYPENAME,MOUNTPOINTS 2>&1 | head -n 40
  echo; echo "Network:"; ip -br addr 2>&1 | head -n 20
  if command -v efibootmgr >/dev/null; then echo; echo "UEFI boot entries:"; efibootmgr 2>&1 | head -n 20; fi
}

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
  fix)
    [[ $# -ge 4 ]] || { echo "usage: ai.sh fix CMD EXIT_CODE LOGFILE" >&2; exit 2; }
    prompt=$(mktemp)
    {
      echo "A step of the Arch Linux dual-boot installer failed. Suggest commands that fix the cause,"
      echo "so the user can retry the step."
      echo "Failed command: $2"
      echo "Exit code: $3"
      echo
      command_rules
      echo
      echo "Last 80 lines of the log:"
      tail -n 80 "$4" | strip_colors
    } >"$prompt"
    agent_loop "$prompt"
    rm -f "$prompt"
    ;;
  solve)
    shift
    [[ $# -gt 0 ]] || { echo "usage: ai.sh solve \"describe the problem\"" >&2; exit 2; }
    prompt=$(mktemp)
    {
      echo "Problem described by the user: $*"
      echo
      command_rules
      echo
      echo "System information:"
      system_snapshot
    } >"$prompt"
    agent_loop "$prompt"
    rm -f "$prompt"
    ;;
  check)
    shift
    check_cmd "$*"
    ;;
  *)
    sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'
    exit 2
    ;;
esac
