local HttpService = game:GetService("HttpService")
local Request = syn and syn.request or request or http_request

local script_id = ""

local function wrap(value)
    return value % 4294967296
end

local function bitXor(a, b)
    local result, i = 0, 1
    while a > 0 or b > 0 do
        local ra, rb = a % 2, b % 2
        if ra ~= rb then
            result = result + i
        end
        a, b, i = math.floor(a / 2), math.floor(b / 2), i * 2
    end
    return result
end

local function lShift(value, shift)
    return wrap(value * 2^shift)
end

local function rShift(value, shift)
    return math.floor(value / 2^shift) % 4294967296
end

local function hash(input)
    local p = { [1] = 0x5ad69b68, [2] = 0x03b7222a, [3] = 0x2d074df6, [4] = 0xcb4fff2d }
    local q = { [1] = 0x01c3, [2] = 0xa408, [3] = 0x964d, [4] = 0x4320 }
    local len = #input
    local s = 1
    while s <= len do
        local t = 0
        for u = 0, 3 do
            local v = s - 1 + u
            if v < len then
                t = t + input:byte(v + 1) * 2^(8 * u)
            end
        end
        t = wrap(t)
        for x = 1, 4 do
            local y = bitXor(p[x], t)
            local z = p[x % 4 + 1]
            y = bitXor(y, z)
            y = wrap(lShift(y, 5) + rShift(y, 2) + q[x])
            local A = (x - 1) * 5 % 32
            local B = rShift(t, A)
            y = bitXor(y, B)
            y = wrap(y)
            local C = p[(x + 1) % 4 + 1]
            y = wrap(y + C)
            p[x] = wrap(y)
        end
        s = s + 4
    end
    for x = 1, 4 do
        local y = p[x]
        local D = p[x % 4 + 1]
        local E = p[(x + 2) % 4 + 1]
        y = wrap(y + D)
        y = bitXor(y, E)
        local A = x * 7 % 32
        y = wrap(lShift(y, A) + rShift(y, 32 - A))
        p[x] = y
    end
    local F = {}
    for x = 1, 4 do
        F[x] = string.format("%08X", p[x])
    end
    return table.concat(F)
end

local function checkKey(key)
    local timestamp = os.time()
    key = tostring(key)
    script_id = tostring(script_id)
    
    local sync = Request({
        Method = "GET",
        Url = "https://sdkapi-public.luarmor.net/sync"
    })
    local data = HttpService:JSONDecode(sync.Body)
    local nodes = data.nodes
    local node = nodes[math.random(1, #nodes)]
    local endpoint = node .. "check_key?key=" .. key .. "&script_id=" .. script_id
    
    local adjustedTime = data.st - timestamp + timestamp
    
    local response = Request({
        Method = "GET",
        Url = endpoint,
        Headers = {
            ["clienttime"] = tostring(adjustedTime),
            ["catcat128"] = hash(key .. "_cfver1.0_" .. script_id .. "_time_" .. adjustedTime)
        }
    })
    return HttpService:JSONDecode(response.Body)
end

local function initCache()
    script_id = tostring(script_id)
    if not script_id:match("^[a-f0-9]{32}$") then
        return
    end
    pcall(writefile, script_id .. "-cache.lua", "recache is required")
    wait(0.1)
    pcall(delfile, script_id .. "-cache.lua")
end

local function loadLoader()
    loadstring(game:HttpGet("https://api.luarmor.net/files/v3/loaders/" .. tostring(script_id) .. ".lua"))()
end

return setmetatable({}, {
    __index = function(self, key)
        local hashed = hash(key)
        if hashed == "30F75B193B948B4E965146365A85CBCC" then
            return checkKey
        elseif hashed == "2BCEA36EB24E250BBAB188C73A74DF10" then
            return initCache
        elseif hashed == "75624F56542822D214B1FE25E8798CC6" then
            return loadLoader
        end
        return nil
    end,
    __newindex = function(self, key, value)
        if key == "script_id" then
            script_id = value
        end
    end
})
