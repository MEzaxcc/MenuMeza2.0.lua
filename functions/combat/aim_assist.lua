local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
local initialized = false

local AimConfig = {
	TargetPart = "Head", -- "Head" или "Body"
}

local function getAimPart(character)
	if not character then return nil end
	if AimConfig.TargetPart == "Head" then
		return character:FindFirstChild("Head")
			or character:FindFirstChild("HumanoidRootPart")
	end
	return character:FindFirstChild("HumanoidRootPart")
		or character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("Torso")
end

local function isVisible(camera, targetPart, targetCharacter, wallCheck)
	if not wallCheck then
		return true
	end

	local origin = camera.CFrame.Position
	local direction = targetPart.Position - origin

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { targetCharacter }
	if localPlayer.Character then
		table.insert(ignore, localPlayer.Character)
	end
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = true

	local hit = Workspace:Raycast(origin, direction, params)
	return hit == nil
end

local function findBestTarget(camera, fov, wallCheck)
	local viewport = camera.ViewportSize
	local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)

	local bestPart = nil
	local bestDist = fov

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer and plr.Character then
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local part = getAimPart(plr.Character)

			if hum and hum.Health > 0 and part then
				local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
				if onScreen and screenPos.Z > 0 then
					local dist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
					if dist <= bestDist and isVisible(camera, part, plr.Character, wallCheck) then
						bestDist = dist
						bestPart = part
					end
				end
			end
		end
	end

	return bestPart
end

local function ensureLoop(ctx)
	if initialized then return end
	initialized = true

	RunService.RenderStepped:Connect(function(dt)
		local vals = ctx and ctx.Values
		if not vals or not vals["aim_enabled"] then
			return
		end

		local camera = Workspace.CurrentCamera
		if not camera then return end

		local fov = tonumber(vals["aim_fov"]) or 120
		local speed = tonumber(vals["aim_speed"]) or 12
		local wallCheck = vals["aim_wall_check"] ~= false

		local targetPart = findBestTarget(camera, fov, wallCheck)
		if not targetPart then return end

		local currentCF = camera.CFrame
		local targetCF = CFrame.lookAt(currentCF.Position, targetPart.Position)
		local alpha = math.clamp(speed * dt, 0, 1)

		camera.CFrame = currentCF:Lerp(targetCF, alpha)
	end)
end

return function(payload, ctx)
	ensureLoop(ctx)

	if type(payload) == "table" and payload.action then
		if string.find(payload.action, "Head", 1, true) then
			AimConfig.TargetPart = "Head"
		elseif string.find(payload.action, "Body", 1, true) then
			AimConfig.TargetPart = "Body"
		end
	end
end
