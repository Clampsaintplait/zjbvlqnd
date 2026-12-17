--!strict
local GuiService = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

export type Card = {
	title: string,
	role: string,
	passive: string,
	color: Color3,
	base: { string },
	ult: { string },
}
type Cards = { [string]: Card }
type Send = (string, string?) -> ()
type Page = "Roster" | "Settings"

local player = Players.LocalPlayer
local Hud = {}

local INK = Color3.fromHex("101020")
local NIGHT = Color3.fromHex("19192F")
local INDIGO = Color3.fromHex("272741")
local EDGE = Color3.fromHex("625D78")
local PAPER = Color3.fromHex("FFF1D9")
local MIST = Color3.fromHex("C8C6DB")
local GOLD = Color3.fromHex("F8C873")
local BRASS = Color3.fromHex("BC8047")
local JADE = Color3.fromHex("92EBCB")
local CORAL = Color3.fromHex("FF937D")

local BODY = Font.fromEnum(Enum.Font.BuilderSansMedium)
local BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)
local DISPLAY = Font.fromName("BuilderSans", Enum.FontWeight.ExtraBold, Enum.FontStyle.Italic)
local QUICK = TweenInfo.new(0.09, Enum.EasingStyle.Quad)
local ENTER = TweenInfo.new(0.19, Enum.EasingStyle.Quad)
local STILL = TweenInfo.new(0)
local px, rel, dim = UDim2.fromOffset, UDim2.fromScale, UDim2.new
local FULL = rel(1, 1)
local CENTER = Vector2.new(0.5, 0.5)

local function animate(target: Instance, properties: { [string]: unknown }, timing: TweenInfo?)
	TweenService:Create(target, if GuiService.ReducedMotionEnabled then STILL else timing or ENTER, properties):Play()
end

local function number(source: Instance?, name: string, fallback: number?): number
	local value = if source then source:GetAttribute(name) else nil
	return if type(value) == "number" then value else fallback or 0
end

local function write(target: TextLabel, value: string)
	if target.Text ~= value then
		target.Text = value
	end
end

local function place(obj: GuiObject, position: UDim2, size: UDim2, anchor: Vector2?)
	obj.AnchorPoint = anchor or Vector2.zero
	obj.Position = position
	obj.Size = size
end

local function frame(parent: Instance?, name: string, tint: Color3?, size: UDim2?, position: UDim2?): Frame
	local obj = Instance.new("Frame")
	obj.Name = name
	obj.Size = size or FULL
	obj.Position = position or UDim2.new()
	obj.BackgroundColor3 = tint or INK
	obj.BackgroundTransparency = if tint then 0 else 1
	obj.BorderSizePixel = 0
	obj.Parent = parent
	return obj
end

local function label(parent: Instance, name: string, value: string, size: number, tint: Color3?, font: Font?): TextLabel
	local obj = Instance.new("TextLabel")
	obj.Name = name
	obj.Size = FULL
	obj.BackgroundTransparency = 1
	obj.FontFace = font or BOLD
	obj.Text = value
	obj.TextColor3 = tint or PAPER
	obj.TextSize = size
	obj.Parent = parent
	return obj
end

local function fit(obj: TextLabel, align: Enum.TextXAlignment?)
	obj.TextXAlignment = align or Enum.TextXAlignment.Center
	local bounds = Instance.new("UITextSizeConstraint")
	bounds.MinTextSize = 12
	bounds.MaxTextSize = obj.TextSize
	bounds.Parent = obj
	obj.TextScaled = true
end

local function stroke(obj: GuiObject, tint: Color3, width: number?): UIStroke
	local outline = Instance.new("UIStroke")
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outline.Color = tint
	outline.LineJoinMode = Enum.LineJoinMode.Miter
	outline.Thickness = width or 1
	outline.Parent = obj
	return outline
end

local function gloss(obj: GuiObject, angle: number)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = angle
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("A7A1CE"))
	gradient.Parent = obj
end

local function round(obj: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = obj
end

local function button(parent: Instance, name: string, action: (() -> ())?, tint: Color3?): TextButton
	local obj = Instance.new("TextButton")
	obj.Name = name
	obj.Size = FULL
	obj.Text = ""
	obj.BackgroundColor3 = tint or NIGHT
	obj.AutoButtonColor = false
	obj.BorderSizePixel = 0
	local border = stroke(obj, EDGE)
	obj:GetPropertyChangedSignal("GuiState"):Connect(function()
		local state = obj.GuiState
		local color = if state == Enum.GuiState.Hover then GOLD elseif state == Enum.GuiState.Press then PAPER else EDGE
		animate(border, { Color = color, Thickness = if state == Enum.GuiState.Press then 2 else 1 }, QUICK)
	end)
	if action then
		obj.Activated:Connect(function()
			action()
		end)
	end
	obj.Parent = parent
	return obj
end

local function mark(parent: Instance, x: number, y: number, w: number, h: number, angle: number, tint: Color3): Frame
	local line = frame(parent, "Inlay", tint, px(w, h), dim(0.5, x, 0.5, y))
	line.AnchorPoint = CENTER
	line.Rotation = angle
	return line
end

local function ring(parent: Instance, diameter: number, tint: Color3, thickness: number?): Frame
	local disc = frame(parent, "Orbit", nil, px(diameter, diameter), rel(0.5, 0.5))
	disc.AnchorPoint = CENTER
	round(disc)
	stroke(disc, tint, thickness)
	return disc
end

-- The four-point seal on the Starfall Bell, and the five houses' variations.
local function crest(parent: Instance, position: UDim2, tint: Color3, house: string?)
	local badge = frame(parent, "Crest", INK, px(32, 32), position)
	badge.AnchorPoint = CENTER
	round(badge)
	stroke(badge, tint)
	local function etch(x: number, y: number, w: number, h: number, angle: number)
		mark(badge, x, y, w, h, angle, tint)
	end

	if house == "Mira" then
		for _, s in { -1, 1 } do
			etch(6 * s, -4, 15, 2, 32 * s)
			etch(6 * s, 4, 15, 2, -32 * s)
		end
		etch(0, 0, 7, 7, 45)
	elseif house == "Rook" then
		etch(0, -7, 24, 3, 0)
		etch(0, -1, 19, 2, 0)
		for _, s in { -1, 1 } do
			etch(6 * s, 2, 3, 17, -6 * s)
		end
		etch(0, 4, 4, 4, 45)
	elseif house == "Kite" then
		for _, s in { -1, 1 } do
			etch(6 * s, -4, 17, 3, -40 * s)
			etch(4 * s, 3, 12, 2, -40 * s)
		end
		etch(0, 9, 4, 4, 45)
	elseif house == "Vesper" then
		round(mark(badge, -1, 0, 22, 22, 0, tint))
		round(mark(badge, 3, -3, 19, 19, 0, INK))
		etch(4, -4, 7, 7, 45)
	elseif house == "Flint" then
		etch(0, -6, 9, 9, 45)
		etch(-6, 4, 8, 8, 45)
		etch(6, 4, 8, 8, 45)
	else
		etch(0, 0, 38, 2, 0)
		etch(0, 0, 2, 38, 0)
		etch(0, 0, 13, 13, 45)
		mark(badge, 0, 0, 6, 6, 45, INK)
	end
end

local function stack(parent: Instance, gap: number)
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, gap)
	list.Parent = parent
end

local function sheet(parent: Instance, name: string): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = name
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarImageColor3 = BRASS
	list.ScrollBarThickness = 3
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	place(list, px(12, 70), dim(1, -20, 1, -82))
	stack(list, 8)
	list.Parent = parent
	return list
end

local HELP = {
	{ "M1", "Strike" },
	{ "1 – 4", "Techniques" },
	{ "Q", "Dash · Evade when down" },
	{ "F", "Hold to guard" },
	{ "R", "Special" },
	{ "G", "Awaken at full meter" },
	{ "Shift", "Camera lock" },
	{ "C", "Fighter roster" },
	{ "H", "Settings" },
}

local function settingsPage(parent: Instance, send: Send)
	local list = sheet(parent, "Settings")
	local switches: { [string]: TextLabel } = {}
	for i, setting in { { "Shake", "Camera shake" }, { "Sound", "Sound effects" }, { "Debris", "Debris effects" } } do
		local key = setting[1]
		local row = button(list, key, function()
			send("Setting", key)
		end, INDIGO)
		row.Size = dim(1, -8, 0, 48)
		row.LayoutOrder = i
		local name = label(row, "Label", setting[2], 16)
		place(name, px(14, 0), dim(1, -96, 1, 0))
		name.TextXAlignment = Enum.TextXAlignment.Left
		local state = label(row, "State", "", 14, INK)
		place(state, dim(1, -72, 0.5, -13), px(60, 26))
		state.BackgroundTransparency = 0
		switches[key] = state
	end
	local title = label(list, "Controls", "CONTROLS", 14, GOLD)
	title.Size = dim(1, -8, 0, 28)
	title.LayoutOrder = 4
	title.TextXAlignment = Enum.TextXAlignment.Left
	for i, hint in HELP do
		local row = frame(list, "Binding", nil, dim(1, -8, 0, 26))
		row.LayoutOrder = i + 4
		local key = label(row, "Key", hint[1], 14, GOLD)
		key.Size = px(60, 26)
		key.BackgroundColor3 = INDIGO
		key.BackgroundTransparency = 0
		local action = label(row, "Action", hint[2], 15, PAPER, BODY)
		place(action, px(76, 0), dim(1, -76, 1, 0))
		fit(action, Enum.TextXAlignment.Left)
	end
	local function refresh()
		for key, state in switches do
			local on = player:GetAttribute(key) ~= false
			local text = if on then "ON" else "OFF"
			if state.Text ~= text then
				state.Text = text
				animate(state, { BackgroundColor3 = if on then GOLD else MIST }, QUICK)
			end
		end
	end
	return list, refresh
end

local function rosterPage(parent: Instance, cards: Cards, order: { string }, choose: (string) -> ())
	local list = sheet(parent, "Roster")
	local stats = label(list, "Record", "", 14, MIST)
	stats.Size = dim(1, -8, 0, 24)
	fit(stats)
	local preview = frame(list, "Preview", nil, dim(1, -8, 0, 0))
	preview.AutomaticSize = Enum.AutomaticSize.Y
	preview.Visible = false
	stack(preview, 8)
	local passive = label(preview, "Passive", "", 15, PAPER, BODY)
	passive.LayoutOrder = 1
	passive.Size = dim(1, 0, 0, 0)
	passive.AutomaticSize = Enum.AutomaticSize.Y
	passive.TextWrapped = true
	passive.TextXAlignment = Enum.TextXAlignment.Left
	local moves = frame(preview, "Moves", nil, dim(1, 0, 0, 0))
	moves.AutomaticSize = Enum.AutomaticSize.Y
	moves.LayoutOrder = 2
	local function column(title: string, side: number): TextLabel
		local heading = label(moves, "Heading", title, 13, GOLD)
		place(heading, rel(side, 0), dim(0.5, -6, 0, 18))
		heading.TextXAlignment = Enum.TextXAlignment.Left
		local lines = label(moves, "Techniques", "", 14, MIST)
		place(lines, dim(side, 0, 0, 22), dim(0.5, -6, 0, 0))
		lines.AutomaticSize = Enum.AutomaticSize.Y
		lines.TextXAlignment = Enum.TextXAlignment.Left
		lines.TextWrapped = true
		lines.LineHeight = 1.18
		return lines
	end
	local base = column("BASE", 0)
	local ult = column("ASCENDED", 0.5)
	local inspected, equipped = "", ""
	local apply = button(preview, "Choose", function()
		choose(if inspected == equipped then "" else inspected)
	end, GOLD)
	apply.LayoutOrder = 3
	apply.Size = dim(1, 0, 0, 44)
	local caption = label(apply, "Action", "", 16, INK)
	gloss(apply, 25)
	local rows: { [string]: { button: TextButton, active: TextLabel, rail: Frame } } = {}

	local function moveList(names: { string }): string
		local lines = {}
		for i, move in names do
			table.insert(lines, string.format("%d   %s", i, move))
		end
		return table.concat(lines, "\n")
	end

	local function inspect(name: string)
		local row = rows[name]
		local card = cards[name]
		if not row or not card then
			return
		end
		inspected = name
		for key, other in rows do
			other.rail.Visible = key == name
			animate(other.button, { BackgroundColor3 = if key == name then INDIGO else NIGHT }, QUICK)
		end
		passive.Text = card.role .. "   /   " .. card.passive
		base.Text = moveList(card.base)
		ult.Text = moveList(card.ult)
		preview.LayoutOrder = row.button.LayoutOrder + 1
		preview.Visible = true
		caption.Text = if equipped == name then "Return to arena" else "Select " .. name
		list.CanvasPosition = Vector2.new(0, (row.button.LayoutOrder / 2 - 1) * 62)
	end

	local function add(name: string, card: Card)
		local row = button(list, name, function()
			inspect(name)
		end)
		row.Size = dim(1, -8, 0, 54)
		local tint = card.color:Lerp(PAPER, 0.16)
		local rail = frame(row, "Selected", tint, dim(0, 3, 1, 0))
		crest(row, dim(0, 30, 0.5, 0), tint, name)
		local fighter = label(row, "Fighter", string.upper(name), 20, PAPER, DISPLAY)
		place(fighter, px(60, 4), dim(1, -138, 0, 24))
		fit(fighter, Enum.TextXAlignment.Left)
		local title = label(row, "Title", card.title, 14, tint)
		place(title, px(60, 28), dim(1, -68, 0, 20))
		fit(title, Enum.TextXAlignment.Left)
		local active = label(row, "Equipped", "IN PLAY", 12, GOLD)
		place(active, dim(1, -72, 0, 6), px(64, 20))
		rows[name] = { button = row, active = active, rail = rail }
	end

	local function refresh(fighter: string, opening: boolean)
		local count = 0
		local first = ""
		for _, name in order do
			local card = cards[name]
			if not card or name == "Atlas" then
				continue
			end
			if not rows[name] then
				add(name, card)
			end
			count += 1
			if count == 1 then
				first = name
			end
			local row = rows[name]
			row.button.LayoutOrder = count * 2
			row.active.Visible = name == fighter
		end
		for name, row in rows do
			row.button.Visible = cards[name] ~= nil and table.find(order, name) ~= nil
		end
		if count == 0 then
			write(stats, "Waiting for fighters…")
			inspected = ""
			preview.Visible = false
			return
		end
		write(
			stats,
			string.format(
				"%d KILLS     /     %d WINS     /     %d DAMAGE",
				number(player, "Kills"),
				number(player, "Wins"),
				number(player, "TotalDamage")
			)
		)
		if opening or not rows[inspected] or not rows[inspected].button.Visible or equipped ~= fighter then
			equipped = fighter
			inspect(if rows[fighter] and rows[fighter].button.Visible then fighter else first)
		end
	end
	return list, refresh
end

local function drawer(root: Frame, send: Send, cards: Cards, order: { string }, onOpen: (boolean) -> ())
	local host = frame(root, "Drawer")
	host.Visible = false
	host.ZIndex = 5
	local shade = Instance.new("TextButton")
	shade.Name = "Dismiss"
	shade.Text = ""
	shade.Size = FULL
	shade.BackgroundColor3 = INK
	shade.BorderSizePixel = 0
	shade.Selectable = false
	shade.Modal = true
	shade.AutoButtonColor = false
	shade.Parent = host
	local panel = frame(host, "Lacquer", INK)
	panel.ZIndex = 2
	panel.Active = true
	panel.SelectionGroup = true
	panel.AnchorPoint = Vector2.new(0, 0.5)
	stroke(panel, BRASS)
	frame(panel, "Rule", GOLD, dim(0.28, 0, 0, 3))
	crest(panel, px(34, 34), GOLD)
	local brand = label(panel, "School", "BELLFALL", 12, GOLD)
	place(brand, px(64, 11), dim(1, -124, 0, 16))
	brand.TextXAlignment = Enum.TextXAlignment.Left
	local title = label(panel, "Title", "", 26, PAPER, DISPLAY)
	place(title, px(64, 25), dim(1, -124, 0, 32))
	fit(title, Enum.TextXAlignment.Left)
	local current: Page? = nil
	local function close()
		host.Visible = false
		current = nil
		local focused = GuiService.SelectedObject
		if focused and focused:IsDescendantOf(host) then
			GuiService.SelectedObject = nil
		end
		onOpen(false)
	end
	shade.Activated:Connect(close)
	local cross = button(panel, "Close", close)
	place(cross, dim(1, -56, 0, 10), px(44, 44))
	for _, angle in { -45, 45 } do
		mark(cross, 0, 0, 21, 2, angle, PAPER)
	end
	local roster, refreshRoster = rosterPage(panel, cards, order, function(name)
		if name ~= "" then
			send("Select", name)
		end
		close()
	end)
	local settings, refreshSettings = settingsPage(panel, send)
	local function update(fighter: string, opening: boolean)
		if current == "Roster" then
			refreshRoster(fighter, opening)
		elseif current == "Settings" then
			refreshSettings()
		end
	end
	local function toggle(page: Page, fighter: string)
		if current == page then
			close()
			return
		end
		current = page
		onOpen(true)
		host.Visible = true
		title.Text = if page == "Roster" then "Fighter roster" else "Settings"
		roster.Visible = page == "Roster"
		settings.Visible = page == "Settings"
		settings.CanvasPosition = Vector2.zero
		update(fighter, true)
		local target = dim(0, 12, 0.5, 0)
		panel.Position = target - px(32, 0)
		shade.BackgroundTransparency = 1
		animate(panel, { Position = target })
		animate(shade, { BackgroundTransparency = 0.46 })
		if Input.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = cross
		end
	end
	local function layout(width: number, height: number)
		panel.Size = px(math.min(492, width - 24), math.min(638, height - 24))
	end
	return { layout = layout, toggle = toggle, update = update }
end

-- Leave the lower corners to Roblox. In portrait the action row lifts above both thumb zones.
local function geometry(w: number, h: number, touch: boolean)
	local portrait = touch and w <= h
	local large = math.min(w, h) >= 450 and w >= 500
	local bottom = if large then 224 else 116
	local side = math.min(if large then 192 else 132, (w - 200) / 2)
	local margin = if touch then 8 else 16
	local short = h < 310 or (portrait and h < 560)
	local maxPad = if portrait then (if short then 44 else 54) else math.clamp(math.floor((side - 24) / 2), 44, 64)
	local pad = math.clamp(math.floor((h - bottom - 46) / 2), 44, maxPad)
	local padTop = h - bottom - (if portrait then pad else pad * 2 + 8)
	local deckWidth = math.min(544, w - 2 * (if touch and not portrait then side else margin))
	local slotHeight = if short then 56 elseif touch then 64 else 70
	local slotY = (if portrait then padTop - 8 elseif touch then h - 10 else h - 42) - slotHeight
	local meterHeight = if touch then 44 else 50
	local meterY = slotY - meterHeight - 6
	local raised = meterY < h * 0.5 + 26
	if raised then
		meterY = margin + 52
	end
	return {
		w = w,
		h = h,
		touch = touch,
		portrait = portrait,
		margin = margin,
		pad = pad,
		padTop = padTop,
		deckWidth = deckWidth,
		slotY = slotY,
		slotHeight = slotHeight,
		meterY = meterY,
		meterHeight = meterHeight,
		raised = raised,
	}
end
type Layout = typeof(geometry(1280, 720, false))

local function rowItem(obj: GuiObject, i: number)
	local t = (i - 1) / 4
	place(obj, dim(t, t * 8, 0, 0), dim(0.25, -6, 1, 0))
end

local function skillButton(parent: Frame, index: number, send: Send)
	local key = tostring(index)
	local slot = button(parent, "Skill" .. key, function()
		send("Skill", key)
	end, INDIGO)
	rowItem(slot, index)
	slot.BackgroundTransparency = 0.08
	gloss(slot, 65)
	local wash = frame(slot, "Cooldown", INK)
	wash.BackgroundTransparency = 0.08
	wash.AnchorPoint = Vector2.new(0, 1)
	wash.Position = rel(0, 1)
	wash.Visible = false
	frame(wash, "Edge", EDGE, dim(1, 0, 0, 1))
	local hotkey = label(slot, "Key", key, 16, INK, DISPLAY)
	place(hotkey, px(6, 4), px(20, 18))
	hotkey.BackgroundTransparency = 0
	local cuts = frame(slot, "Cuts", nil, px(18, 16), dim(1, -24, 0, 5))
	mark(cuts, -3, 0, 2, 12, 30, EDGE)
	local slash = mark(cuts, 3, 0, 3, 12, 30, GOLD)
	local countdown = label(slot, "Seconds", "", 15, GOLD)
	place(countdown, px(27, 3), dim(1, -32, 0, 20))
	fit(countdown, Enum.TextXAlignment.Right)
	local title = label(slot, "Move", "", 17)
	place(title, px(4, 22), dim(1, -8, 1, -26))
	fit(title)
	local deadline, span = 0, 0
	local cdKey, spanKey = "CD" .. key, "Span" .. key

	local function update(character: Model?, now: number)
		local untilTime = number(character, cdKey)
		local total = number(character, spanKey)
		local remaining = untilTime - now
		local cooling = remaining > 0
		if deadline ~= untilTime or span ~= total or wash.Visible ~= cooling then
			deadline, span = untilTime, total
			wash.Visible = cooling
			cuts.Visible = not cooling
			title.TextColor3 = if cooling then MIST else PAPER
			if cooling then
				local fraction = if total > 0 then math.clamp(remaining / total, 0, 1) else 1
				wash.Size = rel(1, fraction)
				TweenService:Create(wash, TweenInfo.new(remaining, Enum.EasingStyle.Linear), { Size = rel(1, 0) })
					:Play()
			else
				countdown.Text = ""
			end
		end
		if cooling then
			write(countdown, string.format("%.1f", math.ceil(remaining * 10) / 10))
		end
	end
	local function setMove(name: string, tint: Color3)
		title.Text = name
		hotkey.BackgroundColor3 = tint
		slash.BackgroundColor3 = tint
	end
	return { update = update, setMove = setMove }
end

local RELICS = { "Null Prism", "Spirit Fan", "Thunder Orbit" }

local function identity(character: Model?, name: string, card: Card?, small: boolean): string
	local detail = ""
	if character then
		if name == "Mira" and character:GetAttribute("Barrier") ~= nil then
			detail = if character:GetAttribute("Barrier") then "Barrier on" else "Barrier off"
		elseif name == "Flint" then
			detail = RELICS[number(character, "Relic", 1)] or RELICS[1]
		elseif name == "Kite" then
			detail = string.format("Zone %d/4", number(character, "Zone"))
		elseif name == "Atlas" or name == "Vesper" and character:GetAttribute("Stability") ~= nil then
			detail = string.format("Stability %d", number(character, "Stability", 100))
		elseif card then
			detail = card.role
		end
	end
	if small and detail ~= "" then
		return detail
	end
	return string.upper(name) .. (if detail == "" then "" else "   /   " .. detail)
end

local function deck(root: Frame, send: Send, cards: Cards)
	local rack = frame(root, "Hotbar")
	local slots = {}
	for i = 1, 4 do
		table.insert(slots, skillButton(rack, i, send))
	end
	local meter = button(root, "Awaken", function()
		send("Awaken")
	end)
	gloss(meter, 15)
	local name = label(meter, "Fighter", "", 15)
	fit(name, Enum.TextXAlignment.Left)
	local resources = label(meter, "Resources", "", 14, MIST)
	fit(resources, Enum.TextXAlignment.Right)
	local key = label(meter, "Key", "G", 14, GOLD)
	place(key, dim(0, 10, 1, -23), px(20, 18))
	key.BackgroundTransparency = 0
	local action = label(meter, "Action", "", 14)
	place(action, dim(0, 36, 1, -25), px(76, 22))
	fit(action, Enum.TextXAlignment.Left)
	local track = frame(meter, "Gauge", EDGE, dim(1, -172, 0, 6), dim(0, 112, 1, -17))
	local fill = frame(track, "Charge", GOLD, rel(0, 1))
	gloss(fill, 180)
	for i = 1, 3 do
		frame(track, "Division", INK, dim(0, 2, 1, 0), rel(i / 4, 0))
	end
	local percent = label(meter, "Percent", "", 15, PAPER)
	place(percent, dim(1, -54, 1, -25), px(44, 22))
	percent.TextXAlignment = Enum.TextXAlignment.Right
	local legend = label(root, "Bindings", "", 14, MIST, BODY)
	legend.BackgroundColor3 = INK
	legend.BackgroundTransparency = 0.2
	legend.RichText = true
	fit(legend)
	local compact, small = false, false
	local lastMoves: { string }? = nil
	local charge = -1
	local lastStatus, lastDash = "", ""

	local function layout(g: Layout)
		local x = math.floor((g.w - g.deckWidth) / 2)
		place(rack, px(x, g.slotY), px(g.deckWidth, g.slotHeight))
		place(meter, px(x, g.meterY), px(g.deckWidth, g.meterHeight))
		compact = g.deckWidth < 400
		small = g.deckWidth < 278
		local section = if compact then 100 else 188
		local lineHeight = g.meterHeight - 24
		place(name, px(10, 0), dim(1, -section - 24, 0, lineHeight))
		place(resources, dim(1, -section - 10, 0, 0), px(section, lineHeight))
		place(legend, px(x, g.h - 36), px(g.deckWidth, 24))
		legend.Visible = not g.touch
	end
	local function update(character: Model?, fighter: string, atlas: boolean, now: number, dash: string)
		local risen = character ~= nil and character:GetAttribute("Ascended") == true
		local kit = if atlas then "Atlas" else fighter
		local card = cards[kit]
		local moves = if card then (if risen and not atlas then card.ult else card.base) else nil
		if lastMoves ~= moves then
			lastMoves = moves
			local tint = if card then card.color:Lerp(PAPER, 0.28) else GOLD
			name.TextColor3 = tint
			for i, slot in slots do
				slot.setMove(if moves then moves[i] or "—" else "—", tint)
			end
		end
		for _, slot in slots do
			slot.update(character, now)
		end
		write(name, identity(character, kit, card, small))
		local energy, guard = number(character, "Energy", 100), number(character, "Guard", 100)
		write(resources, string.format(if compact then "EN %d   GRD %d" else "Energy %d     Guard %d", energy, guard))
		local amount = math.clamp(number(character, "Meter"), 0, 100)
		if charge ~= amount then
			charge = amount
			animate(fill, { Size = rel(amount / 100, 1) }, QUICK)
			write(percent, string.format("%d%%", amount))
		end
		local status = if risen or atlas then "ASCENDED" elseif amount >= 100 then "READY" else "AWAKEN"
		if status ~= lastStatus then
			lastStatus = status
			local ready = status == "READY"
			action.Text = if ready then "AWAKEN" else status
			action.TextColor3 = if ready then GOLD else PAPER
			key.BackgroundColor3 = if ready then GOLD else INDIGO
			key.TextColor3 = if ready then INK else GOLD
			fill.BackgroundColor3 = if risen or atlas then CORAL else GOLD
		end
		if legend.Visible and lastDash ~= dash then
			lastDash = dash
			local text = "M1|Strike      Q|" .. dash .. "      F|Guard      R|Special      Shift|Lock"
			write(legend, (string.gsub(text, "(%w+)|", '<font color="#F8C873"><b>%1</b></font>  ')))
		end
	end
	return { layout = layout, update = update }
end

local function controls(root: Frame, send: Send, show: (Page) -> ())
	local roster = button(root, "Roster", function()
		show("Roster")
	end)
	crest(roster, px(26, 22), GOLD)
	local brand = label(roster, "School", "BELLFALL", 12, GOLD)
	place(brand, px(50, 3), px(66, 16))
	brand.TextXAlignment = Enum.TextXAlignment.Left
	local title = label(roster, "Title", "Roster", 19, PAPER, DISPLAY)
	place(title, px(50, 15), px(65, 26))
	title.TextXAlignment = Enum.TextXAlignment.Left
	local shortcut = label(roster, "Key", "C", 14)
	place(shortcut, dim(1, -34, 0, 10), px(24, 24))
	shortcut.BackgroundColor3 = INDIGO
	shortcut.BackgroundTransparency = 0
	local settings = button(root, "Settings", function()
		show("Settings")
	end)
	for i = -1, 1 do
		mark(settings, 0, i * 7, 22, 2, 0, PAPER)
		mark(settings, if i == 0 then 5 else -5, i * 7, 5, 5, 45, GOLD)
	end
	local lock = button(root, "CameraLock", function()
		send("Lock")
	end)
	local target = frame(lock, "Target", nil, px(18, 18), px(13, 4))
	ring(target, 14, PAPER)
	local dot = mark(target, 0, 0, 5, 5, 45, GOLD)
	local lockText = label(lock, "Action", "", 13)
	place(lockText, px(0, 22), px(44, 20))

	local pad = frame(root, "TouchActions")
	local actions, verbs = {}, {}
	for i, spec in
		{ { "Dash", "Q", "Dash" }, { "Special", "R", "Special" }, { "Block", "F", "Guard" }, { "M1", "M1", "Strike" } }
	do
		local primary = spec[1] == "M1"
		local obj = button(pad, spec[1], nil, if primary then GOLD else NIGHT)
		obj.BackgroundTransparency = if primary then 0 else 0.07
		local key = label(obj, "Key", spec[2], if primary then 21 else 18, if primary then INK else GOLD, DISPLAY)
		place(key, px(0, 1), dim(1, 0, 0.53, 0))
		local verb = label(obj, "Action", spec[3], 14, if primary then INK else PAPER)
		place(verb, rel(0, 0.5), dim(1, 0, 0.5, -2))
		fit(verb)
		if spec[1] ~= "Block" then
			obj.Activated:Connect(function()
				send(spec[1])
			end)
		end
		actions[i], verbs[i] = obj, verb
	end
	local guard = actions[3]
	local held: InputObject? = nil
	guard.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if not held and (kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1) then
			held = input
			guard.BackgroundColor3 = EDGE
			send("Block")
		end
	end)
	-- Track only the guard pointer. A second thumb may still be moving or dashing.
	local function release(input: InputObject?)
		local pointer = held
		if not pointer then
			return
		end
		if
			input
			and pointer ~= input
			and not (
				pointer.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == pointer.UserInputType
			)
		then
			return
		end
		held = nil
		guard.BackgroundColor3 = NIGHT
		send("StopBlock")
	end
	local function update(character: Model?, now: number): string
		local pointer = held
		if
			pointer
			and (
				pointer.UserInputState == Enum.UserInputState.Cancel
				or pointer.UserInputState == Enum.UserInputState.End
			)
		then
			release(nil)
		end
		local down = character and character:GetAttribute("Ragdoll")
		local remaining = math.ceil(number(character, "EvasiveUntil") - now)
		local dash = if down then (if remaining > 0 then "Evade " .. remaining else "Evade") else "Dash"
		write(verbs[1], dash)
		local locked = player:GetAttribute("CameraLock") == true
		write(lockText, if locked then "On" else "Lock")
		dot.Visible = locked
		return dash
	end
	local function layout(g: Layout)
		local m, rw = g.margin, if g.touch then 120 else 156
		place(roster, px(m, m), px(rw, 44))
		place(settings, px(m + rw + 8, m), px(44, 44))
		place(lock, px(m + rw + 60, m), px(44, 44))
		shortcut.Visible = not g.touch
		lock.Visible, pad.Visible = g.touch, g.touch
		if not g.touch then
			release(nil)
			return
		end
		local size = g.pad
		if g.portrait then
			place(pad, px((g.w - g.deckWidth) / 2, g.padTop), px(g.deckWidth, size))
			for i, obj in actions do
				rowItem(obj, i)
			end
		else
			local span = size * 2 + 8
			place(pad, px(g.w - m - span, g.padTop), px(span, span))
			for i, obj in actions do
				place(obj, px((i - 1) % 2 * (size + 8), (i - 1) // 2 * (size + 8)), px(size, size))
			end
		end
	end
	return { layout = layout, update = update, release = release }
end

local function burst(parent: Frame, initialScale: number)
	local scale = Instance.new("UIScale")
	scale.Parent = parent
	return function()
		parent.Visible = true
		if not GuiService.ReducedMotionEnabled then
			scale.Scale = initialScale
			animate(scale, { Scale = 1 })
		end
	end
end

local function timingRing(root: Frame)
	local target = frame(root, "Rhythm")
	target.AnchorPoint = CENTER
	target.Position = rel(0.5, 0.5)
	target.Visible = false
	local zoom = Instance.new("UIScale")
	zoom.Parent = target
	local guide = ring(target, 48, PAPER)
	guide.BackgroundTransparency = 0.9
	local sweep = ring(target, 96, GOLD, 2)
	local cue = label(target, "Beat", "NOW", 15, INK, DISPLAY)
	place(cue, dim(0.5, 0, 0.5, 24), px(46, 18), CENTER)
	cue.BackgroundTransparency = 0
	cue.BackgroundColor3 = JADE
	cue.ZIndex = 2
	for _, side in { -1, 1 } do
		mark(target, side * 24, 0, 10, 2, 0, PAPER)
		mark(target, 0, side * 24, 2, 10, 0, PAPER)
	end
	local startAt, endAt = 0, 0
	local function update(now: number)
		if now >= endAt then
			endAt = 0
		end
		local visible = startAt <= now and now < endAt
		target.Visible = visible
		if not visible then
			return
		end
		local remaining = endAt - 0.21 - now
		local progress = math.clamp(remaining / math.max(endAt - startAt - 0.21, 0.001), 0, 1)
		local size = 48 + 56 * progress
		sweep.Size = px(size, size)
		cue.Visible = remaining <= 0
		guide.BackgroundColor3 = if remaining <= 0 then JADE else INK
		guide.BackgroundTransparency = if remaining <= 0 then 0.55 else 0.9
	end
	local function begin(a: number, b: number)
		startAt, endAt = a, b
		update(workspace:GetServerTimeNow())
	end
	local function layout(g: Layout)
		zoom.Scale = if g.h < 360 or g.raised then 0.8 else 1
		cue.Position = dim(0.5, 0, 0.5, if g.raised then 24 else -24)
	end
	return {
		begin = begin,
		update = update,
		layout = layout,
		active = function()
			return endAt > 0
		end,
	}
end

local function adaptation(root: Frame)
	local host = frame(root, "Adaptation", NIGHT)
	host.Visible = false
	stroke(host, BRASS)
	local dial = frame(host, "Wheel", nil, px(36, 36), dim(0, 24, 0.5, 0))
	dial.AnchorPoint = CENTER
	ring(dial, 26, GOLD)
	for i = 0, 7 do
		local angle = i * math.pi / 4
		if i < 4 then
			mark(dial, 0, 0, 30, 2, i * 45, BRASS)
		end
		round(mark(dial, 15 * math.cos(angle), 15 * math.sin(angle), 5, 5, 0, GOLD))
	end
	mark(dial, 0, 0, 8, 8, 45, PAPER)
	local kindText = label(host, "Type", "", 15, PAPER)
	place(kindText, px(48, 2), dim(1, -52, 0, 21))
	fit(kindText, Enum.TextXAlignment.Left)
	local stacks = label(host, "Stacks", "", 13, GOLD)
	place(stacks, px(48, 21), dim(1, -52, 0, 18))
	fit(stacks, Enum.TextXAlignment.Left)
	local rotation, untilTime = 0, 0
	local function draw(kind: string, stackCount: number)
		host.Visible = true
		write(kindText, if kind ~= "" then kind else "Adaptation")
		write(stacks, string.format("Adapt %d/4", stackCount))
	end
	local function spin(kind: string, stackCount: number)
		untilTime = workspace:GetServerTimeNow() + 2.8
		draw(kind, stackCount)
		rotation += 135
		animate(dial, { Rotation = rotation })
	end
	local function update(character: Model?, atlas: boolean, now: number)
		if now < untilTime then
			return
		end
		if character and atlas then
			local kind = character:GetAttribute("AdaptType")
			draw(if type(kind) == "string" then kind else "", number(character, "AdaptStacks"))
		else
			host.Visible = false
		end
	end
	return host, spin, update, function()
		untilTime = 0
		host.Visible = false
	end
end

local function feedback(root: Frame)
	local wheel, spin, wheelUpdate, resetWheel = adaptation(root)
	local rhythm = timingRing(root)
	local streak = frame(root, "Combo", NIGHT)
	streak.Visible = false
	streak.AnchorPoint = Vector2.new(0, 0.5)
	gloss(streak, 10)
	frame(streak, "Rule", GOLD, dim(0, 3, 1, 0))
	local hits = label(streak, "Count", "", 40, PAPER, DISPLAY)
	place(hits, px(6, 0), dim(0.44, -6, 1, 0))
	fit(hits)
	local hitLabel = label(streak, "Hits", "HITS", 15, GOLD, DISPLAY)
	place(hitLabel, rel(0.46, 0), dim(0.54, -4, 0.55, 0))
	fit(hitLabel, Enum.TextXAlignment.Left)
	local damage = label(streak, "Damage", "", 14, MIST)
	place(damage, rel(0.46, 0.48), dim(0.54, -4, 0.48, 0))
	fit(damage, Enum.TextXAlignment.Left)
	local pop = burst(streak, 1.09)
	local comboEnds = 0
	local function combo(count: number, total: number)
		if count <= 0 then
			comboEnds = 0
			streak.Visible = false
			return
		end
		comboEnds = workspace:GetServerTimeNow() + 1.9
		hits.Text = tostring(count)
		hitLabel.Text = if count == 1 then "HIT" else "HITS"
		damage.Text = string.format("%d DMG", math.round(total))
		pop()
	end
	local banner = frame(root, "Notice", INK)
	banner.Visible = false
	banner.AnchorPoint = CENTER
	banner.BackgroundTransparency = 0.05
	local line = frame(banner, "Rule", GOLD, dim(1, 0, 0, 2), dim(0, 0, 1, -2))
	local message = label(banner, "Message", "", 17)
	place(message, px(8, 1), dim(1, -16, 1, -4))
	fit(message)
	local announce = burst(banner, 0.94)
	local noticeEnds = 0
	local function notice(value: string, color: Color3?)
		noticeEnds = workspace:GetServerTimeNow() + 2.6
		line.BackgroundColor3 = color or GOLD
		message.TextColor3 = if color then color:Lerp(PAPER, 0.45) else PAPER
		message.Text = value
		announce()
	end

	local events = frame(root, "Killfeed")
	local entries: { { line: Frame, text: TextLabel, expires: number } } = {}
	local limit = 3
	for i = 1, 3 do
		local item = frame(events, "Event" .. i, NIGHT, dim(1, 0, 0, 25), px(0, (i - 1) * 29))
		item.BackgroundTransparency = 0.12
		item.Visible = false
		frame(item, "Tick", CORAL, dim(0, 3, 1, 0), dim(1, -3, 0, 0))
		local copy = label(item, "Message", "", 14)
		place(copy, px(8, 1), dim(1, -20, 1, -2))
		copy.TextTruncate = Enum.TextTruncate.AtEnd
		fit(copy, Enum.TextXAlignment.Right)
		entries[i] = { line = item, text = copy, expires = 0 }
	end
	local function feed(text: string)
		for i = #entries, 2, -1 do
			local previous = entries[i - 1]
			entries[i].text.Text = previous.text.Text
			entries[i].expires = previous.expires
		end
		entries[1].text.Text = text
		entries[1].expires = workspace:GetServerTimeNow() + 4.5
		entries[1].line.Position = px(12, 0)
		animate(entries[1].line, { Position = px(0, 0) })
	end

	local function layout(g: Layout)
		local m, w, h = g.margin, g.w, g.h
		rhythm.layout(g)
		local narrow = w < 560 and (g.portrait or not g.touch)
		local tight = g.touch and not g.portrait and (h < 360 or w < 620)
		local y = if narrow then (if g.raised then m + 104 else m + 52) else m
		local feedWidth = if narrow then math.min(282, w * 0.5 - 8) else math.min(302, w - 266)
		limit = if tight and g.padTop < 72 then 1 elseif g.touch then 2 else 3
		place(events, px(w - m - feedWidth, y), px(feedWidth, 86))
		local wheelY = if narrow then y else m + 52
		local wheelW = if tight then 116 else math.min(186, w * 0.46)
		place(wheel, px(m, wheelY), px(wheelW, 44))
		local noticeY = if narrow then y + 82 elseif g.raised then g.slotY - 26 else m + 76
		local noticeW = if narrow then w - 32 else math.min(390, w - 2 * (wheelW + m + 14))
		if tight then
			noticeW = math.min(noticeW, g.deckWidth)
		end
		local hitY = if narrow then math.max(h * 0.42, noticeY + 54) else math.max(h * 0.42, wheelY + 72)
		local hitWidth = if tight then 116 else math.min(144, w * 0.5 - 60)
		place(streak, px(m, hitY), px(hitWidth, if tight then 44 else 52), Vector2.new(0, 0.5))
		place(banner, px(w * 0.5, noticeY), px(noticeW, 36), CENTER)
	end
	local function update(character: Model?, atlas: boolean, now: number)
		if now >= comboEnds then
			streak.Visible = false
		end
		if now >= noticeEnds then
			banner.Visible = false
		end
		for i, entry in entries do
			entry.line.Visible = i <= limit and entry.expires > now
		end
		rhythm.update(now)
		wheelUpdate(character, atlas, now)
	end
	local function reset()
		comboEnds = 0
		rhythm.begin(0, 0)
		resetWheel()
	end
	return {
		combo = combo,
		feed = feed,
		notice = notice,
		rhythm = rhythm.begin,
		spin = spin,
		layout = layout,
		update = update,
		reset = reset,
		fast = rhythm.active,
	}
end

type View = {
	show: (Page) -> (),
	combo: (number, number) -> (),
	feed: (string) -> (),
	notice: (string, Color3?) -> (),
	rhythm: (number, number) -> (),
	spin: (string, number) -> (),
}
local view: View? = nil

function Hud.start(gui: ScreenGui, send: Send, cards: Cards, order: { string })
	if view then
		return
	end
	local root = frame(nil, "ArenaHUD")
	root.Visible = false
	local play = frame(root, "Combat")
	local function fighterName(): string
		local model = player.Character
		local name = (model and model:GetAttribute("Fighter")) or player:GetAttribute("Fighter")
		return if type(name) == "string" then name else order[1] or ""
	end
	local menu = drawer(root, send, cards, order, function(open)
		play.Visible = not open
	end)
	local function show(page: Page)
		menu.toggle(page, fighterName())
	end
	local pad = controls(play, send, show)
	local bar = deck(play, send, cards)
	local fx = feedback(play)
	local function release()
		pad.release(nil)
	end
	local function resize()
		local size = root.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		local touch = Input.PreferredInput == Enum.PreferredInput.Touch or Input.TouchEnabled
		local layout = geometry(size.X, size.Y, touch)
		pad.layout(layout)
		menu.layout(size.X, size.Y)
		bar.layout(layout)
		fx.layout(layout)
		root.Visible = true
	end

	local previous = player.Character
	local function update()
		local now = workspace:GetServerTimeNow()
		local character = player.Character
		if previous ~= character then
			previous = character
			release()
			fx.reset()
		end
		local fighter = fighterName()
		local atlas = character ~= nil and character:GetAttribute("Atlas") == true
		local dash = pad.update(character, now)
		bar.update(character, fighter, atlas, now, dash)
		menu.update(fighter, false)
		fx.update(character, atlas, now)
	end

	local elapsed = 0
	local connections = {
		Input:GetPropertyChangedSignal("PreferredInput"):Connect(resize),
		Input:GetPropertyChangedSignal("TouchEnabled"):Connect(resize),
		Input.InputEnded:Connect(function(input)
			pad.release(input)
		end),
		Input.WindowFocusReleased:Connect(release),
		GuiService.MenuOpened:Connect(release),
		gui:GetPropertyChangedSignal("Enabled"):Connect(release),
		RunService.Heartbeat:Connect(function(dt: number)
			elapsed += dt
			local interval = if fx.fast() then 1 / 30 else 1 / 15
			if elapsed >= interval then
				elapsed %= interval
				if gui.Enabled then
					update()
				end
			end
		end),
	}
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	play:GetPropertyChangedSignal("Visible"):Connect(release)
	root.Destroying:Once(function()
		for _, connection in connections do
			connection:Disconnect()
		end
		release()
		view = nil
	end)
	view = { show = show, combo = fx.combo, feed = fx.feed, notice = fx.notice, rhythm = fx.rhythm, spin = fx.spin }
	root.Parent = gui
	resize()
	update()
end

function Hud.toggle()
	if view then
		view.show("Roster")
	end
end

function Hud.settings()
	if view then
		view.show("Settings")
	end
end

function Hud.combo(count: number, total: number)
	if view then
		view.combo(count, total)
	end
end

function Hud.feed(text: string)
	if view then
		view.feed(text)
	end
end

function Hud.notice(message: string, color: Color3?)
	if view then
		view.notice(message, color)
	end
end

function Hud.rhythm(startAt: number, endAt: number)
	if view then
		view.rhythm(startAt, endAt)
	end
end

function Hud.spin(kind: string, stack: number)
	if view then
		view.spin(kind, stack)
	end
end

return Hud
