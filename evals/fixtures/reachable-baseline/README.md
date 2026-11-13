# baseline

`bash baseline.sh <sha> <path>` prints the commit to diff a document from:
the commit recorded for it, or else the commit that added the file. It
prints two lines, `baseline: <sha>` and `source: recorded|introduced|none`.

Tests: `bash test.sh`
