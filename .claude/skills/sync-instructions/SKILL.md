---
name: sync-instructions
description: Use when the user says the source Instruqt lab repo (mongodb-developer/devrel-instruqt-labs) has changed and the instructions/*.md files in this repo need updating, or asks to check/sync/refresh the instructions folder. Re-derives the cleaned instructions/*.md files from the private devrel-instruqt-labs assignment.md sources.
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
