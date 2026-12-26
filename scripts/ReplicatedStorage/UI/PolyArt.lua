local PolyArt = {}

local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local BLACK = rgb(0, 0, 0)

PolyArt.Font = "rbxasset://fonts/families/FredokaOne.json"
PolyArt.Ink = rgb(44, 38, 62)

function PolyArt.canvas(width, height)
	return { width = width, height = height, pixels = buffer.create(width * height * 4) }
end

local function inside(points, x, y)
	local result = false
	local j = #points
	for i = 1, #points do
		local a, b = points[i], points[j]
		if (a[2] > y) ~= (b[2] > y) and x < (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2]) + a[1] then
			result = not result
		end
		j = i
	end
	return result
end

function PolyArt.fill(canvas, points, color, clip)
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	for _, p in points do
		minX, minY = math.min(minX, p[1]), math.min(minY, p[2])
		maxX, maxY = math.max(maxX, p[1]), math.max(maxY, p[2])
	end
	local r, g, b = color.R * 255, color.G * 255, color.B * 255
	local pixels = canvas.pixels

	for y = math.max(math.floor(minY), 0), math.min(math.ceil(maxY), canvas.height) - 1 do
		for x = math.max(math.floor(minX), 0), math.min(math.ceil(maxX), canvas.width) - 1 do
			local hits = 0
			for sx = 0, 1 do
				for sy = 0, 1 do
					local px, py = x + 0.25 + sx * 0.5, y + 0.25 + sy * 0.5
					if inside(points, px, py) and (not clip or inside(clip, px, py)) then
						hits += 1
					end
				end
			end
			if hits > 0 then
				local offset = (y * canvas.width + x) * 4
				local alpha = hits / 4
				local under = buffer.readu8(pixels, offset + 3) / 255 * (1 - alpha)
				local total = alpha + under
				buffer.writeu8(pixels, offset, math.floor((r * alpha + buffer.readu8(pixels, offset) * under) / total + 0.5))
				buffer.writeu8(pixels, offset + 1, math.floor((g * alpha + buffer.readu8(pixels, offset + 1) * under) / total + 0.5))
				buffer.writeu8(pixels, offset + 2, math.floor((b * alpha + buffer.readu8(pixels, offset + 2) * under) / total + 0.5))
				buffer.writeu8(pixels, offset + 3, math.floor(total * 255 + 0.5))
			end
		end
	end
end

local function octagon(left, top, right, bottom, cut)
	return {
		{ left + cut, top }, { right - cut, top }, { right, top + cut }, { right, bottom - cut },
		{ right - cut, bottom }, { left + cut, bottom }, { left, bottom - cut }, { left, top + cut },
	}
end

local function facets(canvas, clip, color, cell, seed, pause)
	local rng = Random.new(seed)
	local columns = math.ceil(canvas.width / cell)
	local rows = math.ceil(canvas.height / cell)
	local grid = {}
	for row = 0, rows do
		grid[row] = {}
		for column = 0, columns do
			local x = column * canvas.width / columns
			local y = row * canvas.height / rows
			if column > 0 and column < columns then
				x += rng:NextNumber(-0.3, 0.3) * cell
			end
			if row > 0 and row < rows then
				y += rng:NextNumber(-0.3, 0.3) * cell
			end
			grid[row][column] = { x, y }
		end
	end

	local function shade(row)
		local light = 0.08 - row / rows * 0.14 + rng:NextNumber(-0.04, 0.04)
		return if light > 0 then color:Lerp(WHITE, light) else color:Lerp(BLACK, -light)
	end

	for row = 0, rows - 1 do
		for column = 0, columns - 1 do
			local a, b, c, d = grid[row][column], grid[row][column + 1], grid[row + 1][column + 1], grid[row + 1][column]
			PolyArt.fill(canvas, { a, b, c }, shade(row), clip)
			PolyArt.fill(canvas, { a, c, d }, shade(row), clip)
			if pause then
				pause()
			end
		end
	end
end

function PolyArt.panel(width, height, color, cut, seed, border)
	local canvas = PolyArt.canvas(width, height)
	border = border or 4
	PolyArt.fill(canvas, octagon(0, 0, width, height, cut), PolyArt.Ink)
	local inner = octagon(border, border, width - border, height - border, cut - border * 0.5)
	PolyArt.fill(canvas, inner, color)
	facets(canvas, inner, color, math.max(math.min(width, height) / 3, 28), seed)
	return canvas
end

function PolyArt.ribbon(width, height, color, seed, pause)
	local canvas = PolyArt.canvas(width, height)
	local notch = height * 0.4
	local function shape(inset)
		return {
			{ inset, inset }, { width - inset, inset }, { width - notch - inset * 0.5, height / 2 },
			{ width - inset, height - inset }, { inset, height - inset }, { notch + inset * 0.5, height / 2 },
		}
	end
	PolyArt.fill(canvas, shape(0), PolyArt.Ink)
	local inner = shape(5)
	PolyArt.fill(canvas, inner, color)
	facets(canvas, inner, color, height * 0.55, seed, pause)
	return canvas
end

local function ngon(x, y, radius, sides, turn)
	local points = {}
	for k = 0, sides - 1 do
		local angle = (turn or 0) + k / sides * math.pi * 2
		table.insert(points, { x + math.cos(angle) * radius, y + math.sin(angle) * radius })
	end
	return points
end

local function stroke(x1, y1, x2, y2, width)
	local dx, dy = x2 - x1, y2 - y1
	local length = math.sqrt(dx * dx + dy * dy)
	local nx, ny = -dy / length * width / 2, dx / length * width / 2
	return { { x1 + nx, y1 + ny }, { x2 + nx, y2 + ny }, { x2 - nx, y2 - ny }, { x1 - nx, y1 - ny } }
end

local function gem(add, x, y, radius, sides, color, turn)
	local points = ngon(x, y, radius, sides, turn)
	for k = 1, sides do
		local light = math.cos((k - 0.5) / sides * math.pi * 2 + (turn or 0) + 2.2) * 0.22
		local shade = if light > 0 then color:Lerp(WHITE, light) else color:Lerp(BLACK, -light)
		add({ { x, y }, points[k], points[k % sides + 1] }, shade)
	end
end

local function split(add, apex, left, middle, right, color)
	add({ apex, left, middle }, color:Lerp(WHITE, 0.14))
	add({ apex, middle, right }, color:Lerp(BLACK, 0.16))
end

local TRUNK = rgb(150, 98, 58)

local icons = {}

function icons.Coin(add)
	gem(add, 50, 50, 46, 10, rgb(232, 160, 32))
	gem(add, 50, 50, 35, 10, rgb(255, 206, 62), 0.3)
	gem(add, 50, 50, 16, 4, rgb(255, 236, 140))
end

function icons.Bag(add)
	add(stroke(34, 34, 40, 14, 9), rgb(120, 76, 50))
	add(stroke(38, 15, 62, 15, 9), rgb(120, 76, 50))
	add(stroke(60, 14, 66, 34, 9), rgb(120, 76, 50))
	add({ { 24, 30 }, { 50, 30 }, { 50, 90 }, { 20, 90 }, { 12, 76 } }, rgb(232, 150, 72))
	add({ { 50, 30 }, { 76, 30 }, { 88, 76 }, { 80, 90 }, { 50, 90 } }, rgb(198, 118, 56))
	add({ { 22, 30 }, { 78, 30 }, { 72, 54 }, { 50, 62 }, { 28, 54 } }, rgb(176, 98, 48))
	gem(add, 50, 57, 10, 6, rgb(255, 210, 70))
end

function icons.Trade(add)
	add({ { 10, 30 }, { 62, 24 }, { 62, 42 }, { 10, 44 } }, rgb(110, 214, 110))
	add({ { 60, 10 }, { 92, 33 }, { 60, 54 } }, rgb(76, 180, 86))
	add({ { 90, 70 }, { 38, 76 }, { 38, 58 }, { 90, 56 } }, rgb(110, 180, 255))
	add({ { 40, 90 }, { 8, 67 }, { 40, 46 } }, rgb(72, 140, 232))
end

function icons.Shop(add)
	add({ { 20, 46 }, { 28, 46 }, { 28, 88 }, { 20, 88 } }, TRUNK)
	add({ { 72, 46 }, { 80, 46 }, { 80, 88 }, { 72, 88 } }, TRUNK)
	add({ { 14, 66 }, { 86, 66 }, { 82, 90 }, { 18, 90 } }, rgb(214, 146, 84))
	for k = 0, 3 do
		local x = 8 + k * 21
		local color = if k % 2 == 0 then rgb(240, 74, 84) else rgb(255, 244, 232)
		add({ { 22 + k * 14, 14 }, { 36 + k * 14, 14 }, { x + 21, 44 }, { x, 44 } }, color)
		add({ { x, 44 }, { x + 21, 44 }, { x + 10.5, 56 } }, color:Lerp(BLACK, 0.1))
	end
	gem(add, 50, 70, 11, 8, rgb(255, 204, 62))
end

function icons.ShiftLock(add)
	local steel = rgb(196, 208, 224)
	add(stroke(31, 50, 31, 24, 12), steel)
	add(stroke(30, 27, 43, 11, 12), steel:Lerp(WHITE, 0.3))
	add(stroke(41, 12, 59, 12, 12), steel)
	add(stroke(57, 11, 70, 27, 12), steel:Lerp(BLACK, 0.15))
	add(stroke(69, 24, 69, 50, 12), steel:Lerp(BLACK, 0.15))
	add({ { 22, 42 }, { 50, 42 }, { 50, 94 }, { 22, 94 }, { 14, 84 }, { 14, 52 } }, rgb(255, 206, 62))
	add({ { 50, 42 }, { 78, 42 }, { 86, 52 }, { 86, 84 }, { 78, 94 }, { 50, 94 } }, rgb(232, 160, 32))
	add({ { 50, 50 }, { 71, 70 }, { 60, 70 }, { 60, 86 }, { 40, 86 }, { 40, 70 }, { 29, 70 } }, rgb(255, 248, 232))
end

function icons.Teleport(add)
	gem(add, 50, 50, 46, 12, rgb(128, 90, 224))
	gem(add, 50, 50, 35, 10, rgb(112, 214, 255), 0.3)
	gem(add, 50, 50, 24, 8, rgb(98, 72, 190), 0.6)
	add({ { 50, 14 }, { 74, 46 }, { 60, 46 }, { 60, 74 }, { 40, 74 }, { 40, 46 }, { 26, 46 } }, rgb(255, 248, 232))
end

function icons.Rebirth(add)
	local function at(radius, angle)
		return { 50 + math.cos(angle) * radius, 50 + math.sin(angle) * radius }
	end
	-- two arrows chasing each other round a star
	for half, color in { rgb(255, 120, 190), rgb(112, 214, 255) } do
		local start = (half - 1) * math.pi + math.rad(200)
		local step = math.rad(23)
		for k = 0, 4 do
			local a, b = start + k * step, start + (k + 1) * step + 0.04
			add({ at(42, a), at(42, b), at(27, b), at(27, a) }, if k % 2 == 0 then color else color:Lerp(WHITE, 0.18))
		end
		local tip = start + 5 * step
		add({ at(51, tip), at(35, tip + 0.6), at(17, tip) }, color:Lerp(BLACK, 0.08))
	end
	gem(add, 50, 50, 17, 8, rgb(255, 206, 62))
end

function icons.Settings(add)
	local steel = rgb(196, 208, 224)
	for k = 0, 7 do
		local angle = k / 8 * math.pi * 2
		add(stroke(50, 50, 50 + math.cos(angle) * 45, 50 + math.sin(angle) * 45, 18), steel:Lerp(BLACK, if k > 0 and k < 4 then 0.14 else 0))
	end
	gem(add, 50, 50, 33, 8, steel, math.pi / 8)
	gem(add, 50, 50, 14, 8, rgb(110, 100, 140))
end

function icons.Meadow(add)
	add(stroke(50, 50, 50, 94, 7), rgb(74, 168, 64))
	split(add, { 82, 66 }, { 52, 88 }, { 64, 82 }, { 74, 92 }, rgb(112, 206, 70))
	for k = 0, 4 do
		local angle = k / 5 * math.pi * 2 - math.pi / 2
		gem(add, 50 + math.cos(angle) * 22, 38 + math.sin(angle) * 22, 17, 6, rgb(255, 112, 146), angle)
	end
	gem(add, 50, 38, 14, 7, rgb(255, 212, 60))
end

function icons.Beach(add)
	add({ { 44, 40 }, { 56, 40 }, { 66, 94 }, { 50, 94 } }, TRUNK)
	split(add, { 4, 54 }, { 22, 18 }, { 50, 38 }, { 34, 40 }, rgb(70, 200, 96))
	split(add, { 96, 54 }, { 78, 18 }, { 50, 38 }, { 66, 40 }, rgb(62, 186, 90))
	split(add, { 50, 6 }, { 32, 24 }, { 50, 40 }, { 70, 22 }, rgb(92, 214, 100))
	gem(add, 44, 44, 8, 6, rgb(150, 100, 60))
	gem(add, 58, 46, 8, 6, rgb(128, 84, 52))
end

function icons.Forest(add)
	add({ { 43, 76 }, { 57, 76 }, { 57, 95 }, { 43, 95 } }, TRUNK)
	split(add, { 50, 36 }, { 12, 82 }, { 50, 82 }, { 88, 82 }, rgb(38, 140, 86))
	split(add, { 50, 20 }, { 20, 62 }, { 50, 62 }, { 80, 62 }, rgb(44, 160, 92))
	split(add, { 50, 4 }, { 28, 42 }, { 50, 42 }, { 72, 42 }, rgb(58, 182, 100))
end

function icons.Peaks(add)
	split(add, { 68, 26 }, { 34, 88 }, { 70, 88 }, { 98, 88 }, rgb(72, 128, 150))
	split(add, { 40, 10 }, { 2, 88 }, { 44, 88 }, { 76, 88 }, rgb(94, 164, 176))
	add({ { 40, 10 }, { 56, 40 }, { 46, 35 }, { 40, 44 }, { 32, 34 }, { 25, 40 } }, rgb(236, 252, 250))
end

function icons.Autumn(add)
	add(stroke(50, 60, 44, 95, 6), TRUNK)
	split(add, { 50, 4 }, { 14, 46 }, { 50, 76 }, { 86, 46 }, rgb(244, 128, 42))
	split(add, { 10, 22 }, { 14, 46 }, { 50, 76 }, { 46, 40 }, rgb(232, 90, 48))
	split(add, { 90, 22 }, { 54, 40 }, { 50, 76 }, { 86, 46 }, rgb(226, 74, 52))
	add(stroke(50, 26, 50, 72, 4), rgb(150, 60, 34))
end

function icons.Snowfield(add)
	for k = 0, 5 do
		local angle = k / 6 * math.pi * 2 - math.pi / 2
		local c, s = math.cos(angle), math.sin(angle)
		add(stroke(50, 50, 50 + c * 44, 50 + s * 44, 8), rgb(178, 224, 255))
		for _, side in { -0.8, 0.8 } do
			add(stroke(50 + c * 26, 50 + s * 26, 50 + c * 26 + math.cos(angle + side) * 14, 50 + s * 26 + math.sin(angle + side) * 14, 6), rgb(212, 240, 255))
		end
	end
	gem(add, 50, 50, 13, 6, rgb(240, 250, 255))
end

function icons.Desert(add)
	local green = rgb(70, 176, 94)
	add(stroke(26, 40, 26, 62, 13), green:Lerp(BLACK, 0.1))
	add(stroke(26, 58, 48, 58, 13), green:Lerp(BLACK, 0.1))
	add(stroke(76, 28, 76, 50, 13), green:Lerp(BLACK, 0.18))
	add(stroke(54, 46, 76, 46, 13), green:Lerp(BLACK, 0.18))
	split(add, { 50, 6 }, { 38, 20 }, { 50, 20 }, { 62, 20 }, green)
	add({ { 38, 20 }, { 50, 20 }, { 50, 94 }, { 38, 94 } }, green:Lerp(WHITE, 0.14))
	add({ { 50, 20 }, { 62, 20 }, { 62, 94 }, { 50, 94 } }, green:Lerp(BLACK, 0.12))
	gem(add, 50, 8, 8, 6, rgb(255, 108, 140))
end

function icons.Swamp(add)
	add(stroke(30, 94, 34, 26, 5), rgb(96, 140, 60))
	add(stroke(62, 94, 66, 36, 5), rgb(116, 156, 66))
	add(stroke(34, 16, 32, 46, 14), rgb(140, 92, 60))
	add(stroke(66, 28, 64, 54, 14), rgb(120, 80, 54))
	split(add, { 90, 52 }, { 66, 88 }, { 62, 96 }, { 86, 84 }, rgb(120, 162, 62))
	split(add, { 6, 58 }, { 12, 86 }, { 34, 96 }, { 30, 72 }, rgb(96, 146, 66))
	gem(add, 50, 80, 9, 7, rgb(176, 104, 224))
end

function icons.CherryBlossom(add)
	for k = 0, 4 do
		local angle = k / 5 * math.pi * 2 - math.pi / 2
		local function at(radius, turn)
			return { 50 + math.cos(angle + turn) * radius, 50 + math.sin(angle + turn) * radius }
		end
		split(add, { 50, 50 }, at(42, -0.55), at(34, 0), at(42, 0.55), rgb(255, 168, 204))
		add({ { 50, 50 }, at(42, -0.55), at(46, -0.25), at(34, 0) }, rgb(255, 196, 222))
		add({ { 50, 50 }, at(34, 0), at(46, 0.25), at(42, 0.55) }, rgb(244, 140, 184))
	end
	gem(add, 50, 50, 12, 6, rgb(255, 214, 80))
end

function icons.Volcano(add)
	split(add, { 50, 24 }, { 4, 94 }, { 48, 94 }, { 96, 94 }, rgb(98, 70, 80))
	add({ { 34, 46 }, { 42, 34 }, { 58, 34 }, { 66, 46 }, { 58, 44 }, { 54, 66 }, { 48, 46 }, { 42, 56 } }, rgb(255, 126, 34))
	gem(add, 50, 22, 10, 6, rgb(255, 156, 44))
	gem(add, 36, 12, 7, 5, rgb(255, 96, 40))
	gem(add, 66, 10, 8, 5, rgb(255, 204, 70))
end

function icons.CrystalCaves(add)
	split(add, { 14, 36 }, { 8, 70 }, { 24, 92 }, { 40, 66 }, rgb(120, 232, 240))
	split(add, { 86, 30 }, { 58, 64 }, { 74, 92 }, { 92, 66 }, rgb(236, 130, 224))
	split(add, { 50, 4 }, { 30, 38 }, { 50, 94 }, { 70, 38 }, rgb(166, 124, 250))
end

function icons.MushroomGrove(add)
	add({ { 38, 46 }, { 62, 46 }, { 68, 92 }, { 32, 92 } }, rgb(240, 228, 208))
	split(add, { 50, 8 }, { 8, 54 }, { 50, 62 }, { 92, 54 }, rgb(224, 74, 112))
	gem(add, 36, 40, 8, 6, rgb(255, 244, 232))
	gem(add, 62, 30, 6, 6, rgb(255, 244, 232))
	gem(add, 68, 48, 7, 6, rgb(255, 244, 232))
end

function icons.CandyLand(add)
	add(stroke(50, 56, 50, 96, 8), rgb(255, 248, 240))
	gem(add, 50, 38, 34, 10, rgb(255, 92, 138))
	gem(add, 50, 38, 23, 10, rgb(255, 244, 236), 0.3)
	gem(add, 50, 38, 13, 10, rgb(112, 190, 255), 0.6)
end

function icons.Daily(add)
	local red = rgb(236, 74, 100)
	local gold = rgb(255, 206, 62)
	add({ { 14, 44 }, { 50, 44 }, { 50, 94 }, { 18, 94 } }, red:Lerp(WHITE, 0.12))
	add({ { 50, 44 }, { 86, 44 }, { 82, 94 }, { 50, 94 } }, red:Lerp(BLACK, 0.14))
	add({ { 8, 28 }, { 92, 28 }, { 90, 46 }, { 10, 46 } }, red)
	add({ { 42, 28 }, { 58, 28 }, { 58, 94 }, { 42, 94 } }, gold)
	split(add, { 50, 28 }, { 24, 6 }, { 20, 22 }, { 32, 30 }, gold)
	split(add, { 50, 28 }, { 76, 6 }, { 80, 22 }, { 68, 30 }, gold)
	gem(add, 50, 28, 9, 6, rgb(255, 232, 130))
end

function icons.Heal(add)
	local green = rgb(96, 220, 110)
	add({ { 36, 10 }, { 50, 10 }, { 50, 90 }, { 36, 90 } }, green:Lerp(WHITE, 0.18))
	add({ { 50, 10 }, { 64, 10 }, { 64, 90 }, { 50, 90 } }, green)
	add({ { 10, 36 }, { 50, 36 }, { 50, 64 }, { 10, 64 } }, green:Lerp(WHITE, 0.1))
	add({ { 50, 36 }, { 90, 36 }, { 90, 64 }, { 50, 64 } }, green:Lerp(BLACK, 0.14))
end

function icons.Shield(add)
	local blue = rgb(100, 180, 255)
	split(add, { 50, 6 }, { 12, 18 }, { 50, 50 }, { 88, 18 }, blue)
	add({ { 12, 18 }, { 50, 50 }, { 50, 94 }, { 20, 66 } }, blue:Lerp(WHITE, 0.14))
	add({ { 88, 18 }, { 80, 66 }, { 50, 94 }, { 50, 50 } }, blue:Lerp(BLACK, 0.18))
	gem(add, 50, 42, 15, 6, rgb(255, 214, 80))
end

function icons.Shockwave(add)
	gem(add, 50, 50, 46, 12, rgb(150, 100, 230))
	gem(add, 50, 50, 33, 10, rgb(196, 156, 255), 0.3)
	gem(add, 50, 50, 20, 8, rgb(130, 84, 210), 0.6)
	gem(add, 50, 50, 10, 6, rgb(245, 236, 255))
end

function icons.Fire(add)
	add({ { 50, 4 }, { 68, 30 }, { 76, 20 }, { 88, 56 }, { 76, 84 }, { 50, 96 }, { 24, 84 }, { 12, 56 }, { 26, 26 }, { 36, 40 } }, rgb(240, 82, 36))
	add({ { 50, 30 }, { 68, 58 }, { 68, 78 }, { 50, 92 }, { 32, 78 }, { 32, 60 } }, rgb(255, 150, 36))
	gem(add, 50, 74, 15, 6, rgb(255, 226, 90))
end

local Biomes = require(game:GetService("ReplicatedStorage"):WaitForChild("Map"):WaitForChild("Biomes"))
for name, info in Biomes.PlanetInfo do
	icons[name] = function(add)
		add(stroke(8, 66, 92, 34, 9), info.glow)
		gem(add, 50, 50, 32, 10, info.main)
		gem(add, 40, 40, 11, 7, info.accent)
		gem(add, 62, 62, 7, 6, info.accent)
		add(stroke(14, 70, 60, 58, 6), info.glow)
	end
end

function PolyArt.icon(name, size, pause)
	local canvas = PolyArt.canvas(size, size)
	local scale = size * 0.92 / 100
	local edge = math.max(size / 36, 1.5)
	local margin = size * 0.04
	local shapes = {}
	icons[name](function(points, color)
		table.insert(shapes, { points, color })
	end)

	local function place(points, dx, dy)
		local moved = {}
		for i, p in points do
			moved[i] = { p[1] * scale + margin + dx, p[2] * scale + margin + dy }
		end
		return moved
	end

	for _, shape in shapes do
		for k = 0, 7 do
			local angle = k / 8 * math.pi * 2
			PolyArt.fill(canvas, place(shape[1], math.cos(angle) * edge, math.sin(angle) * edge), PolyArt.Ink)
			if pause then
				pause()
			end
		end
	end
	for _, shape in shapes do
		PolyArt.fill(canvas, place(shape[1], 0, 0), shape[2])
		if pause then
			pause()
		end
	end
	return canvas
end

function PolyArt.write(image, canvas)
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(canvas.width, canvas.height), canvas.pixels)
end

function PolyArt.image(canvas)
	local ok, image = pcall(function()
		local result = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(canvas.width, canvas.height) })
		assert(result, "EditableImage memory budget exceeded")
		PolyArt.write(result, canvas)
		return result
	end)
	if not ok then
		warn("UI art unavailable: " .. tostring(image))
		return nil
	end
	return image
end

return PolyArt
