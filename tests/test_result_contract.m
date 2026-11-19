function tests = test_result_contract
tests = functiontests(localfunctions);
end

function setup(testCase)
testCase.TestData.repo = fileparts(fileparts(mfilename('fullpath')));
folder = tempname; mkdir(folder);
testCase.TestData.folder = folder;
testCase.addTeardown(@() rmdir(folder, 's'));
state = rng; testCase.addTeardown(@() rng(state));
testCase.TestData.cfg = default_params(struct( ...
    'solver', struct('runtime', 23e-12), 'output', struct('plot', 0)));
end

function testRoundTripAndDirectSolverEquivalence(testCase)
cfg = testCase.TestData.cfg;
rng(17, 'twister'); before = rng;
[t,x,y,z] = rk4_4llg_solver(cfg); after = rng;
rng(before);
p = fullfile(testCase.TestData.folder, 'result.mat');
r = run_llg_and_save(cfg, p); s = load(p);
verifyEqual(testCase, r, s.result);
verifyEqual(testCase, [r.tt,r.mmx,r.mmy,r.mmz], [t,x,y,z]);
verifyEqual(testCase, r.params, cfg);
verifyEqual(testCase, r.provenance.rng_before, before);
verifyEqual(testCase, r.provenance.rng_after, after);
verifyEqual(testCase, rng, after);
verifyEqual(testCase, r.solver.last_time, t(end));
verifyNotEqual(testCase, r.solver.last_time, cfg.solver.runtime);
verifyEqual(testCase, r.initial_magnetization, [x(1),y(1),z(1)]);
verifyEqual(testCase, r.component_order, {'x','y','z'});
verifyEqual(testCase, r.units.config.material.Ms, 'emu/cm^3');
verifyEqual(testCase, r.units.internal_Ms, 'A/m');
verifyEqual(testCase, r.constants, physical_constants());
verifyEqual(testCase, r.solver.rhs_scale, physical_constants().gam / (1+cfg.material.damping^2));
end

function testThermalRngReplay(testCase)
assumeTrue(testCase, license('test', 'Statistics_Toolbox') && ~isempty(which('normrnd')));
cfg = testCase.TestData.cfg; cfg.thermal.enabled = 1;
rng(31,'twister');
r = run_llg_and_save(cfg, fullfile(testCase.TestData.folder, 'thermal.mat'));
rng(r.provenance.rng_before);
[t,x,y,z] = rk4_4llg_solver(r.params);
verifyEqual(testCase, [t,x,y,z], [r.tt,r.mmx,r.mmy,r.mmz]);
verifyEqual(testCase, rng, r.provenance.rng_after);
verifyNotEqual(testCase, r.provenance.rng_before, r.provenance.rng_after);
end

function testCodeIdentityFromDifferentWorkingDirectory(testCase)
old = pwd; cleanup = onCleanup(@() cd(old));
cd(testCase.TestData.folder);
metadata = llg_run_metadata(testCase.TestData.cfg);
git = metadata.provenance.git;
verifyEqual(testCase, git.status, 'available');
verifyEqual(testCase, git.probe_exit_status, 0);
verifyNotEmpty(testCase, regexp(git.commit, '^[0-9a-f]{40}$', 'once'));
for source = metadata.provenance.sources
    verifyEqual(testCase, source.sha256, llg_file_sha256(source.path));
end
verifyEqual(testCase, metadata.provenance.runtime.matlab_release, version('-release'));
end

function testMissingGitAndModifiedSourceFixture(testCase)
% A copied metadata helper makes repository and modified-source probes local
% to this disposable fixture; no real source or Git state is changed.
folder = testCase.TestData.folder;
copyfile(fullfile(testCase.TestData.repo, 'llg_run_metadata.m'), folder);
old = pwd; old_path = getenv('PATH');
cleanup = onCleanup(@() restoreEnvironment(old, old_path));
cd(folder); clear llg_run_metadata;
setenv('PATH', folder);
first = llg_run_metadata(testCase.TestData.cfg);
verifyEqual(testCase, first.provenance.git.status, 'unavailable');
verifyNotEqual(testCase, first.provenance.git.probe_exit_status, 0);
verifyNotEmpty(testCase, first.provenance.git.probe_output);
p = fullfile(folder, 'llg_run_metadata.m');
hash = llg_file_sha256(p);
fid = fopen(p, 'a'); fprintf(fid, '\n%% local fixture change\n'); fclose(fid);
clear llg_run_metadata;
second = llg_run_metadata(testCase.TestData.cfg);
verifyNotEqual(testCase, llg_file_sha256(p), hash);
idx = strcmp({second.provenance.sources.path}, p);
verifyTrue(testCase, any(idx));
verifyEqual(testCase, second.provenance.sources(idx).sha256, llg_file_sha256(p));
end

function restoreEnvironment(folder, path_value)
setenv('PATH', path_value);
cd(folder);
clear llg_run_metadata;
end
