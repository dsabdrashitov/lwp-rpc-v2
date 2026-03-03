# AI Context: lwp-rpc-v2 (Lua RPC over Named Pipes)

## Project Overview
A synchronous RPC library for Lua 5.4 on Windows using Named Pipes. Supports recursive calls (nested RPC while waiting for response) and automatic object proxying.

## Core Dependencies
- **Transport**: `lua_win_pipe_v_2_1` (Windows Named Pipes, synchronous, byte mode)
- **Serialization**: `lwp_serialization_v_2_4` (binary protocol with cyclic refs support)

## Architecture (3-layer)

### 1. Transport Layer
- `PipeConnection` - duck-typed Reader/Writer for serialization
  ```lua
  :read(n) -> string | nil, err
  :write(data) -> true | nil, err
  :flush() -> true | nil, err
  ```

### 2. Protocol Layer
- `Protocol` - message framing using codec
- Message types: `MSG_CALL(0)`, `MSG_RETURN(1)`, `MSG_ERROR(2)`
- Format: `[type] [payload...]` (all values go through codec)

### 3. Session Layer (Core)
- `Session` - manages recursive wait loop and object registry
- `execute_call` - sends call, waits, handles nested calls
- `process_incoming` - processes one message (for servers)
- Fatal errors mark session as dead (`alive = false`)

## Object Registry System
- **ID Space Partition**: Server uses even IDs (0,2,4...), client uses odd (1,3,5...)
- **ID 0** - reserved for root function on server side
- **Local objects**: strong references in registry
- **Remote proxies**: weak references (GC-friendly)
- **Auto-registration**: functions/threads/userdata automatically get IDs

## Public API (High-Level)

### PipeClient
```lua
local client = PipeClient:new("app_name")  -- -> \\.\pipe\app_name
local result = client:root_call("hello")   -- calls server's root function
client:close()
```

### PipeServer
```lua
local server = PipeServer:new("app_name", function(msg) 
    return "echo: " .. msg 
end)

-- Serve one client (blocking)
local ok, err = server:run()  -- returns after client disconnects

-- Or serve multiple clients sequentially
while true do
    local ok, err = server:run()
    if not ok then break end
end

server:close()
```

## Error Handling Strategy
- **Transport/Protocol errors** -> mark session dead, return/raise SerializationError
- **Remote errors** (MSG_ERROR) -> rethrow as local error
- **Client disconnect** (ERROR_BROKEN_PIPE=109) -> treated as normal exit in server:run()

## Key Design Decisions
1. **Recursive wait**: Incoming calls processed while waiting for response
2. **Single connection point**: PipeConnection unifies read/write/flush
3. **Session state**: `alive` flag prevents using dead connections
4. **Low-level/High-level split**: Server/Client for custom connections, PipeServer/PipeClient for named pipes

## Testing Patterns
```lua
-- Server test
local server = PipeServer:new("test", function(x) return x * 2 end)
local ok, err = server:run()

-- Client test  
local client = PipeClient:new("test")
assert(client:root_call(21) == 42)
client:close()
```
