local PipeNames = {}

PipeNames.PREFIX = "\\\\.\\pipe\\"

--- Builds full Windows named pipe path from base name.
-- @param name Base pipe name (e.g., "myapp")
-- @return string Full pipe path (e.g., "\\\\.\\pipe\\myapp")
function PipeNames.path(name)
    return PipeNames.PREFIX .. name
end

--- Extracts base name from full pipe path.
-- @param full_path Full pipe path (e.g., "\\\\.\\pipe\\myapp")
-- @return string Base name or nil if invalid
function PipeNames.name(full_path)
    if full_path:sub(1, #PipeNames.PREFIX) == PipeNames.PREFIX then
        return full_path:sub(#PipeNames.PREFIX + 1)
    end
    return nil
end

return PipeNames
