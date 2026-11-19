function tests = test_output_protection
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root, fullfile(root, 'benchmarks'));
testCase.TestData.repo = root;
end

function setup(testCase)
folder = tempname;
mkdir(folder);
testCase.TestData.folder = folder;
testCase.addTeardown(@() rmdir(folder, 's'));
testCase.TestData.cfg = default_params(struct( ...
    'solver', struct('runtime', 20e-12), 'output', struct('plot', 0)));
end

function testCollisionPreservesBytesAndRng(testCase)
p = fullfile(testCase.TestData.folder, 'existing.mat');
sentinel = uint8(1:32); save(p, 'sentinel');
before = readBytes(p); state = rng;
verifyError(testCase, @() run_llg_and_save(testCase.TestData.cfg, p), 'LLGSOutput:Exists');
verifyEqual(testCase, readBytes(p), before);
verifyEqual(testCase, rng, state);
end

function testExplicitReplacementAndFreshSave(testCase)
p = fullfile(testCase.TestData.folder, 'result.mat');
r = run_llg_and_save(testCase.TestData.cfg, p);
loaded = load(p); verifyEqual(testCase, loaded.result, r);
cfg = testCase.TestData.cfg; cfg.fields.external = [0.01, 0, 0];
r = run_llg_and_save(cfg, p, true);
loaded = load(p); verifyEqual(testCase, loaded.result, r);
verifyEqual(testCase, r.params, cfg);
end

function testRelativePathsUseMatlabWorkingDirectory(testCase)
old = pwd; cleanup = onCleanup(@() cd(old));
cd(testCase.TestData.folder);
run_llg_and_save(testCase.TestData.cfg, 'relative.mat');
verifyTrue(testCase, isfile(fullfile(testCase.TestData.folder, 'relative.mat')));
verifyError(testCase, @() run_llg_and_save(testCase.TestData.cfg, ...
    fullfile('.', 'relative.mat')), 'LLGSOutput:Exists');
end

function testHardLinkCannotReplaceReference(testCase)
folder = tempname(fullfile(testCase.TestData.repo, 'benchmarks', 'current'));
mkdir(folder); cleanup = onCleanup(@() rmdir(folder, 's'));
alias = fullfile(folder, 'hard_alias.mat');
baseline = fullfile(testCase.TestData.repo, 'benchmarks', 'baseline', 'pma_stt_current.mat');
if ispc
    command = sprintf('cmd /c mklink /H "%s" "%s"', alias, baseline);
else
    command = sprintf('ln "%s" "%s"', baseline, alias);
end
[status, message] = system(command);
assumeEqual(testCase, status, 0, message);
before = readBytes(baseline);
verifyError(testCase, @() validate_llg_output_path(alias, 'file', true), ...
    'LLGSOutput:ProtectedReference');
verifyEqual(testCase, readBytes(baseline), before);
end

function testDanglingDirectoryAliasRejected(testCase)
alias = fullfile(testCase.TestData.folder, 'dangling');
target = fullfile(testCase.TestData.repo, 'benchmarks', 'baseline', 'missing_directory');
if ispc
    command = sprintf('cmd /c mklink /J "%s" "%s"', alias, target);
else
    command = sprintf('ln -s "%s" "%s"', target, alias);
end
[status, message] = system(command);
assumeEqual(testCase, status, 0, message);
cleanup = onCleanup(@() removeAlias(alias));
% Guard only: never attempt a write through this alias.
verifyError(testCase, @() validate_llg_output_path( ...
    fullfile(alias, 'new.mat'), 'file', true), 'LLGSOutput:InvalidPath');
clear cleanup;
end

function testBaselineAliasesCannotBeOverwritten(testCase)
root = testCase.TestData.repo;
baseline = fullfile(root, 'benchmarks', 'baseline');
p = fullfile(baseline, 'pma_stt_current.mat');
before = readBytes(p); state = rng;
aliases = {p, fullfile(baseline, '..', 'baseline', 'new.mat')};
if ispc
    aliases{end+1} = upper(p);
end
for k = 1:numel(aliases)
    verifyError(testCase, @() run_llg_and_save(testCase.TestData.cfg, ...
        aliases{k}, true), 'LLGSOutput:ProtectedReference');
end
verifyError(testCase, @() run_all_benchmarks(baseline), 'LLGSOutput:ProtectedReference');
verifyError(testCase, @() validate_llg_output_path(fullfile(root, ...
    'benchmarks', 'baseline_manifest.json'), 'file', true), 'LLGSOutput:ProtectedReference');
verifyEqual(testCase, readBytes(p), before);
verifyEqual(testCase, rng, state);
end

function testReferenceDirectoryAlias(testCase)
% Windows junctions need no elevated symlink privilege. Other systems use ln.
alias = fullfile(testCase.TestData.folder, 'reference_alias');
baseline = fullfile(testCase.TestData.repo, 'benchmarks', 'baseline');
if ispc
    command = sprintf('cmd /c mklink /J "%s" "%s"', alias, baseline);
else
    command = sprintf('ln -s "%s" "%s"', baseline, alias);
end
[status, message] = system(command);
assumeEqual(testCase, status, 0, message);
% Remove only the link before recursive fixture cleanup, never its target.
cleanup = onCleanup(@() removeAlias(alias));
verifyError(testCase, @() validate_llg_output_path( ...
    fullfile(alias, 'new.mat'), 'file', true), 'LLGSOutput:ProtectedReference');
clear cleanup;
end

function testPlotAndDirectoryCollisionFailBeforeWork(testCase)
p = fullfile(testCase.TestData.folder, 'existing.png');
fid = fopen(p, 'w'); fwrite(fid, uint8(1:32)); fclose(fid);
before = readBytes(p); state = rng;
% Invalid result would fail if plotting started before destination validation.
verifyError(testCase, @() plot_benchmark_result(struct(), p), 'LLGSOutput:Exists');
verifyError(testCase, @() run_all_benchmarks(testCase.TestData.folder), 'LLGSOutput:Exists');
verifyError(testCase, @() run_all_benchmarks(p), 'LLGSOutput:Exists');
verifyError(testCase, @() validate_llg_output_path(fullfile(p, 'x.mat'), 'file'), ...
    'LLGSOutput:MissingParent');
verifyEqual(testCase, readBytes(p), before);
verifyEqual(testCase, rng, state);
end

function testGuiReportsCollisionAndSavesNewFile(testCase)
visibility = get(groot, 'DefaultFigureVisible');
cleanup = onCleanup(@() restoreFigures(visibility));
set(groot, 'DefaultFigureVisible', 'off');
llg_parameter_gui(testCase.TestData.cfg);
window = findall(groot, 'Type', 'figure', 'Name', 'LLGS Parameter Editor');
edit = findall(window, 'Style', 'edit');
button = findall(window, 'Style', 'pushbutton', 'String', 'Run and Save');
callback = get(button, 'Callback');
p = fullfile(testCase.TestData.folder, 'gui.mat');
set(edit, 'String', p); callback(button, []);
verifyTrue(testCase, isfile(p));
before = readBytes(p); callback(button, []);
labels = get(findall(window, 'Style', 'text'), 'String');
verifyTrue(testCase, any(startsWith(labels, 'Error: Output already exists:')));
verifyEqual(testCase, readBytes(p), before);
delete(findall(groot, 'Type', 'figure', 'Name', 'LLGS run failed'));
q = fullfile(testCase.TestData.folder, 'gui_second.mat');
set(edit, 'String', q); callback(button, []);
verifyTrue(testCase, isfile(q));
labels = get(findall(window, 'Style', 'text'), 'String');
verifyTrue(testCase, any(strcmp(labels, ['Saved: ' q])));
end

function restoreFigures(visibility)
delete(findall(groot, 'Type', 'figure', 'Name', 'LLGS Parameter Editor'));
delete(findall(groot, 'Type', 'figure', 'Name', 'LLGS run failed'));
set(groot, 'DefaultFigureVisible', visibility);
end

function bytes = readBytes(p)
fid = fopen(p, 'rb'); cleanup = onCleanup(@() fclose(fid));
bytes = fread(fid, Inf, '*uint8');
end

function removeAlias(alias)
if ispc
    [status, message] = system(sprintf('cmd /c rmdir "%s"', alias));
else
    [status, message] = system(sprintf('unlink "%s"', alias));
end
assert(status == 0, 'Alias cleanup failed: %s', message);
end
