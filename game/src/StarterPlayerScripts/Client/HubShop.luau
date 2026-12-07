--!strict
-- The Robux shop stall on the hub (Rayyan: "add a micro transaction robux shop in there"): its
-- prompt opens the store, and a warm pulsing light on its sign picks it out from across the plaza.
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local StoreUI = require(ReplicatedStorage.Kit.StoreUI)

local HubShop = {}

function HubShop.start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "ShopPrompt" then
			StoreUI.open()
		end
	end)
	-- a gentle glow over the stall so it's spotted from the fountain
	task.spawn(function()
		local world = workspace:WaitForChild("World", 30)
		local hub = world and world:WaitForChild("Hub", 30)
		local shop = hub and hub:WaitForChild("RobuxShop", 30)
		local sign = shop and shop:WaitForChild("Sign", 30) :: BasePart?
		if not sign then
			return
		end
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex("#FFD23F")
		light.Range = 16
		light.Brightness = 1.2
		light.Parent = sign
		local t0 = os.clock()
		RunService.Heartbeat:Connect(function()
			light.Brightness = 1 + 0.4 * math.sin((os.clock() - t0) * 2.5)
		end)
	end)
end

return HubShop
