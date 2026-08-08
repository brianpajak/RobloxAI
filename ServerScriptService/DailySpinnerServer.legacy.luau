local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local remoteName = "DailySpinnerFunction"
local dataStoreName = "DailySpinnerStore"
local dailyMessages = {
    "Today is a fresh chance to shine brightly.",
    "You are capable of more than you know.",
    "A small step forward today is still progress.",
    "Kindness from you can change someone\'s whole day."
}

local function makeRemote()
    local remote = ReplicatedStorage:FindFirstChild(remoteName)
    if not remote then
        remote = Instance.new("RemoteFunction")
        remote.Name = remoteName
        remote.Parent = ReplicatedStorage
    end
    return remote
end

local function utcDayString()
    local now = os.date("!*t")
    return string.format("%04d-%02d-%02d", now.year, now.month, now.day)
end

local function playerKey(player)
    return string.format("DailySpinner_%d", player.UserId)
end

local function getStoredData(player)
    local key = playerKey(player)
    local ok, data = pcall(function()
        return DataStoreService:GetDataStore(dataStoreName):GetAsync(key)
    end)
    if ok and type(data) == "table" then
        return data
    end
    return nil
end

local function savePlayerData(player, payload)
    local key = playerKey(player)
    local success, err = pcall(function()
        DataStoreService:GetDataStore(dataStoreName):SetAsync(key, payload)
    end)
    if not success then
        warn("DailySpinner: failed to persist player data:", err)
    end
end

local function getStatus(player)
    local today = utcDayString()
    local stored = getStoredData(player)
    if stored and stored.LastSpinDay == today then
        return true, stored.Message
    end
    local fallbackDay = player:GetAttribute("DailySpinnerLastSpinDay")
    local fallbackMessage = player:GetAttribute("DailySpinnerMessage")
    if fallbackDay == today and fallbackMessage then
        return true, fallbackMessage
    end
    return false, nil
end

local function spinMessage(player)
    local alreadySpun, previous = getStatus(player)
    if alreadySpun then
        return true, previous
    end

    local choice = dailyMessages[math.random(1, #dailyMessages)]
    local payload = {
        LastSpinDay = utcDayString(),
        Message = choice
    }
    savePlayerData(player, payload)
    player:SetAttribute("DailySpinnerLastSpinDay", payload.LastSpinDay)
    player:SetAttribute("DailySpinnerMessage", payload.Message)
    return false, choice
end

local remote = makeRemote()
remote.OnServerInvoke = function(player, command)
    if command == "CheckStatus" then
        local alreadySpun, message = getStatus(player)
        return {alreadySpun = alreadySpun, message = message}
    elseif command == "Spin" then
        local alreadySpun, message = spinMessage(player)
        return {alreadySpun = alreadySpun, message = message}
    end
    return {error = "Unknown DailySpinner command."}
end

Players.PlayerAdded:Connect(function(player)
    player:SetAttribute("DailySpinnerLastSpinDay", nil)
    player:SetAttribute("DailySpinnerMessage", nil)
end)
