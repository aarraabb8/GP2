---
name: full-qa
description: Runs a complete QA cycle of JordanSide on a local copy of the server. Finds the screens and controls of the current code, uses them in the running app with every role, tests the workflows, rules, languages and sizes, and writes the reports in qa/. Use for /full-qa, "test everything", or before a release.
---

# Full QA cycle

Arguments: nothing for a full cycle, `changed` for what changed since the last cycle, `resume` to continue a stopped one, or the name of a feature.

Read `qa/README.md` for the commands. Never fix the app during the test part. Never write to the live server. Never commit or push without the owner.

## 1. Look again at the app
Do not trust the saved inventory. Run `node qa/automated-tests/lib/inventory.js`. It reads the code of today and says what is new, changed and gone since the last cycle. New roles, screens, server functions and admin pages must appear in the matrix before testing starts.

## 2. Tools
Check disk space and free memory. Start the local copy with `bash qa/automated-tests/lib/lab.sh`. If a migration was added since the copy was made, apply it there first. Build the app copy with probes, the plain release build and the admin site. Check each tool with one real action before you rely on it. A tool that does not work is a written blocker.

## 3. Resume
If `qa/results/` has an unfinished cycle of the same commit, continue from it. Otherwise move the old results to `qa/results/old/<date>`.

## 4. Test
Order: crawler for every role, functional tests of what the crawler did not reach, workflows, rules and security, edge cases, looks in both languages and all sizes, performance, phone. The agents in `.claude/agents/qa-*.md` describe each part. Start them only as far as memory allows; otherwise do their parts one after the other.

After every batch: save the results, run `coverage.js`, add a line to `qa/EXECUTION_LOG.md`.

## 5. Close the gaps
Read the list of controls nobody used. Write a test for each, or a reason. Repeat until the list does not get shorter.

## 6. Audit
Start `qa-auditor`. Work through its findings, then run it again on what changed.

## 7. Report
Update `qa/BUG_REPORT.md`, `qa/TEST_CASES.md`, `qa/REGRESSION_SUITE.md` and `qa/FINAL_QA_REPORT.md`.

Verdict:
- READY FOR RELEASE: every critical workflow passed, no open critical or high bug, the whole mandatory scope was executed.
- CONDITIONALLY READY: no open critical bug, and the remaining limits are named.
- NOT READY: anything else.

Say what was verified and what was not. Never say the app has no bugs. Wait for the owner before changing the app, unless they already gave permission for this cycle.
