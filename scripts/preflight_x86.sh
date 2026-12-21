#!/usr/bin/env bash
# Preflight for a PLE dev-run host. Run on the candidate x86_64 Linux machine.
# Exit 0 = all hard requirements met; non-zero = list of blockers.
set -u
fail=0
check() {
  if eval "$2" >/dev/null 2>&1; then echo "PASS  $1"; else echo "FAIL  $1  -- $3"; fail=1; fi
}
echo '== PLE dev host preflight =='
check 'x86_64 arch' '[ "$(uname -m)" = x86_64 ]' 'task images are linux/amd64'
check 'Docker daemon' 'docker info --format "{{.ServerVersion}}"' 'start docker: sudo systemctl enable --now docker'
check 'Docker amd64' '[ "$(docker info --format "{{.Architecture}}" 2>/dev/null)" = x86_64 ]' 'daemon must be amd64, not arm64'
check 'Docker usable as current user' 'docker run --rm hello-world' 'add user to docker group or run as root'
check 'uv installed' 'command -v uv' 'curl -LsSf https://astral.sh/uv/install.sh | sh'
check 'Python 3.12 available via uv' 'uv python find 3.12' 'uv python install 3.12'
check 'free disk >= 30 GiB' '[ "$(df -Pm . | awk "NR==2 {print \$4}")" -ge 30720 ]' 'PLE images + artifacts need ~30 GiB'
check 'memory >= 8 GiB' '[ "$(awk "/MemTotal/ {print int(\$2/1048576)}" /proc/meminfo)" -ge 8 ]' 'harness 4 GiB + task 4 GiB'
check 'HF_TOKEN set' '[ -n "${HF_TOKEN:-}" ]' 'export HF_TOKEN=hf_... (gated dataset read token)'
check 'Hugging Face reachable' 'curl -sf --max-time 20 -H "Authorization: Bearer ${HF_TOKEN:-}" https://huggingface.co/api/whoami-v2' 'HF gated dataset must be reachable'
check 'model gateway reachable' 'curl -sf --max-time 20 "${OPENAI_BASE_URL%/v1}/models" -H "Authorization: Bearer ${OPENAI_API_KEY:-}"' 'set OPENAI_BASE_URL / OPENAI_API_KEY'
check 'git' 'command -v git' 'install git'
echo
if [ "$fail" -eq 0 ]; then echo 'READY: run the dev-set commands in RUNBOOK-x86.md'; else echo 'BLOCKED: fix FAIL lines above'; fi
exit "$fail"
