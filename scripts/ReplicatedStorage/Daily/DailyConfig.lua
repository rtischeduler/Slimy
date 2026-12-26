local STREAK = { 50, 75, 100, 150, 200, 300, 500 }

local ROTATING = {
	{ kind = "coins", text = "Collect 100 coins", target = 100, reward = 100 },
	{ kind = "abilities", text = "Use 10 abilities", target = 10, reward = 100 },
	{ kind = "combo", text = "Reach an x10 combo", target = 10, reward = 125 },
}

local DailyConfig = {
	Day = 86400,
	Cycle = #STREAK,
}

function DailyConfig.today(now)
	return math.floor(now / DailyConfig.Day)
end

function DailyConfig.position(streak)
	return (math.max(streak, 1) - 1) % #STREAK + 1
end

function DailyConfig.reward(position)
	return STREAK[position]
end

function DailyConfig.quests(day)
	return {
		{ kind = "kills", text = "Slay 50 slimes", target = 50, reward = 100 },
		{ kind = "bosses", text = "Beat a boss", target = 1, reward = 150 },
		ROTATING[day % #ROTATING + 1],
	}
end

return DailyConfig
