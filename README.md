# lwp-rpc-v2 - Lua RPC over Windows Named Pipes

A synchronous RPC library for Lua 5.4 on Windows with support for recursive calls and automatic object proxying.

## Features

- **Fully synchronous** - simple and predictable execution flow
- **Recursive calls** - server can call client while processing a request
- **Transparent proxies** - remote objects behave like local ones
- **Automatic registration** - functions and objects automatically receive IDs
- **Cyclic reference serialization** - uses `lwp-serialization v2.4`
- **Reliable transport** - Windows Named Pipes via `lua-win-pipe v2.1`

## Dependencies

The library requires the following components (included in the distribution):
- `lua_win_pipe_v_2_2_lua54_win64` - transport layer
- `lwp_serialization_v_2_4` - serialization

## Installation

1. Copy the `lwp_rpc_v_2_1` folder and proxy file `lwp_rpc_v_2_1.lua` to your project directory
2. Ensure dependencies (`lua_win_pipe_v_2_2_lua54_win64` and `lwp_serialization_v_2_4`) are located nearby

## Quick Start

### Server (echo-server)

~~~lua
-- server.lua
package.path = "./?.lua;./?/init.lua;" .. package.path
local rpc = require("lwp_rpc_v_2_1")

local function handler(request)
    print("Server received:", request)
    return "Echo: " .. tostring(request)
end

local server = rpc.PipeServer:new("myapp", handler)
print("Waiting for client...")
server:run()  -- Blocks until client connects
server:close()
~~~

### Client

~~~lua
-- client.lua
package.path = "./?.lua;./?/init.lua;" .. package.path
local rpc = require("lwp_rpc_v_2_1")

local client = rpc.PipeClient:new("myapp")
local result = client:root_call("Hello, server!")
print("Server responded:", result)
client:close()
~~~

## API Documentation

### PipeServer Class

Create a server:
~~~lua
local server = rpc.PipeServer:new(pipe_name, root_function)
~~~

- `pipe_name` - base pipe name (e.g. `"myapp"` → `\\.\pipe\myapp`)
- `root_function` - function to be called when accessing ID 0

Methods:
- `:run()` - wait for client connection and serve until disconnection
- `:stop()` - stop current session
- `:close()` - close the pipe (server cannot be used after this)

### PipeClient Class

Create a client:
~~~lua
local client = rpc.PipeClient:new(pipe_name)
~~~

Methods:
- `:root_call(...)` - call the server's root function
- `:is_alive()` - check if connection is active
- `:close()` - close the connection

### Low-Level Classes

For advanced usage:
- `rpc.Server` / `rpc.Client` - for working with custom connections
- `rpc.Session` - RPC session management
- `rpc.Registry` - object registry with ID partitioning (even/odd)
- `rpc.Protocol` - message protocol
- `rpc.RemoteObject` - proxy for remote objects

## ID Model

- **ID 0** - always reserved for the server's root function
- **Even IDs (0,2,4...)** - used by server for local objects
- **Odd IDs (1,3,5...)** - used by client for local objects

Objects are automatically registered when passed through RPC.

## Error Handling

- Transport errors mark the session as dead (`:is_alive() == false`)
- Remote errors are propagated as local exceptions
- Client disconnection (`ERROR_BROKEN_PIPE`) is handled as normal termination in `server:run()`

## Examples

See the `tests/` directory for complete examples:
- `tests/test_server.lua` - test server with various response types
- `tests/test_client.lua` - test client verifying all features

## Building from Source

~~~bash
make all  # creates library in build/lib/
~~~

Build structure:
- `build/lib/lwp_rpc_v_2_1.lua` - proxy file
- `build/lib/lwp_rpc_v_2_1/` - library modules
- `build/lib/lib.zip` - distribution archive

## Development Note

This project is **AI-assisted**. The architecture and implementation were developed through a collaborative process between a human engineer and Artificial Intelligence.
