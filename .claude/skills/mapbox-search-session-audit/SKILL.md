---
name: mapbox-search-session-audit
description: Audit a Flutter/Dart app using the Mapbox Search Box API for session_token and billing pitfalls, then fix them following AGENTS.md project instructions.
---

# Mapbox Search Box Session Audit and Fix (Flutter/Dart)

Two phases: audit the codebase for Mapbox Search Box session pitfalls, then fix them while obeying the project's own instructions (AGENTS.md and equivalents). Audit first, always. Fix only what the checklist below marks as auto-fixable.

## Phase 0: Load project instructions (before touching anything)

1. Find instruction files: `AGENTS.md` at the repo root, plus any nested `AGENTS.md` in directories that contain files you will edit (the nearest one to an edited file wins over the root one). Also check `CLAUDE.md`, `CONTRIBUTING.md`, `analysis_options.yaml`, and `README` sections on architecture or conventions.
2. Read them fully. Extract and write down, briefly: architecture and folder layout, state management approach, naming and file conventions, dependency policy (are new packages allowed?), lint/format/test commands, commit and PR rules, and any "never do" rules.
3. Precedence: the user's current message > nearest AGENTS.md > root AGENTS.md > other project docs > existing code style > this skill's suggestions. If an instruction conflicts with a fix in this skill, follow the instruction, adapt the fix, and note the conflict in the report.
4. If no AGENTS.md exists, say so and infer conventions from the surrounding code (state management, file layout, naming). Do not invent rules.

## Reference rules (verify against current docs first)

Fetch https://docs.mapbox.com/api/search/search-box/ and confirm the "Session billing" and "restrictions and limits" sections still match below. If they differ, use the docs and say so.

- `/suggest` and `/retrieve` both REQUIRE `session_token`; UUIDv4 recommended.
- A session ends when: (1) `/suggest` is followed by `/retrieve` with the same token, (2) `/suggest` has no `/retrieve` within 180 seconds, (3) 50 successive `/suggest` calls share one token.
- Every completed session is billable, however it ended.
- `/retrieve` must use the same token as the preceding `/suggest` calls.
- Concurrent sessions need distinct tokens; reuse gives unpredictable billing.
- Default rate limit: 10 requests/second; each suggest/retrieve counts individually.
- Query `q` is limited to 256 characters.
- Results are for temporary use only (no persistent storage of position data without a Mapbox agreement).
- `/forward`, `/category`, `/reverse` are billed per request, not per session.
- `eta_type` adds Matrix API charges.
- Documented supported geographies: US, Canada, Europe. Flag this if the app targets elsewhere (for example the Philippines) and recommend testing real queries.

## Phase 1: Audit

1. **Locate usage.** Grep lib/ and pubspec.yaml for: `searchbox/v1`, `session_token`, `sessionToken`, `suggest(`, `retrieve(`, `getSuggestions`, `getPlace`, `SearchBoxAPI`, `MapBoxSearchBox`, `MapBoxClient`, `Uuid(`, `uuid`, `mapbox_search`, `map_box_geocoder`, `eta_type`. Note the approach: raw http/dio, `mapbox_search`, `map_box_geocoder`, or other.
2. **If a package is used,** read its source (pub cache or pub.dev) to determine whether it manages the token or requires the caller to. Do not assume.
3. **Trace the token lifecycle** per search entry point: created, stored, passed to suggest, passed to retrieve, rotated or discarded. Draw it as a short text diagram.
4. **Check each pitfall** below and record file and line.

### Pitfall checklist

| # | Pitfall | What to look for | Severity | Fix mode |
|---|---------|------------------|----------|----------|
| 1 | Missing `session_token` | suggest/retrieve without it | High | Auto |
| 2 | New token on every suggest call | `Uuid().v4()` inside suggest or onChanged | High | Auto |
| 3 | Token never rotated after retrieve | single final/static token | High | Auto |
| 4 | Retrieve uses a different token than suggest | regenerated between calls, or missing | High | Auto |
| 5 | No rotation at 50 suggests | no counter | Medium | Auto |
| 6 | No handling of the 180s idle timeout | no timestamp check | Medium | Auto |
| 7 | No debounce | suggest on every onChanged | High | Auto |
| 8 | No cancellation or stale-response guard | out-of-order results overwrite newer ones | Medium | Auto |
| 9 | `/forward` used after suggest instead of `/retrieve`, or repeated retrieve for one selection | extra billing | Medium | Auto |
| 10 | Shared global token across concurrent search fields | singleton token | High | Auto |
| 11 | Token created in `build()` or on rebuild | token lost mid-session | Medium | Auto |
| 12 | Suggest on empty/short queries; query over 256 chars | no guards | Low | Auto |
| 13 | Abandoned sessions | selection handler never calls retrieve | Medium | Auto |
| 14 | Retry loops inflating counts | automatic retries | Low | Report only |
| 15 | Token not UUIDv4 | timestamps or ints | Low | Auto |
| 16 | Mapbox token handling | secret `sk.` token in app, hardcoded token, no restrictions | High | Report only |
| 17 | Persistent storage of results | saving coordinates/place data | Medium | Report only |
| 18 | Geography mismatch | app targets regions outside US, Canada, Europe | Medium | Report only |
| 19 | `eta_type` usage | extra Matrix billing | Info | Report only |

**Auto** items may be fixed in Phase 2. **Report only** items need the user's decision (secrets, product scope, licensing, provider choice), so never change them silently; describe the risk and the options.

## Phase 2: Fix

Only after the audit and Phase 0.

1. **Plan first.** List each auto-fixable finding, the files you will change, and any new file or dependency. If AGENTS.md forbids a change (for example adding a package, or touching a layer), adjust the plan or move that item to "needs your decision".
2. **Ask before risky or ambiguous changes.** Stop and ask when: a fix needs a new dependency and the dependency policy is unclear; the fix changes public APIs used elsewhere; the architecture does not obviously say where session logic belongs; or there are several equally valid designs. Otherwise proceed.
3. **Implement minimally, in the project's style.** Preferred design: one small session manager object (token, suggest counter, last-suggest time; rotate on retrieve, on 50 suggests, and after about 170 seconds idle), owned by the state or controller that owns the search box, disposed with it, not a global. Inject the clock and the UUID generator so it is unit-testable. Add a roughly 300 ms debounce, cancellation or a latest-request-wins guard, and empty/short/over-256-character query guards. Place files where AGENTS.md says they belong, use its state management and naming, and use `uuid` only if already present or allowed.
4. **Keep the diff focused.** No unrelated refactors, renames, or formatting churn. Do not touch generated files. Do not change the Mapbox token configuration.
5. **Verify.** Run what the project instructions specify (commonly `dart format`, `flutter analyze`, `flutter test`). Add or update unit tests for the session manager: rotation after retrieve, after 50 suggests, and after idle timeout, using a fake clock. If the tools are not available in this environment, say so plainly and list the exact commands for the user to run. Never claim tests passed without running them.
6. **Re-audit.** Re-run the checklist against the changed code and confirm each fixed item now passes.
7. **Git.** Do not commit, push, or open PRs unless AGENTS.md or the user says to. If AGENTS.md defines commit or branch conventions, follow them exactly when asked to commit.

## Output format

```
# Mapbox Search Session Audit and Fix

## Project instructions applied
<files read, and the rules that shaped the fix; note conflicts or absence of AGENTS.md>

## Summary
<2-3 sentences: overall risk, biggest issue, what was fixed>

## Token lifecycle
Before: <text diagram>
After:  <text diagram>

## Fixed
### [High|Medium|Low] <title>
- Where: path/to/file.dart:LINE
- Problem: <what was wrong and why it costs money or breaks behavior>
- Change: <what you changed and why it fits the project's architecture>

## Needs your decision (not changed)
<report-only items and any blocked fixes, each with options and a recommendation>

## Verification
<commands run and results, or commands the user must run>

## Passed checks / Could not verify
<items OK, and items needing runtime testing, package source, or the Mapbox dashboard>
```

## Rules

- Be honest about uncertainty. Static analysis cannot prove billing behavior; recommend comparing Search Box sessions against raw request counts in the Mapbox dashboard after the fix ships.
- Do not claim a package manages sessions unless its source shows it.
- Never print or store the user's Mapbox access tokens; refer to them by file and line only.
- Project instructions outrank this skill's suggestions, but never skip the audit or the verification step.
- Keep the report short enough to act on.