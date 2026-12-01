local Players = game:GetService("Players")

local player = Players.LocalPlayer
local Features = {}

local function getHumanoid()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function getRootPart()
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

function Features.SetSpeed(enabled, speedValue)
	local hum = getHumanoid()
	if hum then
		hum.WalkSpeed = enabled and (speedValue or 32) or 16
	end
end

function Features.SetJumpPower(enabled, jumpValue)
	local hum = getHumanoid()
	if hum then
		hum.UseJumpPower = true
		hum.JumpPower = enabled and (jumpValue or 85) or 50
	end
end

function Features.TeleportTo(cframe)
	local root = getRootPart()
	if root then
		root.CFrame = cframe
	end
end

return Features
