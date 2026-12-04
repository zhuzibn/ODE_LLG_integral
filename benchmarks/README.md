# LLGS Benchmarks

The deterministic suite compares the canonical `rk4_4llg_solver(cfg)` path
against three accepted PMA references: relaxation, STT and SOT. All run for
6 ns at 5 ps spacing (1201 saved samples, including the initial state).

## Generate and compare a fresh run

From MATLAB at the repository root:

```matlab
addpath('benchmarks')
r = run_all_benchmarks();
summary = compare_to_baseline(1e-10, fileparts(r(1).output_file));
```

The runner allocates a fresh directory below `benchmarks/current/`. Alternatively,
pass a new directory whose parent exists:

```matlab
r = run_all_benchmarks('my_benchmark_run');
compare_to_baseline(1e-10, fileparts(r(1).output_file));
```

Existing destinations are rejected before integration. The baseline directory
and manifest are protected, including resolved path aliases and existing hard
links. Each run keeps its three MAT files and three magnetization PNGs together;
there is no implicit latest-run selection or benchmark overwrite option.
The standalone `plot_benchmark_result` also rejects existing destinations.
These checks support serial use; concurrent writers are not supported.

The tracked MAT files directly under `benchmarks/current/` are historical 2 ns
outputs. They are preserved, even though this folder is ignored for new files.
A no-path comparator call sees those stale files and fails; always pass the
fresh run directory as above. Old `benchmarks/reports/` outputs are not updated.

## Result and comparison contract

Each MAT retains `tt`, `mmx`, `mmy`, `mmz`, `final_m`, `max_norm_error`, and
`metadata`. New metadata uses schema 2 and includes the complete effective
configuration, constants, units, `[x,y,z]` ordering, initial state, solver/time
settings, UTC timestamp, RNG states, Git identity/status, resolved source hashes,
and MATLAB/toolbox/platform/CPU information. The runner still uses
`rng(1,'twister')` per case with thermal noise disabled. Metadata collection
adds no random draws. See the root README for source-retention limitations.

The comparator requires exactly the expected cases and accepted reference
hashes; compatible effective inputs/constants (plot controls excluded); real
finite double column arrays; correct initial state, units and ordering; exact
clock values; and every trajectory sample. Raw norm error is limited to `1e-10`.
Saved norm/final summaries must agree with the arrays. Magnetization maximum
absolute error, RMS error and final-vector difference use the default `1e-10`
tolerance. Clock equality is exact, not a `1e-10`-second tolerance.

Missing references, malformed data and comparison failures raise errors for
batch automation. Tolerance relaxation requires prior approval for an intentional
numerical change; never relax it to hide an unexpected regression. Regression
agreement preserves behavior and does not establish physical validity of every
optional model or stochastic mode.

## Accepted reference ownership

`baseline/*.mat` contains unchanged accepted artifacts. `baseline_manifest.json`
records their SHA-256 values, case inventory, conventions and full effective
configurations reconstructed from acceptance commit
`3602bb20fa39171a8c9efe6e0f28cc00e6038d95`. The acceptance record is the
2026-08-12 CHANGELOG entry. Reconstruction reproduced all three trajectories
exactly, but original environment metadata was not saved and remains unknown.
The manifest distinguishes reconstruction from original run provenance.

On 2026-12-03, the project owner accepted the recorded Windows MATLAB R2024b
Update 1 reproduction environment for this three-case suite. The manifest's
`accepted_reproduction` section preserves the environment/toolbox inventory,
generation command, source hashes, retained-output hashes and exact comparison
results. All 14 recorded source files match committed revision
`05822231c360a414c8eac9eaab2b6cf75d6e0a75`; the original dirty base commit alone
does not identify the reproduced implementation. `original_environment` remains
unknown. The acceptance preserves all reference MATs, hashes, inputs and
tolerances. See the [revalidation record](../docs/cq01-revalidation-20261203.md)
for the distinction between historical simulation and fresh evidence checks.

No ordinary run, comparison or test promotes/replaces references or updates the
manifest. Replacing accepted references requires explicit review and acceptance
of the resulting behavior and a coordinated manifest update. Missing reference
files must be recovered, not silently generated. The tracked MATs/manifest need
no external artifact transfer; retain any untracked candidate results separately
when moving computers. Review the [completion report](../docs/cq-01-03-04-report.md)
for exact verification evidence and limitations.

## Checks and prerequisites

```bash
matlab -batch "run('tests/run_all_tests.m')"
matlab -batch "addpath('benchmarks'); r=run_all_benchmarks(); compare_to_baseline(1e-10,fileparts(r(1).output_file));"
```

With the WSL wrapper for Windows MATLAB, use `matlab -wait -batch` and explicitly
`cd('D:/Git_control/spin_dynamics/ODE_LLG_integral')` in the expression if needed.
This implementation uses the MATLAB JVM for SHA-256 and path identity, and
`exportgraphics` for plots. Git is probed from MATLAB's environment and may be
reported unavailable without preventing a run. Thermal replay tests additionally
require `normrnd` and the Statistics toolbox license. No new packages are required.

Focused tests use disposable copies for corruption, including intermediate-only
trajectory changes, wrong clocks, incomplete inventories, malformed references,
forged summaries, incompatible inputs and output collisions. The optional third
comparator argument selects a fixture reference directory and reads the manifest
from its parent; it is read-only and does not promote those fixtures.
