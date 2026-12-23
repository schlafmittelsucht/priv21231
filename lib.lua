-- RetroLib v2 (FIXED)
-- Fixes: task-fallbacks, pcall in make, manuelle Höhen, Unload abgesichert, Debug

-- ============ COMPAT ============
local _spawn = (type(task) == "table" and task.spawn) or spawn or function(f, ...) return f(...) end
local _wait  = (type(task) == "table" and task.wait)  or wait  or function() end
local _delay = (type(task) == "table" and task.delay) or delay or function(_, f) return f() end
local _defer = (type(task) == "table" and task.defer) or function(f) _spawn(f) end
local _typeof = typeof or type
local _unpack = table.unpack or unpack
local function _clear(t) for k in pairs(t) do t[k] = nil end end

local DEBUG = false
local function dbg(...) if DEBUG then print("[RetroLib]", ...) end end

-- ============ SERVICES ============
local Players = game:GetService("Players")
local UIS     = game:GetService("UserInputService")
local Tween   = game:GetService("TweenService")
local Http    = game:GetService("HttpService")

-- ============ ENV ============
local env = (getgenv and getgenv()) or _G
if env.RetroLib then
    pcall(function() env.RetroLib:Unload() end)
end

local Library = { flags = {}, options = {}, connections = {}, toggleKey = Enum.KeyCode.RightShift }
env.RetroLib = Library

-- ============ COLORS ============
local C = {
    bg = Color3.fromRGB(30, 30, 32), dark = Color3.fromRGB(18, 18, 20),
    item = Color3.fromRGB(46, 46, 50), hover = Color3.fromRGB(60, 60, 66),
    line = Color3.fromRGB(8, 8, 8), accent = Color3.fromRGB(255, 70, 70),
    text = Color3.fromRGB(230, 230, 230), dim = Color3.fromRGB(150, 150, 155),
}

-- ============ HELPERS ============
local function connect(signal, fn)
    local ok, c = pcall(function() return signal:Connect(fn) end)
    if ok and c then table.insert(Library.connections, c) end
    return c
end

local function make(class, parent, props)
    local o = Instance.new(class)
    if o:IsA("GuiObject") then
        o.BackgroundColor3 = C.item
        o.BorderColor3 = C.line
        o.BorderSizePixel = 1
    end
    if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
        pcall(function()
            o.Font = Enum.Font.Code
            o.TextSize = 14
            o.TextColor3 = C.text
        end)
    end
    if o:IsA("TextButton") then pcall(function() o.AutoButtonColor = false end) end
    for k, v in pairs(props or {}) do
        local ok, err = pcall(function() o[k] = v end)
        if not ok then dbg("make prop fail:", class, k, err) end
    end
    o.Parent = parent
    return o
end

local function list(parent, pad, horizontal)
    return make("UIListLayout", parent, {
        Padding = UDim.new(0, pad), SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
    })
end

local function gradient(o)
    pcall(function()
        make("UIGradient", o, {
            Rotation = 90,
            Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175)),
        })
    end)
end

local function fade(o, color)
    pcall(function()
        Tween:Create(o, TweenInfo.new(0.12), { BackgroundColor3 = color }):Play()
    end)
end

local function button(parent, props)
    local b = make("TextButton", parent, props)
    gradient(b)
    connect(b.MouseEnter,      function() fade(b, C.hover); b.BorderColor3 = C.accent end)
    connect(b.MouseLeave,      function() fade(b, C.item);  b.BorderColor3 = C.line   end)
    connect(b.MouseButton1Down,function() fade(b, C.dark)  end)
    connect(b.MouseButton1Up,  function() fade(b, C.hover) end)
    return b
end

local function isClick(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch
end

local active
local listening = false

local function draggable(o, fn)
    connect(o.InputBegan, function(i)
        if isClick(i) then active = fn; fn(i.Position) end
    end)
end

local function register(flag, api)
    if flag then
        Library.options[flag] = api
        Library.flags[flag] = api.value
    end
end

local function update(api, flag, value, callback)
    api.value = value
    if flag then Library.flags[flag] = value end
    if callback then _spawn(callback, value) end
end

-- ============ UNLOAD ============
function Library:Unload()
    active = nil
    for _, c in ipairs(self.connections) do pcall(function() c:Disconnect() end) end
    _clear(self.connections)
    if self.gui then pcall(function() self.gui:Destroy() end) end
    self.gui = nil
end

-- ============ NOTIFY ============
function Library:Notify(text, duration)
    if not self.notes then return end
    local n = make("TextLabel", self.notes, {
        Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.bg,
        BorderColor3 = C.accent, Text = tostring(text), TextWrapped = true,
    })
    _delay(duration or 3, function() pcall(function() n:Destroy() end) end)
end

-- ============ CONFIG ============
function Library:SaveConfig(name)
    if not writefile then return false end
    local data = {}
    for flag, v in pairs(self.flags) do
        if _typeof(v) == "Color3" then v = { color = { v.R, v.G, v.B } }
        elseif _typeof(v) == "EnumItem" then v = { key = v.Name } end
        data[flag] = v
    end
    return (pcall(writefile, name .. ".json", Http:JSONEncode(data)))
end

function Library:LoadConfig(name)
    if not readfile then return false end
    local ok, data = pcall(function() return Http:JSONDecode(readfile(name .. ".json")) end)
    if not ok then return false end
    for flag, v in pairs(data) do
        local option = self.options[flag]
        if option then
            if type(v) == "table" and v.color then v = Color3.new(_unpack(v.color))
            elseif type(v) == "table" and v.key then v = Enum.KeyCode[v.key] end
            option:Set(v)
        end
    end
    return true
end

-- ============ WINDOW ============
function Library:Window(title)
    dbg("Window() start")

    self.gui = make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), {
        Name = "RetroLib",
        ResetOnSpawn = false,
        DisplayOrder = 999999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })

    self.notes = make("Frame", self.gui, {
        AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12),
        Size = UDim2.fromOffset(260, 300), BackgroundTransparency = 1, BorderSizePixel = 0,
    })
    list(self.notes, 6).VerticalAlignment = Enum.VerticalAlignment.Bottom

    local main = make("Frame", self.gui, {
        Size = UDim2.fromOffset(580, 440), Position = UDim2.new(0.5, -290, 0.5, -220),
        BackgroundColor3 = C.bg, BorderSizePixel = 2, Active = true,
    })
    local bar = make("TextLabel", main, {
        Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = C.dark, Active = true,
        Text = "  " .. (title or "RetroLib"), TextXAlignment = Enum.TextXAlignment.Left,
    })
    make("Frame", main, {
        Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 2),
        BackgroundColor3 = C.accent, BorderSizePixel = 0,
    })
    local tabBar = make("Frame", main, {
        Position = UDim2.fromOffset(8, 38), Size = UDim2.new(1, -16, 0, 26),
        BackgroundTransparency = 1, BorderSizePixel = 0,
    })
    list(tabBar, 4, true)

    local dragStart, startPos
    draggable(bar, function(p)
        if not dragStart then dragStart, startPos = p, main.Position end
        local d = p - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
            startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end)
    connect(UIS.InputChanged, function(i)
        if active and (i.UserInputType == Enum.UserInputType.MouseMovement
            or i.UserInputType == Enum.UserInputType.Touch) then
            active(i.Position)
        end
    end)
    connect(UIS.InputEnded, function(i)
        if isClick(i) then active, dragStart = nil, nil end
    end)
    connect(UIS.InputBegan, function(i, processed)
        if not processed and not listening and i.KeyCode == Library.toggleKey then
            main.Visible = not main.Visible
        end
    end)

    local Window, tabs = {}, {}

    function Window:Tab(name)
        local tabButton = make("TextButton", tabBar, {
            Size = UDim2.fromOffset(100, 26), Text = name, LayoutOrder = #tabs + 1,
            TextColor3 = #tabs == 0 and C.accent or C.dim,
        })
        gradient(tabButton)
        local page = make("ScrollingFrame", main, {
            Position = UDim2.fromOffset(8, 72), Size = UDim2.new(1, -16, 1, -80),
            BackgroundColor3 = C.dark, ScrollBarThickness = 4, ScrollBarImageColor3 = C.accent,
            CanvasSize = UDim2.new(), Visible = #tabs == 0,
        })
        list(page, 8)
        make("UIPadding", page, {
            PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
            PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 12),
        })
        table.insert(tabs, { button = tabButton, page = page })
        connect(tabButton.MouseButton1Click, function()
            for _, t in ipairs(tabs) do
                t.page.Visible = t.page == page
                t.button.TextColor3 = t.page == page and C.accent or C.dim
            end
        end)

        local Tab, order = {}, 0

        -- WICHTIG: manuelle Höhe statt AutomaticSize
        local function holder(height)
            order += 1
            local h = make("Frame", page, {
                Size = UDim2.new(1, 0, 0, height or 30),
                BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = order,
            })
            list(h, 4)
            return h
        end

        local function row(parent, text, height)
            return button(parent, { Size = UDim2.new(1, 0, 0, height or 30), Text = text })
        end

        function Tab:Section(text)
            make("TextLabel", holder(22), {
                Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, BorderSizePixel = 0,
                Text = "-- " .. text .. " --", TextColor3 = C.accent,
            })
        end

        function Tab:Label(text)
            local l = make("TextLabel", holder(22), {
                Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, BorderSizePixel = 0,
                Text = text, TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Left,
            })
            return { Set = function(_, t) l.Text = t end }
        end

        function Tab:Button(text, callback)
            local b = row(holder(32), text)
            connect(b.MouseButton1Click, function()
                dbg("Button click:", text)
                if callback then _spawn(callback) end
            end)
        end

        function Tab:Toggle(text, default, callback, flag)
            local b = row(holder(32), text)
            local box = make("Frame", b, {
                Position = UDim2.new(0, 8, 0.5, -8), Size = UDim2.fromOffset(16, 16),
            })
            local api = { value = default == true }
            local function render() fade(box, api.value and C.accent or C.dark) end
            function api:Set(v)
                update(self, flag, v == true, callback)
                render()
            end
            connect(b.MouseButton1Click, function() api:Set(not api.value) end)
            render()
            register(flag, api)
            return api
        end

        function Tab:Slider(text, min, max, default, callback, flag)
            local b = row(holder(38), "", 36)
            local fill = make("Frame", b, {
                BackgroundColor3 = C.accent, BackgroundTransparency = 0.5, BorderSizePixel = 0,
            })
            local api = { value = math.clamp(default or min, min, max) }
            local function render()
                fill.Size = UDim2.fromScale((api.value - min) / math.max(max - min, 1), 1)
                b.Text = text .. ": " .. api.value
            end
            function api:Set(v)
                v = math.clamp(math.floor(v + 0.5), min, max)
                if v == self.value then return end
                update(self, flag, v, callback)
                render()
            end
            draggable(b, function(p)
                local rel = (p.X - b.AbsolutePosition.X) / math.max(b.AbsoluteSize.X, 1)
                api:Set(min + (max - min) * math.clamp(rel, 0, 1))
            end)
            render()
            register(flag, api)
            return api
        end

        function Tab:Dropdown(text, options, default, callback, flag)
            local h = holder(32)
            local head = row(h, "")
            local drop = make("Frame", h, {
                Size = UDim2.new(1, 0, 0, #options * 26 + 4),
                BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
            })
            list(drop, 2)
            local api = { value = default or options[1] }
            local function render()
                head.Text = text .. ": " .. tostring(api.value) .. (drop.Visible and "  [-]" or "  [+]")
            end
            function api:Set(v)
                update(self, flag, v, callback)
                render()
            end
            for i, option in ipairs(options) do
                local b = row(drop, tostring(option), 24)
                b.LayoutOrder = i
                connect(b.MouseButton1Click, function()
                    drop.Visible = false
                    h.Size = UDim2.new(1, 0, 0, 32)
                    api:Set(option)
                end)
            end
            connect(head.MouseButton1Click, function()
                drop.Visible = not drop.Visible
                h.Size = UDim2.new(1, 0, 0, drop.Visible and (32 + #options * 26 + 4) or 32)
                render()
            end)
            render()
            register(flag, api)
            return api
        end

        function Tab:Textbox(placeholder, callback, flag)
            local box = make("TextBox", holder(32), {
                Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.bg, Text = "",
                PlaceholderText = placeholder, ClearTextOnFocus = false,
            })
            local api = { value = "" }
            function api:Set(v)
                box.Text = tostring(v)
                update(self, flag, box.Text, callback)
            end
            connect(box.FocusLost, function() api:Set(box.Text) end)
            register(flag, api)
            return api
        end

        function Tab:Keybind(text, default, callback, flag)
            local b = row(holder(32), "")
            local api = { value = default or Enum.KeyCode.E }
            local waiting = false
            local function render()
                b.Text = text .. ": [" .. (waiting and "..." or api.value.Name) .. "]"
            end
            function api:Set(key)
                update(self, flag, key)
                render()
            end
            connect(b.MouseButton1Click, function()
                if listening then return end
                waiting, listening = true, true
                render()
            end)
            connect(UIS.InputBegan, function(i, processed)
                if waiting then
                    if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
                    waiting = false
                    _defer(function() listening = false end)
                    if i.KeyCode ~= Enum.KeyCode.Escape then api:Set(i.KeyCode) else render() end
                elseif not processed and not listening and i.KeyCode == api.value then
                    if callback then _spawn(callback) end
                end
            end)
            render()
            register(flag, api)
            return api
        end

        function Tab:ColorPicker(text, default, callback, flag)
            local h = holder(32)
            local head = row(h, text)
            local preview = make("Frame", head, {
                Position = UDim2.new(1, -44, 0.5, -8), Size = UDim2.fromOffset(34, 16),
            })
            local panel = make("Frame", h, {
                Size = UDim2.new(1, 0, 0, 160), BackgroundColor3 = C.bg, Visible = false,
            })
            local wheel = make("Frame", panel, {
                Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(128, 128),
                BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
            })
            for x = 0, 31 do
                for y = 0, 31 do
                    local dx, dy = x * 4 + 2 - 64, y * 4 + 2 - 64
                    local r = math.sqrt(dx * dx + dy * dy)
                    if r <= 64 then
                        make("Frame", wheel, {
                            Position = UDim2.fromOffset(x * 4, y * 4), Size = UDim2.fromOffset(4, 4),
                            BorderSizePixel = 0,
                            BackgroundColor3 = Color3.fromHSV((math.atan2(dy, dx) / (2 * math.pi)) % 1, r / 64, 1),
                        })
                    end
                end
            end
            local marker = make("Frame", wheel, {
                Size = UDim2.fromOffset(8, 8), AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 2, ZIndex = 2,
            })
            local shade = make("Frame", panel, {
                Position = UDim2.fromOffset(164, 16), Size = UDim2.fromOffset(20, 128),
                BackgroundColor3 = Color3.new(1, 1, 1), Active = true,
            })
            local shadeColor = make("UIGradient", shade, { Rotation = 90 })
            local shadeMark = make("Frame", shade, {
                AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, 6, 0, 3),
                BackgroundColor3 = C.text,
            })
            local info = make("TextLabel", panel, {
                Position = UDim2.fromOffset(200, 16), Size = UDim2.fromOffset(110, 24),
                BackgroundColor3 = C.dark,
            })

            local api = { value = default or C.accent }
            local hue, sat, val = api.value:ToHSV()
            local function render()
                local color = api.value
                preview.BackgroundColor3 = color
                pcall(function()
                    shadeColor.Color = ColorSequence.new(Color3.fromHSV(hue, sat, 1), Color3.new(0, 0, 0))
                end)
                shadeMark.Position = UDim2.fromScale(0.5, 1 - val)
                marker.Position = UDim2.fromOffset(64 + math.cos(hue * 2 * math.pi) * sat * 64,
                    64 + math.sin(hue * 2 * math.pi) * sat * 64)
                info.Text = string.format("#%02X%02X%02X", math.floor(color.R * 255 + 0.5),
                    math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5))
            end
            local function apply()
                update(api, flag, Color3.fromHSV(hue, sat, val), callback)
                render()
            end
            function api:Set(color)
                hue, sat, val = color:ToHSV()
                update(self, flag, color, callback)
                render()
            end
            draggable(wheel, function(p)
                local d = Vector2.new(p.X, p.Y) - wheel.AbsolutePosition - Vector2.new(64, 64)
                hue = (math.atan2(d.Y, d.X) / (2 * math.pi)) % 1
                sat = math.min(d.Magnitude / 64, 1)
                apply()
            end)
            draggable(shade, function(p)
                val = 1 - math.clamp((p.Y - shade.AbsolutePosition.Y) / 128, 0, 1)
                apply()
            end)
            connect(head.MouseButton1Click, function()
                panel.Visible = not panel.Visible
                h.Size = UDim2.new(1, 0, 0, panel.Visible and (32 + 160) or 32)
            end)
            render()
            register(flag, api)
            return api
        end

        return Tab
    end

    return Window
end

dbg("loaded OK")
return Library
