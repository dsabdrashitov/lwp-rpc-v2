local lwp_rpc = {}
local module_path = (...):match("(.-)[^%.]+$")

-- Core low-level classes
lwp_rpc.Session          = require(module_path .. "session")
lwp_rpc.Protocol         = require(module_path .. "protocol")
lwp_rpc.Registry         = require(module_path .. "registry")
lwp_rpc.RemoteObject     = require(module_path .. "remote_object")

-- Transport adapters
lwp_rpc.PipeConnection   = require(module_path .. "pipe_connection")
lwp_rpc.PipeNames        = require(module_path .. "pipe_names")

-- High-level client/server
lwp_rpc.Client           = require(module_path .. "client")
lwp_rpc.Server           = require(module_path .. "server")
lwp_rpc.PipeClient       = require(module_path .. "pipe_client")
lwp_rpc.PipeServer       = require(module_path .. "pipe_server")

return lwp_rpc
