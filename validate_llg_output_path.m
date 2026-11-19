function output_path = validate_llg_output_path(output_path, kind, overwrite)
%VALIDATE_LLG_OUTPUT_PATH Resolve aliases and protect results before work starts.
% kind is 'file' or 'directory'. Existing run directories are never reused.

if nargin < 3
    overwrite = false;
end
if ~(ischar(output_path) && isrow(output_path) && ~isempty(output_path))
    error('LLGSOutput:InvalidPath', 'Output path must be a nonempty character vector.');
end
if ~(isscalar(overwrite) && (islogical(overwrite) || isnumeric(overwrite)) ...
        && isreal(overwrite) && any(overwrite == [0, 1]))
    error('LLGSOutput:InvalidOverwrite', 'overwrite must be true or false.');
end
if ~any(strcmp(kind, {'file', 'directory'}))
    error('LLGSOutput:InvalidKind', 'Output kind must be file or directory.');
end
if ~java.io.File(output_path).isAbsolute()
    output_path = fullfile(pwd, output_path);
end

repo_root = fileparts(mfilename('fullpath'));
output_path = resolve_path(output_path);
baseline = resolve_path(fullfile(repo_root, 'benchmarks', 'baseline'));
manifest = resolve_path(fullfile(repo_root, 'benchmarks', 'baseline_manifest.json'));
if ispc
    target = lower(output_path);
    baseline = lower(baseline);
    manifest = lower(manifest);
else
    target = output_path;
end
if strcmp(target, baseline) || startsWith(target, [baseline filesep]) ...
        || strcmp(target, manifest)
    error('LLGSOutput:ProtectedReference', ...
        'Ordinary output cannot replace accepted references: %s', output_path);
end
% A different pathname can still be a hard link to an accepted reference.
if isfile(output_path)
    protected = dir(fullfile(baseline, '*.mat'));
    protected_paths = [arrayfun(@(f) fullfile(f.folder, f.name), ...
        protected, 'UniformOutput', false)', {manifest}];
    for k = 1:numel(protected_paths)
        if isfile(protected_paths{k}) && java.nio.file.Files.isSameFile( ...
                java.io.File(output_path).toPath(), java.io.File(protected_paths{k}).toPath())
            error('LLGSOutput:ProtectedReference', 'Output aliases an accepted reference: %s', output_path);
        end
    end
end
if strcmp(kind, 'directory') && (isfolder(output_path) || isfile(output_path))
    error('LLGSOutput:Exists', 'Choose a new run directory: %s', output_path);
elseif strcmp(kind, 'file') && (isfolder(output_path) ...
        || (isfile(output_path) && ~overwrite))
    error('LLGSOutput:Exists', 'Output already exists: %s', output_path);
end
if ~isfolder(fileparts(output_path))
    error('LLGSOutput:MissingParent', 'Output parent folder does not exist: %s', output_path);
end
end

function resolved = resolve_path(value)
% Resolve the existing ancestor with NIO (including Windows junctions), then
% append missing path components. getCanonicalPath also removes . and ...
resolved = char(java.io.File(value).getCanonicalPath());
ancestor = resolved;
tail = {};
while ~isfolder(ancestor) && ~isfile(ancestor)
    no_follow = javaArray('java.nio.file.LinkOption', 1);
    no_follow(1) = java.nio.file.LinkOption.NOFOLLOW_LINKS;
    if java.nio.file.Files.exists(java.io.File(ancestor).toPath(), no_follow)
        error('LLGSOutput:InvalidPath', 'Cannot safely resolve dangling link: %s', ancestor);
    end
    [parent, name, ext] = fileparts(ancestor);
    if strcmp(parent, ancestor) || isempty(parent)
        error('LLGSOutput:InvalidPath', 'Cannot resolve output path: %s', value);
    end
    tail = [{[name ext]}, tail]; %#ok<AGROW>
    ancestor = parent;
end
try
    real_path = java.io.File(ancestor).toPath().toRealPath( ...
        javaArray('java.nio.file.LinkOption', 0));
catch exception
    error('LLGSOutput:InvalidPath', 'Cannot resolve output path: %s (%s)', value, exception.message);
end
resolved = fullfile(char(real_path.toString()), tail{:});
end
