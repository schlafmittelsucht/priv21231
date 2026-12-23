--=====================================================================
--  BehHub  —  Lobby-UI für Executor
--=====================================================================
--  Eigenständig: kein ModuleScript, keine require-Abhängigkeit.
--  Toggle: standardmäßig RIGHT SHIFT (änderbar unter Einstellungen).
--  Eigene Skripte: Tabelle "Scripts" unten bearbeiten.
--  Start: loadstring(game:HttpGet("<raw-url>"))()
--=====================================================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

local env = (typeof(getgenv) == "function" and getgenv()) or _G
if env.BehHub then pcall(function() env.BehHub:Unload() end) end

--=====================================================================
--  Theme
--=====================================================================

local Theme = {
	BG = Color3.fromRGB(13, 13, 16),
	PANEL = Color3.fromRGB(20, 20, 25),
	ITEM = Color3.fromRGB(28, 28, 34),
	HOVER = Color3.fromRGB(38, 38, 46),
	ACCENT = Color3.fromRGB(255, 85, 127),
	TITLE = Color3.fromRGB(150, 110, 255),
	TEXT = Color3.fromRGB(234, 234, 240),
	MUTED = Color3.fromRGB(138, 138, 150),
	GOOD = Color3.fromRGB(96, 219, 143),
	BAD = Color3.fromRGB(255, 99, 99),
}

local accentObjects = {}

local function accent(obj, prop)
	prop = prop or "BackgroundColor3"
	table.insert(accentObjects, { obj = obj, prop = prop })
	obj[prop] = Theme.ACCENT
	return obj
end

local function setAccent(color)
	Theme.ACCENT = color
	for _, entry in ipairs(accentObjects) do
		if entry.obj.Parent then
			pcall(function()
				entry.obj[entry.prop] = color
			end)
		end
	end
end

--=====================================================================
--  Bauhelfer
--=====================================================================

local function round(obj, px)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = obj
	return c
end

local function stroke(obj, color)
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.BG
	s.Thickness = 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = obj
	return s
end

local function create(class, props)
	local obj = Instance.new(class)
	if obj:IsA("GuiObject") then
		obj.BorderSizePixel = 0
		obj.BackgroundColor3 = Theme.BG
	end
	if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
		obj.Font = Enum.Font.SourceSansBold
		obj.TextSize = 14
		obj.TextColor3 = Theme.TEXT
	end
	local parent = props.Parent
	local corner = props.Corner
	local strokeColor = props.Stroke
	props.Parent = nil
	props.Corner = nil
	props.Stroke = nil
	for key, value in pairs(props) do
		obj[key] = value
	end
	if corner then round(obj, corner) end
	if strokeColor then stroke(obj, strokeColor == true and Theme.BG or strokeColor) end
	obj.Parent = parent
	return obj
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch
end

local function fade(obj, target, time)
	TweenService:Create(obj, TweenInfo.new(time or 0.12), { BackgroundColor3 = target }):Play()
end

local function keyName(key)
	return (tostring(key):gsub("Enum.KeyCode.", ""))
end

--=====================================================================
--  Library
--=====================================================================

local Library = {}
local notifyHolder
local notifyOrder = 0

function Library:Notify(title, text, duration)
	if not notifyHolder or not notifyHolder.Parent then return end
	notifyOrder += 1

	local card = create("CanvasGroup", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.ITEM,
		Corner = 8,
		Stroke = Theme.BG,
		GroupTransparency = 1,
		LayoutOrder = notifyOrder,
		Parent = notifyHolder,
	})
	create("UIPadding", {
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
		Parent = card,
	})
	local inner = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = card,
	})
	create("UIListLayout", { Padding = UDim.new(0, 2), Parent = inner })
	create("TextLabel", {
		Text = title,
		TextColor3 = Theme.ACCENT,
		TextSize = 13,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 16),
		Parent = inner,
	})
	create("TextLabel", {
		Text = text,
		TextColor3 = Theme.MUTED,
		TextSize = 12,
		TextWrapped = true,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = inner,
	})

	TweenService:Create(card, TweenInfo.new(0.18), { GroupTransparency = 0 }):Play()

	task.delay(duration or 4, function()
		if not card.Parent then return end
		local out = TweenService:Create(card, TweenInfo.new(0.25), { GroupTransparency = 1 })
		out:Play()
		out.Completed:Wait()
		card:Destroy()
	end)
end

function Library:CreateWindow(title, subtitle)
	local connections = {}
	local function connect(signal, fn)
		local c = signal:Connect(fn)
		table.insert(connections, c)
		return c
	end

	local guiParent
	if typeof(gethui) == "function" then
		local ok, res = pcall(gethui)
		if ok and res then guiParent = res end
	end
	if not guiParent then
		guiParent = (pcall(function() return CoreGui.Name end)) and CoreGui
			or Players.LocalPlayer:WaitForChild("PlayerGui")
	end

	local gui = create("ScreenGui", {
		Name = "BehHub",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	if not pcall(function() gui.Parent = guiParent end) then
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end

	notifyHolder = create("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 16),
		Size = UDim2.fromOffset(270, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = gui,
	})
	create("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = notifyHolder,
	})

	local main = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(660, 400),
		BackgroundColor3 = Theme.PANEL,
		Active = true,
		Corner = 10,
		Stroke = Theme.BG,
		Parent = gui,
	})

	-- Titelleiste -----------------------------------------------------
	local topbar = create("Frame", {
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = Theme.BG,
		Corner = 10,
		Parent = main,
	})
	create("Frame", {
		Size = UDim2.new(1, 0, 0, 14),
		Position = UDim2.new(0, 0, 1, -14),
		BackgroundColor3 = Theme.BG,
		Parent = topbar,
	})
	create("TextLabel", {
		Text = title or "BehHub",
		TextColor3 = Theme.TITLE,
		TextSize = 16,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 6),
		Size = UDim2.fromOffset(200, 18),
		Parent = topbar,
	})
	create("TextLabel", {
		Text = subtitle or "Lobby",
		TextColor3 = Theme.MUTED,
		TextSize = 11,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 22),
		Size = UDim2.fromOffset(200, 12),
		Parent = topbar,
	})

	local minButton = create("TextButton", {
		Text = "-",
		TextColor3 = Theme.MUTED,
		BackgroundColor3 = Theme.ITEM,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -40, 0, 9),
		Size = UDim2.fromOffset(26, 20),
		Corner = 5,
		Parent = topbar,
	})
	local closeButton = create("TextButton", {
		Text = "X",
		TextColor3 = Theme.BAD,
		BackgroundColor3 = Theme.ITEM,
		AnchorPoint = Vector2.new(1, 0),
		Position =
