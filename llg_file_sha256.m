function digest = llg_file_sha256(file_name)
%LLG_FILE_SHA256 Hash exact file bytes without changing the MATLAB RNG.
fid = fopen(file_name, 'rb');
if fid < 0
    error('LLGSProvenance:ReadFailed', 'Cannot read %s.', file_name);
end
cleanup = onCleanup(@() fclose(fid));
engine = java.security.MessageDigest.getInstance('SHA-256');
while ~feof(fid)
    bytes = fread(fid, 1024 * 1024, '*uint8');
    engine.update(typecast(bytes, 'int8'));
end
digest = lower(reshape(dec2hex(typecast(engine.digest(), 'uint8'), 2).', 1, []));
end
