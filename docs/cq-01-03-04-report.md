# CQ-01, CQ-03 and CQ-04 completion report

Date: 2026-11-19. Implementation branch: `codex-cq-01-03-04`.
Base HEAD: `c9c7a850ba05f61500447a40912c133053765248`; implementation is
uncommitted. The user approved the repository's `plan.md` with “proceed the
changes”. No unrelated working-tree changes were present; only that proposed
plan was untracked at approval. No commit, push, baseline promotion, dependency
installation, network access or parent-workspace edit was performed.

## Outcome and scope

Fresh relaxation, STT and SOT trajectories and timestamps match all accepted
references **exactly**. Maximum trajectory, RMS and final-state differences are
zero; maximum raw norm error is `1.1102230246251565e-16` in every case. No numerical
difference needs classification. The accepted MATs and the tracked historical
candidate MATs remain byte-identical.

| Feature | Implemented outcome |
|---|---|
| CQ-01 | Three-case inventory; pinned reference hashes/full input contract; finite column arrays; exact clocks and initial state; complete trajectory comparison; raw norm/final diagnostics; explicit batch failures. |
| CQ-03 | Production schema 2 and benchmark metadata schema 2 record effective configuration, constants, units/order, initial state, solver/time settings, RNG before/after, UTC time, source hashes, Git status and runtime information. |
| CQ-04 | Existing outputs rejected before expensive work, explicit ordinary production replacement, fresh benchmark run directories, protected baseline/manifest paths and aliases, guarded standalone plotting. |

Scope is the maintained root/GUI save wrapper and benchmark runner/comparator/
plotter. `main.m` remains an unsaved example with its existing RNG policy.
`2022TrainableNeuron/` retains its historical unguarded fixed-name workspace save
and is excluded; use an isolated copy if running that experiment. The shared
adoption matrix was consulted but not edited because it belongs to the separate
parent repository. This report is the repository-local implementation evidence.

## File responsibilities

| File | Change and reason |
|---|---|
| `benchmarks/baseline_manifest.json` | Supplementary immutable input/case/hash contract reconstructed from the acceptance revision; records missing original environment honestly. |
| `benchmarks/compare_to_baseline.m` | Explicit candidate/reference paths, full contract validation, raw diagnostics and consistent failure handling. |
| `benchmarks/run_all_benchmarks.m` | Fresh or explicitly selected new directory, enriched metadata, guarded MAT writes; unchanged case mapping, seed and solver call. |
| `benchmarks/plot_benchmark_result.m` | Refuse existing/protected targets before figure creation and before export. |
| `run_llg_and_save.m` | Default collision refusal, optional explicit replacement, schema-2 persistence; same validated solver path. |
| `validate_llg_output_path.m` | Shared path validation anchored at MATLAB `pwd`, NIO resolution, junction/dangling-link checks and hard-link identity protection. |
| `llg_run_metadata.m` | Shared configuration/units/settings and pre-integration source/environment/RNG capture. |
| `llg_file_sha256.m` | Small byte-hash helper shared by metadata, comparator and verification. |
| `tests/test_benchmark_contract.m` | Valid repeated runs, inventory failures, candidate and reference corruption, provenance completeness. |
| `tests/test_output_protection.m` | Rejected-write byte/RNG preservation, replacement, path aliases, relative paths and GUI callback flow. |
| `tests/test_result_contract.m` | Save/load and solver equivalence, thermal replay, Git/source identity including missing Git and modified source fixtures. |
| `tests/test_parameter_interface.m` | Expected production schema changed from 1 to 2. |
| `README.md`, `benchmarks/README.md` | Public arguments, schemas, commands, migration notes, ownership and limitations. |
| `AGENTS.md` | Explicit fresh-directory regression command and durable reference-manifest ownership; mandatory strict coverage retained. |
| `CHANGELOG.md` | One grouped behavior-change entry. |
| local ignored `fix.md` | B.2 marked done only for maintained root/GUI and benchmark save paths. |
| `plan.md` | Completed implementation closed and linked here. |

No solver, field/RHS, defaults, parameter validator/adapter, physical constants,
benchmark case parameters, GUI logic or accepted result files were edited.

## Adopted model and unchanged scientific contract

Class 1, one-sublattice ferromagnetic macrospin, fixed-length LLGS. The free-layer
state is one unit vector, saved as `[x,y,z]`; the pinned vector is an external
input. Macrospin coherent rotation and length-preserving LL/Gilbert dynamics
are covered by reviewed EE237 Week 6, slides 6 and 19–23 [1]. No atomistic
structure, site topology, electronic-structure model or spatial boundary is added.

For the unchanged dimensional branch and symmetric demagnetization tensor, the
energy convention is anisotropy plus demagnetizing self-energy and coupling to
external/pinned fields, with `w` in J/m³, `E=Vw`, and
`B_eff=-(1/Ms) d w/d m`. Anisotropy/demagnetizing/Zeeman conventions follow
[2, slides 13–16, 21 and 32]. `Ms` input remains emu/cm³, internally multiplied
by `1e3` to A/m. Flux densities and torque amplitudes remain T, with gamma in
rad/(s T). Legacy `Hk`/`Hext` names still denote T-valued quantities.

The actual accepted LLGS signs, damping-dependent torque cross terms, independent
DLT/FLT gates and numerical expressions remain those of `LLG_solver.m`,
`field_eta.m` and `rk4_4llg_solver.m`. STT, SOT and thermal fields are outside
the conservative energy derivative. Reviewed Week 11 material supports torque
decomposition and highlights coordinate/sign caveats [3]; it is not evidence
for this exact numerical parameter set or an independent primary-source check
of the combined torque convention.

RK4 stage arithmetic, normalization after each full step, rounding of
`runtime/tstep`, and all defaults are preserved. The initial point is saved at
zero; the final sampled time is `round(runtime/tstep)*tstep`. Each accepted
6 ns benchmark has 1201 samples at 5 ps intervals. The current thermal path
still draws a new field at each RHS evaluation (four evaluations per RK step);
RNG replay verifies existing software behavior, not stochastic correctness.

**REFERENCE MISSING:** this exact complete example material/device parameter
set, device-specific dipole tensor calibration, independent primary-source
confirmation of the combined torque sign/amplitude convention and stochastic
discretization. Search covered local paper index/catalog, reviewed teaching
records and equations sources. These gaps do not justify altering the unchanged
model, and no new scientific validation is claimed. Thermal, dimensionless,
IMA, dipole and nonzero-FLT production modes have no additional accepted
trajectory baselines in this suite; existing term/interface tests retain their
original, narrower scope.

## Baseline reconstruction and protection

The acceptance record is the 2026-08-12 CHANGELOG entry and commit
`3602bb20fa39171a8c9efe6e0f28cc00e6038d95`. The supplement records original
generation command `addpath('benchmarks'); run_all_benchmarks`. Its complete
configurations were reconstructed from that revision's defaults, validator,
constants, case scripts and runner parameter mapping. Running the unchanged
current solver on those historical inputs matched all three trajectories and
clocks exactly. No new MAT reference was generated or accepted. Original
runtime/toolbox/hardware details were not stored and remain unknown.

| Artifact | SHA-256 before and after |
|---|---|
| baseline relaxation | `124aa37cd7146e5c2c56def6b6976727fd8e2d9b60bd3cd7953d220d413c06f7` |
| baseline STT | `07d1891cef6e2679566fabdb70a3863c04573a9f969d252235d9b1174d1f07c3` |
| baseline SOT | `2119484e3246437d42f9883b0c26c60467e728837368ca933f8712afd23903aa` |
| historical current relaxation | `e24046d115663f8e2a7448501c32c8288157a98f6bb3dc4589f87523088d8109` |
| historical current STT | `6c3b259be0e8730b31b691216c50c34e8ced550a1b83cb0564f497a2bba9133a` |
| historical current SOT | `5b5c1b4bc2da1e361d4f3619c3c7f32205633f59adfaaf61d80d666f993c4cdb` |

The tracked historical `current/*.mat` files contain 401 samples (2 ns), despite
the ignore rule. The earlier comparator crashed on their size mismatch with a
structure-assignment error. They remain preserved; the revised comparator fails
clearly, and ordinary runs allocate separate directories. The accepted manifest
must never be regenerated to make a failing candidate pass.

## Executed verification

Environment: Windows MATLAB R2024b Update 1, `24.2.0.2740171`, `PCWIN64`, invoked
through the WSL `matlab` wrapper with `-wait`; MATLAB-side Git
`2.41.0.windows.3`; JVM available; `exportgraphics` resolved; `normrnd` and its
Statistics toolbox license available. New results retain runtime/toolbox details
and the actual local source hashes. No timing benchmark or hardware-performance
claim is made.

All commands below ran with base HEAD plus the uncommitted implementation.

```bash
matlab -wait -batch "cd('D:/Git_control/spin_dynamics/ODE_LLG_integral'); run('tests/run_all_tests.m'); addpath('benchmarks'); r=run_all_benchmarks(); compare_to_baseline(1e-10,fileparts(r(1).output_file)); fprintf('FINAL_RUN=%s\n',fileparts(r(1).output_file));"
```

Result: **40 passed, 0 failed, 0 incomplete**. The fresh regression had zero
trajectory/RMS/final differences and exact clocks for all three cases. Persistent
output: `benchmarks/current/tpb15fd759_5c5a_4b9f_a9fe_fdfcf7441478/`, with three
MATs and three PNGs. These generated artifacts remain ignored.

Independent read-only review found the Java relative-path/current-folder mismatch;
the implementation now anchors relative paths to MATLAB `pwd`. It also prompted
hard-link protection and complete nonempty provenance checks. The latter was
the only comparator change after the full-suite run. The focused rerun used:

```bash
matlab -wait -batch "cd('D:/Git_control/spin_dynamics/ODE_LLG_integral'); addpath(pwd,'benchmarks'); r=runtests('tests/test_benchmark_contract.m'); disp(r); assert(all([r.Passed])); compare_to_baseline(1e-10,'benchmarks/current/tpb15fd759_5c5a_4b9f_a9fe_fdfcf7441478');"
```

Result: **5 passed, 0 failed, 0 incomplete**, including all five new
missing/empty-provenance mutations. Both newly generated fixture runs and the
persistent run compared exactly. Unchanged tests were not unnecessarily rerun.

MATLAB `checkcode(file,'-id')` ran for `llg_run_metadata.m`,
`llg_file_sha256.m`, `validate_llg_output_path.m`, `run_llg_and_save.m`,
`benchmarks/run_all_benchmarks.m`, `benchmarks/compare_to_baseline.m` and
`benchmarks/plot_benchmark_result.m`. Six files had no diagnostics. The runner
reported five unnecessary suppression annotations on its retained
`%#ok<AGROW>` result-assignment lines; those unchanged annotations were not
cleaned up as unrelated formatting. `git diff --check` passed; new-file whitespace
and documentation links were also checked. Baseline and historical-candidate
SHA-256 checks repeated successfully.

Coverage exercised:

- A norm-preserving interior-only trajectory rotation, wrong time values with
  unchanged shapes, missing/extra cases, missing references/manifest, changed
  input geometry/flags, wrong initial state/order/units/schema/solver clock,
  transposed/nonfinite/complex/missing arrays, forged final/norm summaries and
  invalid raw norms. Malformed reference tests update only fixture hashes, so
  data validation is tested beyond the integrity gate.
- Save/load equality and exact direct-solver equivalence; production RNG capture
  without extra draws; short thermal replay from recorded RNG state in the same
  environment; probe failures and source hash changes in disposable fixtures.
- Existing MAT/PNG/directory rejection before work, explicit ordinary replacement,
  relative paths after `cd`, `..`/case aliases, Windows junctions and hard links,
  dangling junctions, unchanged bytes and RNG on rejection. File-symlink creation
  itself was denied by Windows privileges; the initial exploratory test was
  incomplete. The supported dangling-junction test replaced it and passed;
  unrestricted Windows file-symlink creation was not verified.
- GUI callbacks run with hidden figures: first save succeeds, collision displays
  the expected error without replacing the file, and selecting another filename
  succeeds. This is a callback smoke test, not a visual/usability review.
- Two independent fresh benchmark directories, including a relative caller path,
  retain their own MATs and PNGs and each compare exactly against references.

Shipping verification reran the complete suite and a fresh strict regression on
the final implementation with the first command above. Result: **40 passed,
0 failed, 0 incomplete**, MATLAB exit status 0. All three cases again matched
exactly, with maximum raw norm error `1.1102230246251565e-16`. The ignored fresh
output is `benchmarks/current/tpfd8362d6_e99a_4211_a8b8_8d68eb44aa80/`.

The negative tests intentionally print `FAIL` diagnostics for corrupted fixtures;
those expected errors are assertions, not failures of the test suite.

## Remaining limitations and evidence sources

Guards support serial execution, not concurrent or hostile filesystem mutation.
Source hashes identify dirty code but do not archive it; retain those source
files for replay. Matching deterministic baselines does not establish stochastic
ensemble accuracy or cross-platform reproducibility. Optional scientific modes
and historical experiment scripts retain the limitations above. No numerical
tolerance was relaxed.

Files consulted in the equations repository:
`AGENTS.md`, `README.md`, `spintronic_methods.tex`, `symbols.tex`,
`sections/macrospin_effective_field.tex` and `sections/llg_equation.tex` under
`/mnt/c/Users/zzf-m/OneDrive/presentations/equations/`. Relevant labels are
`eq:macrospin-effective-field`, `eq:one-sublattice-energy`,
`eq:macrospin-anisotropy-field`, `eq:macrospin-demag-field`,
`eq:one-sublattice-total-field`, `eq:thermal-field-discrete`,
`eq:thermal-field-standard-deviation`, `eq:llg-gilbert`, and `eq:ll-with-flt`.
They informed preserved conventions and the explicit thermal limitation; no
equations source was changed or compiled.

Qualifying teaching-record evidence (reviewed summaries and equation-aware
Markdown, not newly opened source decks):

1. EE237 Week 6, *Stoner–Wohlfarth Model and Magnetization Dynamics*:
   [summary](/mnt/c/Users/zzf-m/OneDrive/presentation-knowledge/notes/ee237/week6-sw-model/summary.md)
   and [slides](/mnt/c/Users/zzf-m/OneDrive/presentation-knowledge/notes/ee237/week6-sw-model/slides.md),
   slides 6, 19–23. Source `ee237:week6-SW model.pptx`.
2. EE237 Week 5, *Magnetic Anisotropy, Magnetostatics, and Zeeman Energy*:
   [summary](/mnt/c/Users/zzf-m/OneDrive/presentation-knowledge/notes/ee237/week5-anisotropy-demag-zeeman-publish/summary.md)
   and [slides](/mnt/c/Users/zzf-m/OneDrive/presentation-knowledge/notes/ee237/week5-anisotropy-demag-zeeman-publish/slides.md),
   slides 13–16, 21–22, 32. Source `ee237:week5-anisotropy, demag, zeeman-publish.pptx`.
3. EE237 Week 11, *Spin–Orbit Torques and Switching Symmetry*:
   [summary](/mnt/c/Users/zzf-m/OneDrive/presentation-knowledge/notes/ee237/week11-sot-publish/summary.md)
   and [slides](/mnt/c/Users/zzf-m/OneDrive/presentation-knowledge/notes/ee237/week11-sot-publish/slides.md),
   slides 16–23, 31–32. Source `ee237:week11-SOT-publish.pptx`.

Paper metadata discovered in `paper-knowledge-base/papers.jsonl` and
`paper-catalog.md`: Zhang 2024, DOI `10.1103/PhysRevB.110.184428`; Park 2014,
DOI `10.1063/1.4895581`; Kong 2026, DOI `10.1063/5.0326907`. Their per-paper
summaries/extractions/PDFs remain in the separately restricted OneDrive paper
library and were not consulted. These metadata records are discovery only,
not scientific evidence used to assert the unchanged formulas or values.

Documentation updated: root and benchmark READMEs, repository `AGENTS.md`,
`CHANGELOG.md`, this report and the completed `plan.md`; local `fix.md` B.2 is
scoped explicitly. Its stochastic/normalization/seed-policy items remain open.
