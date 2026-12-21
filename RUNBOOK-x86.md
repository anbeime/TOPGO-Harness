# RUNBOOK — Resume on an x86_64 machine

Why this exists: dev machine is Windows ARM64 (Docker aarch64). PLE task
containers are x86_64; cross-arch emulation is untested/risky, so dev runs
happen on an x86_64 machine. Follow top to bottom.

**Host choices ruled out (verified 2026-12-21)**: Cloud Studio general
workspaces do not support Docker (Tencent Cloud FAQ 1039_33505); Kaggle
Notebooks have no Docker-in-Docker (Kaggle staff, forum 724120). Use an
x86_64 Linux VM or physical host with a **local** Docker daemon; the kit
rejects remote `DOCKER_HOST`. Run `bash scripts/preflight_x86.sh` on the
candidate host first — all checks must PASS before step 1.

## 0. Get the code

```bash
git clone https://github.com/anbeime/TOPGO-Harness.git
cd TOPGO-Harness
```

## 1. Install toolchain

```bash
# uv (Linux/macOS)
curl -LsSf https://astral.sh/uv/install.sh | sh
# Docker + verify arch is x86_64
docker info --format '{{.ServerVersion}} {{.Architecture}}'   # expect: x86_64
uv tool install harbor==0.20.0 --with websockets
```

## 2. Hugging Face access

1. Browser: https://huggingface.co/datasets/google/physical-engineerings-last-exam
   — log in, accept terms (gated dataset).
2. Create READ token: Settings → Access Tokens.
3. Verify: `curl -s -H "Authorization: Bearer hf_xxx" https://huggingface.co/api/whoami-v2`

## 3. Model routing (official rules, verified 2026-12-19)

Local dev needs NO Google Cloud billing. Official Minimum Requirements #3/#4
say you may generate `artifacts/` with any self-hosted open-weight model or
personal API key, and switching `submission.yaml` back to a `google-cloud/*`
model before committing does **not** disqualify the entry. State the dev model
and judge setup in the Writeup.

- **Option A — own gateway key** (used here): `cp local.env.example local.env`,
  fill in `OPENAI_BASE_URL` / `OPENAI_API_KEY`. Keep `MODEL_NAME` identical to
  `model_api` in `submission.yaml` — the current HEAD declares
  `google-cloud/glm-5.2`, and the FreeSWITCH gateway routes that name.
- **Option B — official kit proxy**: `kit/model_proxy/start.sh`
  (needs `gcloud auth` + `VERTEXAI_PROJECT`). Optional, not required.

Note: as of 2026-12-19 the Zhiyi FreeSWITCH gateway (39.108.254.228:9000,
439 models) has glm-5.2 / claude-opus-4-5 / qwen3.5-397b, but no
gemini-4-neon. Runner-up for the rubric-required two-model comparison:
claude-opus-4-5 or qwen3.5-397b.

## 4. Sanity check: one task image first

Before running the full suite, pull one PLE task container to confirm
x86_64 images run natively:

```bash
docker pull <task-image-from-hf-repo>   # see dataset README
uv run python -m kit check ../TOPGO-Harness
```

## 5. Full dev run (29 tasks)

```bash
source local.env   # or export vars
uv run python eval/run.py --subset dev
# 6h/task is the ceiling, not the norm (leaderboard avg: 53 min/task Neon)
# ~1-2 days serial; parallelize to compress
```

## 6. Artifacts + submission

```bash
# unpack eval outputs into artifacts/ (manifest.json must be present)
uv run python -m kit artifacts ../TOPGO-Harness
```

## 7. Writeup (Kaggle, <=2000 words)

- Writeup draft ID 130908 per project notes; public URL ending in
  `/writeups/topgo-harness` returns 404 (unpublished draft, not a real entry).
  No Kaggle credentials on this machine — submit from TOP's browser.
- Replace ALL placeholder numbers with real dev results. No fabricated data.
- 3 figures: architecture / score-vs-cost curve / dev failure breakdown (29 tasks).
- Top of writeup: repo URL + `git rev-parse HEAD` (40 chars).
- Current HEAD `63a116c` declares `google-cloud/glm-5.2` (one of 11 sponsored
  models); keep it. Official rules now confirm dev artifacts from a local or
  personal-API model are allowed — disclose the model + judge in the Writeup.
- Rubric needs a two-model comparison table on the 29 dev tasks (15 pts):
  second model = claude-opus-4-5 or qwen3.5-397b.
- Stage 2: mean >= 0.138 over 56 hidden tasks x 3 runs, on the performance-cost
  Pareto frontier. Deadline 2027-01-05 23:59 UTC.

## Reference: verified facts (2026-12-07)

- Competition: Google PLE, Kaggle, $400K, deadline 2027-01-05.
  85 tasks = 29 dev + 56 hidden; Stage 1 = writeup rubric, Stage 2 = hidden.
- Official leaderboard (56 hidden, native agy harness): Neon 0.507 / $10.13 /
  53min; Opus 5.5 claude-code 0.483; Carbon 0.468; Hydrogen 0.401.
- Contract: serve.py calls `taskbridge.run(harness.solve)`; taskbridge.py is
  the official shared module (unmodified); requirements pinned
  openai==3.26.1, websockets==15.0.1.
- Kaggle Notebook CANNOT run the kit (no Docker daemon). Kaggle is only the
  writeup entry + Stage 2 hosted run.
