local function loadRemoteModule(url)
	local code = game:HttpGet(url)
	local fn, err = loadstring(code)
	assert(fn, "Ошибка компиляции модуля: " .. tostring(err))
	return fn()
end

local BASE_URL = "https://raw.githubusercontent.com/MEzaxcc/MenuMeza2.0.lua/refs/heads/main"

local UI = loadRemoteModule(BASE_URL .. "/Menum.lua")
local Features = loadRemoteModule(BASE_URL .. "/knopki.lua")

local menu = UI.new({
	Title = "Meza Menu 2.0",
	ToggleKey = Enum.KeyCode.RightShift
})

menu:AddToggle("Speed Boost", false, function(state)
	Features.SetSpeed(state, 36)
end)

menu:AddToggle("High Jump", false, function(state)
	Features.SetJumpPower(state, 90)
end)

menu:AddButton("TP Up +50", function()
	local char = game:GetService("Players").LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		Features.TeleportTo(root.CFrame + Vector3.new(0, 50, 0))
	end
end)
