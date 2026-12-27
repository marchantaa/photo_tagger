
## Relay State Machine Rules
- Claude Code may set `- Status:` ONLY to: `NEEDS_QA` or `BLOCKED_HUMAN`.
- Codex may set `- Status:` ONLY to: `NEEDS_CODING`, `READY_TO_COMMIT`, or `BLOCKED_HUMAN`.
- Never run `git commit` or `git push` automatically.
- Always update `## Human Receipt` before stopping with `READY_TO_COMMIT` or `BLOCKED_HUMAN`.
- Trigger `BLOCKED_HUMAN` if: requirements are ambiguous, visual/UI polish needs human eyes, permissions/signing are needed, or unresolved items remain after the final round.
- Ignore pre-existing `.gitignore` edits for `relay.sh`, `handoff.md`, `run-task.sh`, or `*.bak`—do NOT trigger `BLOCKED_HUMAN` for those.

## Sandbox Xcode Fallback Rule
- Do NOT use `-derivedDataPath /private/tmp/...` for `xcodebuild`.
- Ignore pre-existing `.gitignore` edits for `relay.sh`, `handoff.md`, `run-task.sh`, or `*.bak`.
- If signing cert `P7AXYM293A` or `swift-plugin-server` / `StateMacro` fails solely inside the sandbox, note it under `Verification` and defer the final build/test gate to the host fallback instead of stalling the loop.
