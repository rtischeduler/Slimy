-- Kill combos. Each kill restarts the window; the second kill doubles coins,
-- and every kill after that adds one more coin on top.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local pop = Instance.new("RemoteEvent")
pop.Name = "ComboPop"
pop.Parent = ReplicatedStorage

local WINDOW = 5

local ComboService = {}
local combos = {}
local last = nil

local function publish(player, combo)
	player:SetAttribute("Combo", if combo then combo.count else 0)
	player:SetAttribute("ComboEnds", if combo then combo.ends else 0)
	player:SetAttribute("ComboWindow", WINDOW)
end

-- returns how many coins this kill is worth
function ComboService.kill(player, coins, now, position)
	if not player then
		return coins
	end
	local combo = combos[player]
	if not combo or now > combo.ends then
		combo = { count = 0 }
		combos[player] = combo
	end
	combo.count += 1
	combo.ends = now + WINDOW
	publish(player, combo)
	local worth = if combo.count < 2 then coins else coins * 2 + combo.count - 2
	pop:FireClient(player, position, combo.count)
	return worth
end

function ComboService.step(now)
	local passed = if last then now - last else 0
	last = now
	for player, combo in combos do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if player:GetAttribute("Paused") then
			-- the window does not run while a menu is open
			combo.ends += passed
			publish(player, combo)
		end
		if now > combo.ends or not humanoid or humanoid.Health <= 0 then
			combos[player] = nil
			publish(player, nil)
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	combos[player] = nil
end)

return ComboService
