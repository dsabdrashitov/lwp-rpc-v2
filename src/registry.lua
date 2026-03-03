local Registry = {}
local module_path = (...):match("(.-)[^%.]+$")

local RemoteObject = require(module_path .. "remote_object")

Registry.__index = Registry

--- Creates a new Registry with a defined ID space.
-- @param start The first ID to allocate (e.g., 0 for server, 1 for client).
-- @param step The increment between IDs (e.g., 2).
-- @param predefined A dictionary of { id = object } to be registered immediately.
function Registry:new(start, step, predefined)
    local obj = setmetatable({}, self)
    
    obj.step = step or 1
    obj.next_id = start or 0
    obj.shift = obj.next_id % obj.step
    
    obj.session = nil
    
    -- Strong storage for local exports
    obj.id_to_local = {}
    obj.local_to_id = {}
    
    -- Weak storage for remote proxies to allow GC
    obj.id_to_proxy = setmetatable({}, { __mode = "v" })
    
    -- Handle predefined dictionary
    if predefined then
        for id, item in pairs(predefined) do
            -- 1. Check if ID belongs to our partition
            if (id % obj.step) ~= obj.shift then
                error(string.format("Registry Error: ID %d does not match step/shift partition", id))
            end
            
            -- 2. Store mapping
            obj.id_to_local[id] = item
            obj.local_to_id[item] = id
            
            -- 3. Shift next_id to avoid collisions
            if id >= obj.next_id then
                obj.next_id = id + obj.step
            end
        end
    end
    
    return obj
end

--- Associates a session with this registry. 
-- Required for proxy creation.
function Registry:set_session(session)
    self.session = session
end

--- Standard API: Object -> ID.
-- Returns existing ID, or registers non-serializable types automatically.
function Registry:get_id(obj)
    local id = self.local_to_id[obj]
    if id then return id end
    
    -- If it's already a proxy from the other end, return its original ID
    local mt = getmetatable(obj)
    if mt == RemoteObject then
        assert(obj.__session == self.session, "Remote object belongs to another session")
        return obj.__id
    end
    
    -- Auto-register complex types
    local t = type(obj)
    if t == "function" or t == "thread" or t == "userdata" then
        return self:register(obj)
    end
    
    return nil
end

--- Standard API: ID -> Object.
-- Returns a local object if ID belongs to our partition, 
-- or creates/returns a RemoteObject proxy.
function Registry:get_obj(id)
    if (id % self.step) == self.shift then
        return self.id_to_local[id]
    else
        local proxy = self.id_to_proxy[id]
        if not proxy then
            assert(self.session, "Registry Error: Attempt to resolve remote ID without an active session")
            proxy = RemoteObject:new(id, self.session)
            self.id_to_proxy[id] = proxy
        end
        return proxy
    end
end

--- Allocates a new ID for a local object.
function Registry:register(obj)
    local existing_id = self.local_to_id[obj]
    if existing_id then return existing_id end
    
    local id = self.next_id
    self.next_id = self.next_id + self.step
    self.id_to_local[id] = obj
    self.local_to_id[obj] = id
    return id
end

--- Removes a local object from the registry.
-- Remote proxies for this object will become invalid.
-- @param obj The object to unregister.
function Registry:unregister(obj)
    local id = self.local_to_id[obj]
    if id ~= nil then
        self.id_to_local[id] = nil
        self.local_to_id[obj] = nil
        return true
    end
    return false
end

return Registry
