---
name: f-verify
description: Check a task or integrated change against acceptance criteria, repeat the original scenario and report observed results. Does not fix code when invoked directly.
---

# Verify the result

Example: /skill:f-verify Check exports for both an empty list and a regular report.

- Identify the revision under test: base, affected files and final diff,
  including new files. Compare the scope with the request. A standalone check
  does not authorize code edits, publication or changes to external data.
- Map each criterion to a check. Run the project's commands and compare results
  with the baseline. Repeat the original scenario **separately from the test**
  using fresh temporary data. Check a related normal case. A successful exit
  code or stub response alone does not prove the observable outcome.
- For UI changes, exercise the user flow in a browser if automated checks do
  not cover it. For multiple repositories, verify each target and the shared
  contract separately. Record unavailable required checks as BLOCKED.
- Use actual exit codes and observations. PASS means the check confirmed the
  criterion. FAIL means it ran and found a violation. BLOCKED means it could not
  run, for example because a test or dependency was missing. Use SKIPPED for
  a deliberate omission and explain why. Use NOT_APPLICABLE when the check does
  not apply. Report pre-existing failures separately. Rerun affected checks
  after code changes. A successful test alone does not prove the requirement.
- For the whole change, separately check the scenarios from `specs` and the
  Gherkin scenarios in `design.md` (`Verification`), where they exist.

Summarize the revision and scope, then report each criterion, command, result
and status. Include the first meaningful error and any gaps, not entire logs
or secrets. Do not claim readiness while a required criterion remains
unconfirmed. Verification does not replace independent review.

## Noisy checks

Prefer the project's own concise output. For verbose non-interactive checks,
run `python3 <skill-dir>/scripts/check.py -- <program> <args...>` from the
intended checkout, resolving the script from this skill's directory. Pass only
an authorized command. This helper does not sandbox it. It returns JSON with
`started`, `exit_code`, `duration_ms` and the private temporary log path.
If Python is unavailable, run the approved command directly.

Treat a launch failure as BLOCKED. Inspect only the relevant portions of the
log for failed checks, missing tests, skips and actual test counts before
reporting results. Redact secrets. Keep the command in your report, omitting
sensitive arguments. The helper preserves the process exit status and does not
decide whether a criterion passed.
