local Server = {}
local module_path = (...):match("(.-)[^%.]+$")

local Session = require(module_path .. "session")
local Registry = require(module_path .. "registry")

Server.__index = Server

--- Creates a new low-level RPC server.
-- @param connection Duck-typed Reader/Writer (e.g., PipeConnection)
-- @param root_function The function exported as ID 0 (will be called for remote root calls)
function Server:new(connection, root_function)
    local obj = setmetatable({}, self)
    
    -- Create registry for server side (start=0, step=2) with root function predefined at ID 0
    local registry = Registry:new(0, 2, { [0] = root_function })
    
    -- Create session
    obj.session = Session:new(connection, registry)
    
    return obj
end

--- Processes a single incoming message.
-- Should be called in a loop by the user.
-- @return true on success, nil, error on fatal error
function Server:process_incoming()
    return self.session:process_incoming()
end

--- Checks if the server session is still alive.
-- @return boolean
function Server:is_alive()
    return self.session.alive
end

return Server
