function result = run_llg_and_save(cfg, output_file, overwrite)
%RUN_LLG_AND_SAVE Validate, run, and save one reproducible LLGS result.
%
% result = run_llg_and_save(cfg, output_file) saves a versioned result
% struct containing the exact validated parameters and solver outputs.
% Pass overwrite=true explicitly to replace a non-reference result.

if nargin < 3
    overwrite = false;
end

if ~(ischar(output_file) && isrow(output_file) && ~isempty(output_file))
    error('LLGSGUI:InvalidOutputFile', ...
        'output_file must be a nonempty character vector.');
end

[output_folder, ~, extension] = fileparts(output_file);
if ~isempty(output_folder) && ~isfolder(output_folder)
    error('LLGSGUI:MissingOutputFolder', ...
        'Output folder does not exist: %s', output_folder);
end
if ~strcmpi(extension, '.mat')
    error('LLGSGUI:InvalidOutputExtension', ...
        'Output file must use the .mat extension.');
end

output_file = validate_llg_output_path(output_file, 'file', overwrite);
validate_params(cfg);
metadata = llg_run_metadata(cfg, {[mfilename('fullpath') '.m']});
[tt, mmx, mmy, mmz] = rk4_4llg_solver(cfg);
metadata.provenance.rng_after = rng;

result = struct();
result.schema_version = 2;
result.params = cfg;
result.tt = tt;
result.mmx = mmx;
result.mmy = mmy;
result.mmz = mmz;
result.created_utc = metadata.provenance.created_utc;
result.units = metadata.units;
result.component_order = metadata.component_order;
result.initial_magnetization = metadata.initial_magnetization;
result.constants = metadata.constants;
result.solver = metadata.solver;
result.provenance = metadata.provenance;

validate_llg_output_path(output_file, 'file', overwrite);
save(output_file, 'result');
end
