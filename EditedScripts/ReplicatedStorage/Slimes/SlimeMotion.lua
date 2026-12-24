local SlimeMotion = {}

function SlimeMotion.sample(slime, now)
	local from = slime:GetAttribute("From")
	local to = slime:GetAttribute("To")
	local start = slime:GetAttribute("HopStart")
	local duration = slime:GetAttribute("HopTime")
	local progress = math.clamp((now - start) / duration, 0, 1)
	local airborne = now >= start and progress < 1
	local lift = slime:GetAttribute("HopHeight") * 4 * progress * (1 - progress)
	return from:Lerp(to, progress) + Vector3.new(0, lift, 0), progress, airborne
end

return SlimeMotion
