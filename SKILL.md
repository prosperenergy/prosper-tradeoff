---
name: prosper-tradeoff
description: Use when Craig says trade off, pass off, hand off, give this to Sam/Hanna/Burtha, resume a prior tradeoff, or wants CLI mode to wake up with current Prosper context. Creates or loads a compact handoff snapshot with conversation summary, live CMUX state, Redis fleet state, agent identities, model pins, repo state, blockers, and next steps.
---

# Prosper Tradeoff

## Purpose

Move work between Craig's live agents without losing the point of the task.

This skill is for explicit handoffs such as:

- "trade off to Sam"
- "pass this to Hanna"
- "give this to Burtha"
- "resume the last tradeoff"
- "wake up in CLI mode where we left off"

## Hard Rules

- Do not claim full raw chat history is preserved. Preserve a high-signal summary plus live machine state.
- Do not expose secrets. Redact tokens, keys, passwords, cookies, bearer values, PATs, and service-role strings.
- Do not restart Prosper OS, Hermes, CPAMC, SMS, posting, or customer-send automation unless Craig explicitly asks.
- Preserve identity boundaries:
  - Sam = Codex
  - Hanna = Claude
  - Burtha = Copilot
  - Kayla = Claude
  - Oma = Grok
  - Maddi = Gemini
  - OpenCode/OMO = coding swarm only, not a Prosper persona router

## Create A Tradeoff

When Craig asks to trade off or pass off:

1. Summarize the current thread in plain text:
   - current objective
   - latest user direction
   - what is working
   - what is broken
   - files touched
   - commands/tools already run
   - decisions made
   - next exact step
2. Pipe that summary into the bundled script:

```bash
printf '%s\n' "$SUMMARY" | "$SKILL_DIR/scripts/prosper-tradeoff.sh" create --target sam --title "short-slug"
```

Use the target Craig named. If he does not name one, use `sam`.

3. Tell Craig only the short result:
   - snapshot created
   - target agent
   - resume command

## Resume A Tradeoff

When Craig asks to resume:

```bash
"$SKILL_DIR/scripts/prosper-tradeoff.sh" latest
"$SKILL_DIR/scripts/prosper-tradeoff.sh" show
```

Then read the shown snapshot and continue from its `Next Step` section.

## CLI Resume Phrase

Tell the next agent to start with:

```text
Use prosper-tradeoff and resume latest.
```

If the CLI supports explicit skill invocation:

```text
$prosper-tradeoff resume latest
```

## Snapshot Locations

The script writes to:

- `~/ClaudeCodexBridge/tradeoffs/`
- `/Volumes/Samgsung T9/PROSPER_AI/tradeoffs/`

The current pointer is:

- `~/ClaudeCodexBridge/tradeoffs/LATEST.md`

## Notes

For the full capture schema and exact fields, read `references/snapshot-schema.md` only if you are changing the skill.
