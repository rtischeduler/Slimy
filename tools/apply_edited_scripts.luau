local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local inputPath, outputPath, reportPath = process.args[1], process.args[2], process.args[3]
local scriptDir, manifestPath = process.args[4], process.args[5]

local game = roblox.deserializePlace(fs.readFile(inputPath))

local function parseName(fileName)
	local name = fileName:match("^(.*)%.server%.lua$")
	if name then
		return name, "Script"
	end
	name = fileName:match("^(.*)%.client%.lua$")
	if name then
		return name, "LocalScript"
	end
	return (fileName:match("^(.*)%.lua$")), "ModuleScript"
end

local function childOrNew(parent, name, className)
	local child = parent:FindFirstChild(name)
	if child then
		return child, false
	end
	child = roblox.Instance.new(className)
	child.Name = name
	child.Parent = parent
	return child, true
end

local changed = 0
local report = { "## Edited scripts", "" }

for line in fs.readFile(manifestPath):gmatch("[^\r\n]+") do
	local parts = string.split(line, "/")
	assert(#parts >= 2, "Path must start with a service folder: " .. line)

	local name, className = parseName(table.remove(parts))
	if name == "init" then
		name = table.remove(parts)
	end

	local parent = game:GetService(table.remove(parts, 1))
	for _, folderName in parts do
		parent = childOrNew(parent, folderName, "Folder")
	end

	local target, created = childOrNew(parent, name, className)
	if target.ClassName == "Folder" and className ~= "Folder" then
		local replacement = roblox.Instance.new(className)
		replacement.Name = name
		for _, child in target:GetChildren() do
			child.Parent = replacement
		end
		replacement.Parent = parent
		target:Destroy()
		target, created = replacement, true
	end
	assert(target.ClassName == className, `{line}: expected {className}, found {target.ClassName}`)

	local source = fs.readFile(scriptDir .. "/" .. line)
	if created or target.Source ~= source then
		target.Source = source
		changed += 1
		table.insert(report, `- {if created then "created" else "updated"} {line}`)
	end
end

table.insert(report, "")
table.insert(report, `{changed} script(s) changed`)

fs.writeFile(outputPath, roblox.serializePlace(game))
fs.writeFile(reportPath, table.concat(report, "\n") .. "\n")
fs.writeFile(reportPath .. ".result", `changed={changed}\n`)
print(table.concat(report, "\n"))
