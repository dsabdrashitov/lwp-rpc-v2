local PipeServer = {}
local module_path = (...):match("(.-)[^%.]+$")

local Server = require(module_path .. "server")
local PipeConnection = require(module_path .. "pipe_connection")
local PipeNames = require(module_path .. "pipe_names")
local lwps = require("lwp_serialization_v_2_4")
local lwp = require("lua_win_pipe_v_2_1_lua54_win64")

PipeServer.__index = PipeServer

--- Creates a new high-level pipe server.
-- @param pipe_name Base name of the pipe (e.g., "myapp" -> "\\\\.\\pipe\\myapp")
-- @param root_function The function exported as ID 0
function PipeServer:new(pipe_name, root_function)
    local obj = setmetatable({}, self)
    
    -- Build full pipe path using PipeNames
    local full_path = PipeNames.path(pipe_name)
    
    -- Create server pipe (message_mode = false by default)
    local pipe, err = lwp.server_pipe(full_path)
    if not pipe then
        error(lwps.SerializationError(
            "Failed to create server pipe",
            lwps.SerializationError.Type.TRANSPORT,
            err
        ))
    end
    obj.pipe = pipe
    obj.root_function = root_function
    obj.running = false
    
    return obj
end

--- Runs one client session (blocking).
-- Waits for a client, processes messages until client disconnects or error occurs.
-- After returning, the pipe is disconnected and ready for next run() call.
-- @return true on success, false, err on fatal error
function PipeServer:run()
    -- Check if pipe is still valid
    if not self.pipe then
        return false, lwps.SerializationError(
            "Server pipe is closed",
            lwps.SerializationError.Type.TRANSPORT
        )
    end
    
    -- Check if already in a run loop
    if self.running then
        return false, lwps.SerializationError(
            "Server is already running a client session",
            lwps.SerializationError.Type.PROTOCOL
        )
    end
    
    self.running = true
    
    -- Wait for client
    local ok, err = self.pipe:connect()
    if not ok then
        self.running = false
        return false, lwps.SerializationError(
            "Failed to accept client",
            lwps.SerializationError.Type.TRANSPORT,
            err
        )
    end
    
    -- Create connection and server for this client
    local connection = PipeConnection:new(self.pipe)
    local current_server = Server:new(connection, self.root_function)
    
    -- Process messages for this client
    while self.running and current_server:is_alive() do
        ok, err = current_server:process_incoming()
        if not ok then
            -- Convert error to string (uses __tostring recursively)
            local err_str = tostring(err)
            
            -- Check for normal client disconnect (ERROR_BROKEN_PIPE = 109)
            if err_str:find("%[109%]", 1, true) then
                -- Normal client disconnect, exit gracefully
                break
            end
            
            -- Fatal error for this client session
            self.pipe:disconnect()
            self.running = false
            return false, err
        end
    end
    
    -- Clean up after client
    self.pipe:disconnect()
    self.running = false
    
    return true
end

--- Gracefully stops the current client session.
-- The server will finish current message and exit run() loop.
function PipeServer:stop()
    self.running = false
end

--- Explicitly closes the underlying pipe permanently.
-- After close, the server cannot be used again.
function PipeServer:close()
    if self.pipe then
        self.pipe:close()
        self.pipe = nil
    end
end

return PipeServer
