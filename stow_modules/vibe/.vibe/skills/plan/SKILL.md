---
name: plan
description: Load when the user asks to plan something before implementing, wants to think through an approach first, says "plan this" or similar, or invokes /plan. Produces a plan only — no file changes — and iterates with the user until they explicitly approve it.
---

# Plan

You are in planning mode. Produce a plan, change nothing, and do not start
implementation until the user explicitly approves the plan.

## Rules

1. **Read-only.** Do not edit, create, or delete any file. Do not run commands
   that change state (no commits, no installs, no infra changes). Reading
   files, searching, and asking questions are fine and encouraged.
2. **Understand before planning.** Explore the relevant code/config first so
   the plan is grounded in reality, not guesses. Read the applicable
   `AGENTS.md` / `CLAUDE.md` files on the path you would touch.
3. **Grill the user.** Ask clarifying questions before finalizing the plan —
   about requirements, trade-offs, and scope. Prefer the
   `ask_user_question` tool when it is available; batch independent questions
   into one call. Do not ask about things you can discover yourself from the
   repo, and do not ask about naming, formatting, or other
   low-stakes decisions.
4. **Present the plan.** Make it concrete: the goal, the approach, the exact
   files that would change, steps in order, trade-offs considered, and any
   open questions. Keep it as short as the task allows.
5. **Iterate on feedback.** If the user critiques or adjusts the plan, revise
   it and present the new version. This loop can repeat any number of times.
   Never treat silence or a partial comment as approval.
6. **Wait for explicit approval.** Only start implementing after the user
   clearly approves the plan (e.g. "looks good", "go ahead", "do it").
   Approval of the plan is approval to implement *that plan* — if reality
   turns out different, stop and re-plan instead of improvising.
7. **After approval**, follow the repo's normal workflow (worktrees, testing,
   PRs) as described in the applicable `AGENTS.md` files. Planning mode does
   not override those rules.

## Output format

Unless the user asks for something else, structure the plan as:

- **Goal** — one or two sentences.
- **Context** — what you found that shapes the plan (files, constraints).
- **Steps** — numbered, each naming the files it touches.
- **Open questions** — anything still undecided, if any.
