local Client = {}
local module_path = (...):match("(.-)[^%.]+$")

local Session = require(module_path .. "session")
local Registry = require(module_path .. "registry")

Client.__index = Client

--- Creates a new low-level RPC client.
-- @param connection Duck-typed Reader/Writer (e.g., PipeConnection)
function Client:new(connection)
    local obj = setmetatable({}, self)
    
    -- Create registry for client side (start=1, step=2)
    local registry = Registry:new(1, 2)
    
    -- Create session
    obj.session = Session:new(connection, registry)
    
    return obj
end

--- Calls the root function on the server (ID 0).
-- @param ... Arguments to pass
-- @return ... Results from the remote call
-- @error Raises error on transport, protocol, or remote execution failure
function Client:root_call(...)
    local root = self.session.registry:get_obj(0)
    return root(...)
end

--- Checks if the client session is still alive.
-- @return boolean
function Client:is_alive()
    return self.session.alive
end

return Client
