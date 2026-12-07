# RUNBOOK — Resume on an x86_64 machine

Why this exists: dev machine is Windows ARM64 (Docker aarch64). PLE task
containers are x86_64; cross-arch emulation is untested/risky, so dev runs
happen on an x86_64 machine. Follow top to bottom.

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

## 3. Model routing (replaces gemini-4-neon billing)

Local dev needs NO Google Cloud billing (official rules). Two options:

- **Option A — own gateway key**: `cp local.env.example local.env`, fill in
  `OPENAI_BASE_URL` / `OPENAI_API_KEY`. Any OpenAI-compatible endpoint works
  (docs/models.md: "serving those names works too").
- **Option B — official kit proxy**: `kit/model_proxy/start.sh`
  (needs `gcloud auth` + `VERTEXAI_PROJECT`).

Note: as of 2026-12-07 the Zhiyi FreeSWITCH gateway (39.108.254.228:9000,
410 models) has NO gemini-4-neon; inference endpoints returned 429/503.
Pick claude-opus-4-5 / glm-5.2 / qwen3.5-397b for dev runs, or add the
alias server-side first.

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

- Replace ALL placeholder numbers with real dev results. No fabricated data.
- 3 figures: architecture / score-vs-cost curve / dev failure breakdown.
- Top of writeup: repo URL + `git rev-parse HEAD` (40 chars).
- Keep `submission.yaml` model_api = google-cloud/gemini-4-neon for Stage 2.
- Known open question (forum #760408): whether artifacts may be produced
  with a different model than submission.yaml declares — official unanswered;
  when in doubt rerun with gemini-4-neon via kit proxy (Option B).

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
