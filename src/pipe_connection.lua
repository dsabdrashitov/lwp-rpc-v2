local PipeConnection = {}

PipeConnection.__index = PipeConnection

function PipeConnection:new(pipe)
    local obj = setmetatable({}, self)
    obj.pipe = pipe
    return obj
end

--- Reads N bytes from the pipe.
-- @param n Number of bytes to read.
-- @return string data or nil, err_msg.
function PipeConnection:read(n)
    return self.pipe:read_exactly(n)
end

--- Writes data to the pipe.
-- @param data String data to write.
-- @return boolean success, err_msg if failed.
function PipeConnection:write(data)
    return self.pipe:write_all(data)
end

function PipeConnection:flush()
    return self.pipe:flush()
end

return PipeConnection
