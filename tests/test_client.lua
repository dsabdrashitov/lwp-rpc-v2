-- Full test client for lwp-rpc-v2

-- Add build/lib to package.path for Lua modules
package.path = "./build/lib/?.lua;./build/lib/?/init.lua;" .. package.path

local rpc = require("lwp_rpc_v_2_0")

local function test(name, expected, actual)
    if expected == actual then
        print("[OK] " .. name)
    else
        print("[FAIL] " .. name .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
    end
end

local function test_deep(expected, actual)
    if type(expected) == "table" and type(actual) == "table" then
        local ok = true
        for k, v in pairs(expected) do
            if actual[k] ~= v then ok = false; break end
        end
        for k, v in pairs(actual) do
            if expected[k] ~= v then ok = false; break end
        end
        return ok
    end
    return expected == actual
end

print("[Client] Connecting to lwp_rpc_test...")
local client = rpc.PipeClient:new("lwp_rpc_test")
print("[Client] Connected. Running tests...")
print("----------------------------------------")

-- Test 1: Simple ping-pong
test("ping-pong", "pong", client:root_call("ping"))

-- Test 2: Echo
test("echo", "echo", client:root_call("echo"))

-- Test 3: String echo
test("string echo", "echo: hello server", client:root_call("hello server"))

-- Test 4: Number
test("number", "echo: 42", client:root_call(42))

-- Test 5: Table serialization
local test_table = { a = 1, b = "two", c = { nested = true } }
local result = client:root_call(test_table)

test_table.received = true

local ok = true
if result.a ~= test_table.a then ok = false end
if result.b ~= test_table.b then ok = false end
if result.c.nested ~= test_table.c.nested then ok = false end
if result.received ~= true then ok = false end

test("table serialization", true, ok)

if not ok then
    print("  Expected: a=1, b='two', c.nested=true, received=true")
    print("  Got:      a=" .. tostring(result.a) .. 
          ", b=" .. tostring(result.b) .. 
          ", c.nested=" .. tostring(result.c and result.c.nested) ..
          ", received=" .. tostring(result.received))
end

-- Test 6: Nested test ready
test("nested test ready", "nested_ready", client:root_call("nested_test"))

-- Test 7: Multiple sequential calls
for i = 1, 5 do
    test("sequential call " .. i, "echo: nested_iter_" .. i, 
         client:root_call("nested_iter_" .. i))
end

-- Test 8: Alive check
test("client alive", true, client:is_alive())

print("----------------------------------------")
print("[Client] Tests completed, closing...")
client:close()
print("[Client] Closed")
