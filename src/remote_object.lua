local RemoteObject = {}

RemoteObject.__index = RemoteObject

--- Creates a new RemoteObject proxy.
-- @param id The remote ID of the object.
-- @param session Session for handling the RPC call.
function RemoteObject:new(id, session)
    local obj = setmetatable({}, self)
    obj.__id = id
    obj.__session = session
    return obj
end

--- The magic behind making the object callable.
-- When the user does `proxy(a, b)`, this method is triggered.
function RemoteObject:__call(...)
    return self.__session:execute_call(self, ...)
end

return RemoteObject
