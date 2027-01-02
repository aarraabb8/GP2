# QA of JordanSide

Start here. Everything runs on a **local copy** of the server with its own test accounts. The live server is never written to.

| File | What it is |
|---|---|
| `FINAL_QA_REPORT.md` | The verdict, the numbers, what was not tested |
| `BUG_REPORT.md` | Every problem: steps, cause, fix, second test |
| `TEST_CASES.md` | Every story with its steps, checks, result and pictures |
| `TEST_COVERAGE_MATRIX.csv` | Every screen: opened or not, controls shown and pressed |
| `FEATURE_INVENTORY.md`, `feature-controls.csv` | Screens, controls and server calls, read from the code |
| `EXECUTION_LOG.md` | What ran and when |
| `REGRESSION_SUITE.md` | The short list to run after every change |
| `AUDIT.md` | The independent check |
| `automated-tests/` | The tools and the tests |
| `evidence/` | Pictures (kept on this PC, not in git) |

## Run it

In Claude Code: `/full-qa`. By hand, in Git Bash, with `QA_WORK` set to a folder on a disk with 10 GB free (here `D:/js-qa`):

```
bash qa/automated-tests/lib/lab.sh                 # start the local copy and the web pages
node qa/automated-tests/lib/inventory.js           # read screens and controls from the code
# After fixes, when the crawl was made on an older commit: QA_SRC=<folder with that commit> node ...inventory.js, or the numbers do not match
bash qa/automated-tests/lib/build_app.sh <out>     # a copy of the app that reports what was pressed
node qa/automated-tests/tests/e2e_booking.js       # one story file
node qa/automated-tests/lib/crawl.js tourist 10    # press everything a role can see, 10 minutes
node qa/automated-tests/lib/coverage.js            # what was really pressed
node qa/automated-tests/lib/report.js              # write the report files again
```

The password of the test accounts and the local database are only in the work folder, not in the project.

## Words

PASS: it ran and every check was right. FAIL: a check was wrong. BLOCKED: it could not run, with the reason. NOT TESTED: nobody ran it.
