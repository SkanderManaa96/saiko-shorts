-- Plays the shots named in the "Roll" attribute, with a pink slate between them so the recording can be cut by itself.
-- Does nothing unless the tools started filming.
local folder = game:GetService("ReplicatedStorage"):WaitForChild("SaikoShorts")
if not folder:GetAttribute("Filming") then
	return
end
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local me = Players.LocalPlayer

local function park(c)
	local h = c:WaitForChild("HumanoidRootPart", 10)
	if h then
		h.Anchored = true
		h.CFrame = CFrame.new(3000, 200, 3000)
	end
end
if me.Character then
	task.spawn(park, me.Character)
end
me.CharacterAdded:Connect(park)
task.spawn(function()
	for _ = 1, 20 do
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
		end)
		task.wait(0.5)
	end
end)

local gui = Instance.new("ScreenGui")
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.ResetOnSpawn = false
local slate = Instance.new("Frame")
slate.Size = UDim2.fromScale(1, 1)
slate.BorderSizePixel = 0
slate.BackgroundColor3 = Color3.fromRGB(255, 0, 255)
slate.Parent = gui
gui.Parent = me:WaitForChild("PlayerGui")

local X = require(folder:WaitForChild("Core"))
local time = require(folder:WaitForChild("Time"))
local shots, by = nil, {}
local ok, err = xpcall(function()
	X.start(folder, require(folder:WaitForChild("Sets")), require(folder:WaitForChild("Cast")))
	shots = require(folder:WaitForChild("Shots"))
	for _, s in shots do
		by[s.id] = s
	end
end, debug.traceback)
if not ok then
	warn("SAIKO " .. tostring(err))
end
folder:SetAttribute("Problem", ok and "" or tostring(err))
folder:SetAttribute("Ready", true)

local run = 0
local function begin(id)
	local s = by[id]
	local fine, why = xpcall(function()
		if not s then
			error("there is no shot " .. tostring(id))
		end
		X.begin(s, time[id])
	end, debug.traceback)
	if not fine then
		warn("SAIKO shot " .. tostring(id) .. ": " .. tostring(why))
		folder:SetAttribute("Problem", id .. ": " .. tostring(why))
	end
	return fine
end

folder:GetAttributeChangedSignal("Roll"):Connect(function()
	local list = folder:GetAttribute("Roll")
	if not list or list == "" then
		return
	end
	run += 1
	local mine = run
	folder:SetAttribute("Problem", "")
	for item in string.gmatch(list, "[^,]+") do
		local id, freeze = string.match(item, "^(.-)@(.+)$")
		slate.Visible = true
		local fine = begin(id or item)
		task.wait(0.45)
		if mine ~= run then
			return
		end
		if fine then
			X.roll(tonumber(freeze))
			slate.Visible = false
			if freeze then
				folder:SetAttribute("RollDone", mine)
				return
			end
			task.wait(X.length() + 0.4)
		end
	end
	slate.Visible = true
	task.wait(0.4)
	folder:SetAttribute("RollDone", mine)
end)

folder:GetAttributeChangedSignal("Check"):Connect(function()
	local out = {}
	for item in string.gmatch(folder:GetAttribute("Check") or "", "[^,]+") do
		local fine, found = xpcall(function()
			if not by[item] then
				error("there is no shot " .. item)
			end
			return X.check(by[item], time[item])
		end, debug.traceback)
		if fine then
			for _, line in found do
				out[#out + 1] = line
			end
		else
			out[#out + 1] = item .. " ERROR " .. tostring(found)
		end
	end
	folder:SetAttribute("Report", #out > 0 and table.concat(out, "\n") or "fine")
end)
