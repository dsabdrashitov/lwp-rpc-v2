local Protocol = {}

local lwps = require("lwp_serialization_v_2_4")

Protocol.__index = Protocol

-- Message Types (LWP RPC v2.4 Standard)
Protocol.MSG_CALL = 0
Protocol.MSG_RETURN = 1
Protocol.MSG_ERROR = 2

--- Creates a new Protocol instance.
-- @param codec The initialized lwp-serialization codec.
-- @param connection The PipeConnection instance (duck-typed Reader/Writer with flush).
function Protocol:new(codec, connection)
    local obj = setmetatable({}, self)
    obj.codec = codec
    obj.connection = connection
    return obj
end

--- Sends a remote procedure call.
-- Format: [MSG_CALL] [Target Object] [Arg Count] [Args...]
-- @param target The function or object being called.
-- @param ... Arguments for the call.
-- @return true on success, or nil, error_object on failure.
function Protocol:send_call(target, ...)
    local args = table.pack(...)
    local count = args.n

    local ok, err = self.codec:write(Protocol.MSG_CALL, self.connection)
    if not ok then return nil, err end

    ok, err = self.codec:write(target, self.connection)
    if not ok then return nil, err end

    ok, err = self.codec:write(count, self.connection)
    if not ok then return nil, err end

    for i = 1, count do
        ok, err = self.codec:write(args[i], self.connection)
        if not ok then return nil, err end
    end

    ok, err = self.connection:flush()
    if not ok then return nil, err end

    return true
end

--- Sends a successful return message.
-- Format: [MSG_RETURN] [Ret Count] [Values...]
-- @param ... Return values.
-- @return true on success, or nil, error_object on failure.
function Protocol:send_return(...)
    local results = table.pack(...)
    local count = results.n

    local ok, err = self.codec:write(Protocol.MSG_RETURN, self.connection)
    if not ok then return nil, err end

    ok, err = self.codec:write(count, self.connection)
    if not ok then return nil, err end

    for i = 1, count do
        ok, err = self.codec:write(results[i], self.connection)
        if not ok then return nil, err end
    end

    ok, err = self.connection:flush()
    if not ok then return nil, err end

    return true
end

--- Sends an error notification.
-- Format: [MSG_ERROR] [Error Object]
-- @param err_obj The error message or table.
-- @return true on success, or nil, error_object on failure.
function Protocol:send_error(err_obj)
    local ok, err = self.codec:write(Protocol.MSG_ERROR, self.connection)
    if not ok then return nil, err end

    ok, err = self.codec:write(err_obj, self.connection)
    if not ok then return nil, err end

    ok, err = self.connection:flush()
    if not ok then return nil, err end

    return true
end

--- Receives and decodes the next message from the stream.
-- @return msg_type, ...payload or nil, error_object.
function Protocol:receive()
    local msg_type, err = self.codec:read(self.connection)
    if msg_type == nil and err then return nil, err end

    if msg_type == Protocol.MSG_CALL then
        local target, t_err = self.codec:read(self.connection)
        if target == nil then return nil, t_err end

        local count, c_err = self.codec:read(self.connection)
        if count == nil then return nil, c_err end

        local args = {}
        for i = 1, count do
            local arg, a_err = self.codec:read(self.connection)
            if arg == nil and a_err then return nil, a_err end
            args[i] = arg
        end
        return Protocol.MSG_CALL, target, table.unpack(args, 1, count)

    elseif msg_type == Protocol.MSG_RETURN then
        local count, c_err = self.codec:read(self.connection)
        if count == nil then return nil, c_err end

        local results = {}
        for i = 1, count do
            local res, r_err = self.codec:read(self.connection)
            if res == nil and r_err then return nil, r_err end
            results[i] = res
        end
        return Protocol.MSG_RETURN, table.unpack(results, 1, count)

    elseif msg_type == Protocol.MSG_ERROR then
        local err_obj, e_err = self.codec:read(self.connection)
        if err_obj == nil and e_err then return nil, e_err end
        return Protocol.MSG_ERROR, err_obj

    else
        return nil, lwps.SerializationError(
            "Protocol Error: Unknown message type " .. tostring(msg_type),
            lwps.SerializationError.Type.PROTOCOL
        )
    end
end

return Protocol
