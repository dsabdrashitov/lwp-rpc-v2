-- Simple client example

-- Add build/lib to package.path to find our library
package.path = "./build/lib/?.lua;" .. package.path

local rpc = require("lwp_rpc_v_2_1")

-- Connect to server
local client = rpc.PipeClient:new("myapp")
print("Client connected")

-- Make a call
local result = client:root_call("Hello, server!")
print("Server responded:", result)

client:close()
print("Client closed")
