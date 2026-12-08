--!strict
-- The Robux shop on the hub (Rayyan: "add a micro transaction robux shop in there", "a proper shop
-- looking thing"): its prompt opens the store, a warm pulsing light on its sign and the gold coin
-- spinning on its roof pick it out from across the plaza.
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
	-- a gentle glow over the shop so it's spotted from the fountain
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
		local coin = shop:FindFirstChild("RoofCoin") :: BasePart?
		local face = shop:FindFirstChild("RoofCoinFace") :: BasePart?
		local home = coin and coin.CFrame
		local t0 = os.clock()
		RunService.Heartbeat:Connect(function()
			local t = os.clock() - t0
			light.Brightness = 1 + 0.4 * math.sin(t * 2.5)
			if coin and face and home then
				local cf = CFrame.new(home.Position + Vector3.new(0, 0.3 * math.sin(t * 1.6), 0)) * CFrame.Angles(0, t * 1.4, 0) * home.Rotation
				coin.CFrame = cf
				face.CFrame = cf
			end
		end)
	end)
end

return HubShop
