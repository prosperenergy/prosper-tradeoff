# Prosper Tradeoff Snapshot Schema

Every snapshot is Markdown so any CLI can read it without tooling.

Required sections:

- Title
- Created
- Target Agent
- Resume Command
- Current Objective
- Latest Craig Direction
- Working
- Broken / Risks
- Decisions
- Files Touched
- Commands / Tools Run
- Live State
- Next Step

Live state should include:

- current working directory
- git branch/status if inside a repo
- CMUX workspaces and selected workspace
- Redis ping
- Redis fleet agent list if available
- Redis model pins if available
- per-agent bootpack profiles if available
- running relevant processes

Redaction rules:

- Replace API keys, tokens, passwords, JWTs, bearer strings, service-role values, and long secret-looking strings with `[REDACTED]`.
- Do not write `.env` contents.
- Do not write raw OAuth JSON.
- Do not write customer-sensitive message bodies unless Craig explicitly wants them in the handoff.

Resume behavior:

- The next agent reads the snapshot before doing anything else.
- The next agent verifies live state instead of trusting stale status.
- The next agent continues from `Next Step`, not from broad architectural memory.
