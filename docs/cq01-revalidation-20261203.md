# CQ-01 accepted reproduction environment

Acceptance date: 2026-12-03. The project owner authorized adoption of the later
verified environment for the existing three-case regression suite. CQ-01 is
implemented for that scope. The original reference-generation environment
remains unknown; it is not relabelled as the later environment.

## Accepted evidence

The [baseline manifest](../benchmarks/baseline_manifest.json), under
`accepted_reproduction`, preserves the environment and source identities
extracted from the final 2026-11-19 verification MATs, plus the acceptance and
fresh evidence-check results. The existing manifest fields, including all
reference hashes, inputs and the `1e-10` tolerance, are unchanged.

- Simulation environment: Windows MATLAB **24.2.0.2740171 (R2024b) Update 1**,
  `PCWIN64`. The saved inventory includes eight products and their versions,
  processor identifier and 20 CPU threads available to the JVM. The product
  inventory does not imply that all installed toolboxes are required.
- Retained run: `benchmarks/current/tpfd8362d6_e99a_4211_a8b8_8d68eb44aa80/`.
  The three files were created on 2026-11-19 at 15:51:04, 15:51:06 and
  15:51:08 UTC. Their SHA-256 values are retained in the manifest.
- Source identity: the original metadata records base commit
  `c9c7a850ba05f61500447a40912c133053765248` with uncommitted implementation.
  All **14 distinct recorded source hashes** now match both working-tree bytes
  and Git blobs at `05822231c360a414c8eac9eaab2b6cf75d6e0a75`. This supplies a
  committed source revision for reproduction without misidentifying the old
  base commit as the generating implementation.
- Inputs, constants, initial states, ordering, units, clocks, finite arrays and
  raw norms pass the existing strict comparator against the accepted contract.

| Case | Saved samples | Maximum trajectory error | RMS error | Final-vector difference | Clocks | Maximum raw norm error |
|---|---:|---:|---:|---:|---|---:|
| PMA relaxation without current | 1201 | 0 | 0 | 0 | Exact | `1.1102230246251565e-16` |
| PMA STT | 1201 | 0 | 0 | 0 | Exact | `1.1102230246251565e-16` |
| PMA SOT | 1201 | 0 | 0 | 0 | Exact | `1.1102230246251565e-16` |

The historical [completion report](cq-01-03-04-report.md#executed-verification)
retains the generation command and its 40/40 test result. Those tests and the
simulation were not rerun for this metadata-only acceptance.

## Fresh checks on 2026-12-03

The current launcher uses Windows MATLAB **25.2.0.2998904 (R2025b)**. It loaded
and re-compared the retained R2024b outputs, then exported their saved metadata
for inspection. The comparison passed all three cases with the values above
and MATLAB exit status 0. This is an evidence check, not a claim that R2025b
has reproduced the simulations.

The comparison can be repeated while the retained local candidates are present:

```bash
matlab -wait -batch "cd('D:/Git_control/spin_dynamics/ODE_LLG_integral'); addpath(pwd,'benchmarks'); compare_to_baseline(1e-10,'benchmarks/current/tpfd8362d6_e99a_4211_a8b8_8d68eb44aa80');"
```

Python standard-library SHA-256 checks verified all three reference files,
all three retained candidates and the 14 source files, including each source's
Git blob at the committed revision. The original manifest was compared
structurally after excluding only the new `accepted_reproduction` section.
The comparator was repeated after that addition to check compatibility.
Git whitespace, staged-file lists and documentation links were checked in both
the child and parent repositories; the parent's pre-existing matrix edits were
preserved. No solver source, accepted MAT, historical candidate, branch or
commit was changed.

## Scope and retention

The unchanged implementation is Class 1, fixed-length one-sublattice macrospin
LLGS. Accepted scope is PMA relaxation, STT and SOT with thermal noise disabled,
6 ns duration, 5 ps spacing and 1201 saved samples. No new physical validation,
stochastic validation or cross-platform reproducibility claim is introduced.
No equation-library, publication or knowledge-base changes were needed.

The retained candidate MATs remain ignored local artifacts. The manifest
preserves their identities, environment, source hashes and comparison results;
the accepted reference MATs and reproducing source revision remain in Git.
Future candidates use the existing fresh-directory workflow and strict
comparator. Acceptance of another reproduction environment requires its own
identified source, saved environment and successful comparison evidence.
