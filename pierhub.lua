local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local SCRIPT_NAME = "PIERHUB"
local KEY_URL = "https://spotlind-keyaccess.vercel.app"
local VALID_KEY = "pierhub-1"
local KEY_FILE = "pierhub_key_v1.json"

local function getParentGui()
	local ok, res = pcall(function()
		return gethui and gethui() or CoreGui
	end)
	return (ok and res) or LocalPlayer:WaitForChild("PlayerGui")
end

local existing = getParentGui():FindFirstChild("PierhubGlassGui")
if existing then
	existing:Destroy()
end

local function isKeySaved()
	if isfile and readfile then
		local ok, content = pcall(readfile, KEY_FILE)
		if ok and type(content) == "string" then
			local trimmed = content:match("^%s*(.-)%s*$")
			if trimmed == VALID_KEY then
				return true
			end
		end
	end
	return false
end

local function saveKeyPermanent()
	if writefile then
		pcall(writefile, KEY_FILE, VALID_KEY)
	end
end

local function openKeySite()
	local opened = false
	if open_url then
		opened = pcall(open_url, KEY_URL)
	end
	if not opened and setclipboard then
		pcall(setclipboard, KEY_URL)
	end
	return opened
end

local State = {
	Authenticated = false,
	Mode = nil,
	GodMode = false,
	ESP = false,
	Speed = false,
	WalkSpeed = 32,
	Noclip = false,
	DebugHook = false,
	CollectBonds = false,
	Minimized = false,
	Closed = false
}

local Connections = {}
local EspObjects = {}
local OriginalProps = {}
local HookedRemotes = {}
local ToggleSetters = {}

local function track(conn)
	table.insert(Connections, conn)
	return conn
end

local function tween(obj, info, props)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

local function getHumanoid()
	local char = LocalPlayer.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function getRootPart()
	local char = LocalPlayer.Character
	return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart"))
end

local function applyGodMode(enabled)
	local hum = getHumanoid()
	if not hum then return end
	if enabled then
		if OriginalProps.MaxHealth == nil then
			OriginalProps.MaxHealth = hum.MaxHealth
		end
		hum.MaxHealth = 1e6
		hum.Health = hum.MaxHealth
	else
		if OriginalProps.MaxHealth ~= nil then
			hum.MaxHealth = OriginalProps.MaxHealth
			hum.Health = math.min(hum.Health, hum.MaxHealth)
			OriginalProps.MaxHealth = nil
		end
	end
end

local function applySpeed(enabled)
	local hum = getHumanoid()
	if not hum then return end
	if enabled then
		if OriginalProps.WalkSpeed == nil then
			OriginalProps.WalkSpeed = hum.WalkSpeed
		end
		hum.WalkSpeed = State.WalkSpeed
	else
		if OriginalProps.WalkSpeed ~= nil then
			hum.WalkSpeed = OriginalProps.WalkSpeed
			OriginalProps.WalkSpeed = nil
		end
	end
end

local function clearESP()
	for player, data in pairs(EspObjects) do
		if data.Highlight then data.Highlight:Destroy() end
		if data.Billboard then data.Billboard:Destroy() end
		EspObjects[player] = nil
	end
end

local function attachESP(player)
	if player == LocalPlayer or EspObjects[player] then return end
	local function setupChar(char)
		if not State.ESP or State.Closed then return end
		local head = char:WaitForChild("Head", 5)
		if not head then return end

		if EspObjects[player] then
			if EspObjects[player].Highlight then EspObjects[player].Highlight:Destroy() end
			if EspObjects[player].Billboard then EspObjects[player].Billboard:Destroy() end
		end

		local hl = Instance.new("Highlight")
		hl.Name = "PH_ESP_HL"
		hl.FillColor = Color3.fromRGB(56, 189, 248)
		hl.OutlineColor = Color3.fromRGB(224, 242, 254)
		hl.FillTransparency = 0.62
		hl.OutlineTransparency = 0.12
		hl.Adornee = char
		hl.Parent = char

		local bb = Instance.new("BillboardGui")
		bb.Name = "PH_ESP_Tag"
		bb.Size = UDim2.fromOffset(146, 24)
		bb.StudsOffset = Vector3.new(0, 2.8, 0)
		bb.AlwaysOnTop = true
		bb.Adornee = head
		bb.Parent = head

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 12
		lbl.TextColor3 = Color3.fromRGB(248, 250, 252)
		lbl.TextStrokeTransparency = 0.35
		lbl.Text = player.DisplayName
		lbl.Parent = bb

		EspObjects[player] = { Highlight = hl, Billboard = bb }
	end

	if player.Character then
		task.spawn(setupChar, player.Character)
	end
	track(player.CharacterAdded:Connect(function(c)
		if State.ESP and not State.Closed then
			task.spawn(setupChar, c)
		end
	end))
end

local function applyESP(enabled)
	if enabled then
		for _, p in ipairs(Players:GetPlayers()) do
			attachESP(p)
		end
	else
		clearESP()
	end
end

local function setNoclipCollision(canCollide)
	local char = LocalPlayer.Character
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CanCollide = canCollide
		end
	end
end

local function enableDebugHook(enabled)
	if enabled then
		if not hookmetamethod or not getnamecallmethod then
			warn("[PIERHUB:DebugHook] hookmetamethod/getnamecallmethod unavailable")
			return
		end
		if HookedRemotes.Active then return end
		HookedRemotes.Active = true
		local oldNamecall
		oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
			local method = getnamecallmethod()
			if State.DebugHook and not State.Closed then
				if method == "FireServer" or method == "InvokeServer" then
					if typeof(self) == "Instance" then
						print(string.format("[PIERHUB:%s] %s (%s)", method, self.Name, self:GetFullName()))
					end
				end
			end
			return oldNamecall(self, ...)
		end))
		HookedRemotes.Restore = function()
			if oldNamecall then
				hookmetamethod(game, "__namecall", oldNamecall)
			end
			HookedRemotes.Active = false
		end
	else
		if HookedRemotes.Restore then
			pcall(HookedRemotes.Restore)
			HookedRemotes.Restore = nil
		end
	end
end

local function getBondTargetPart(inst)
	if inst:IsA("BasePart") then
		return inst
	elseif inst:IsA("Model") then
		return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function collectBondsStep()
	local root = getRootPart()
	if not root then return end

	for _, obj in ipairs(Workspace:GetDescendants()) do
		if not State.CollectBonds or State.Closed then break end
		local nameLower = string.lower(obj.Name)
		if nameLower == "bond" or string.find(nameLower, "bond", 1, true) then
			local targetPart = getBondTargetPart(obj)
			if targetPart and targetPart.Parent then
				pcall(function()
					targetPart.Anchored = false
					targetPart.CanCollide = false
					targetPart.CFrame = root.CFrame * CFrame.new(0, 0, -2)
				end)
				for _, desc in ipairs(obj:GetDescendants()) do
					if desc:IsA("ProximityPrompt") then
						pcall(function()
							fireproximityprompt(desc)
						end)
					elseif desc:IsA("ClickDetector") then
						pcall(function()
							fireclickdetector(desc)
						end)
					end
				end
			end
		end
	end
end

local function shutdownAllFeatures()
	State.GodMode = false
	State.ESP = false
	State.Speed = false
	State.Noclip = false
	State.DebugHook = false
	State.CollectBonds = false

	for _, setter in pairs(ToggleSetters) do
		pcall(setter, false, true)
	end

	applyGodMode(false)
	applySpeed(false)
	applyESP(false)
	setNoclipCollision(true)
	enableDebugHook(false)

	for _, conn in ipairs(Connections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(Connections)
end

local bondTimer = 0
track(RunService.Stepped:Connect(function(_, dt)
	if State.Closed then return end
	if State.Noclip then
		setNoclipCollision(false)
	end
	if State.Speed then
		local hum = getHumanoid()
		if hum and hum.WalkSpeed ~= State.WalkSpeed then
			hum.WalkSpeed = State.WalkSpeed
		end
	end
	if State.GodMode then
		local hum = getHumanoid()
		if hum and hum.Health < hum.MaxHealth then
			hum.Health = hum.MaxHealth
		end
	end
	if State.CollectBonds and State.Mode == "DEAD_RAILS" then
		bondTimer += (dt or 0)
		if bondTimer >= 0.45 then
			bondTimer = 0
			task.spawn(collectBondsStep)
		end
	end
end))

track(Players.PlayerAdded:Connect(function(p)
	if State.ESP and not State.Closed then
		attachESP(p)
	end
end))

track(Players.PlayerRemoving:Connect(function(p)
	local d = EspObjects[p]
	if d then
		if d.Highlight then d.Highlight:Destroy() end
		if d.Billboard then d.Billboard:Destroy() end
		EspObjects[p] = nil
	end
end))

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "PierhubGlassGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = getParentGui()

local function addCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

local function addStroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(186, 230, 253)
	s.Thickness = thickness or 1.2
	s.Transparency = transparency or 0.68
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function addPadding(parent, top, right, bottom, left)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, top or 0)
	p.PaddingRight = UDim.new(0, right or 0)
	p.PaddingBottom = UDim.new(0, bottom or 0)
	p.PaddingLeft = UDim.new(0, left or 0)
	p.Parent = parent
	return p
end

local function styleLiquidGlass(frame, c1, c2, c3, rot)
	frame.BackgroundColor3 = Color3.fromRGB(11, 16, 28)
	frame.BackgroundTransparency = 0.16
	frame.BorderSizePixel = 0
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, c1 or Color3.fromRGB(29, 78, 216)),
		ColorSequenceKeypoint.new(0.5, c2 or Color3.fromRGB(15, 23, 42)),
		ColorSequenceKeypoint.new(1, c3 or Color3.fromRGB(6, 10, 19))
	})
	g.Rotation = rot or 135
	g.Parent = frame
	addStroke(frame, Color3.fromRGB(125, 211, 252), 1.35, 0.65)
	return g
end

local function applyButtonFeedback(btn, baseCol, hoverCol, pressCol)
	track(btn.MouseEnter:Connect(function()
		tween(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = hoverCol
		})
	end))
	track(btn.MouseLeave:Connect(function()
		tween(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = baseCol
		})
	end))
	track(btn.MouseButton1Down:Connect(function()
		tween(btn, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = pressCol
		})
	end))
	track(btn.MouseButton1Up:Connect(function()
		tween(btn, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = hoverCol
		})
	end))
end

local function makeDraggable(dragHandle, targetFrame)
	local dragging = false
	local dragStart, startPos

	track(dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = targetFrame.Position
			local changedConn
			changedConn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if changedConn then changedConn:Disconnect() end
				end
			end)
		end
	end))

	track(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			targetFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end))
end

local LoaderFrame = Instance.new("Frame")
LoaderFrame.Name = "Loader"
LoaderFrame.Size = UDim2.fromOffset(312, 132)
LoaderFrame.Position = UDim2.fromScale(0.5, 0.5)
LoaderFrame.AnchorPoint = Vector2.new(0.5, 0.5)
LoaderFrame.Parent = ScreenGui
addCorner(LoaderFrame, 24)
styleLiquidGlass(LoaderFrame, Color3.fromRGB(14, 165, 233), Color3.fromRGB(15, 23, 42), Color3.fromRGB(7, 11, 20), 135)

local LoaderBadge = Instance.new("TextLabel")
LoaderBadge.Size = UDim2.fromOffset(72, 20)
LoaderBadge.Position = UDim2.new(1, -88, 0, 16)
LoaderBadge.BackgroundColor3 = Color3.fromRGB(14, 165, 233)
LoaderBadge.BackgroundTransparency = 0.78
LoaderBadge.BorderSizePixel = 0
LoaderBadge.Font = Enum.Font.GothamBold
LoaderBadge.TextSize = 10
LoaderBadge.TextColor3 = Color3.fromRGB(125, 211, 252)
LoaderBadge.Text = "GLASS v2"
LoaderBadge.Parent = LoaderFrame
addCorner(LoaderBadge, 99)

local LoaderTitle = Instance.new("TextLabel")
LoaderTitle.Size = UDim2.new(1, -108, 0, 26)
LoaderTitle.Position = UDim2.fromOffset(18, 14)
LoaderTitle.BackgroundTransparency = 1
LoaderTitle.Font = Enum.Font.GothamBlack
LoaderTitle.TextSize = 18
LoaderTitle.TextXAlignment = Enum.TextXAlignment.Left
LoaderTitle.TextColor3 = Color3.fromRGB(248, 250, 252)
LoaderTitle.Text = SCRIPT_NAME
LoaderTitle.Parent = LoaderFrame

local LoaderSub = Instance.new("TextLabel")
LoaderSub.Size = UDim2.new(1, -36, 0, 20)
LoaderSub.Position = UDim2.fromOffset(18, 44)
LoaderSub.BackgroundTransparency = 1
LoaderSub.Font = Enum.Font.Gotham
LoaderSub.TextSize = 11
LoaderSub.TextXAlignment = Enum.TextXAlignment.Left
LoaderSub.TextColor3 = Color3.fromRGB(148, 163, 184)
LoaderSub.Text = "Booting interface & key verification gate..."
LoaderSub.Parent = LoaderFrame

local BarBg = Instance.new("Frame")
BarBg.Size = UDim2.new(1, -36, 0, 9)
BarBg.Position = UDim2.fromOffset(18, 86)
BarBg.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
BarBg.BackgroundTransparency = 0.25
BarBg.BorderSizePixel = 0
BarBg.Parent = LoaderFrame
addCorner(BarBg, 99)

local BarFill = Instance.new("Frame")
BarFill.Size = UDim2.new(0, 0, 1, 0)
BarFill.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
BarFill.BorderSizePixel = 0
BarFill.Parent = BarBg
addCorner(BarFill, 99)

local BarGrad = Instance.new("UIGradient")
BarGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(56, 189, 248)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 85, 247))
})
BarGrad.Parent = BarFill

local KeyFrame = Instance.new("Frame")
KeyFrame.Name = "KeyGate"
KeyFrame.Size = UDim2.fromOffset(362, 248)
KeyFrame.Position = UDim2.new(0.5, -181, 0.5, -124)
KeyFrame.Visible = false
KeyFrame.Parent = ScreenGui
addCorner(KeyFrame, 26)
styleLiquidGlass(KeyFrame, Color3.fromRGB(14, 165, 233), Color3.fromRGB(15, 23, 42), Color3.fromRGB(6, 10, 19), 140)

local KeyHeaderBar = Instance.new("Frame")
KeyHeaderBar.Size = UDim2.new(1, 0, 0, 56)
KeyHeaderBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
KeyHeaderBar.BackgroundTransparency = 0.95
KeyHeaderBar.BorderSizePixel = 0
KeyHeaderBar.Parent = KeyFrame
addCorner(KeyHeaderBar, 26)

local KeyTitle = Instance.new("TextLabel")
KeyTitle.Size = UDim2.new(1, -110, 0, 22)
KeyTitle.Position = UDim2.fromOffset(18, 10)
KeyTitle.BackgroundTransparency = 1
KeyTitle.Font = Enum.Font.GothamBlack
KeyTitle.TextSize = 16
KeyTitle.TextXAlignment = Enum.TextXAlignment.Left
KeyTitle.TextColor3 = Color3.fromRGB(248, 250, 252)
KeyTitle.Text = SCRIPT_NAME .. " ACCESS"
KeyTitle.Parent = KeyHeaderBar

local KeyDesc = Instance.new("TextLabel")
KeyDesc.Size = UDim2.new(1, -110, 0, 16)
KeyDesc.Position = UDim2.fromOffset(18, 32)
KeyDesc.BackgroundTransparency = 1
KeyDesc.Font = Enum.Font.Gotham
KeyDesc.TextSize = 11
KeyDesc.TextXAlignment = Enum.TextXAlignment.Left
KeyDesc.TextColor3 = Color3.fromRGB(148, 163, 184)
KeyDesc.Text = "Claim key from portal, then press ENTER"
KeyDesc.Parent = KeyHeaderBar

local KeyPill = Instance.new("TextLabel")
KeyPill.Size = UDim2.fromOffset(78, 22)
KeyPill.Position = UDim2.new(1, -94, 0.5, -11)
KeyPill.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
KeyPill.BackgroundTransparency = 0.82
KeyPill.BorderSizePixel = 0
KeyPill.Font = Enum.Font.GothamBold
KeyPill.TextSize = 10
KeyPill.TextColor3 = Color3.fromRGB(186, 230, 253)
KeyPill.Text = "KEY LOCK"
KeyPill.Parent = KeyHeaderBar
addCorner(KeyPill, 99)

local KeyBox = Instance.new("TextBox")
KeyBox.Name = "KeyInput"
KeyBox.Size = UDim2.new(1, -36, 0, 46)
KeyBox.Position = UDim2.fromOffset(18, 72)
KeyBox.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
KeyBox.BackgroundTransparency = 0.22
KeyBox.BorderSizePixel = 0
KeyBox.ClearTextOnFocus = false
KeyBox.Font = Enum.Font.GothamBold
KeyBox.TextSize = 13
KeyBox.TextXAlignment = Enum.TextXAlignment.Left
KeyBox.PlaceholderText = "Paste key here (e.g. pierhub-1)..."
KeyBox.PlaceholderColor3 = Color3.fromRGB(100, 116, 139)
KeyBox.TextColor3 = Color3.fromRGB(248, 250, 252)
KeyBox.Text = ""
KeyBox.Parent = KeyFrame
addCorner(KeyBox, 15)
local KeyBoxStroke = addStroke(KeyBox, Color3.fromRGB(125, 211, 252), 1.2, 0.65)
addPadding(KeyBox, 0, 14, 0, 14)

local KeyStatus = Instance.new("TextLabel")
KeyStatus.Size = UDim2.new(1, -36, 0, 20)
KeyStatus.Position = UDim2.fromOffset(18, 126)
KeyStatus.BackgroundTransparency = 1
KeyStatus.Font = Enum.Font.GothamSemibold
KeyStatus.TextSize = 11
KeyStatus.TextXAlignment = Enum.TextXAlignment.Left
KeyStatus.TextColor3 = Color3.fromRGB(125, 211, 252)
KeyStatus.Text = "Portal: spotlind-keyaccess.vercel.app"
KeyStatus.Parent = KeyFrame

local ReceiveKeyBtn = Instance.new("TextButton")
ReceiveKeyBtn.Name = "ReceiveKeyBtn"
ReceiveKeyBtn.Size = UDim2.new(0.5, -23, 0, 46)
ReceiveKeyBtn.Position = UDim2.fromOffset(18, 158)
ReceiveKeyBtn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
ReceiveKeyBtn.BackgroundTransparency = 0.22
ReceiveKeyBtn.BorderSizePixel = 0
ReceiveKeyBtn.Font = Enum.Font.GothamBold
ReceiveKeyBtn.TextSize = 12
ReceiveKeyBtn.TextColor3 = Color3.fromRGB(125, 211, 252)
ReceiveKeyBtn.Text = "RECEIVE KEY"
ReceiveKeyBtn.Parent = KeyFrame
addCorner(ReceiveKeyBtn, 15)
addStroke(ReceiveKeyBtn, Color3.fromRGB(125, 211, 252), 1.15, 0.58)
applyButtonFeedback(ReceiveKeyBtn, Color3.fromRGB(30, 41, 59), Color3.fromRGB(51, 65, 85), Color3.fromRGB(15, 23, 42))

local EnterKeyBtn = Instance.new("TextButton")
EnterKeyBtn.Name = "EnterKeyBtn"
EnterKeyBtn.Size = UDim2.new(0.5, -23, 0, 46)
EnterKeyBtn.Position = UDim2.new(0.5, 5, 0, 158)
EnterKeyBtn.BackgroundColor3 = Color3.fromRGB(14, 165, 233)
EnterKeyBtn.BackgroundTransparency = 0.14
EnterKeyBtn.BorderSizePixel = 0
EnterKeyBtn.Font = Enum.Font.GothamBlack
EnterKeyBtn.TextSize = 12
EnterKeyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
EnterKeyBtn.Text = "ENTER"
EnterKeyBtn.Parent = KeyFrame
addCorner(EnterKeyBtn, 15)
addStroke(EnterKeyBtn, Color3.fromRGB(224, 242, 254), 1.25, 0.5)
applyButtonFeedback(EnterKeyBtn, Color3.fromRGB(14, 165, 233), Color3.fromRGB(2, 132, 199), Color3.fromRGB(3, 105, 161))

local KeyFooterHint = Instance.new("TextLabel")
KeyFooterHint.Size = UDim2.new(1, -36, 0, 16)
KeyFooterHint.Position = UDim2.fromOffset(18, 214)
KeyFooterHint.BackgroundTransparency = 1
KeyFooterHint.Font = Enum.Font.Gotham
KeyFooterHint.TextSize = 10
KeyFooterHint.TextXAlignment = Enum.TextXAlignment.Center
KeyFooterHint.TextColor3 = Color3.fromRGB(100, 116, 139)
KeyFooterHint.Text = "Valid key unlocks mode & cheat panel immediately"
KeyFooterHint.Parent = KeyFrame

local ModePicker = Instance.new("Frame")
ModePicker.Name = "ModePicker"
ModePicker.Size = UDim2.fromOffset(352, 214)
ModePicker.Position = UDim2.new(0.5, -176, 0.5, -107)
ModePicker.Visible = false
ModePicker.Parent = ScreenGui
addCorner(ModePicker, 26)
styleLiquidGlass(ModePicker, Color3.fromRGB(29, 78, 216), Color3.fromRGB(15, 23, 42), Color3.fromRGB(6, 10, 19), 135)

local PickerTitle = Instance.new("TextLabel")
PickerTitle.Size = UDim2.new(1, -32, 0, 26)
PickerTitle.Position = UDim2.fromOffset(16, 16)
PickerTitle.BackgroundTransparency = 1
PickerTitle.Font = Enum.Font.GothamBlack
PickerTitle.TextSize = 17
PickerTitle.TextXAlignment = Enum.TextXAlignment.Left
PickerTitle.TextColor3 = Color3.fromRGB(248, 250, 252)
PickerTitle.Text = SCRIPT_NAME .. " // MODES"
PickerTitle.Parent = ModePicker

local PickerSub = Instance.new("TextLabel")
PickerSub.Size = UDim2.new(1, -32, 0, 18)
PickerSub.Position = UDim2.fromOffset(16, 42)
PickerSub.BackgroundTransparency = 1
PickerSub.Font = Enum.Font.Gotham
PickerSub.TextSize = 11
PickerSub.TextXAlignment = Enum.TextXAlignment.Left
PickerSub.TextColor3 = Color3.fromRGB(148, 163, 184)
PickerSub.Text = "Choose cheat profile to launch"
PickerSub.Parent = ModePicker

local AllGameBtn = Instance.new("TextButton")
AllGameBtn.Name = "AllGameBtn"
AllGameBtn.Size = UDim2.new(1, -32, 0, 54)
AllGameBtn.Position = UDim2.fromOffset(16, 74)
AllGameBtn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
AllGameBtn.BackgroundTransparency = 0.24
AllGameBtn.BorderSizePixel = 0
AllGameBtn.Font = Enum.Font.GothamBold
AllGameBtn.TextSize = 13
AllGameBtn.TextColor3 = Color3.fromRGB(125, 211, 252)
AllGameBtn.Text = "1. ALL GAME  •  Universal Modules"
AllGameBtn.Parent = ModePicker
addCorner(AllGameBtn, 16)
addStroke(AllGameBtn, Color3.fromRGB(125, 211, 252), 1.15, 0.62)
applyButtonFeedback(AllGameBtn, Color3.fromRGB(30, 41, 59), Color3.fromRGB(51, 65, 85), Color3.fromRGB(15, 23, 42))

local DeadRailsBtn = Instance.new("TextButton")
DeadRailsBtn.Name = "DeadRailsBtn"
DeadRailsBtn.Size = UDim2.new(1, -32, 0, 54)
DeadRailsBtn.Position = UDim2.fromOffset(16, 138)
DeadRailsBtn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
DeadRailsBtn.BackgroundTransparency = 0.24
DeadRailsBtn.BorderSizePixel = 0
DeadRailsBtn.Font = Enum.Font.GothamBold
DeadRailsBtn.TextSize = 13
DeadRailsBtn.TextColor3 = Color3.fromRGB(251, 191, 36)
DeadRailsBtn.Text = "2. DEAD RAILS  •  + Collect All Bonds"
DeadRailsBtn.Parent = ModePicker
addCorner(DeadRailsBtn, 16)
addStroke(DeadRailsBtn, Color3.fromRGB(251, 191, 36), 1.15, 0.62)
applyButtonFeedback(DeadRailsBtn, Color3.fromRGB(30, 41, 59), Color3.fromRGB(69, 53, 25), Color3.fromRGB(30, 22, 10))

local MainWindow = Instance.new("Frame")
MainWindow.Name = "MainWindow"
MainWindow.Size = UDim2.fromOffset(356, 384)
MainWindow.Position = UDim2.new(0.5, -178, 0.5, -192)
MainWindow.Visible = false
MainWindow.ClipsDescendants = true
MainWindow.Parent = ScreenGui
addCorner(MainWindow, 26)
styleLiquidGlass(MainWindow, Color3.fromRGB(29, 78, 216), Color3.fromRGB(15, 23, 42), Color3.fromRGB(6, 10, 19), 142)

local TopBar = Instance.new("Frame")
TopBar.Name = "TopBar"
TopBar.Size = UDim2.new(1, 0, 0, 52)
TopBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
TopBar.BackgroundTransparency = 0.94
TopBar.BorderSizePixel = 0
TopBar.Parent = MainWindow

local TitleLbl = Instance.new("TextLabel")
TitleLbl.Size = UDim2.new(1, -110, 1, 0)
TitleLbl.Position = UDim2.fromOffset(18, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Font = Enum.Font.GothamBlack
TitleLbl.TextSize = 14
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.TextColor3 = Color3.fromRGB(248, 250, 252)
TitleLbl.Text = SCRIPT_NAME
TitleLbl.Parent = TopBar

local MinBtn = Instance.new("TextButton")
MinBtn.Name = "MinimizeBtn"
MinBtn.Size = UDim2.fromOffset(32, 32)
MinBtn.Position = UDim2.new(1, -76, 0.5, -16)
MinBtn.BackgroundColor3 = Color3.fromRGB(51, 65, 85)
MinBtn.BackgroundTransparency = 0.25
MinBtn.BorderSizePixel = 0
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 18
MinBtn.TextColor3 = Color3.fromRGB(224, 242, 254)
MinBtn.Text = "-"
MinBtn.Parent = TopBar
addCorner(MinBtn, 11)
addStroke(MinBtn, Color3.fromRGB(186, 230, 253), 1, 0.68)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Name = "CloseBtn"
CloseBtn.Size = UDim2.fromOffset(32, 32)
CloseBtn.Position = UDim2.new(1, -38, 0.5, -16)
CloseBtn.BackgroundColor3 = Color3.fromRGB(153, 27, 27)
CloseBtn.BackgroundTransparency = 0.25
CloseBtn.BorderSizePixel = 0
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 14
CloseBtn.TextColor3 = Color3.fromRGB(254, 226, 226)
CloseBtn.Text = "X"
CloseBtn.Parent = TopBar
addCorner(CloseBtn, 11)
addStroke(CloseBtn, Color3.fromRGB(248, 113, 113), 1, 0.6)

local FloatCircle = Instance.new("TextButton")
FloatCircle.Name = "FloatingCircle"
FloatCircle.Size = UDim2.fromOffset(60, 60)
FloatCircle.Position = UDim2.new(0, 28, 0.5, -30)
FloatCircle.Font = Enum.Font.GothamBlack
FloatCircle.TextSize = 14
FloatCircle.TextColor3 = Color3.fromRGB(125, 211, 252)
FloatCircle.Text = "PH"
FloatCircle.Visible = false
FloatCircle.Parent = ScreenGui
addCorner(FloatCircle, 999)
styleLiquidGlass(FloatCircle, Color3.fromRGB(14, 165, 233), Color3.fromRGB(15, 23, 42), Color3.fromRGB(7, 11, 20), 135)

local Content = Instance.new("ScrollingFrame")
Content.Name = "Content"
Content.Size = UDim2.new(1, -24, 1, -64)
Content.Position = UDim2.fromOffset(12, 58)
Content.BackgroundTransparency = 1
Content.BorderSizePixel = 0
Content.ScrollBarThickness = 3
Content.ScrollBarImageColor3 = Color3.fromRGB(125, 211, 252)
Content.CanvasSize = UDim2.fromOffset(0, 0)
Content.AutomaticCanvasSize = Enum.AutomaticSize.Y
Content.Parent = MainWindow

local ListLayout = Instance.new("UIListLayout")
ListLayout.Padding = UDim.new(0, 8)
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Parent = Content

local function createToggleRow(order, labelText, subText, key, accentColor, onChange)
	local Row = Instance.new("Frame")
	Row.Name = key .. "Row"
	Row.LayoutOrder = order
	Row.Size = UDim2.new(1, 0, 0, 52)
	Row.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
	Row.BackgroundTransparency = 0.34
	Row.BorderSizePixel = 0
	Row.Parent = Content
	addCorner(Row, 16)
	addStroke(Row, Color3.fromRGB(224, 242, 254), 1, 0.78)

	local NameLbl = Instance.new("TextLabel")
	NameLbl.Size = UDim2.new(1, -82, 0, 20)
	NameLbl.Position = UDim2.fromOffset(14, 8)
	NameLbl.BackgroundTransparency = 1
	NameLbl.Font = Enum.Font.GothamBold
	NameLbl.TextSize = 13
	NameLbl.TextXAlignment = Enum.TextXAlignment.Left
	NameLbl.TextColor3 = Color3.fromRGB(248, 250, 252)
	NameLbl.Text = labelText
	NameLbl.Parent = Row

	local SubLbl = Instance.new("TextLabel")
	SubLbl.Size = UDim2.new(1, -82, 0, 16)
	SubLbl.Position = UDim2.fromOffset(14, 27)
	SubLbl.BackgroundTransparency = 1
	SubLbl.Font = Enum.Font.Gotham
	SubLbl.TextSize = 10
	SubLbl.TextXAlignment = Enum.TextXAlignment.Left
	SubLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	SubLbl.Text = subText
	SubLbl.Parent = Row

	local SwitchBg = Instance.new("TextButton")
	SwitchBg.Size = UDim2.fromOffset(48, 26)
	SwitchBg.Position = UDim2.new(1, -60, 0.5, -13)
	SwitchBg.BackgroundColor3 = Color3.fromRGB(51, 65, 85)
	SwitchBg.BackgroundTransparency = 0.18
	SwitchBg.BorderSizePixel = 0
	SwitchBg.Text = ""
	SwitchBg.Parent = Row
	addCorner(SwitchBg, 99)

	local Knob = Instance.new("Frame")
	Knob.Size = UDim2.fromOffset(20, 20)
	Knob.Position = UDim2.fromOffset(3, 3)
	Knob.BackgroundColor3 = Color3.fromRGB(226, 232, 240)
	Knob.BorderSizePixel = 0
	Knob.Parent = SwitchBg
	addCorner(Knob, 99)

	local activeCol = accentColor or Color3.fromRGB(14, 165, 233)

	local function setVisual(active, instant)
		local info = instant and TweenInfo.new(0.01) or TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		tween(Knob, info, {
			Position = active and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3),
			BackgroundColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(148, 163, 184)
		})
		tween(SwitchBg, info, {
			BackgroundColor3 = active and activeCol or Color3.fromRGB(51, 65, 85)
		})
	end

	local function setState(val, silent)
		State[key] = val
		setVisual(val, silent)
		if not silent then
			onChange(val)
		end
	end

	ToggleSetters[key] = setState

	track(SwitchBg.MouseButton1Click:Connect(function()
		if State.Closed then return end
		setState(not State[key], false)
	end))
end

local function showModePicker()
	if State.Closed then return end
	ModePicker.BackgroundTransparency = 0.9
	ModePicker.Visible = true
	tween(ModePicker, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0.16
	})
end

local function buildMenuForMode(modeName)
	State.Mode = modeName
	if modeName == "DEAD_RAILS" then
		TitleLbl.Text = SCRIPT_NAME .. " // DEAD RAILS"
		MainWindow.Size = UDim2.fromOffset(356, 442)
		MainWindow.Position = UDim2.new(0.5, -178, 0.5, -221)
	else
		TitleLbl.Text = SCRIPT_NAME .. " // ALL GAME"
		MainWindow.Size = UDim2.fromOffset(356, 384)
		MainWindow.Position = UDim2.new(0.5, -178, 0.5, -192)
	end

	createToggleRow(1, "God Mode", "Keep character health capped", "GodMode", nil, function(v)
		applyGodMode(v)
	end)

	createToggleRow(2, "Player ESP", "Highlight & tag active players", "ESP", nil, function(v)
		applyESP(v)
	end)

	createToggleRow(3, "Speed Boost", "Override movement speed (" .. tostring(State.WalkSpeed) .. ")", "Speed", nil, function(v)
		applySpeed(v)
	end)

	createToggleRow(4, "Noclip", "Disable character part collisions", "Noclip", nil, function(v)
		setNoclipCollision(not v)
	end)

	createToggleRow(5, "Debug Hook", "Log RemoteEvent/Function calls", "DebugHook", nil, function(v)
		enableDebugHook(v)
	end)

	if modeName == "DEAD_RAILS" then
		createToggleRow(6, "Collect All Bonds", "Pull & trigger nearby Bond items", "CollectBonds", Color3.fromRGB(245, 158, 11), function(v)
			if v then
				task.spawn(collectBondsStep)
			end
		end)
	end
end

makeDraggable(TopBar, MainWindow)
makeDraggable(FloatCircle, FloatCircle)
makeDraggable(KeyHeaderBar, KeyFrame)

track(ReceiveKeyBtn.MouseButton1Click:Connect(function()
	local opened = openKeySite()
	if opened then
		KeyStatus.TextColor3 = Color3.fromRGB(74, 222, 128)
		KeyStatus.Text = "Opened: " .. KEY_URL
	else
		KeyStatus.TextColor3 = Color3.fromRGB(251, 191, 36)
		KeyStatus.Text = "Link copied: " .. KEY_URL
	end
end))

local function verifyAndEnterKey()
	if State.Closed or State.Authenticated then return end
	local entered = KeyBox.Text:match("^%s*(.-)%s*$")
	if entered == VALID_KEY then
		State.Authenticated = true
		saveKeyPermanent()
		KeyPill.Text = "UNLOCKED"
		KeyPill.TextColor3 = Color3.fromRGB(134, 239, 172)
		KeyBoxStroke.Color = Color3.fromRGB(74, 222, 128)
		KeyStatus.TextColor3 = Color3.fromRGB(74, 222, 128)
		KeyStatus.Text = "Key valid. Opening cheat menu..."
		local out = tween(KeyFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			BackgroundTransparency = 1
		})
		out.Completed:Connect(function()
			KeyFrame.Visible = false
			showModePicker()
		end)
	else
		KeyBoxStroke.Color = Color3.fromRGB(248, 113, 113)
		KeyStatus.TextColor3 = Color3.fromRGB(248, 113, 113)
		KeyStatus.Text = "Invalid key. Click RECEIVE KEY or enter " .. VALID_KEY
	end
end

track(EnterKeyBtn.MouseButton1Click:Connect(verifyAndEnterKey))

track(KeyBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		verifyAndEnterKey()
	end
end))

local function openSelectedMode(modeName)
	if State.Closed or State.Mode ~= nil then return end
	local fadeOut = tween(ModePicker, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		BackgroundTransparency = 1
	})
	fadeOut.Completed:Connect(function()
		if State.Closed then return end
		ModePicker.Visible = false
		buildMenuForMode(modeName)
		local targetSize = MainWindow.Size
		MainWindow.Size = UDim2.fromOffset(targetSize.X.Offset, 240)
		MainWindow.BackgroundTransparency = 0.9
		MainWindow.Visible = true
		tween(MainWindow, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Size = targetSize,
			BackgroundTransparency = 0.16
		})
	end)
end

track(AllGameBtn.MouseButton1Click:Connect(function()
	openSelectedMode("ALL_GAME")
end))

track(DeadRailsBtn.MouseButton1Click:Connect(function()
	openSelectedMode("DEAD_RAILS")
end))

local function minimizeToCircle()
	if State.Closed or State.Minimized or not MainWindow.Visible then return end
	State.Minimized = true
	local targetPos = MainWindow.Position
	local shrink = tween(MainWindow, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
		Size = UDim2.fromOffset(60, 60),
		BackgroundTransparency = 0.85
	})
	shrink.Completed:Connect(function()
		if State.Closed or not State.Minimized then return end
		MainWindow.Visible = false
		FloatCircle.Position = targetPos
		FloatCircle.Size = UDim2.fromOffset(22, 22)
		FloatCircle.BackgroundTransparency = 0.85
		FloatCircle.Visible = true
		tween(FloatCircle, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(60, 60),
			BackgroundTransparency = 0.16
		})
	end)
end

local function restoreFromCircle()
	if State.Closed or not State.Minimized then return end
	State.Minimized = false
	local pos = FloatCircle.Position
	local targetSize = (State.Mode == "DEAD_RAILS") and UDim2.fromOffset(356, 442) or UDim2.fromOffset(356, 384)
	FloatCircle.Visible = false
	MainWindow.Position = pos
	MainWindow.Size = UDim2.fromOffset(60, 60)
	MainWindow.BackgroundTransparency = 0.85
	MainWindow.Visible = true
	tween(MainWindow, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Size = targetSize,
		BackgroundTransparency = 0.16
	})
end

track(MinBtn.MouseButton1Click:Connect(minimizeToCircle))
track(FloatCircle.MouseButton1Click:Connect(restoreFromCircle))

track(CloseBtn.MouseButton1Click:Connect(function()
	if State.Closed then return end
	State.Closed = true
	shutdownAllFeatures()
	FloatCircle.Visible = false
	ModePicker.Visible = false
	KeyFrame.Visible = false
	local out = tween(MainWindow, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
		Size = UDim2.fromOffset(356, 10),
		BackgroundTransparency = 1
	})
	out.Completed:Connect(function()
		ScreenGui:Destroy()
	end)
end))

task.spawn(function()
	tween(BarFill, TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = UDim2.new(0.68, 0, 1, 0)
	})
	task.wait(0.3)
	LoaderSub.Text = "Loading PIERHUB key gate..."
	tween(BarFill, TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = UDim2.new(1, 0, 1, 0)
	})
	task.wait(0.4)
	local fade = tween(LoaderFrame, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1
	})
	fade.Completed:Connect(function()
		LoaderFrame.Visible = false
		if isKeySaved() then
			KeyBox.Text = VALID_KEY
		end
		KeyFrame.BackgroundTransparency = 0.9
		KeyFrame.Visible = true
		tween(KeyFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			BackgroundTransparency = 0.16
		})
	end)
end)
