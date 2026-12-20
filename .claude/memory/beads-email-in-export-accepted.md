---
name: beads-email-in-export-accepted
description: The owner approved the public repo carrying their git email in .beads/issues.jsonl (2026-12-20), so do not raise it again as a sweep finding
metadata:
  type: project
---

Beads writes the git email into the `owner` field of every issue, so
`.beads/issues.jsonl` publishes it as file content. This was raised before the
first push of that file on 2026-12-20, and the owner chose to push as is.

**Why:** the same address was already public as the author of the repo's commits,
so removing it from the export would have hidden nothing.

**How to apply:** a later public sweep will find it again. Treat it as a settled
decision. It covers this field only: any other personal detail in an issue's text
is still a finding.
