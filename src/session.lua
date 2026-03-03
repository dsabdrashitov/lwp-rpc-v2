local Session = {}
local module_path = (...):match("(.-)[^%.]+$")

local Protocol = require(module_path .. "protocol")
local lwps = require("lwp_serialization_v_2_4")

Session.__index = Session

--- Creates a new RPC session.
-- @param connection The PipeConnection instance.
-- @param registry The Registry instance (must not be attached to another session).
function Session:new(connection, registry)
    local obj = setmetatable({}, self)
    
    -- Validate registry hasn't been claimed by another session
    assert(registry.session == nil, "Registry already belongs to another session")
    obj.registry = registry
    obj.registry:set_session(obj)
    
    -- Initialize Codec & Protocol
    local codec = lwps.Codec:new(obj.registry)
    obj.protocol = Protocol:new(codec, connection)
    
    obj.alive = true  -- Единый флаг состояния
    
    return obj
end

--- Internal helper to execute a local call from a received message table.
-- @param res The packed table from protocol:receive() where [2] is target and [3...] are args.
-- @return true on success, or nil, err on transport failure.
-- @note Caller must set self.alive = false if this returns an error.
function Session:_dispatch_call(res)
    -- pcall(target, arg1, arg2...) 
    -- table.unpack(res, 2, res.n) gives exactly: target, args...
    local results = table.pack(pcall(table.unpack(res, 2, res.n)))
    local ok = results[1]
    
    if ok then
        -- Success: return values start from index 2 of 'results'
        return self.protocol:send_return(table.unpack(results, 2, results.n))
    else
        -- Failure: error object is at index 2 of 'results'
        return self.protocol:send_error(results[2])
    end
end

--- Processes a single incoming message in an idle state.
function Session:process_incoming()
    -- Fast failure if session is dead
    if not self.alive then
        return nil, lwps.SerializationError(
            "Session is dead",
            lwps.SerializationError.Type.PROTOCOL
        )
    end

    local res = table.pack(self.protocol:receive())
    local msg_type = res[1]
    
    if msg_type == nil then
        self.alive = false
        return nil, res[2] -- Transport/Protocol error
    end

    if msg_type == Protocol.MSG_CALL then
        local ok, err = self:_dispatch_call(res)
        if not ok then
            self.alive = false  -- Dispatch failure is fatal for server too
        end
        return ok, err
    else
        self.alive = false
        return nil, lwps.SerializationError(
            "Protocol Error: Unexpected message type " .. tostring(msg_type) .. " in empty stack state",
            lwps.SerializationError.Type.PROTOCOL
        )
    end
end

--- Executes a remote call and waits for the result, handling nested calls.
-- @param target The remote object/function to call.
-- @param ... Arguments for the call.
-- @return Multiple return values from the remote call.
-- @error Raises an error on transport, protocol, or remote execution failure.
function Session:execute_call(target, ...)
    -- Fast failure if session is dead
    if not self.alive then
        error(lwps.SerializationError(
            "Session is dead",
            lwps.SerializationError.Type.PROTOCOL
        ))
    end

    local ok, err = self.protocol:send_call(target, ...)
    if not ok then
        self.alive = false  -- Mark as dead on transport error
        error(err)
    end

    -- 2. Wait loop (recursive handler)
    while true do
        local res = table.pack(self.protocol:receive())
        local msg_type = res[1]

        if msg_type == nil then
            self.alive = false  -- Mark as dead on receive error
            error(res[2])
        end

        if msg_type == Protocol.MSG_RETURN then
            -- Success: unpack return values (skip msg_type at index 1)
            return table.unpack(res, 2, res.n)

        elseif msg_type == Protocol.MSG_ERROR then
            -- Remote errors don't kill the session
            -- Only transport/protocol errors are fatal
            -- Remote error -> rethrow as local exception
            error(res[2])

        elseif msg_type == Protocol.MSG_CALL then
            -- Nested incoming call: process it and continue waiting
            local ok_nested, err_nested = self:_dispatch_call(res)
            if not ok_nested then
                self.alive = false  -- Failed to process nested call -> fatal
                error(err_nested)
            end
            -- Continue loop waiting for original RETURN/ERROR

        else
            self.alive = false  -- Protocol error -> fatal
            error(lwps.SerializationError(
                "Protocol Error: Unknown message type " .. tostring(msg_type),
                lwps.SerializationError.Type.PROTOCOL
            ))
        end
    end
end

return Session
