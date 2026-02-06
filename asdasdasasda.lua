local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local Library = {}
Library.__index = Library

local function tween(obj, info, props)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

local function new(className, props)
	local inst = Instance.new(className)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	return inst
end

local function addCorner(inst, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 10)
	c.Parent = inst
	return c
end

local function addStroke(inst, thickness, color, transparency)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness or 1
	s.Color = color or Color3.fromRGB(255, 255, 255)
	s.Transparency = transparency or 0.6
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

local function addPadding(inst, l, r, t, b)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, l or 10)
	p.PaddingRight = UDim.new(0, r or 10)
	p.PaddingTop = UDim.new(0, t or 10)
	p.PaddingBottom = UDim.new(0, b or 10)
	p.Parent = inst
	return p
end

local function clamp01(x)
	if x < 0 then return 0 end
	if x > 1 then return 1 end
	return x
end

local DefaultTheme = {
	Accent   = Color3.fromRGB(255, 36, 143), -- hot pink
	Background = Color3.fromRGB(14, 14, 16),
	Panel    = Color3.fromRGB(18, 18, 22),
	Panel2   = Color3.fromRGB(22, 22, 28),
	Text     = Color3.fromRGB(235, 235, 240),
	SubText  = Color3.fromRGB(170, 170, 180),
	Stroke   = Color3.fromRGB(60, 60, 72),
	Widget   = Color3.fromRGB(24, 24, 32),
	Widget2  = Color3.fromRGB(30, 30, 40),
}

--////////////////////////////////////////////////////////////////
-- Tab class
local Tab = {}
Tab.__index = Tab

local function makeScroller(parent, theme)
	local sc = new("ScrollingFrame", {
		Size = UDim2.new(1,0,1,0),
		CanvasSize = UDim2.new(0,0,0,0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = theme.Accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = parent,
		Visible = false
	})
	addPadding(sc,14,14,14,14)

	local layout = Instance.new("UIListLayout", sc)
	layout.Padding = UDim.new(0,12)

	return sc
end


local function makeSection(theme, titleText)
	local holder = new("Frame", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = theme.Panel2,
		BorderSizePixel = 0
	})
	addCorner(holder, 12)
	addStroke(holder, 1, theme.Stroke, 0.6)
	addPadding(holder, 12, 12, 10, 10)

	local title = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		Text = titleText or "Section",
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = theme.Accent,
		Parent = holder
	})

	local body = new("Frame", {
		Name = "Body",
		Size = UDim2.new(1, 0, 1, -22),
		Position = UDim2.new(0, 0, 0, 22),
		BackgroundTransparency = 1,
		Parent = holder
	})

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 10)
	layout.Parent = body

	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		holder.Size = UDim2.new(1, 0, 0, 22 + layout.AbsoluteContentSize.Y + 14)
	end)

	return holder, body
end

function Tab:_select()
	for _, t in ipairs(self.Library.Tabs) do
		t.Selected = false
		t.Button.TextColor3 = self.Library.Theme.SubText
		t.Underline.BackgroundTransparency = 1
		t.Left.Visible = false
		t.Right.Visible = false
	end

	self.Selected = true
	self.Button.TextColor3 = self.Library.Theme.Accent
	self.Underline.BackgroundColor3 = self.Library.Theme.Accent
	self.Underline.BackgroundTransparency = 0

	if UserInputService.TouchEnabled then
	self.Left.Visible = true
	self.Right.Visible = false
else
	self.Left.Visible = true
	self.Right.Visible = true
end


	self.Library.CurrentTab = self
end

--////////////////////////////////////////////////////////////////
-- Library constructor
function Library.new(config)
	config = config or {}
	local self = setmetatable({}, Library)

	self.Theme = {}
	for k, v in pairs(DefaultTheme) do self.Theme[k] = v end
	if config.Theme then
		for k, v in pairs(config.Theme) do self.Theme[k] = v end
	end

	self.Title = config.Title or ".gg/limitless"
	self.Subtitle = config.Subtitle or ""
	self.ToggleKey = config.ToggleKey or Enum.KeyCode.RightShift

	local isMobile = UserInputService.TouchEnabled
	self.Size = isMobile and UDim2.fromScale(0.95,0.9) or (config.Size or UDim2.fromOffset(920,520))

	self.Tabs = {}
	self.CurrentTab = nil
	self.Visible = true

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	self.Gui = new("ScreenGui", {
		Name = "LimitlessUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
		Parent = playerGui
	})

	self.Main = new("Frame", {
		Name = "Main",
		Size = self.Size,
		Position = UDim2.fromScale(0.5,0.5),
		AnchorPoint = Vector2.new(0.5,0.5),
		BackgroundColor3 = self.Theme.Background,
		BorderSizePixel = 0,
		Parent = self.Gui
	})
	addCorner(self.Main,14)
	addStroke(self.Main,1,self.Theme.Stroke,.35)

	self.Top = new("Frame", {
		Name="TopBar",
		Size=UDim2.new(1,0,0,54),
		BackgroundColor3=self.Theme.Panel,
		Parent=self.Main
	})
	addCorner(self.Top,14)
	self.BrandLabel = new("TextLabel", {
	Name = "Brand",
	Size = UDim2.new(0,220,1,0),
	Position = UDim2.new(0,16,0,0),
	BackgroundTransparency = 1,
	Text = self.Title,
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBold,
	TextSize = 20,
	TextColor3 = self.Theme.Accent,
	Parent = self.Top
})

self.SubtitleLabel = new("TextLabel", {
	Name = "Subtitle",
	Size = UDim2.new(0,340,1,0),
	Position = UDim2.new(0,240,0,0),
	BackgroundTransparency = 1,
	Text = self.Subtitle,
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.Gotham,
	TextSize = 14,
	TextColor3 = self.Theme.SubText,
	Parent = self.Top
})


	-- 🔥 DRAG FIX (PC + MOBILE)
	do
		local dragging=false
		local dragStart
		local startPos

		self.Top.InputBegan:Connect(function(input)
			if input.UserInputType==Enum.UserInputType.MouseButton1
			or input.UserInputType==Enum.UserInputType.Touch then
				dragging=true
				dragStart=input.Position
				startPos=self.Main.Position
			end
		end)

		self.Top.InputEnded:Connect(function(input)
			if input.UserInputType==Enum.UserInputType.MouseButton1
			or input.UserInputType==Enum.UserInputType.Touch then
				dragging=false
			end
		end)

		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement
			or input.UserInputType==Enum.UserInputType.Touch) then
				local delta=input.Position-dragStart
				self.Main.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+delta.X,startPos.Y.Scale,startPos.Y.Offset+delta.Y)
			end
		end)
	end
	self.TabBar = new("Frame", {
	Name="TabBar",
	Size=UDim2.new(1,-24,0,34),
	Position=UDim2.new(0,12,0,54),
	BackgroundColor3=self.Theme.Panel,
	BorderSizePixel=0,
	Parent=self.Main
})
addCorner(self.TabBar,12)
addStroke(self.TabBar,1,self.Theme.Stroke,.55)
addPadding(self.TabBar,10,10,6,6)

self.TabList = new("Frame", {
	Size=UDim2.new(1,0,1,0),
	BackgroundTransparency=1,
	Parent=self.TabBar
})

local tabLayout=Instance.new("UIListLayout",self.TabList)
tabLayout.FillDirection=Enum.FillDirection.Horizontal
tabLayout.Padding=UDim.new(0,10)

self.Content=new("Frame",{
	Size=UDim2.new(1,-24,1,-100),
	Position=UDim2.new(0,12,0,88),
	BackgroundTransparency=1,
	Parent=self.Main
})

self.LeftPanel=new("Frame",{Size=UDim2.new(.5,-8,1,0),BackgroundColor3=self.Theme.Panel,Parent=self.Content})
self.RightPanel=new("Frame",{Size=UDim2.new(.5,-8,1,0),Position=UDim2.new(.5,8,0,0),BackgroundColor3=self.Theme.Panel,Parent=self.Content})

addCorner(self.LeftPanel,12)
addCorner(self.RightPanel,12)

self.LeftPanel.ClipsDescendants=false
self.RightPanel.ClipsDescendants=false

if UserInputService.TouchEnabled then
	self.LeftPanel.Size=UDim2.new(1,0,1,0)
	self.RightPanel.Visible=false
end

--// MOBILE FLOAT BUTTON
if UserInputService.TouchEnabled then
	local toggleBtn = new("Frame", {
		Size = UDim2.fromOffset(44,44),
		Position = UDim2.new(0, 10, 0, 80),
		BackgroundColor3 = self.Theme.Accent,
		BorderSizePixel = 0,
		Parent = self.Gui,
		ZIndex = 10
	})
	addCorner(toggleBtn, 999)
	addStroke(toggleBtn, 1, Color3.fromRGB(255,255,255), 0.3)

	local icon = new("TextLabel", {
		Size = UDim2.new(1,0,1,0),
		BackgroundTransparency = 1,
		Text = "≡",
		Font = Enum.Font.GothamBold,
		TextSize = 22,
		TextColor3 = Color3.fromRGB(255,255,255),
		Parent = toggleBtn,
		ZIndex = 11
	})

	local button = new("TextButton", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1,0,1,0),
		Text = "",
		Parent = toggleBtn,
		ZIndex = 12
	})

	-- toggle UI
	button.MouseButton1Click:Connect(function()
		self.Visible = not self.Visible
		self.Main.Visible = self.Visible
	end)

	-- drag button
	do
		local dragging = false
		local dragStart
		local startPos

		button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = toggleBtn.Position
			end
		end)

		button.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)

		UserInputService.InputChanged:Connect(function(input)
			if dragging and input.UserInputType == Enum.UserInputType.Touch then
				local delta = input.Position - dragStart
				toggleBtn.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end)
	end
end

-- PC Toggle Key Connection
if not UserInputService.TouchEnabled then
	UserInputService.InputBegan:Connect(function(input, gameProcessedEvent)
		if input.KeyCode == self.ToggleKey and not gameProcessedEvent then
			self.Visible = not self.Visible
			self.Main.Visible = self.Visible
		end
	end)
end

	return self
end -- closes Library.new


function Library:SetTitle(text)
	self.Title = text
	if self.BrandLabel then
		self.BrandLabel.Text = text
	end
end

function Library:SetSubtitle(text)
	self.Subtitle = text
	if self.SubtitleLabel then
		self.SubtitleLabel.Text = text
	end
end

function Library:SetAccent(color3)
	self.Theme.Accent = color3
	if self.BrandLabel then
		self.BrandLabel.TextColor3 = color3
	end
	for _, tab in ipairs(self.Tabs) do
		if tab.Selected then
			tab.Button.TextColor3 = color3
			tab.Underline.BackgroundColor3 = color3
			tab.Underline.BackgroundTransparency = 0
		end
		-- update scroller scrollbar tint
		if tab.Left then tab.Left.ScrollBarImageColor3 = color3 end
		if tab.Right then tab.Right.ScrollBarImageColor3 = color3 end
	end
end

function Library:AddTab(name)
	local tab = setmetatable({}, Tab)
	tab.Library = self
	tab.Name = name or "Tab"
	tab.Selected = false

	tab.Button = new("TextButton", {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Text = tab.Name,
		Font = Enum.Font.GothamSemibold,
		TextSize = 15,
		TextColor3 = self.Theme.SubText,
		Parent = self.TabList
	})
	tab.Button.Size = UDim2.fromOffset(math.max(70, tab.Button.TextBounds.X + 10), 22)

	tab.Underline = new("Frame", {
		Size = UDim2.new(1, 0, 0, 3),
		Position = UDim2.new(0, 0, 1, 3),
		BackgroundColor3 = self.Theme.Accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = tab.Button
	})
	addCorner(tab.Underline, 3)

	tab.Left = makeScroller(self.LeftPanel, self.Theme)
	tab.Right = makeScroller(self.RightPanel, self.Theme)
	self.LeftPanel.ClipsDescendants = false
self.RightPanel.ClipsDescendants = false

if UserInputService.TouchEnabled then
	self.LeftPanel.Size = UDim2.new(1,0,1,0)
	self.RightPanel.Visible = false
end


	tab.Button.MouseEnter:Connect(function()
		if not tab.Selected then
			tween(tab.Button, TweenInfo.new(0.12), {TextColor3 = Color3.fromRGB(210, 210, 220)})
		end
	end)
	tab.Button.MouseLeave:Connect(function()
		if not tab.Selected then
			tween(tab.Button, TweenInfo.new(0.12), {TextColor3 = self.Theme.SubText})
		end
	end)

	tab.Button.MouseButton1Click:Connect(function()
		tab:_select()
	end)

	table.insert(self.Tabs, tab)
	if #self.Tabs == 1 then
		tab:_select()
	end

	--//////////// Section API
	

		--//////////// Section API
function tab:AddSection(side, title)
	-- self here is the TAB, so theme must come from the parent Library
	local theme = self.Library.Theme

	local isMobile = UserInputService.TouchEnabled
local useRight = string.lower(side or "left") == "right"

local target
if isMobile then
	target = self.Left -- stack everything in one column on phones
else
	target = useRight and self.Right or self.Left
end

	local section, body = makeSection(theme, title)
	section.Parent = target

	local sectionApi = {}

	function sectionApi:AddButton(text, callback)
		callback = callback or function() end

		local b = new("TextButton", {
			AutoButtonColor = false,
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundColor3 = theme.Widget,
			Text = text or "Button",
			Font = Enum.Font.GothamSemibold,
			TextSize = 14,
			TextColor3 = theme.Text,
			BorderSizePixel = 0,
			Parent = body
		})
		addCorner(b, 10)
		addStroke(b, 1, theme.Stroke, 0.65)

		b.MouseEnter:Connect(function()
			tween(b, TweenInfo.new(0.12), {BackgroundColor3 = theme.Widget2})
		end)
		b.MouseLeave:Connect(function()
			tween(b, TweenInfo.new(0.12), {BackgroundColor3 = theme.Widget})
		end)

		b.MouseButton1Click:Connect(function()
			task.spawn(callback)
		end)

		return b
	end

	function sectionApi:AddToggle(text, default, callback)
		callback = callback or function(_) end
		local state = default and true or false

		local row = new("Frame", {
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundColor3 = theme.Widget,
			BorderSizePixel = 0,
			Parent = body
		})
		addCorner(row, 10)
		addStroke(row, 1, theme.Stroke, 0.65)
		addPadding(row, 12, 12, 8, 8)

		new("TextLabel", {
			Size = UDim2.new(1, -52, 1, 0),
			BackgroundTransparency = 1,
			Text = text or "Toggle",
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextColor3 = theme.Text,
			Parent = row
		})

		local box = new("Frame", {
			Size = UDim2.fromOffset(34, 18),
			Position = UDim2.new(1, -34, 0.5, -9),
			BackgroundColor3 = theme.Panel2,
			BorderSizePixel = 0,
			Parent = row
		})
		addCorner(box, 999)
		addStroke(box, 1, theme.Stroke, 0.65)

		local knob = new("Frame", {
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(0, 2, 0.5, -7),
			BackgroundColor3 = theme.SubText,
			BorderSizePixel = 0,
			Parent = box
		})
		addCorner(knob, 999)

		local function render()
			if state then
				tween(box, TweenInfo.new(0.12), {BackgroundColor3 = theme.Accent})
				tween(knob, TweenInfo.new(0.12), {
					Position = UDim2.new(1, -16, 0.5, -7),
					BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				})
			else
				tween(box, TweenInfo.new(0.12), {BackgroundColor3 = theme.Panel2})
				tween(knob, TweenInfo.new(0.12), {
					Position = UDim2.new(0, 2, 0.5, -7),
					BackgroundColor3 = theme.SubText
				})
			end
		end

		render()

		local click = new("TextButton", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Text = "",
			Parent = row
		})

		click.MouseButton1Click:Connect(function()
			state = not state
			render()
			task.spawn(callback, state)
		end)

		local api = {}
		function api:Set(v)
			state = v and true or false
			render()
			task.spawn(callback, state)
		end
		function api:Get()
			return state
		end

		return api
	end

	function sectionApi:AddSlider(text, min, max, default, callback)
		callback = callback or function(_) end
		min = tonumber(min) or 0
		max = tonumber(max) or 100
		if max == min then max = min + 1 end
		local value = math.clamp(tonumber(default) or min, min, max)

		local row = new("Frame", {
			Size = UDim2.new(1, 0, 0, 54),
			BackgroundColor3 = theme.Widget,
			BorderSizePixel = 0,
			Parent = body
		})
		addCorner(row, 10)
		addStroke(row, 1, theme.Stroke, 0.65)
		addPadding(row, 12, 12, 10, 10)

		new("TextLabel", {
			Size = UDim2.new(1, -80, 0, 18),
			BackgroundTransparency = 1,
			Text = text or "Slider",
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextColor3 = theme.Text,
			Parent = row
		})

		local valLabel = new("TextLabel", {
			Size = UDim2.new(0, 70, 0, 18),
			Position = UDim2.new(1, -70, 0, 0),
			BackgroundTransparency = 1,
			Text = tostring(value),
			TextXAlignment = Enum.TextXAlignment.Right,
			Font = Enum.Font.GothamSemibold,
			TextSize = 14,
			TextColor3 = theme.SubText,
			Parent = row
		})

		local bar = new("Frame", {
			Size = UDim2.new(1, 0, 0, 10),
			Position = UDim2.new(0, 0, 0, 30),
			BackgroundColor3 = theme.Panel2,
			BorderSizePixel = 0,
			Parent = row
		})
		addCorner(bar, 999)
		addStroke(bar, 1, theme.Stroke, 0.7)

		local fill = new("Frame", {
			Size = UDim2.new(0, 0, 1, 0),
			BackgroundColor3 = theme.Accent,
			BorderSizePixel = 0,
			Parent = bar
		})
		addCorner(fill, 999)

		local knob = new("Frame", {
			Size = UDim2.fromOffset(16, 16),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BorderSizePixel = 0,
			Parent = bar
		})
		addCorner(knob, 999)
		addStroke(knob, 1, theme.Stroke, 0.55)

		local drag = new("TextButton", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Text = "",
			Parent = bar
		})

		local function setFromAlpha(a, fire)
			a = math.clamp(a, 0, 1)
			local newVal = min + (max - min) * a
			newVal = math.floor(newVal + 0.5)
			value = math.clamp(newVal, min, max)

			valLabel.Text = tostring(value)
			fill.Size = UDim2.new(a, 0, 1, 0)
			knob.Position = UDim2.new(a, 0, 0.5, 0)

			if fire then task.spawn(callback, value) end
		end

		setFromAlpha((value - min) / (max - min), false)

		local dragging = false

local function update(xPos)
	local absPos = bar.AbsolutePosition.X
	local absSize = bar.AbsoluteSize.X
	setFromAlpha((xPos - absPos) / absSize, true)
end

drag.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1
	or inp.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		update(inp.Position.X)
	end
end)

drag.InputEnded:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1
	or inp.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)

UserInputService.InputChanged:Connect(function(inp)
	if dragging and (
		inp.UserInputType == Enum.UserInputType.MouseMovement
		or inp.UserInputType == Enum.UserInputType.Touch
	) then
		update(inp.Position.X)
	end
end)

		local api = {}
		function api:Set(v)
			v = math.clamp(tonumber(v) or min, min, max)
			setFromAlpha((v - min) / (max - min), true)
		end
		function api:Get()
			return value
		end
		return api
	end

	function sectionApi:AddDropdown(text, options, default, callback)
			callback = callback or function(_) end
			options = options or {}
			local current = default or options[1] or "None"
			local open = false

			local row = new("Frame", {
				Size = UDim2.new(1, 0, 0, 42),
				BackgroundColor3 = theme.Widget,
				BorderSizePixel = 0,
				Parent = body,
				ClipsDescendants = true
			})
			addCorner(row, 10)
			addStroke(row, 1, theme.Stroke, 0.65)
			addPadding(row, 12, 12, 10, 10)

			new("TextLabel", {
				Size = UDim2.new(1, -120, 0, 18),
				BackgroundTransparency = 1,
				Text = text or "Dropdown",
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.Gotham,
				TextSize = 14,
				TextColor3 = theme.Text,
				Parent = row
			})

			local currentLabel = new("TextLabel", {
				Size = UDim2.new(0, 110, 0, 18),
				Position = UDim2.new(1, -110, 0, 0),
				BackgroundTransparency = 1,
				Text = tostring(current),
				TextXAlignment = Enum.TextXAlignment.Right,
				Font = Enum.Font.GothamSemibold,
				TextSize = 14,
				TextColor3 = theme.SubText,
				Parent = row
			})

			local listHolder = new("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				Position = UDim2.new(0, 0, 0, 24),
				BackgroundTransparency = 1,
				Parent = row,
				Visible = false
			})

			local layout = new("UIListLayout", {
				Padding = UDim.new(0, 8),
				Parent = listHolder
			})

			local function rebuild()
				for _, ch in ipairs(listHolder:GetChildren()) do
					if ch:IsA("TextButton") then
						ch:Destroy()
					end
				end

				for _, opt in ipairs(options) do
					local b = new("TextButton", {
						AutoButtonColor = false,
						Size = UDim2.new(1, 0, 0, 28),
						BackgroundColor3 = theme.Widget2,
						BorderSizePixel = 0,
						Text = tostring(opt),
						Font = Enum.Font.Gotham,
						TextSize = 13,
						TextColor3 = theme.Text,
						Parent = listHolder
					})
					addCorner(b, 8)
					addStroke(b, 1, theme.Stroke, 0.7)

					b.MouseEnter:Connect(function()
						tween(b, TweenInfo.new(0.12), {BackgroundColor3 = theme.Panel2})
					end)
					b.MouseLeave:Connect(function()
						tween(b, TweenInfo.new(0.12), {BackgroundColor3 = theme.Widget2})
					end)

					b.MouseButton1Click:Connect(function()
						current = opt
						currentLabel.Text = tostring(current)
						task.spawn(callback, current)
					end)
				end
			end

			rebuild()

			layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
				if open then
					listHolder.Size = UDim2.new(1, 0, 0, layout.AbsoluteContentSize.Y)
					row.Size = UDim2.new(1, 0, 0, 42 + layout.AbsoluteContentSize.Y)
				end
			end)

			local click = new("TextButton", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 24),
				Text = "",
				Parent = row
			})

			local function setOpen(v)
				open = v
				if open then
					listHolder.Visible = true
					listHolder.Size = UDim2.new(1, 0, 0, layout.AbsoluteContentSize.Y)
					tween(row, TweenInfo.new(0.15), {Size = UDim2.new(1, 0, 0, 42 + layout.AbsoluteContentSize.Y)})
				else
					tween(row, TweenInfo.new(0.15), {Size = UDim2.new(1, 0, 0, 42)})
					listHolder.Size = UDim2.new(1, 0, 0, 0)
					listHolder.Visible = false
				end
			end

			click.MouseButton1Click:Connect(function()
				setOpen(not open)
			end)

			local api = {}
			function api:SetOptions(newOptions)
				options = newOptions or {}
				rebuild()
				current = options[1] or "None"
				currentLabel.Text = tostring(current)
			end
			function api:Set(v)
				current = v
				currentLabel.Text = tostring(current)
				task.spawn(callback, current)
			end
			function api:Get()
				return current
			end

			return api
		end
        
	return sectionApi
end
	return tab
end
