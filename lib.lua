-- BehLib: kleine UI-Library (ModuleScript)

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Library = {}

local BG = Color3.fromRGB(0, 0, 0)
local ITEM = Color3.fromRGB(20, 20, 20)
local ACCENT = Color3.fromRGB(255, 85, 127)
local TITLE = Color3.fromRGB(103, 52, 255)
local TEXT = Color3.fromRGB(235, 235, 235)

local function create(class, props)
	local obj = Instance.new(class)
	if obj:IsA("GuiObject") then
		obj.BorderSizePixel = 0
		obj.BackgroundColor3 = BG
	end
	if obj:IsA("TextLabel") or obj:IsA("TextButton") then
		obj.Font = Enum.Font.SourceSansBold
		obj.TextSize = 14
		obj.TextColor3 = TEXT
	end
	local parent = props.Parent
	props.Parent = nil
	for key, value in pairs(props) do
		obj[key] = value
	end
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

function Library:CreateWindow(title, toggleKey)
	toggleKey = toggleKey or Enum.KeyCode.RightShift
	local connections = {}
	local function connect(signal, fn)
		table.insert(connections, signal:Connect(fn))
	end

	local gui = create("ScreenGui", {
		Name = "BehLib",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	local main = create("Frame", {
		Position = UDim2.fromScale(0.097, 0.165),
		Size = UDim2.fromOffset(608, 289),
		Active = true,
		Parent = gui,
	})
	create("TextLabel", {
		Text = title or "Beh",
		TextColor3 = TITLE,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(86, 18),
		Parent = main,
	})
	local sidebar = create("Frame", {
		Position = UDim2.fromOffset(0, 38),
		Size = UDim2.new(0, 80, 1, -38),
		Parent = main,
	})
	create("UIListLayout", {
		Padding = UDim.new(0, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = sidebar,
	})

	-- Fenster ziehen
	local dragStart, startPos
	connect(main.InputBegan, function(input)
		if isPress(input) then
			dragStart, startPos = input.Position, main.Position
		end
	end)
	connect(UserInputService.InputChanged, function(input)
		if dragStart and isMove(input) then
			local d = input.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
				startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	connect(UserInputService.InputEnded, function(input)
		if isPress(input) then
			dragStart = nil
		end
	end)
	connect(UserInputService.InputBegan, function(input, processed)
		if not processed and input.KeyCode == toggleKey then
			main.Visible = not main.Visible
		end
	end)

	local Window = {}
	local tabs = {}

	function Window:Destroy()
		for _, c in ipairs(connections) do
			c:Disconnect()
		end
		gui:Destroy()
	end

	function Window:CreateTab(name)
		local button = create("TextButton", {
			Text = name,
			TextColor3 = ACCENT,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, 0, 0, 20),
			LayoutOrder = #tabs + 1,
			Parent = sidebar,
		})
		create("UIPadding", { PaddingLeft = UDim.new(0, 10), Parent = button })

		local page = create("ScrollingFrame", {
			Position = UDim2.fromOffset(90, 10),
			Size = UDim2.new(1, -100, 1, -34),
			BackgroundTransparency = 1,
			ScrollBarThickness = 3,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = #tabs == 0,
			Parent = main,
		})
		create("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = page,
		})

		local tab = { page = page, button = button }
		table.insert(tabs, tab)
		button.BackgroundColor3 = #tabs == 1 and ITEM or BG

		connect(button.MouseButton1Click, function()
			for _, other in ipairs(tabs) do
				other.page.Visible = other == tab
				other.button.BackgroundColor3 = other == tab and ITEM or BG
			end
		end)

		local order = 0
		local function element(class, height, text)
			order += 1
			return create(class, {
				Size = UDim2.new(1, -8, 0, height),
				BackgroundColor3 = ITEM,
				LayoutOrder = order,
				Text = text,
				Parent = page,
			})
		end

		function tab:CreateLabel(text)
			return element("TextLabel", 20, text)
		end

		function tab:CreateButton(text, callback)
			local b = element("TextButton", 26, text)
			connect(b.MouseButton1Click, function()
				if callback then task.spawn(callback) end
			end)
			return b
		end

		function tab:CreateToggle(text, default, callback)
			local state = default == true
			local b = element("TextButton", 26, "")
			local api = {}
			local function render()
				b.Text = text .. (state and ": AN" or ": AUS")
				b.TextColor3 = state and ACCENT or TEXT
			end
			function api:Set(value)
				state = value == true
				render()
				if callback then task.spawn(callback, state) end
			end
			function api:Get()
				return state
			end
			render()
			connect(b.MouseButton1Click, function()
				api:Set(not state)
			end)
			return api
		end

		function tab:CreateSlider(text, min, max, default, callback)
			local holder = element("TextButton", 36, "")
			holder.AutoButtonColor = false
			local label = create("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 22),
				Parent = holder,
			})
			local bar = create("Frame", {
				Position = UDim2.new(0, 8, 1, -10),
				Size = UDim2.new(1, -16, 0, 4),
				Parent = holder,
			})
			local fill = create("Frame", { BackgroundColor3 = ACCENT, Parent = bar })

			local value
			local api = {}
			function api:Set(v)
				v = math.clamp(math.floor(v + 0.5), min, max)
				if v == value then return end
				value = v
				label.Text = text .. ": " .. v
				fill.Size = UDim2.fromScale((v - min) / math.max(max - min, 1), 1)
				if callback then task.spawn(callback, v) end
			end
			function api:Get()
				return value
			end

			local sliding = false
			local function fromInput(input)
				local rel = (input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X
				api:Set(min + (max - min) * math.clamp(rel, 0, 1))
			end
			connect(holder.InputBegan, function(input)
				if isPress(input) then
					sliding = true
					dragStart = nil -- Fenster nicht mitziehen
					fromInput(input)
				end
			end)
			connect(UserInputService.InputChanged, function(input)
				if sliding and isMove(input) then
					dragStart = nil
					fromInput(input)
				end
			end)
			connect(UserInputService.InputEnded, function(input)
				if isPress(input) then sliding = false end
			end)

			api:Set(default or min)
			return api
		end

		return tab
	end

	return Window
end

return Library

--[[ Beispiel (LocalScript, BehLib liegt als ModuleScript in ReplicatedStorage):

local Library = require(game.ReplicatedStorage.BehLib)
local Window = Library:CreateWindow("Beh", Enum.KeyCode.RightShift)

local Aim = Window:CreateTab("Aim")
local Visuals = Window:CreateTab("Visuals")

Aim:CreateToggle("Option", false, function(an) print("Option:", an) end)
Aim:CreateSlider("Wert", 0, 100, 50, function(v) print("Wert:", v) end)
Visuals:CreateButton("Klick mich", function() print("Klick") end)
Visuals:CreateLabel("Hallo!")
]]
