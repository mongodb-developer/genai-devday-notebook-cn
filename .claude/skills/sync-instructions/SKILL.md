---
name: sync-instructions
description: Use when the user says the source Instruqt lab repo (mongodb-developer/devrel-instruqt-labs) has changed and the instructions/*.md files in this repo need updating, or asks to check/sync/refresh the instructions folder, or asks to "update to the latest version"/check for upstream changes in this repo generally. Re-derives the cleaned instructions/*.md files from the private devrel-instruqt-labs assignment.md sources, and documents the other upstream repo (mongodb-developer/genai-devday-notebooks) to check for notebook/devcontainer updates.
---

# Sync instructions/*.md from devrel-instruqt-labs

The `instructions/*.md` files in this repo are NOT upstream content from this repo's own history — they are hand-cleaned copies of Instruqt challenge `assignment.md` files from the private repo `mongodb-developer/devrel-instruqt-labs`. That repo doesn't resolve over plain HTTPS/unauthenticated fetch (private) — clone it over SSH instead.

## Source mapping

| This repo's file | Source in devrel-instruqt-labs |
|---|---|
| `instructions/vector-search.md` | `instruqt/ai-labs-vector-search/01-vector-search-lab/assignment.md` |
| `instructions/rag.md` | `instruqt/ai-labs-rag/01-rag-lab/assignment.md` |
| `instructions/ai-agents.md` | `instruqt/ai-labs-agents/01-agents-lab/assignment.md` |
| `instructions/agent-memory.md` | `instruqt/ai-labs-agent-memory/01-agent-memory-lab/assignment.md` |

## Steps

1. Clone (or re-pull) the source repo into the scratchpad directory, not `/tmp`:
   ```bash
   git clone --depth 1 git@github.com:mongodb-developer/devrel-instruqt-labs.git <scratchpad>/devrel-instruqt-labs
   ```
   (If it already exists there, `git -C <scratchpad>/devrel-instruqt-labs pull` instead.)

2. For each file in the mapping table, diff the source `assignment.md` against what cleaning the *current* source would produce, to see if anything changed since the existing `instructions/*.md` was last generated. The fastest way: re-run the cleaning transform (step 3) into a temp file and `diff` it against the committed `instructions/*.md`.

3. Cleaning transform (same one applied each time so far — do this by hand reading the file, don't try to script it generically since the structure can shift):
   - Strip the YAML frontmatter block (between the two `---` lines) entirely.
   - Replace the line containing `` [[ Instruqt-Var key="CURRENT_NOTEBOOK_FOR_CHALLENGE" hostname="genai" ]] `` with a plain-text reference to the specific lab notebook filename (e.g. "the `ai-agents-lab.ipynb` notebook in the Code Editor"). The exact notebook filename isn't in the assignment.md — infer it from the challenge slug/title and cross-check against `labs/*.ipynb` in this repo.
   - Replace every `[button label="Code Editor" variant="outline"](tab-0)` link with plain text ("the Code Editor" / "the notebook"), keeping the surrounding sentence sense (e.g. "Paste the following into the notebook:").
   - Keep everything else as-is: the `> [!NOTE]` admonition, the `CODE_BLOCK_N` / `===` Setext-heading pattern, and all code blocks verbatim — these are standard Markdown, not Instruqt-specific, and the Instruqt rendering pipeline on the other end still expects this exact structure.
   - Do NOT touch any `.ipynb` file in this repo as part of this — instructions/*.md are independent companion docs, never embedded back into notebooks.

4. Write the result to the corresponding `instructions/*.md` file in this repo (create it if it doesn't exist yet — there may be new lab repos added upstream not yet mapped above; ask the user before inventing a new mapping).

5. Report a summary of what changed (which files, what kind of diff — new code blocks, reworded note, etc.) before committing. Only commit if the user asks to.

6. Clean up the scratchpad clone when done if it's no longer needed (optional, scratchpad is ephemeral anyway).

## Related memory

See the `instructions-sources` reference memory for the canonical source URLs (useful if this file's mapping table ever goes stale).

## Repositories to check when asked to "update to the latest version"

This repo (`cloudstudio-singlecontainer` branch, pushed to remote `official-cn` = `mongodb-developer/genai-devday-notebook-cn`) tracks TWO independent upstream sources. "Update to latest" can mean either, or both — ask the user if it's ambiguous which they mean.

| Remote/repo | What it's the source of truth for | How to check for updates |
|---|---|---|
| `origin` = `mongodb-developer/genai-devday-notebooks` (public) | The actual workshop content: notebooks (`labs/*.ipynb`), `requirements.txt`, `data/*.json`, the original multi-container devcontainer this branch's single-container one is adapted from. | `git fetch origin`, then `git log HEAD..origin/main --oneline` to see what's new. Rebase this branch onto it (`git rebase origin/main`) if there's new upstream work to pick up. **Never modify any `.ipynb` file** when reconciling — if upstream changed a notebook, just take their version as-is. |
| `devrel-instruqt-labs` = `mongodb-developer/devrel-instruqt-labs` (private, SSH-clone only) | (a) The `instructions/*.md` source content — see the mapping table above. (b) The real production lab-environment build, `host-images/ai-labs/setup.sh` — the authoritative reference for how lab data seeding (`mongoimport` of `books`/`flights`/`listings`/`memories`→`procedures`) and the MongoDB MCP Server (`mongodb/mongodb-mcp-server` image, env vars, `--network host`) are supposed to work. If this script changes upstream (new dataset, different seeding order, new MCP server version/flags), `.devcontainer/start.sh` and `.vscode/cloudstudio-setup.sh` in this repo need the equivalent change. | Clone/pull into the scratchpad per the Steps above, then diff both `instruqt/ai-labs-*/01-*-lab/assignment.md` (against `instructions/*.md`) and `host-images/ai-labs/setup.sh` (against `.devcontainer/start.sh` / `.vscode/cloudstudio-setup.sh`, by eye — the logic, not a literal file diff, since these scripts are restructured for single-container/no-sudo-docker use). |

`official-cn` itself is a push target, not a source — never pull "updates" from it.

## Image versions pinned in devrel-instruqt-labs's setup.sh

`host-images/ai-labs/setup.sh` pins exact versions for the two Docker images this repo's own `.devcontainer/Dockerfile`, `.devcontainer/start.sh`, and `.vscode/cloudstudio-setup.sh` are built on top of. When checking "is this repo up to date," always check both pins there, not just whatever's already in this repo:

- `MONGODB_IMAGE="mongodb/mongodb-atlas-local:X.Y.Z"` (a `MONGODB_IMAGE=` variable near the top of the script) — grep for `MONGODB_IMAGE` in the source script.
- the `mongodb/mongodb-mcp-server:X.Y.Z` tag passed to `docker run` for the MCP server — grep for `mongodb-mcp-server` in the source script.

As of 2026-12-16, source pins are `mongodb-atlas-local:8.3.8` and `mongodb-mcp-server:2.1.1`. This repo currently uses the floating `mongodb-atlas-local:8.3` tag (not pinned to the exact `8.3.8` patch the source uses) and `mongodb-mcp-server:2.1.1`. Note any mismatch to the user rather than silently "fixing" it — whether to track the source's exact patch version or a floating tag is a product decision, not an automatic sync.
