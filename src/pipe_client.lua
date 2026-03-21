local PipeClient = {}
local module_path = (...):match("(.-)[^%.]+$")

local Client = require(module_path .. "client")
local PipeConnection = require(module_path .. "pipe_connection")
local PipeNames = require(module_path .. "pipe_names")
local lwp = require("lua_win_pipe_v_2_2_lua54_win64")

PipeClient.__index = PipeClient

--- Creates a new high-level pipe client.
-- @param pipe_name Base name of the pipe (e.g., "myapp")
function PipeClient:new(pipe_name)
    local obj = setmetatable({}, self)
    
    -- Build full pipe path using PipeNames
    local full_path = PipeNames.path(pipe_name)
    
    -- Store pipe separately for explicit close
    obj.pipe = lwp.client_pipe(full_path, "rw")
    local connection = PipeConnection:new(obj.pipe)
    
    -- Create low-level client
    obj.client = Client:new(connection)
    
    return obj
end

--- Calls the root function on the server (ID 0).
-- @param ... Arguments to pass
-- @return ... Results from the remote call
-- @error Raises error on transport or remote execution failure
function PipeClient:root_call(...)
    return self.client:root_call(...)
end

--- Checks if the client is still alive.
-- @return boolean
function PipeClient:is_alive()
    return self.client:is_alive()
end

--- Explicitly closes the underlying pipe.
-- Any further calls will fail.
function PipeClient:close()
    if self.pipe then
        self.pipe:close()
        self.pipe = nil
    end
end

return PipeClient
