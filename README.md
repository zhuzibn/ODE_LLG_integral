# ODE_LLG_integral

The root solver uses one validated, nested parameter object:

1. `main.m`: editable example driver.
2. `default_params.m`: creates the complete canonical parameter object.
3. `validate_params.m`: validates its schema, values, and feature dependencies.
4. `rk4_4llg_solver.m`: callable RK4 integration function.
5. `field_eta.m`: calculates effective fields and torque coefficients.
6. `LLG_solver.m`: evaluates the LLGS right-hand side.

## Custom parameters

Run from the repository root with MATLAB (tested with R2024b Update 1).
This deterministic CPU example needs no GPU; thermal-noise runs additionally
require Statistics and Machine Learning Toolbox. The damping, drive and timing
below are illustrative inputs, not a validated material parameter set.
Create the defaults, override the values needed for the run, and call the
solver without caller-workspace variables or caller-supplied constants:

```matlab
cfg = default_params();
cfg.material.damping = 0.02;                 % dimensionless
cfg.torques.sot.damping_like_enabled = 1;
cfg.torques.sot.current_density = 1e10;       % A/m^2
cfg.solver.runtime = 2e-9;                   % s
cfg.solver.tstep = 5e-12;                    % s
cfg.thermal.enabled = 0;
[tt, mmx, mmy, mmz] = rk4_4llg_solver(cfg);
```

This example is source-reviewed; it was not rerun for the documentation update.
It returns arrays in memory and writes no files. For a guarded MAT save,
use `run_llg_and_save(cfg, 'my_run.mat')` with a fresh filename and an existing
parent directory; see [Parameter GUI](#parameter-gui) for the shared save policy.
Calling `main.m` instead recreates its own configuration and RNG policy.

[`default_params.m`](default_params.m) is the complete editable field list;
the [parameter groups](#parameter-groups) and [units](#units) below explain its
layout. Constants come from `physical_constants.m`, and effective coefficients
are derived internally. `validate_params` rejects unknown/missing fields,
nonfinite or malformed inputs and unsupported selections. Runtime, timestep
and saturation magnetization must be positive; damping must be nonnegative.
Initial magnetization and polarization vectors must have unit length; use row
vectors as in `default_params()`.
Use `method='rk4'`. The default dimensional mode needs no user-supplied `g`;
dimensionless mode requires a finite real scalar `g`. The solver uses
`round(runtime/tstep)` intervals, so choose an integral ratio when an exact
requested end time matters.

`default_params(overrides)` also accepts a small recursive struct override.
Every named field must already exist in the default object, so misspellings
are rejected:

```matlab
cfg = default_params(struct( ...
    'solver', struct('runtime', 2e-9, 'tstep', 5e-12), ...
    'thermal', struct('enabled', 0)));
```

## Benchmark examples

The deterministic 6 ns benchmark suite covers PMA relaxation without
current, STT-driven dynamics, and SOT-driven dynamics. Each figure shows
`m_x`, `m_y`, and `m_z` together against time in nanoseconds. See
[benchmarks/README.md](benchmarks/README.md) for instructions to regenerate
and compare these trajectories.

The accepted reproduction environment is Windows MATLAB R2024b Update 1,
recorded with source hashes and exact three-case agreement in the
[baseline manifest](benchmarks/baseline_manifest.json). The original reference
generation environment remains unknown; see the
[revalidation record](docs/cq01-revalidation-20261203.md).

### PMA relaxation without current

![Magnetization evolution for the PMA relaxation benchmark](benchmarks/figures/pma_relax_no_current_magnetization.png)

### PMA with STT current

![Magnetization evolution for the PMA STT-current benchmark](benchmarks/figures/pma_stt_current_magnetization.png)

### PMA with SOT current

![Magnetization evolution for the PMA SOT-current benchmark](benchmarks/figures/pma_sot_current_magnetization.png)

## Parameter GUI

Start the simple parameter editor from the repository root:

```matlab
llg_parameter_gui
```

The table exposes the canonical `default_params()` values and shows each unit
or allowed selection. Initial magnetization is entered as polar angle `theta`
from +z and azimuthal angle `phi` from +x, both in degrees; the GUI converts
these angles to `cfg.initial.magnetization`. **Run and Save** validates the
edited struct, calls `rk4_4llg_solver`, plots the magnetization, and writes one
MAT file containing a versioned `result` struct. `result.params` is the exact
validated parameter struct used for the run; the time and magnetization
outputs are stored as `result.tt`, `result.mmx`, `result.mmy`, and
`result.mmz`.

Existing destinations are rejected before integration. In the GUI, select a new
filename after a save. The same guarded path is available programmatically:

```matlab
result = run_llg_and_save(cfg, 'my_run.mat');
% Explicitly replace an ordinary result, when intended:
result = run_llg_and_save(cfg, 'my_run.mat', true);
```

The destination's parent folder must already exist. Relative paths use MATLAB's
current folder. Accepted baselines and their manifest cannot be replaced through
these APIs, even with `overwrite=true`; resolved links and existing hard-link
aliases to references are protected. Concurrent writers are not supported.

New production results use **schema 2**, retaining the existing parameters and
array fields. They also save units, component order `[x,y,z]`, initial state,
effective constants, solver settings, requested and actual sampled end time, and
provenance captured before integration: UTC time, Git identity/status, hashes and
resolved paths of the used source files, MATLAB/toolbox/platform/CPU information,
and RNG state before/after integration. Missing Git information has an actual
probe status/reason. Source hashes identify local changes; retain the matching
source files to reproduce an uncommitted version.

To replay a thermal run in the same MATLAB/toolbox environment, restore
`rng(result.provenance.rng_before)` before calling the solver with `result.params`.
This records the existing per-RK-stage noise draws; it does not establish
stochastic accuracy or cross-environment reproducibility. `main.m` still uses
its existing RNG policy. Time sampling still uses
`round(runtime/tstep)` intervals and can round a requested final time.

The guards and schema apply to the maintained root/GUI and benchmark paths.
`2022TrainableNeuron/` is a historical experiment with an unguarded fixed-name
workspace save. Run it only in an isolated copy if needed; its results do not
use this contract. Baseline ownership and fresh-run commands are documented in
[benchmarks/README.md](benchmarks/README.md).

## Parameter groups

- `cfg.material`: saturation magnetization and damping.
- `cfg.geometry`: free-layer and heavy-metal dimensions.
- `cfg.solver`: runtime, timestep, solver selection, and dimensionless mode.
- `cfg.fields`: anisotropy mode/field, external field, demagnetization, and dipole inputs.
- `cfg.torques.stt` and `cfg.torques.sot`: feature flags, currents, polarizations, and torque coefficients.
- `cfg.thermal`: thermal-noise flag and temperature.
- `cfg.initial`: initial magnetization.
- `cfg.output`: example plotting controls; these do not enter the solver physics.

The only supported solver selection is `cfg.solver.method = 'rk4'`. The
solver obtains immutable values from `physical_constants()` internally.
The damping-like and field-like flags independently gate their corresponding
torque terms. A field-like torque can therefore be enabled without enabling
the damping-like term; its amplitude is the configured field-like ratio times
the ungated damping-like reference amplitude. Initial magnetization and all
polarization vectors must have unit length.

## Legacy compatibility

`rk4_4llg_solver` temporarily continues to accept the historical flat
`params` struct, including its `config`, `constants`, and optional `g` fields.
That input is converted to the canonical nested layout, validated, and run
through the same computational path. `make_config()` remains only as a
compatibility helper for those callers and is not a second default interface.

## Units

- Time inputs (`runtime`, `tstep`) and the stored `tt` array are in seconds internally. Plotting code may convert time to nanoseconds with `tt*1e9`.
- Effective flux densities and field-equivalent torque amplitudes use tesla. The existing `Hk` and legacy `Hext` names denote tesla-valued `Bk` and `Bext`; do not multiply their values by `mu_0` when passing them to the solver.
- Saturation magnetization `Ms` is entered in emu/cm3. The code converts it to A/m where needed with `Ms*1e3`.
- Current densities (`jc_STT`, `jc_SOT`) are in A/m2.
- Free-layer and heavy-metal dimensions (`LFL`, `WFL`, `tFL`, `LHM`, `WHM`, `tHM`, `spin_diffusion_length`) are in meters.

## Citation

If you used this code for your experiments or found it helpful, selectively cite the following papers:

**SOT switching of Mn3Sn**: [Appl. Phys. Lett. 127, 022407 (2025)], [Phys. Rev. B 109, 134433 (2024)]  
**SOT switching of NiO**: [Appl. Phys. Lett. 125, 182403 (2024)]  
**SOT switching of collinear antiferromagnet**: [J. Appl. Phys. 133, 153904 (2023)]  
**SOT switching of perpendicular ferromagnet**: [Phys. Rev. B 110, 184428 (2024)], [J. Appl. Phys. 125, 183902 (2019)]  
**STT switching of ferrimagnet**: [J. Appl. Phys. 133, 153903 (2023)]  
**SOT switching of ferrimagnet**: [J. Appl. Phys. 124, 193901 (2018)]  
