-- Simple echo server example

-- Add build/lib to package.path to find our library
package.path = "./build/lib/?.lua;" .. package.path

local rpc = require("lwp_rpc_v_2_1")

-- Root function that handles all calls
local function echo_handler(request)
    print("Server received:", request)
    return "Echo: " .. tostring(request)
end

-- Create server
local server = rpc.PipeServer:new("myapp", echo_handler)
print("Server started. Waiting for client...")

-- Handle one client
local ok, err = server:run()
if not ok then
    print("Server error:", err)
end

server:close()
print("Server closed")
