# TOPGO-Harness: a five-role constraint-gated harness for PLE

An entry for [Physical-Engineering's Last Exam (PLE)](https://www.kaggle.com/competitions/physical-engineerings-last-exam),
built on the official [`plan-verify`](https://github.com/google-research/ple/tree/main/sample_submissions/plan-verify)
sample and extended with a triage role up front and an auditor role at the end.
The current commit declares the Google-sponsored `google-cloud/glm-5.2` model;
dev artifacts may be produced with any local or personal-API model as long as
the Writeup discloses the actual model and judge setup.

## How it works

`serve.py` starts the WebSocket server (`taskbridge.run(harness.solve)`). For
each task connection, `harness.py` runs five roles in separate conversations:

| Role | Tools | What it does |
|---|---|---|
| 1. Triage | `bash`, `read_file` | Builds a compact file inventory: what each file is, which revisions supersede which, which files the deliverables must be consistent with. Messy 50-file project folders with stale drawing revisions are a known PLE failure mode. |
| 2. Planner | `bash`, `read_file` | Produces the plan plus a **constraint checklist**: every requirement labelled HARD (pass/fail gate) or SOFT (preference), each with its source file or code clause. |
| 3. Worker | `bash`, `read_file`, `write_file` | Executes the task with the plan and checklist; treats every HARD constraint as non-negotiable; labels every numeric result with a unit; its summary becomes `final_message`. |
| 4. Verifier | `bash`, `read_file` | Fresh conversation with only the task, plan, and summary; re-checks every HARD constraint and recomputes key numbers; replies `PASS` or a numbered list of gaps. |
| 5. Auditor | `bash`, `read_file` | Final gate: unit presence, SI/Imperial consistency, cross-document number consistency, no leftover placeholders. |

Verifier or auditor gaps are fed back into the worker's conversation for a fix
round (up to two verify/audit-and-fix rounds total). An empty or cut-off
verdict is treated as a gap, never as a pass.

### Time budget allocation

| Step | Wraps up when |
|---|---|
| Triage | 5% of total task time is used (`TRIAGE_SHARE`) |
| Planner | 17% used (triage + `PLAN_SHARE`) |
| Worker | 30% remains (`CHECK_SHARE`) |
| Verifier | 15% remains |
| Auditor | 7.5% remains |
| Fix round | 4 minutes remain (`WRAP_UP_SEC`) |

A verification or fix step only starts if at least 2 minutes remain before its
wrap-up deadline (`MIN_STEP_SEC`). Each step's final wrap-up call gets up to 4
minutes. Like the official starters, this harness does not call task MCP
servers, so `kit check` prints a warning at the `mcp` stage.

| File | Purpose |
|---|---|
| `serve.py` | Entrypoint: serves `harness.solve` over the serve protocol |
| `harness.py` | Five-role pipeline, time budgeting, role prompts |
| `taskbridge.py` | Serve protocol implementation (unmodified from the official samples) |
| `requirements.txt` | Pinned `openai` and `websockets` dependencies |
| `submission.yaml` | Model declaration (`google-cloud/glm-5.2`), build and serve commands |
| `artifacts/` | Deliverables produced by running the dev set (`uv run python eval/run.py`), committed before submission |
| `scripts/preflight_x86.sh` | Run on a candidate dev host: checks x86_64, local Docker daemon, uv/Python 3.12, disk, RAM, HF and model-gateway reachability |

See `RUNBOOK-x86.md` before a dev run. Cloud Studio general workspaces and
Kaggle Notebooks cannot host it (no Docker / no Docker-in-Docker); an x86_64
Linux host with a local Docker daemon is required.

## Submission checklist (official rules, verified 2026-12-21)

Hard gates:

1. Kaggle Writeup <= 2000 words, **submitted** (unsubmitted drafts are not judged).
2. Media Gallery cover image + 3 figures: architecture diagram, score-vs-cost
   plot, failure breakdown over the 29 dev tasks.
3. GitHub repo URL under `Project Links` and the 40-character
   `git rev-parse HEAD` at the top of the Writeup. That commit must contain
   `submission.yaml` (one of the 11 `google-cloud/*` models), `serve.py`,
   `harness.py`, an Apache-2.0 or MIT `LICENSE`, and unpacked `artifacts/`
   (<= 512 MiB, <= 10,000 files, no Git LFS or symlinks).
4. `uv run python -m kit check` and `uv run python -m kit artifacts` both pass.
5. Stage 1 rubric (100 pts): Insight & Failure Analysis 25 / Engineering
   Reasoning 25 / Cross-Model Generalizability 15 (at least two models on the
   29 public dev tasks, with a comparison table) / Efficiency & Scaling 20 /
   Clarity & Visuals 15. Stage 2 requires a mean score >= 0.138 over 56 hidden
   tasks x 3 runs and a position on the performance-cost Pareto frontier.

Deadline: 2027-01-05 23:59 UTC. Current commit is `63a116c`; the Kaggle draft
ID recorded in project notes is 130908 (public page still 404 = unpublished).

## Customizing

Switch `model_api` in `submission.yaml` to any model in the official
[`docs/models.md`](https://github.com/google-research/ple/blob/main/docs/models.md).
The code reads `OPENAI_BASE_URL`, `OPENAI_API_KEY`, `MODEL_NAME`, and
`MAX_OUTPUT_TOKENS` (default `32000`). Keep `MODEL_NAME` in `local.env` equal to
`model_api` so the dev run and the declared model agree. Role prompts and
time-share constants live at the top of `harness.py`. Gemini 4 Neon and
Hydrogen support a higher thinking level (`xhigh`) on their native harness;
set `REASONING_EFFORT` under `env:` in `submission.yaml` to try it.

## Status

- [x] Repo skeleton: `submission.yaml`, `serve.py`, `harness.py`, `taskbridge.py`, Apache-2.0 `LICENSE`
- [x] `model_api` switched to `google-cloud/glm-5.2` (HEAD `63a116c`)
- [ ] `uv run python -m kit check` passes on x86_64 Linux
- [ ] Dev-set run (`uv run python eval/run.py`) on 29 tasks, two models, `artifacts/` committed
- [ ] `uv run python -m kit artifacts` passes
- [ ] Kaggle Writeup 130908 submitted with real dev numbers and the three required figures

## License

Apache License 2.0. `taskbridge.py` and the agent-loop code in `harness.py`
derive from the Apache-2.0 `google-research/ple` sample submissions
(Copyright 2026 Google LLC).
