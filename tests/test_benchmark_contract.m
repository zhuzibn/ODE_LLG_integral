function tests = test_benchmark_contract
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root, fullfile(root, 'benchmarks'));
folder = tempname; mkdir(folder);
testCase.TestData.repo = root;
testCase.TestData.folder = folder;
testCase.addTeardown(@() rmdir(folder, 's'));
state = rng; testCase.addTeardown(@() rng(state));
runs = run_all_benchmarks(fullfile(folder, 'valid'));
testCase.TestData.valid = fileparts(runs(1).output_file);
testCase.TestData.manifest = jsondecode(fileread(fullfile(root, 'benchmarks', 'baseline_manifest.json')));
end

function setup(testCase)
folder = tempname(testCase.TestData.folder); mkdir(folder);
testCase.TestData.current = fullfile(folder, 'current');
testCase.TestData.baseline = fullfile(folder, 'baseline');
copyfile(testCase.TestData.valid, testCase.TestData.current);
copyfile(fullfile(testCase.TestData.repo, 'benchmarks', 'baseline'), testCase.TestData.baseline);
testCase.TestData.manifest_path = fullfile(folder, 'baseline_manifest.json');
copyfile(fullfile(testCase.TestData.repo, 'benchmarks', 'baseline_manifest.json'), ...
    testCase.TestData.manifest_path);
end

function testCompatibleRepeatAndIndependentRun(testCase)
summary = compareFixture(testCase);
verifyTrue(testCase, all([summary.passed]));
verifyEqual(testCase, [summary.max_abs_trajectory_error], [0,0,0]);
% Each run retains its MAT and PNG files; a second run cannot replace the first.
old = pwd; cleanup = onCleanup(@() cd(old));
cd(testCase.TestData.folder);
second = run_all_benchmarks('second');
verifyEqual(testCase, fileparts(second(1).output_file), ...
    fullfile(testCase.TestData.folder, 'second'));
summary = compare_to_baseline(1e-10, fileparts(second(1).output_file));
verifyTrue(testCase, all([summary.passed]));
for k = 1:numel(second)
    verifyTrue(testCase, isfile(second(k).plot_file));
    [~, png, ext] = fileparts(second(k).plot_file);
    verifyTrue(testCase, isfile(fullfile(testCase.TestData.valid, [png ext])));
end
end

function testMissingAndUnexpectedInventory(testCase)
p = caseFile(testCase, 'current'); original = load(p); delete(p);
verifyError(testCase, @() compareFixture(testCase), 'ODE_LLG_integral:BenchmarkContract');
save(p, '-struct', 'original');
copyfile(p, fullfile(testCase.TestData.current, 'unexpected.mat'));
verifyError(testCase, @() compareFixture(testCase), 'ODE_LLG_integral:BenchmarkContract');
delete(fullfile(testCase.TestData.current, 'unexpected.mat'));
delete(caseFile(testCase, 'baseline'));
verifyError(testCase, @() compareFixture(testCase), 'ODE_LLG_integral:BenchmarkContract');
end

function testCandidateCorruptions(testCase)
p = caseFile(testCase, 'current'); original = load(p);
mutations = {@middleSample, @wrongClock, @wrongInitial, @wrongShape, ...
    @missingField, @nanValue, @infValue, @complexValue, @wrongFinal, @wrongNorm, ...
    @badRawNorm, @wrongGeometry, @wrongFlag, @wrongOrder, @wrongSchema, @wrongUnits, @wrongSolver, ...
    @missingProvenance, @emptySources, @emptyTimestamp, @emptyRuntime, @emptyGit};
for k = 1:numel(mutations)
    changed = mutations{k}(original); save(p, '-struct', 'changed');
    verifyError(testCase, @() compareFixture(testCase), ...
        'ODE_LLG_integral:BenchmarkComparisonFailed', func2str(mutations{k}));
end
save(p, '-struct', 'original');
end

function testMalformedReferenceEvenWithFixtureHashUpdated(testCase)
p = caseFile(testCase, 'baseline'); original = load(p);
mutations = {@wrongClock,@wrongInitial,@wrongShape,@missingField,@nanValue, ...
    @infValue,@complexValue,@wrongFinal,@wrongNorm,@badRawNorm};
for k = 1:numel(mutations)
    changed = mutations{k}(original); save(p, '-struct', 'changed');
    manifest = testCase.TestData.manifest;
    manifest.cases(1).sha256 = llg_file_sha256(p);
    writeManifest(testCase, manifest);
    verifyError(testCase, @() compareFixture(testCase), ...
        'ODE_LLG_integral:BenchmarkComparisonFailed', func2str(mutations{k}));
end
end

function testReferenceIdentityAndMissingManifest(testCase)
p = caseFile(testCase, 'baseline'); changed = load(p);
changed = middleSample(changed); save(p, '-struct', 'changed');
verifyError(testCase, @() compareFixture(testCase), 'ODE_LLG_integral:BenchmarkComparisonFailed');
delete(testCase.TestData.manifest_path);
verifyError(testCase, @() compareFixture(testCase), 'ODE_LLG_integral:BenchmarkContract');
end

function summary = compareFixture(testCase)
summary = compare_to_baseline(1e-10, testCase.TestData.current, testCase.TestData.baseline);
end

function p = caseFile(testCase, location)
p = fullfile(testCase.TestData.(location), [testCase.TestData.manifest.cases(1).name '.mat']);
end

function writeManifest(testCase, manifest)
fid = fopen(testCase.TestData.manifest_path, 'w');
cleanup = onCleanup(@() fclose(fid));
fprintf(fid, '%s\n', jsonencode(manifest));
end

function r = middleSample(r)
% A norm-preserving rotation isolates an intermediate trajectory change;
% the endpoint and saved summaries remain valid.
k = 100; a = 0.01; x = r.mmx(k); y = r.mmy(k);
r.mmx(k) = cos(a)*x-sin(a)*y; r.mmy(k) = sin(a)*x+cos(a)*y;
end
function r = wrongClock(r), r.tt(100) = r.tt(100)+1e-13; end
function r = wrongInitial(r), r.mmx(1) = -r.mmx(1); end
function r = wrongShape(r), r.mmx = r.mmx'; end
function r = missingField(r), r = rmfield(r, 'mmy'); end
function r = nanValue(r), r.mmx(100) = NaN; end
function r = infValue(r), r.mmx(100) = Inf; end
function r = complexValue(r), r.mmx(100) = r.mmx(100)+1i; end
function r = wrongFinal(r), r.final_m = [0,0,0]; end
function r = wrongNorm(r), r.max_norm_error = 0.5; end
function r = badRawNorm(r), r.mmx(100) = 1.5; r.max_norm_error = 0; end
function r = wrongGeometry(r), r.metadata.config.geometry.tFL = 2e-9; end
function r = wrongFlag(r), r.metadata.config.torques.stt.field_like_enabled = 1; end
function r = wrongOrder(r), r.metadata.component_order = {'z','y','x'}; end
function r = wrongSchema(r), r.metadata.schema_version = 1; end
function r = wrongUnits(r), r.metadata.units.tt = 'ns'; end
function r = wrongSolver(r), r.metadata.solver.last_time = 0; end
function r = missingProvenance(r), r.metadata = rmfield(r.metadata, 'provenance'); end
function r = emptySources(r), r.metadata.provenance.sources = struct([]); end
function r = emptyTimestamp(r), r.metadata.provenance.created_utc = ''; end
function r = emptyRuntime(r), r.metadata.provenance.runtime = struct(); end
function r = emptyGit(r), r.metadata.provenance.git = struct(); end
