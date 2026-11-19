function summary = compare_to_baseline(tol, current_root, baseline_root)
%COMPARE_TO_BASELINE Check the complete accepted deterministic run contract.
% Pass the directory returned by run_all_benchmarks explicitly. No files are
% written. A fixture baseline_root uses its parent's baseline_manifest.json.
if nargin < 1 || isempty(tol)
    tol = 1e-10;
end
if ~(isnumeric(tol) && isreal(tol) && isscalar(tol) && isfinite(tol) && tol > 0)
    error('ODE_LLG_integral:InvalidTolerance', 'Tolerance must be a positive finite scalar.');
end
bench_root = fileparts(mfilename('fullpath'));
addpath(fileparts(bench_root));
if nargin < 2 || isempty(current_root)
    current_root = fullfile(bench_root, 'current');
end
if nargin < 3 || isempty(baseline_root)
    baseline_root = fullfile(bench_root, 'baseline');
end
try
    manifest = jsondecode(fileread(fullfile(fileparts(baseline_root), 'baseline_manifest.json')));
    require(manifest.schema_version == 1, 'Unsupported baseline manifest schema.');
    names = {manifest.cases.name};
    require(numel(names) == 3 && numel(unique(names)) == 3, 'Expected three distinct reference cases.');
    expected_files = strcat(names, '.mat');
    check_inventory(current_root, expected_files);
    check_inventory(baseline_root, expected_files);
catch exception
    error('ODE_LLG_integral:BenchmarkContract', '%s', exception.message);
end

row = struct('case_name', '', 'max_abs_trajectory_error', NaN, ...
    'rms_trajectory_error', NaN, 'final_m_diff', NaN, 'max_norm_error', NaN, ...
    'passed', false, 'reason', '');
summary = repmat(row, 1, numel(names));
fprintf('Trajectory tolerance: %.3g; clocks: exact; raw norm tolerance: 1e-10\n', tol);
for idx = 1:numel(names)
    reference = manifest.cases(idx);
    summary(idx).case_name = names{idx};
    try
        baseline_file = fullfile(baseline_root, [names{idx} '.mat']);
        require(strcmp(llg_file_sha256(baseline_file), reference.sha256), ...
            'Reference SHA-256 does not match its accepted manifest.');
        baseline = load(baseline_file);
        current = load(fullfile(current_root, [names{idx} '.mat']));
        b = check_result(baseline, reference, manifest, false);
        c = check_result(current, reference, manifest, true);
        require(isequal(current.tt, baseline.tt), 'Timestamp values differ.');
        delta = c - b;
        summary(idx).max_abs_trajectory_error = max(abs(delta(:)));
        summary(idx).rms_trajectory_error = sqrt(mean(delta(:).^2));
        summary(idx).final_m_diff = norm(c(end,:) - b(end,:));
        summary(idx).max_norm_error = max(abs(sqrt(sum(c.^2,2)) - 1));
        summary(idx).passed = summary(idx).max_abs_trajectory_error <= tol ...
            && summary(idx).rms_trajectory_error <= tol ...
            && summary(idx).final_m_diff <= tol;
        require(summary(idx).passed, 'Trajectory differs beyond tolerance.');
        fprintf('%s: PASS (max %.6g, rms %.6g, final %.6g, norm %.6g)\n', ...
            names{idx}, summary(idx).max_abs_trajectory_error, ...
            summary(idx).rms_trajectory_error, summary(idx).final_m_diff, ...
            summary(idx).max_norm_error);
    catch exception
        summary(idx).passed = false;
        summary(idx).reason = exception.message;
        fprintf('%s: FAIL (%s)\n', names{idx}, exception.message);
    end
end
if any(~[summary.passed])
    error('ODE_LLG_integral:BenchmarkComparisonFailed', ...
        'Benchmark comparison failed: %s', strjoin({summary(~[summary.passed]).reason}, '; '));
end
end

function check_inventory(root, expected)
require(isfolder(root), 'Benchmark directory is missing: %s', root);
files = dir(fullfile(root, '*.mat'));
require(isequal(sort({files.name}), sort(expected)), ...
    'Expected exactly %s in %s. Pass a fresh run directory explicitly.', strjoin(expected, ', '), root);
end

function trajectory = check_result(result, reference, manifest, is_candidate)
cfg = reference.config;
clock = (0:round(cfg.solver.runtime / cfg.solver.tstep))' * cfg.solver.tstep;
fields = {'tt', 'mmx', 'mmy', 'mmz'};
for k = 1:numel(fields)
    value = result.(fields{k});
    require(isa(value, 'double') && isreal(value) && all(isfinite(value(:))) ...
        && isequal(size(value), size(clock)), 'Invalid shape/type/finite values: %s.', fields{k});
end
require(isequal(result.tt, clock), 'Clock does not match the accepted sample grid.');
trajectory = [result.mmx, result.mmy, result.mmz];
require(isequal(trajectory(1,:)', cfg.initial.magnetization), 'Initial state differs.');
norm_error = max(abs(sqrt(sum(trajectory.^2,2)) - 1));
require(norm_error <= 1e-10, 'Raw magnetization norm exceeds 1e-10.');
require(isa(result.final_m, 'double') && isreal(result.final_m) ...
    && isequal(size(result.final_m), [1,3]) && all(isfinite(result.final_m)) ...
    && norm(result.final_m - trajectory(end,:)) <= 1e-10, 'Saved final state is inconsistent.');
require(isnumeric(result.max_norm_error) && isreal(result.max_norm_error) ...
    && isscalar(result.max_norm_error) && isfinite(result.max_norm_error) ...
    && result.max_norm_error >= 0 && abs(result.max_norm_error - norm_error) <= 1e-15, ...
    'Saved norm summary is inconsistent.');
md = result.metadata;
require(isstruct(md) && isscalar(md) && strcmp(md.case_name, reference.name), 'Case identity differs.');
require(isequal(md.rng_seed, manifest.rng_seed) && strcmp(md.rng_algorithm, manifest.rng_algorithm), ...
    'Benchmark RNG settings differ.');
require(same_json(md.parameters, reference.legacy_parameters), 'Legacy parameter metadata differs.');
if ~is_candidate
    return; % Exact legacy reference bytes are identified by the manifest hash.
end
require(isequal(md.schema_version, 2), 'Candidate metadata schema must be 2.');
validate_params(md.config);
require(same_json(rmfield(md.config, 'output'), rmfield(cfg, 'output')), ...
    'Effective configuration differs from the accepted inputs.');
require(same_json(md.constants, reference.constants), 'Effective constants differ.');
require(isequal(md.component_order(:), manifest.component_order(:)), 'Component ordering differs.');
require(isequal(md.initial_magnetization(:), cfg.initial.magnetization), 'Initial input metadata differs.');
require(strcmp(md.units.tt, manifest.time_unit) && strcmp(md.units.magnetization, manifest.trajectory_unit) ...
    && strcmp(md.units.config.material.Ms, 'emu/cm^3') ...
    && strcmp(md.units.internal_Ms, 'A/m') ...
    && strcmp(md.units.effective_flux_density, 'T') ...
    && strcmp(md.units.torque_amplitudes, 'T'), 'Units differ.');
settings = fieldnames(cfg.solver);
for k = 1:numel(settings)
    require(same_json(md.solver.(settings{k}), cfg.solver.(settings{k})), 'Solver settings differ.');
end
require(isequal(md.solver.sample_count, numel(clock)) && isequal(md.solver.first_time, clock(1)) ...
    && isequal(md.solver.last_time, clock(end)), 'Saved solver clock differs.');
require(isequal(md.solver.integration_time_scale, 1) ...
    && isequal(md.solver.rhs_scale, reference.constants.gam / (1 + cfg.material.damping^2)), ...
    'Solver scaling differs.');
require(isfield(md, 'provenance') && isstruct(md.provenance) ...
    && all(isfield(md.provenance, {'created_utc','rng_before','rng_after','git','runtime','sources'})), ...
    'Candidate provenance is incomplete.');
provenance = md.provenance;
require(nonempty_text(provenance.created_utc) ...
    && ~isempty(regexp(provenance.created_utc, '^\d{4}-\d{2}-\d{2}T', 'once')), ...
    'Creation timestamp is missing or malformed.');
require(isstruct(provenance.git) && isscalar(provenance.git) ...
    && all(isfield(provenance.git, {'status','probe_exit_status','probe_output'})) ...
    && any(strcmp(provenance.git.status, {'available','unavailable','incomplete'})), ...
    'Git probe metadata is incomplete.');
if strcmp(provenance.git.status, 'available')
    require(provenance.git.probe_exit_status == 0 ...
        && all(isfield(provenance.git, {'commit','branch','working_tree','dirty'})) ...
        && nonempty_text(provenance.git.commit) ...
        && ~isempty(regexp(provenance.git.commit, '^[0-9a-f]{40}$', 'once')), ...
        'Available Git identity is incomplete.');
else
    require(provenance.git.probe_exit_status ~= 0 && nonempty_text(provenance.git.probe_output), ...
        'Missing Git identity must retain the failed probe reason.');
end
require(isstruct(provenance.runtime) && isscalar(provenance.runtime) ...
    && all(isfield(provenance.runtime, {'matlab_version','matlab_release','platform','toolboxes'})) ...
    && nonempty_text(provenance.runtime.matlab_version) ...
    && nonempty_text(provenance.runtime.matlab_release) ...
    && nonempty_text(provenance.runtime.platform), 'Runtime metadata is incomplete.');
require(isstruct(provenance.sources) && ~isempty(provenance.sources) ...
    && all(isfield(provenance.sources, {'path','sha256'})), 'Source identity is missing.');
for k = 1:numel(provenance.sources)
    require(nonempty_text(provenance.sources(k).path) ...
        && nonempty_text(provenance.sources(k).sha256) ...
        && ~isempty(regexp(provenance.sources(k).sha256, '^[0-9a-f]{64}$', 'once')), ...
        'Source identity is malformed.');
end
require(isstruct(provenance.rng_before) && isscalar(provenance.rng_before) ...
    && all(isfield(provenance.rng_before, {'Type','Seed','State'})) ...
    && ~isempty(provenance.rng_before.State), 'RNG state is incomplete.');
require(isequal(md.provenance.rng_before, md.provenance.rng_after) ...
    && strcmp(md.provenance.rng_before.Type, manifest.rng_algorithm) ...
    && isequal(md.provenance.rng_before.Seed, manifest.rng_seed), ...
    'Deterministic benchmark RNG state is inconsistent.');
end

function valid = nonempty_text(value)
valid = ischar(value) && isrow(value) && ~isempty(strtrim(value));
end

function equal = same_json(actual, expected)
% Manifest JSON vectors are columns; compare values in its representation.
% This deliberately does not relax numerical input values or remove fields.
equal = isequaln(jsondecode(jsonencode(actual)), expected);
end

function require(condition, message, varargin)
if ~condition
    error('ODE_LLG_integral:InvalidBenchmark', message, varargin{:});
end
end
