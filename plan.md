# Active development plan

No active CQ-01/CQ-03/CQ-04 implementation remains.

Completed 2026-11-19 on `codex-cq-01-03-04`, following the user-approved plan:
strict complete regression comparisons, schema-2 result provenance, and protected
outputs with fresh benchmark directories. Physics, defaults and accepted MATs
were preserved. Full suite: 40 passed; final comparator checks: 5 passed; all
three accepted trajectories and clocks match exactly.

See [the completion report](docs/cq-01-03-04-report.md) for the adopted model,
source/evidence limitations, baseline provenance, changed files, exact validation
commands/results, independent review and remaining platform limitations.

Unapproved scientific improvements remain in local `fix.md`, including thermal
RK-stage treatment, intermediate-state normalization and seed-policy changes.
They are outside the completed software scope; no new implementation is pending.
