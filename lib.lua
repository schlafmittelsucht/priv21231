-- OldLib: "sieht aus wie 2017, fühlt sich an wie Informant.wtf"
-- Instance-basiert, keine Drawing-API nötig.

local Players = game:GetService("Players")
local UIS     = game:GetService("UserInputService")
local Tween   = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

local Library = {}
Library.windows    = {}
Library.flags      = {}
Library.options    = {}
Library.themes     = {}
Library.notifications = {}
Library.indicators = {}
Library.connections = {}
Library.open       = false
Library.hasInit    = false
Library.cheatname  = "oldlib"
Library.gamename   = "universal"
Library.toggleKey  = Enum.KeyCode.RightShift

-- ============ ALTE FARBEN (2017-Style) ============
local THEME = {
    Accent              = Color3.fromRGB(255, 65, 65),
    Background          = Color3.fromRGB(25, 25, 25),
    Border              = Color3.fromRGB(0, 0, 0),
    Border1             = Color3.fromRGB(70, 70, 70),
    Border2             = Color3.fromRGB(45, 45, 45),
    Border3             = Color3.fromRGB(15, 15, 15),
    PrimaryText         = Color3.fromRGB(230, 230, 230),
    GroupBackground     = Color3.fromRGB(25, 25, 25),
    SelectedTabBg       = Color3.fromRGB(25, 25, 25),
    UnselectedTabBg     = Color3.fromRGB(18, 18, 18),
    SelectedTabText     = Color3.fromRGB(245, 245, 245),
    UnselectedTabText   = Color3.fromRGB(145, 145, 145),
    SectionBackground   = Color3.fromRGB(25, 25, 25),
    OptionText1         = Color3.fromRGB(245, 245, 245),
    OptionText2         = Color3.fromRGB(195, 195, 195),
    OptionText3         = Color3.fromRGB(145, 145, 145),
    OptionBorder1       = Color3.fromRGB(70, 70, 70),
    OptionBorder2       = Color3.fromRGB(0, 0, 0),
    OptionBackground    = Color3.fromRGB(35, 35, 35),
    RiskyText           = Color3.fromRGB(175, 21, 21),
    RiskyTextEnabled    = Color3.fromRGB(255, 41, 41),
}
Library.theme = {}
for k, v in pairs(THEME) do Library.theme[k] = v end

Library.themes = {
    { name = "Old_Default", theme = THEME },
    { name = "Old_Blue", theme = (function()
        local t = {}
        for k, v in pairs(THEME) do t[k] = v end
        t.Accent = Color3.fromRGB(60, 130, 220)
        return t
    end)() },
}

-- ============ HELFER ============
local function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do
        pcall(function() o[k] = v end)
    end
    o.Parent = parent
    return o
end

local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(Library.connections, c)
    return c
end

local function addBorder(parent, color)
    return make("UIStroke", {
        Color = color or Library.theme.Border1,
        Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function makeButton(parent, text, height)
    local b = make("TextButton", {
        Size = UDim2.new(1, 0, 0, height or 22),
        BackgroundColor3 = Library.theme.OptionBackground,
        BorderSizePixel = 0,
        Text = text or "",
        TextColor3 = Library.theme.OptionText2,
        TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.SourceSans,
        TextSize = 14,
        AutoButtonColor = false,
        Parent = parent,
    })
    addBorder(b, Library.theme.OptionBorder1)
    make("UIPadding", { PaddingLeft = UDim.new(0, 6) }, b)
    return b
end

-- ============ INIT ============
function Library:init()
    if self.hasInit then return end
    self.hasInit = true

    local gui = make("ScreenGui", {
        Name = "OldLib",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Parent = (syn and syn.protect_gui) and CoreGui or Players.LocalPlayer:WaitForChild("PlayerGui"),
    })
    self.gui = gui
    gui.Enabled = false

    -- Notifications-Container
    self.notifHolder = make("Frame", {
        Size = UDim2.new(0, 300, 1, 0),
        Position = UDim2.new(1, -310, 0, 0),
        BackgroundTransparency = 1,
        Parent = gui,
    }, gui)
    make("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        Padding = UDim.new(0, 4),
    }, self.notifHolder)

    -- Toggle-Key
    connect(UIS.InputBegan, function(input, gpe)
        if gpe then return end
        if input.KeyCode == Library.toggleKey then
            Library:SetOpen(not Library.open)
        end
    end)

    self:SetTheme(Library.themes[1].theme)
end

function Library:SetTheme(theme)
    for k, v in pairs(theme) do self.theme[k] = v end
    -- bestehende Objekte neu färben
    for _, w in pairs(self.windows) do
        if w._recolor then w:_recolor() end
    end
end

-- ============ OPEN/CLOSE ============
function Library:SetOpen(bool)
    self.open = bool
    if self.gui then self.gui.Enabled = bool end
end

-- ============ NOTIFICATION ============
function Library:SendNotification(message, time, color)
    if not self.hasInit then self:init() end
    time = time or 4
    local frame = make("Frame", {
        Size = UDim2.new(0, 300, 0, 26),
        BackgroundColor3 = self.theme.Background,
        BorderSizePixel = 0,
        Parent = self.notifHolder,
    })
    addBorder(frame, self.theme.Border1)
    make("Frame", {
        Size = UDim2.new(0, 4, 1, 0),
        BackgroundColor3 = color or self.theme.Accent,
        BorderSizePixel = 0,
        Parent = frame,
    })
    make("TextLabel", {
        Size = UDim2.new(1, -12, 1, 0),
        Position = UDim2.new(0, 10, 0, 0),
        BackgroundTransparency = 1,
        Text = tostring(message),
        TextColor3 = self.theme.PrimaryText,
        Font = Enum.Font.SourceSans,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = frame,
    })
    task.delay(time, function()
        local t = Tween:Create(frame, TweenInfo.new(0.2), { BackgroundTransparency = 1 })
        t:Play()
        t.Completed:Connect(function() frame:Destroy() end)
    end)
end

-- ============ INDICATOR ============
function Library:NewIndicator(data)
    if not self.hasInit then self:init() end
    local ind = {
        title = data.title or "indicator",
        enabled = data.enabled ~= false,
        position = data.position or UDim2.new(0, 15, 0, 300),
        values = {},
        objects = {},
    }
    table.insert(self.indicators, ind)

    local bg = make("Frame", {
        Size = UDim2.new(0, 180, 0, 18),
        Position = ind.position,
        BackgroundColor3 = self.theme.Background,
        BorderSizePixel = 0,
        Parent = self.gui,
    })
    addBorder(bg, self.theme.Border2)
    make("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = self.theme.Accent,
        BorderSizePixel = 0,
        Parent = bg,
    })
    local title = make("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16),
        BackgroundTransparency = 1,
        Text = ind.title,
        TextColor3 = self.theme.PrimaryText,
        Font = Enum.Font.SourceSansBold,
        TextSize = 13,
        Parent = bg,
    })
    local list = make("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        Position = UDim2.new(0, 0, 0, 18),
        BackgroundTransparency = 1,
        Parent = bg,
    })
    make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, list)

    ind.objects = { bg = bg, title = title, list = list }
    bg.Visible = ind.enabled

    function ind:AddValue(v)
        local row = make("Frame", {
            Size = UDim2.new(1, 0, 0, 16),
            BackgroundColor3 = self.theme.OptionBackground,
            BorderSizePixel = 0,
            LayoutOrder = #self.values + 1,
            Parent = list,
        })
        addBorder(row, self.theme.OptionBorder1)
        local key = make("TextLabel", {
            Size = UDim2.new(0.5, 0, 1, 0),
            Position = UDim2.new(0, 4, 0, 0),
            BackgroundTransparency = 1,
            Text = tostring(v.key or ""),
            TextColor3 = self.theme.OptionText3,
            Font = Enum.Font.SourceSans,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = row,
        })
        local val = make("TextLabel", {
            Size = UDim2.new(0.5, -8, 1, 0),
            Position = UDim2.new(0.5, 4, 0, 0),
            BackgroundTransparency = 1,
            Text = tostring(v.value or ""),
            TextColor3 = self.theme.OptionText1,
            Font = Enum.Font.SourceSans,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Right,
            Parent = row,
        })
        local obj = { row = row, key = key, val = val, enabled = true }
        table.insert(self.values, obj)
        function obj:SetValue(s) val.Text = tostring(s) end
        function obj:SetKey(s)   key.Text = tostring(s) end
        function obj:SetEnabled(b) row.Visible = b end
        return obj
    end

    function ind:SetEnabled(b) self.enabled = b; bg.Visible = b end
    function ind:SetPosition(p) bg.Position = p end

    for k, v in pairs(data.values or {}) do
        ind:AddValue({ key = tostring(k), value = tostring(v) })
    end
    return ind
end

-- ============ WINDOW ============
function Library:NewWindow(data)
    if not self.hasInit then self:init() end

    local win = {
        title = data.title or "Window",
        open = false,
        tabs = {},
        selectedTab = nil,
        objects = {},
        _dragging = false,
    }
    table.insert(self.windows, win)

    local W, H = 520, 600
    local frame = make("Frame", {
        Size = UDim2.new(0, W, 0, H),
        Position = data.position or UDim2.new(0, 250, 0, 150),
        BackgroundColor3 = self.theme.Background,
        BorderSizePixel = 0,
        Visible = false,
        Parent = self.gui,
    })
    addBorder(frame, self.theme.Border2)
    addBorder(frame, self.theme.Border1) -- doppelter Rahmen, alt

    -- Titelzeile
    local titleBar = make("Frame", {
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundColor3 = self.theme.Background,
        BorderSizePixel = 0,
        Parent = frame,
    })
    make("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 1, -1),
        BackgroundColor3 = self.theme.Accent,
        BorderSizePixel = 0,
        Parent = titleBar,
    })
    local titleLabel = make("TextLabel", {
        Size = UDim2.new(1, -40, 1, 0),
        Position = UDim2.new(0, 8, 0, 0),
        BackgroundTransparency = 1,
        Text = win.title,
        TextColor3 = self.theme.PrimaryText,
        Font = Enum.Font.SourceSansBold,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = titleBar,
    })
    local closeBtn = make("TextButton", {
        Size = UDim2.new(0, 22, 0, 18),
        Position = UDim2.new(1, -26, 0, 3),
        BackgroundColor3 = self.theme.OptionBackground,
        BorderSizePixel = 0,
        Text = "X",
        TextColor3 = self.theme.PrimaryText,
        Font = Enum.Font.SourceSansBold,
        TextSize = 14,
        Parent = titleBar,
    })
    addBorder(closeBtn, self.theme.Border1)
    connect(closeBtn.MouseButton1Click, function() Library:SetOpen(false) end)

    -- Tab-Leiste
    local tabBar = make("Frame", {
        Size = UDim2.new(1, 0, 0, 22),
        Position = UDim2.new(0, 0, 0, 24),
        BackgroundColor3 = self.theme.UnselectedTabBg,
        BorderSizePixel = 0,
        Parent = frame,
    })
    make("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 2),
    }, tabBar)

    -- Inhalt
    local content = make("Frame", {
        Size = UDim2.new(1, -8, 1, -24 - 22 - 8),
        Position = UDim2.new(0, 4, 0, 24 + 22 + 4),
        BackgroundColor3 = self.theme.GroupBackground,
        BorderSizePixel = 0,
        Parent = frame,
    })
    addBorder(content, self.theme.Border1)

    win.objects = {
        frame = frame, titleBar = titleBar, tabBar = tabBar,
        content = content, titleLabel = titleLabel,
    }

    -- Drag
    local dragStart, startPos
    connect(titleBar.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            win._dragging = true
            dragStart = input.Position
            startPos = frame.Position
        end
    end)
    connect(UIS.InputChanged, function(input)
        if win._dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local d = input.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y
            )
        end
    end)
    connect(UIS.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            win._dragging = false
        end
    end)

    function win:SetOpen(b)
        self.open = b
        frame.Visible = b
        if b and self.selectedTab then
            self.selectedTab:Select()
        end
    end

    function win:_recolor()
        frame.BackgroundColor3 = Library.theme.Background
        tabBar.BackgroundColor3 = Library.theme.UnselectedTabBg
        content.BackgroundColor3 = Library.theme.GroupBackground
        for _, tab in pairs(self.tabs) do
            if tab._recolor then tab:_recolor() end
        end
    end

    -- Tabs
    function win:AddTab(name, order)
        local tab = {
            name = name or "Tab",
            order = order or (#self.tabs + 1),
            sections = {},
            objects = {},
            selected = false,
        }
        table.insert(self.tabs, tab)

        local btn = make("TextButton", {
            Size = UDim2.new(0, 80, 1, 0),
            BackgroundColor3 = self.theme.UnselectedTabBg,
            BorderSizePixel = 0,
            Text = tab.name,
            TextColor3 = self.theme.UnselectedTabText,
            Font = Enum.Font.SourceSans,
            TextSize = 14,
            LayoutOrder = tab.order,
            AutoButtonColor = false,
            Parent = tabBar,
        })
        addBorder(btn, self.theme.Border1)

        local page = make("Frame", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Visible = false,
            Parent = content,
        })
        make("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 4),
        }, page)
        make("UIPadding", {
            PaddingTop = UDim.new(0, 4),
            PaddingBottom = UDim.new(0, 4),
            PaddingLeft = UDim.new(0, 4),
            PaddingRight = UDim.new(0, 4),
        }, page)

        tab.objects = { btn = btn, page = page }

        function tab:Select()
            for _, t in pairs(self.sections) do end
            for _, other in pairs(win.tabs) do
                other.selected = (other == tab)
                other.objects.page.Visible = other.selected
                other.objects.btn.BackgroundColor3 = other.selected
                    and Library.theme.SelectedTabBg
                    or Library.theme.UnselectedTabBg
                other.objects.btn.TextColor3 = other.selected
                    and Library.theme.SelectedTabText
                    or Library.theme.UnselectedTabText
            end
            win.selectedTab = tab
        end

        function tab:_recolor()
            btn.BackgroundColor3 = tab.selected and Library.theme.SelectedTabBg or Library.theme.UnselectedTabBg
            btn.TextColor3 = tab.selected and Library.theme.SelectedTabText or Library.theme.UnselectedTabText
            for _, sec in pairs(tab.sections) do
                if sec._recolor then sec:_recolor() end
            end
        end

        connect(btn.MouseButton1Click, function() tab:Select() end)

        -- Section
        function tab:AddSection(text, side, order)
            local sec = {
                text = tostring(text or ""),
                side = side or 1,
                order = order or (#tab.sections + 1),
                options = {},
                objects = {},
            }
            table.insert(tab.sections, sec)

            local holder = make("Frame", {
                Size = UDim2.new(1, 0, 0, 20),
                BackgroundColor3 = Library.theme.SectionBackground,
                BorderSizePixel = 0,
                LayoutOrder = sec.order,
                AutomaticSize = Enum.AutomaticSize.Y,
                Parent = page,
            })
            addBorder(holder, Library.theme.Border1)
            make("Frame", {
                Size = UDim2.new(0, 2, 0, 14),
                Position = UDim2.new(0, 0, 0, 3),
                BackgroundColor3 = Library.theme.Accent,
                BorderSizePixel = 0,
                Parent = holder,
            })
            local header = make("TextLabel", {
                Size = UDim2.new(1, -8, 0, 18),
                Position = UDim2.new(0, 8, 0, 1),
                BackgroundTransparency = 1,
                Text = sec.text,
                TextColor3 = Library.theme.PrimaryText,
                Font = Enum.Font.SourceSansBold,
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = holder,
            })
            local optHolder = make("Frame", {
                Size = UDim2.new(1, -8, 0, 0),
                Position = UDim2.new(0, 4, 0, 20),
                BackgroundTransparency = 1,
                AutomaticSize = Enum.AutomaticSize.Y,
                Parent = holder,
            })
            make("UIListLayout", {
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 2),
            }, optHolder)

            sec.objects = { holder = holder, header = header, optHolder = optHolder }

            function sec:_recolor()
                holder.BackgroundColor3 = Library.theme.SectionBackground
                header.TextColor3 = Library.theme.PrimaryText
                for _, opt in pairs(sec.options) do
                    if opt._recolor then opt:_recolor() end
                end
            end

            -- === Toggle ===
            function sec:AddToggle(d)
                local flag = d.flag
                local state = d.state == true
                local callback = d.callback or function() end

                local row = makeButton(optHolder, "", 22)
                local box = make("Frame", {
                    Size = UDim2.new(0, 12, 0, 12),
                    Position = UDim2.new(0, 4, 0.5, -6),
                    BackgroundColor3 = Library.theme.OptionBackground,
                    BorderSizePixel = 0,
                    Parent = row,
                })
                addBorder(box, Library.theme.OptionBorder1)
                local inner = make("Frame", {
                    Size = UDim2.new(1, -4, 1, -4),
                    Position = UDim2.new(0, 2, 0, 2),
                    BackgroundColor3 = Library.theme.Accent,
                    BorderSizePixel = 0,
                    Visible = state,
                    Parent = box,
                })
                local label = make("TextLabel", {
                    Size = UDim2.new(1, -30, 1, 0),
                    Position = UDim2.new(0, 22, 0, 0),
                    BackgroundTransparency = 1,
                    Text = d.text or "",
                    TextColor3 = state and Library.theme.OptionText1 or Library.theme.OptionText3,
                    Font = Enum.Font.SourceSans,
                    TextSize = 14,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Parent = row,
                })

                local obj = {
                    class = "toggle",
                    flag = flag,
                    state = state,
                    text = d.text or "",
                    callback = callback,
                    objects = { row = row, box = box, inner = inner, label = label },
                }
                if flag then
                    Library.flags[flag] = state
                    Library.options[flag] = obj
                end

                function obj:SetState(b, nocb)
                    self.state = b == true
                    inner.Visible = self.state
                    label.TextColor3 = self.state and Library.theme.OptionText1 or Library.theme.OptionText3
                    if flag then Library.flags[flag] = self.state end
                    if not nocb then task.spawn(callback, self.state) end
                end
                function obj:GetState() return self.state end
                function obj:_recolor()
                    label.TextColor3 = self.state and Library.theme.OptionText1 or Library.theme.OptionText3
                    inner.BackgroundColor3 = Library.theme.Accent
                end

                connect(row.MouseButton1Click, function() obj:SetState(not obj.state) end)

                table.insert(sec.options, obj)
                return obj
            end

            -- === Slider ===
            function sec:AddSlider(d)
                local flag = d.flag
                local min = d.min or 0
                local max = d.max or 100
                local value = d.value or min
                local inc = d.increment or 1
                local suffix = d.suffix or ""
                local callback = d.callback or function() end

                local row = makeButton(optHolder, "", 32)
                local label = make("TextLabel", {
                    Size = UDim2.new(1, -8, 0, 14),
                    Position = UDim2.new(0, 4, 0, 0),
                    BackgroundTransparency = 1,
                    Text = (d.text or "") .. ": " .. tostring(value) .. suffix,
                    TextColor3 = Library.theme.OptionText3,
                    Font = Enum.Font.SourceSans,
                    TextSize = 14,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Parent = row,
                })
                local bar = make("Frame", {
                    Size = UDim2.new(1, -16, 0, 8),
                    Position = UDim2.new(0, 8, 1, -12),
                    BackgroundColor3 = Library.theme.OptionBackground,
                    BorderSizePixel = 0,
                    Parent = row,
                })
                addBorder(bar, Library.theme.OptionBorder1)
                local fill = make("Frame", {
                    Size = UDim2.new((value - min) / math.max(max - min, 1), 0, 1, 0),
                    BackgroundColor3 = Library.theme.Accent,
                    BorderSizePixel = 0,
                    Parent = bar,
                })

                local obj = {
                    class = "slider",
                    flag = flag,
                    value = value, min = min, max = max, increment = inc,
                    callback = callback,
                    objects = { row = row, label = label, bar = bar, fill = fill },
                }
                if flag then
                    Library.flags[flag] = value
                    Library.options[flag] = obj
                end

                function obj:SetValue(v, nocb)
                    v = math.clamp(inc * math.floor(v / inc + 0.5), min, max)
                    self.value = v
                    fill.Size = UDim2.new((v - min) / math.max(max - min, 1), 0, 1, 0)
                    label.Text = (d.text or "") .. ": " .. tostring(v) .. suffix
                    if flag then Library.flags[flag] = v end
                    if not nocb then task.spawn(callback, v) end
                end
                function obj:GetValue() return self.value end
                function obj:_recolor()
                    fill.BackgroundColor3 = Library.theme.Accent
                    label.TextColor3 = Library.theme.OptionText3
                end

                local dragging = false
                local function fromInput(px)
                    local rel = (px - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1)
                    obj:SetValue(min + (max - min) * math.clamp(rel, 0, 1))
                end
                connect(row.InputBegan, function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1
                    or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                        fromInput(input.Position.X)
                    end
                end)
                connect(UIS.InputChanged, function(input)
                    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                    or input.UserInputType == Enum.UserInputType.Touch) then
                        fromInput(input.Position.X)
                    end
                end)
                connect(UIS.InputEnded, function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1
                    or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = false
                    end
                end)

                table.insert(sec.options, obj)
                return obj
            end

            -- === Button ===
            function sec:AddButton(d)
                local row = makeButton(optHolder, d.text or "Button", 22)
                row.TextXAlignment = Enum.TextXAlignment.Center
                row.TextColor3 = d.risky and Library.theme.RiskyText or Library.theme.OptionText2

                local obj = {
                    class = "button",
                    flag = d.flag,
                    text = d.text or "Button",
                    callback = d.callback or function() end,
                    objects = { row = row },
                }
                if d.flag then Library.options[d.flag] = obj end

                local clicked, counting = false, false
                connect(row.MouseButton1Click, function()
                    task.spawn(function()
                        if d.confirm then
                            if clicked then
                                clicked = false; counting = false
                                row.Text = obj.text
                                obj.callback()
                            else
                                clicked = true; counting = true
                                for i = 3, 1, -1 do
                                    if not counting then break end
                                    row.Text = "Confirm " .. obj.text .. "? " .. i
                                    task.wait(1)
                                end
                                clicked = false; counting = false
                                row.Text = obj.text
                            end
                        else
                            obj.callback()
                        end
                    end)
                end)

                function obj:SetText(s) self.text = s; row.Text = s end
                function obj:_recolor()
                    row.TextColor3 = d.risky and Library.theme.RiskyText or Library.theme.OptionText2
                end

                table.insert(sec.options, obj)
                return obj
            end

            -- === List (Dropdown) ===
            function sec:AddList(d)
                local flag = d.flag
                local values = d.values or {}
                local selected = d.value or d.selected or values[1] or "none"
                local multi = d.multi == true
                local callback = d.callback or function() end

                local row = makeButton(optHolder, "", 22)
                local label = make("TextLabel", {
                    Size = UDim2.new(1, -24, 1, 0),
                    Position = UDim2.new(0, 4, 0, 0),
                    BackgroundTransparency = 1,
                    Text = tostring(selected),
                    TextColor3 = Library.theme.OptionText2,
                    Font = Enum.Font.SourceSans,
                    TextSize = 14,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Parent = row,
                })
                local arrow = make("TextLabel", {
                    Size = UDim2.new(0, 16, 1, 0),
                    Position = UDim2.new(1, -18, 0, 0),
                    BackgroundTransparency = 1,
                    Text = "+",
                    TextColor3 = Library.theme.OptionText3,
                    Font = Enum.Font.SourceSansBold,
                    TextSize = 14,
                    Parent = row,
                })
                local drop = make("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    Position = UDim2.new(0, 0, 1, 2),
                    BackgroundColor3 = Library.theme.Background,
                    BorderSizePixel = 0,
                    Visible = false,
                    AutomaticSize = Enum.AutomaticSize.Y,
                    ZIndex = 50,
                    Parent = row,
                })
                addBorder(drop, Library.theme.Border1)
                make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 1) }, drop)

                local obj = {
                    class = "list",
                    flag = flag,
                    values = {},
                    selected = multi and {} or selected,
                    callback = callback,
                    objects = { row = row, label = label, arrow = arrow, drop = drop },
                }
                if flag then
                    Library.flags[flag] = obj.selected
                    Library.options[flag] = obj
                end

                local function refresh()
                    label.Text = typeof(obj.selected) == "table"
                        and (#obj.selected == 0 and "none" or table.concat(obj.selected, ", "))
                        or tostring(obj.selected)
                    for _, child in pairs(drop:GetChildren()) do
                        if child:IsA("TextButton") then child:Destroy() end
                    end
                    for i, v in pairs(obj.values) do
                        local b = make("TextButton", {
                            Size = UDim2.new(1, 0, 0, 18),
                            BackgroundColor3 = Library.theme.OptionBackground,
                            BorderSizePixel = 0,
                            Text = tostring(v),
                            TextColor3 = Library.theme.OptionText2,
                            Font = Enum.Font.SourceSans,
                            TextSize = 14,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            LayoutOrder = i,
                            AutoButtonColor = false,
                            Parent = drop,
                        })
                        make("UIPadding", { PaddingLeft = UDim.new(0, 4) }, b)
                        connect(b.MouseButton1Click, function()
                            if multi then
                                local found = table.find(obj.selected, v)
                                if found then table.remove(obj.selected, found) else table.insert(obj.selected, v) end
                            else
                                obj.selected = v
                                drop.Visible = false
                                arrow.Text = "+"
                            end
                            if flag then Library.flags[flag] = obj.selected end
                            refresh()
                            task.spawn(callback, obj.selected)
                        end)
                    end
                end

                function obj:Select(v)
                    obj.selected = v
                    refresh()
                    if flag then Library.flags[flag] = v end
                end
                function obj:AddValue(v) table.insert(obj.values, tostring(v)); refresh() end
                function obj:ClearValues() table.clear(obj.values); refresh() end
                function obj:_recolor()
                    label.TextColor3 = Library.theme.OptionText2
                    arrow.TextColor3 = Library.theme.OptionText3
                end

                for _, v in pairs(values) do table.insert(obj.values, tostring(v)) end
                refresh()

                connect(row.MouseButton1Click, function()
                    drop.Visible = not drop.Visible
                    arrow.Text = drop.Visible and "-" or "+"
                end)

                table.insert(sec.options, obj)
                return obj
            end

            -- === Color ===
            function sec:AddColor(d)
                local flag = d.flag
                local color = d.color or Color3.fromRGB(255, 255, 255)
                local trans = d.trans or 0
                local callback = d.callback or function() end

                local row = makeButton(optHolder, "", 22)
                local label = make("TextLabel", {
                    Size = UDim2.new(1, -40, 1, 0),
                    Position = UDim2.new(0, 4, 0, 0),
                    BackgroundTransparency = 1,
                    Text = d.text or "Color",
                    TextColor3 = Library.theme.OptionText3,
                    Font = Enum.Font.SourceSans,
                    TextSize = 14,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Parent = row,
                })
                local preview = make("Frame", {
                    Size = UDim2.new(0, 18, 0, 12),
                    Position = UDim2.new(1, -22, 0.5, -6),
                    BackgroundColor3 = color,
                    BorderSizePixel = 0,
                    Parent = row,
                })
                addBorder(preview, Library.theme.OptionBorder1)

                local obj = {
                    class = "color",
                    flag = flag,
                    color = color, trans = trans,
                    callback = callback,
                    objects = { row = row, label = label, preview = preview },
                }
                if flag then
                    Library.flags[flag] = color
                    Library.options[flag] = obj
                end
                function obj:SetColor(c, nocb)
                    self.color = c
                    preview.BackgroundColor3 = c
                    if flag then Library.flags[flag] = c end
                    if not nocb then task.spawn(callback, c, self.trans) end
                end
                function obj:SetTrans(t, nocb)
                    self.trans = t
                    if not nocb then task.spawn(callback, self.color, t) end
                end
                function obj:_recolor()
                    label.TextColor3 = Library.theme.OptionText3
                end

                connect(row.MouseButton1Click, function()
                    -- Simpler Farbwechsel: zufällige Farbe (alte Libs hatten keine Picker)
                    obj:SetColor(Color3.fromHSV(math.random(), 0.8, 1))
                end)

                table.insert(sec.options, obj)
                return obj
            end

            -- === Separator ===
            function sec:AddSeparator(d)
                local row = make("Frame", {
                    Size = UDim2.new(1, 0, 0, 14),
                    BackgroundTransparency = 1,
                    LayoutOrder = #sec.options + 1,
                    Parent = optHolder,
                })
                local line1 = make("Frame", {
                    Size = UDim2.new(0.5, -24, 0, 1),
                    Position = UDim2.new(0, 0, 0.5, 0),
                    BackgroundColor3 = Library.theme.OptionBorder1,
                    BorderSizePixel = 0,
                    Parent = row,
                })
                local line2 = make("Frame", {
                    Size = UDim2.new(0.5, -24, 0, 1),
                    Position = UDim2.new(0.5, 24, 0.5, 0),
                    BackgroundColor3 = Library.theme.OptionBorder1,
                    BorderSizePixel = 0,
                    Parent = row,
                })
                local text = make("TextLabel", {
                    Size = UDim2.new(1, 0, 1, 0),
                    BackgroundTransparency = 1,
                    Text = d.text or "",
                    TextColor3 = Library.theme.OptionText3,
                    Font = Enum.Font.SourceSans,
                    TextSize = 13,
                    Parent = row,
                })
                local obj = { class = "separator", objects = { row = row, text = text }, _recolor = function() end }
                table.insert(sec.options, obj)
                return obj
            end

            table.insert(sec.options, { class = "section_end" })
            return sec
        end

        -- ersten Tab automatisch wählen
        if #win.tabs == 1 then tab:Select() end
        return tab
    end

    return win
end

-- ============ UNLOAD ============
function Library:Unload()
    for _, c in pairs(self.connections) do pcall(function() c:Disconnect() end) end
    table.clear(self.connections)
    if self.gui then self.gui:Destroy() end
    table.clear(self.windows)
    self.hasInit = false
    self.open = false
end

return Library
