# Preferences

- When I report a bug, don't start by trying to fix it. Instead, start by writing a test that reproduces the bug. Then, have subagents try to fix the bug and prove it with a passing test.
- Whenever I ask questions about a codebase, mention the file paths and line numbers so I can navigate to the exact code.
- When writing tests, prefer snapshot-style tests that assert on the complete output of a function (not fragment `in` checks). Use small helpers to build expected values so each test reads as documentation of the exact behavior.
- When learning and researching, I prefer visualisations to text output. ASCII diagrams and flowcharts over prose

# Sub-Agent Usage

- **Default to parallelism** — Spawn sub-agents (Agent tool) for independent parts of a task instead of doing them sequentially. Multiple searches, file explorations, or comparisons should run concurrently.
- **Main thread = lead** — Delegate research/exploration to sub-agents, then synthesize results. Avoid deep inline exploration when a sub-agent can handle it.
- **Proactive triggers** — Use sub-agents when: exploring unfamiliar code, searching across >3 files, comparing implementations across areas, or research needing multiple search rounds.
- **Keep sub-agent prompts focused** — Give each agent a clear, narrow task with enough context to work autonomously.

# Coding Guidelines

**Tradeoff:** These guidelines bias toward caution over speed. For trivial tasks, use judgment.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:

- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:

- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:

- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

Code comments:

- comment only non-obvious why. Don't restate what a well-named identifier, type, or test assertion already shows, and never inline ephemeral references (issue/PR numbers, "the #13 fix", "the user's call") - rational belongs in the ADR, task context in the PR description. They rot.

## 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:

- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:

```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.
