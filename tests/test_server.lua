-- Full test server for lwp-rpc-v2

-- Add build/lib to package.path for Lua modules
package.path = "./build/lib/?.lua;./build/lib/?/init.lua;" .. package.path

local rpc = require("lwp_rpc_v_2_0")

-- Test root function with various handlers
local function root_handler(msg)
    print("[Server] Received:", msg)
    
    if msg == "ping" then
        return "pong"
    elseif msg == "echo" then
        return msg
    elseif type(msg) == "table" then
        -- Test table serialization
        msg.received = true
        return msg
    elseif msg == "nested_test" then
        return "nested_ready"
    else
        return "echo: " .. tostring(msg)
    end
end

local server = rpc.PipeServer:new("lwp_rpc_test", root_handler)
print("[Server] Created. Waiting for client...")

while true do
    local ok, err = server:run()
    if not ok then
        print("[Server] Error:", err)
        break
    end
    print("[Server] Client disconnected, waiting for next...")
end

server:close()
print("[Server] Shutdown")
