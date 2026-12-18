-- UZBEK_PANEL.client.lua  |  by erkinov
-- Joylashuvi: StarterPlayer > StarterPlayerScripts  (LocalScript)
-- O'z Roblox o'yining uchun: sozlamalar menyusi, fly + bind, shader.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer

local CONFIG = {
	AnimationId = "rbxassetid://190121791298532",
	-- RVR FAMILY rasmini Creator Hub'ga Image sifatida yuklab, shu yerga ID ni qo'ying:
	LogoImage = "rbxassetid://74503932174230",
	MinSpeed = 20,
	MaxSpeed = 500,
	SpeedStep = 20,
	Smoothing =20,
	Tag = "UZBEK_",
}

local THEME = {
	Menu = Color3.fromRGB(12, 7, 22),
	Card = Color3.fromRGB(24, 15, 44),
	Track = Color3.fromRGB(58, 44, 88),
	Accent = Color3.fromRGB(150, 70, 255),
	AccentSoft = Color3.fromRGB(205, 160, 255),
	FlyOff = Color3.fromRGB(120, 60, 220),
	FlyOn = Color3.fromRGB(45, 150, 105),
	Text = Color3.fromRGB(246, 242, 255),
	Muted = Color3.fromRGB(165, 150, 200),
	Ready = Color3.fromRGB(170, 140, 255),
	Flying = Color3.fromRGB(120, 235, 175),
	Warn = Color3.fromRGB(255, 190, 90),
}

local RESERVED_KEYS = {
	[Enum.KeyCode.W] = true,
	[Enum.KeyCode.A] = true,
	[Enum.KeyCode.S] = true,
	[Enum.KeyCode.D] = true,
	[Enum.KeyCode.Space] = true,
	[Enum.KeyCode.LeftControl] = true,
}

local state = {
	speed = 70,
	flying = false,
	shaderOn = false,
	bind = Enum.KeyCode.F,
	waitingBind = false,
	draggingSlider = false,
}

local rig = { character = nil, humanoid = nil, root = nil, track = nil }
local flight = { velocity = nil, attachment = nil, align = nil, loop = nil, current = Vector3.zero, yaw = CFrame.new(), massless = {} }

-- Yordamchilar -------------------------------------------------------------

local function create(className, props, children)
	local instance = Instance.new(className)
	local parent
	for key, value in pairs(props) do
		if key == "Parent" then
			parent = value
		else
			instance[key] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = instance
	end
	instance.Parent = parent
	return instance
end

local function corner(radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function stroke(color, thickness, transparency)
	return create("UIStroke", { Color = color, Thickness = thickness or 1, Transparency = transparency or 0.3 })
end

local function label(parent, content, size, position, font, color, align, width)
	return create("TextLabel", {
		Parent = parent,
		BackgroundTransparency = 1,
		Text = content,
		TextSize = size,
		Position = position,
		Size = width or UDim2.new(1, -28, 0, 24),
		Font = font or Enum.Font.GothamBold,
		TextColor3 = color or THEME.Text,
		TextXAlignment = align or Enum.TextXAlignment.Left,
	})
end

local function button(props, radius)
	props.AutoButtonColor = true
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.Font = props.Font or Enum.Font.GothamBold
	return create("TextButton", props, { corner(radius) })
end

local function card(parent, y, height)
	return create("Frame", {
		Parent = parent,
		Position = UDim2.fromOffset(14, y),
		Size = UDim2.fromOffset(352, height),
		BackgroundColor3 = THEME.Card,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
	}, { corner(12), stroke(THEME.Accent, 1, 0.65) })
end

local function makeSwitch(parent, position, initial, onToggle)
	local value = initial
	local track = create("TextButton", {
		Parent = parent,
		Position = position,
		Size = UDim2.fromOffset(48, 24),
		BackgroundColor3 = initial and THEME.Accent or THEME.Track,
		Text = "",
		AutoButtonColor = false,
	}, { corner(12) })
	local knob = create("Frame", {
		Parent = track,
		Size = UDim2.fromOffset(18, 18),
		Position = initial and UDim2.fromOffset(27, 3) or UDim2.fromOffset(3, 3),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, { corner(9) })

	track.MouseButton1Click:Connect(function()
		value = not value
		TweenService:Create(track, TweenInfo.new(0.2), { BackgroundColor3 = value and THEME.Accent or THEME.Track }):Play()
		TweenService:Create(knob, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
			Position = value and UDim2.fromOffset(27, 3) or UDim2.fromOffset(3, 3),
		}):Play()
		onToggle(value)
	end)
end

local screen = create("ScreenGui", {
	Name = "UZBEK_PANEL",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = LocalPlayer:WaitForChild("PlayerGui"),
})

-- Qishki yuklanish ekrani ---------------------------------------------------

local function snowfall(parent, count)
	local rng = Random.new()
	for _ = 1, count do
		task.spawn(function()
			local size = rng:NextInteger(3, 8)
			local flake = create("Frame", {
				Parent = parent,
				Size = UDim2.fromOffset(size, size),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = rng:NextNumber(0.1, 0.6),
				BorderSizePixel = 0,
				ZIndex = 2,
			}, { corner(size) })
			task.wait(rng:NextNumber(0, 4))
			while flake.Parent do
				local x = rng:NextNumber(0, 1)
				local duration = rng:NextNumber(4, 9)
				flake.Position = UDim2.new(x, 0, 0, -12)
				TweenService:Create(flake, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
					Position = UDim2.new(x + rng:NextNumber(-0.08, 0.08), 0, 1, 12),
				}):Play()
				task.wait(duration)
			end
		end)
	end
end

local function runLoading()
	local cover = create("CanvasGroup", {
		Parent = screen,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(6, 12, 28),
		BorderSizePixel = 0,
		ZIndex = 10,
	})

	local sky = create("UIGradient", {
		Parent = cover,
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(8, 14, 38)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(24, 44, 92)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 160, 220)),
		}),
	})
	TweenService:Create(sky, TweenInfo.new(6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 120 }):Play()

	snowfall(cover, 46)

	local ring = create("Frame", {
		Parent = cover,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.34),
		Size = UDim2.fromOffset(86, 86),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, { corner(43) })
	local ringStroke = create("UIStroke", { Parent = ring, Thickness = 4, Color = Color3.fromRGB(190, 225, 255) })
	create("UIGradient", {
		Parent = ringStroke,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.55, 0.95),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	TweenService:Create(ring, TweenInfo.new(1.1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 }):Play()

	create("TextLabel", {
		Parent = cover,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.34),
		Size = UDim2.fromOffset(60, 60),
		BackgroundTransparency = 1,
		Text = "❄",
		TextSize = 34,
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.fromRGB(225, 240, 255),
		ZIndex = 3,
	})

	local title = create("TextLabel", {
		Parent = cover,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.49),
		Size = UDim2.new(0.9, 0, 0, 50),
		BackgroundTransparency = 1,
		Text = "UZBEK PANEL",
		TextSize = 38,
		Font = Enum.Font.GothamBlack,
		TextColor3 = Color3.new(1, 1, 1),
		TextTransparency = 1,
		ZIndex = 3,
	})
	local pulse = create("UIScale", { Parent = title, Scale = 0.92 })
	TweenService:Create(title, TweenInfo.new(0.8), { TextTransparency = 0 }):Play()
	TweenService:Create(pulse, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.04 }):Play()

	local credit = create("TextLabel", {
		Parent = cover,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.545),
		Size = UDim2.new(0.8, 0, 0, 20),
		BackgroundTransparency = 1,
		Text = "by erkinov",
		TextSize = 13,
		Font = Enum.Font.GothamMedium,
		TextColor3 = Color3.fromRGB(190, 215, 245),
		TextTransparency = 1,
		ZIndex = 3,
	})
	TweenService:Create(credit, TweenInfo.new(1.0), { TextTransparency = 0.1 }):Play()

	local barBackground = create("Frame", {
		Parent = cover,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.63),
		Size = UDim2.fromOffset(280, 6),
		BackgroundColor3 = Color3.fromRGB(30, 48, 92),
		BorderSizePixel = 0,
		ZIndex = 3,
	}, { corner(6) })
	local barFill = create("Frame", {
		Parent = barBackground,
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromRGB(200, 230, 255),
		BorderSizePixel = 0,
		ZIndex = 4,
	}, { corner(6) })

	local phase = create("TextLabel", {
		Parent = cover,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.67),
		Size = UDim2.fromOffset(300, 20),
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 12,
		Font = Enum.Font.GothamMedium,
		TextColor3 = Color3.fromRGB(200, 220, 245),
		ZIndex = 3,
	})

	local stages = {
		{ "Interfeys yuklanmoqda", 0.32 },
		{ "Animatsiyalar tayyorlanmoqda", 0.62 },
		{ "Shaderlar sozlanmoqda", 0.88 },
		{ "Tayyor", 1 },
	}
	local shown = 0
	for _, stage in ipairs(stages) do
		local message, target = stage[1], stage[2]
		phase.Text = message
		TweenService:Create(barFill, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(target, 1) }):Play()
		task.wait(0.55)
		shown = target
	end
	task.wait(0.25)

	TweenService:Create(cover, TweenInfo.new(0.5), { GroupTransparency = 1 }):Play()
	task.wait(0.55)
	cover:Destroy()
end

runLoading()

-- Menyu --------------------------------------------------------------------

local gear = create("TextButton", {
	Parent = screen,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 14),
	Size = UDim2.fromOffset(44, 44),
	BackgroundColor3 = THEME.Menu,
	BackgroundTransparency = 0.1,
	Text = "⚙",
	TextSize = 24,
	TextColor3 = THEME.AccentSoft,
	Font = Enum.Font.SourceSansBold,
	AutoButtonColor = true,
}, { corner(22), stroke(THEME.Accent, 1.5, 0.2) })

local menu = create("CanvasGroup", {
	Parent = screen,
	Visible = false,
	GroupTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(380, 330),
	BackgroundColor3 = THEME.Menu,
	BorderSizePixel = 0,
}, { corner(18), stroke(THEME.Accent, 1.5, 0.25) })
local menuScale = create("UIScale", { Parent = menu, Scale = 0.9 })

create("ImageLabel", {
	Parent = menu,
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Image = CONFIG.LogoImage,
	ImageTransparency = 0.82,
	ScaleType = Enum.ScaleType.Crop,
	ZIndex = 0,
})

create("Frame", {
	Parent = menu,
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.5,
	BorderSizePixel = 0,
	ZIndex = 0,
}, {
	create("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(60, 25, 120), Color3.fromRGB(8, 4, 16)),
	}),
})

local header = create("Frame", {
	Parent = menu,
	Size = UDim2.new(1, 0, 0, 64),
	BackgroundTransparency = 1,
})

local titleLabel = label(header, "UZBEK PANEL", 22, UDim2.fromOffset(20, 10), Enum.Font.GothamBlack, Color3.new(1, 1, 1), nil, UDim2.new(1, -70, 0, 28))
create("UIGradient", {
	Parent = titleLabel,
	Color = ColorSequence.new(Color3.fromRGB(190, 130, 255), Color3.fromRGB(255, 255, 255)),
})
label(header, "by erkinov", 10, UDim2.fromOffset(21, 38), Enum.Font.GothamMedium, THEME.Muted, nil, UDim2.new(1, -70, 0, 16))

local closeButton = button({
	Parent = header,
	Position = UDim2.new(1, -46, 0, 14),
	Size = UDim2.fromOffset(30, 30),
	BackgroundColor3 = THEME.Track,
	Text = "×",
	TextSize = 20,
}, 15)

-- FLY kartasi
local flyCard = card(menu, 72, 130)

local flyButton = button({
	Parent = flyCard,
	Position = UDim2.fromOffset(14, 12),
	Size = UDim2.fromOffset(226, 40),
	BackgroundColor3 = THEME.FlyOff,
	Text = "FLY  ·  OFF",
	TextSize = 13,
}, 10)

local bindButton = button({
	Parent = flyCard,
	Position = UDim2.fromOffset(250, 12),
	Size = UDim2.fromOffset(88, 40),
	BackgroundColor3 = THEME.Track,
	Text = "BIND: F",
	TextSize = 11,
}, 10)

label(flyCard, "TEZLIK", 10, UDim2.fromOffset(14, 62), Enum.Font.GothamBold, THEME.Muted, nil, UDim2.fromOffset(100, 18))
local speedReadout = label(flyCard, tostring(state.speed), 12, UDim2.fromOffset(238, 62), Enum.Font.GothamBold, THEME.Text, Enum.TextXAlignment.Right, UDim2.fromOffset(100, 18))

local minusButton = button({
	Parent = flyCard,
	Position = UDim2.fromOffset(14, 88),
	Size = UDim2.fromOffset(36, 30),
	BackgroundColor3 = THEME.Track,
	Text = "−",
	TextSize = 18,
}, 8)
local plusButton = button({
	Parent = flyCard,
	Position = UDim2.fromOffset(302, 88),
	Size = UDim2.fromOffset(36, 30),
	BackgroundColor3 = THEME.Track,
	Text = "+",
	TextSize = 18,
}, 8)

local sliderTrack = create("Frame", {
	Parent = flyCard,
	Position = UDim2.fromOffset(60, 100),
	Size = UDim2.fromOffset(232, 6),
	BackgroundColor3 = THEME.Track,
	BorderSizePixel = 0,
}, { corner(6) })
local sliderFill = create("Frame", {
	Parent = sliderTrack,
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = THEME.Accent,
	BorderSizePixel = 0,
}, { corner(6) })
local sliderHitbox = create("TextButton", {
	Parent = flyCard,
	Position = UDim2.fromOffset(56, 88),
	Size = UDim2.fromOffset(240, 30),
	BackgroundTransparency = 1,
	Text = "",
})

-- SHADER kartasi
local shaderCard = card(menu, 212, 54)
label(shaderCard, "SHADER", 13, UDim2.fromOffset(14, 15), Enum.Font.GothamBold, THEME.Text, nil, UDim2.fromOffset(200, 24))

local statusLabel = label(menu, "STATUS: READY", 10, UDim2.fromOffset(20, 280), Enum.Font.GothamMedium, THEME.Ready, nil, UDim2.new(1, -40, 0, 18))
label(menu, "UZBEK PANEL  ·  by erkinov", 9, UDim2.fromOffset(20, 302), Enum.Font.GothamMedium, THEME.Muted, nil, UDim2.new(1, -40, 0, 14))

local function setStatus(message, color)
	statusLabel.Text = "STATUS: " .. message
	statusLabel.TextColor3 = color or THEME.Ready
end

-- Menyuni ochish / yopish
local menuOpen = false
local function setMenu(open)
	menuOpen = open
	if open then
		menu.Visible = true
		TweenService:Create(menu, TweenInfo.new(0.28, Enum.EasingStyle.Quad), { GroupTransparency = 0 }):Play()
		TweenService:Create(menuScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	else
		TweenService:Create(menu, TweenInfo.new(0.2), { GroupTransparency = 1 }):Play()
		TweenService:Create(menuScale, TweenInfo.new(0.2), { Scale = 0.9 }):Play()
		task.delay(0.22, function()
			if not menuOpen then
				menu.Visible = false
			end
		end)
	end
	TweenService:Create(gear, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Rotation = open and 90 or 0 }):Play()
end

gear.MouseButton1Click:Connect(function()
	setMenu(not menuOpen)
end)
closeButton.MouseButton1Click:Connect(function()
	setMenu(false)
end)

-- Menyuni sudrab ko'chirish
do
	local dragOrigin, startPosition
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragOrigin = input.Position
			startPosition = menu.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragOrigin and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragOrigin
			menu.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragOrigin = nil
		end
	end)
end

-- Tezlik ---------------------------------------------------------------------

local function setSpeed(value)
	state.speed = math.clamp(math.floor(value + 0.5), CONFIG.MinSpeed, CONFIG.MaxSpeed)
	speedReadout.Text = tostring(state.speed)
	sliderFill.Size = UDim2.fromScale((state.speed - CONFIG.MinSpeed) / (CONFIG.MaxSpeed - CONFIG.MinSpeed), 1)
end
setSpeed(state.speed)

minusButton.MouseButton1Click:Connect(function()
	setSpeed(state.speed - CONFIG.SpeedStep)
end)
plusButton.MouseButton1Click:Connect(function()
	setSpeed(state.speed + CONFIG.SpeedStep)
end)

local function speedFromPointer(x)
	local alpha = math.clamp((x - sliderTrack.AbsolutePosition.X) / sliderTrack.AbsoluteSize.X, 0, 1)
	setSpeed(CONFIG.MinSpeed + alpha * (CONFIG.MaxSpeed - CONFIG.MinSpeed))
end

sliderHitbox.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		state.draggingSlider = true
		speedFromPointer(input.Position.X)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if state.draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		speedFromPointer(input.Position.X)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		state.draggingSlider = false
	end
end)

-- Shader (Roblox post-processing, tiniq va yorqin ko'rinish) -------------------

local shaderBackup = {
	Brightness = Lighting.Brightness,
	ExposureCompensation = Lighting.ExposureCompensation,
	EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
	EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
	ShadowSoftness = Lighting.ShadowSoftness,
}

local SHADER_EFFECTS = {
	{ "BloomEffect", "Bloom", { Intensity = 0.05, Size = 10, Threshold = 2 } },
	{ "ColorCorrectionEffect", "Color", {
		Brightness = -0.05,
		Contrast = 0.26,
		Saturation = -0.04,
		TintColor = Color3.fromRGB(214, 228, 246),
	} },
	{ "Atmosphere", "Atmosphere", {
		Density = 0.3,
		Offset = 0.15,
		Haze = 0.9,
		Glare = 0,
		Color = Color3.fromRGB(168, 182, 202),
		Decay = Color3.fromRGB(110, 125, 150),
	} },
	{ "BlurEffect", "MotionBlur", { Size = 0 } },
}

local snow = { part = nil, loop = nil }
local blurState = { current = 0, lastCFrame = nil }

local function stopShaderLoop()
	if snow.loop then
		snow.loop:Disconnect()
		snow.loop = nil
	end
	if snow.part then
		snow.part:Destroy()
		snow.part = nil
	end
	blurState.current = 0
	blurState.lastCFrame = nil
end

local function startShaderLoop()
	stopShaderLoop()

	snow.part = create("Part", {
		Name = CONFIG.Tag .. "SnowEmitter",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Locked = true,
		Transparency = 1,
		Size = Vector3.new(90, 1, 90),
		Parent = workspace.CurrentCamera,
	})
	create("ParticleEmitter", {
		Parent = snow.part,
		Rate = 90,
		Lifetime = NumberRange.new(7, 9),
		Speed = NumberRange.new(5, 9),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(15, 15),
		Acceleration = Vector3.new(2, 0, 1),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-20, 20),
		LightEmission = 0.15,
		Size = NumberSequence.new(0.18),
		Color = ColorSequence.new(Color3.new(1, 1, 1)),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.1, 0.25),
			NumberSequenceKeypoint.new(0.9, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})

	snow.loop = RunService.RenderStepped:Connect(function(deltaTime)
		local camera = workspace.CurrentCamera
		local cameraCFrame = camera.CFrame

		if snow.part then
			if snow.part.Parent ~= camera then
				snow.part.Parent = camera
			end
			snow.part.CFrame = CFrame.new(cameraCFrame.Position + Vector3.new(0, 35, 0))
		end

		local blur = Lighting:FindFirstChild(CONFIG.Tag .. "MotionBlur")
		local previous = blurState.lastCFrame
		if blur and previous and deltaTime > 0 then
			local angular = math.deg(math.acos(math.clamp(previous.LookVector:Dot(cameraCFrame.LookVector), -1, 1))) / deltaTime
			local linear = (cameraCFrame.Position - previous.Position).Magnitude / deltaTime
			local target = math.clamp(angular * 0.01 + linear * 0.02 - 0.4, 0, 3)
			blurState.current += (target - blurState.current) * (1 - math.exp(-8 * deltaTime))
			blur.Size = blurState.current
		end
		blurState.lastCFrame = cameraCFrame
	end)
end

local cloudsBackup = nil

local function setShader(enabled)
	state.shaderOn = enabled
	stopShaderLoop()

	for _, child in ipairs(Lighting:GetChildren()) do
		if string.sub(child.Name, 1, #CONFIG.Tag) == CONFIG.Tag then
			child:Destroy()
		end
	end

	local terrain = workspace.Terrain
	local ownClouds = terrain:FindFirstChild(CONFIG.Tag .. "Clouds")
	if ownClouds then
		ownClouds:Destroy()
	end

	if not enabled then
		for property, value in pairs(shaderBackup) do
			Lighting[property] = value
		end
		local clouds = terrain:FindFirstChildOfClass("Clouds")
		if clouds and cloudsBackup then
			clouds.Cover, clouds.Density, clouds.Color = cloudsBackup.Cover, cloudsBackup.Density, cloudsBackup.Color
		end
		cloudsBackup = nil
		return
	end

	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ShadowSoftness = 0.1

	local built = {}
	for _, spec in ipairs(SHADER_EFFECTS) do
		local props = { Name = CONFIG.Tag .. spec[2], Parent = Lighting }
		for key, value in pairs(spec[3]) do
			props[key] = value
		end
		built[spec[2]] = create(spec[1], props)
	end

	local fade = TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

	local color = built.Color
	local colorGoal = {
		Brightness = color.Brightness,
		Contrast = color.Contrast,
		Saturation = color.Saturation,
		TintColor = color.TintColor,
	}
	color.Brightness, color.Contrast, color.Saturation, color.TintColor = 0, 0, 0, Color3.new(1, 1, 1)
	TweenService:Create(color, fade, colorGoal):Play()

	local bloom = built.Bloom
	local bloomGoal = { Intensity = bloom.Intensity }
	bloom.Intensity = 0
	TweenService:Create(bloom, fade, bloomGoal):Play()

	TweenService:Create(Lighting, fade, {
		ExposureCompensation = shaderBackup.ExposureCompensation - 0.25,
		Brightness = shaderBackup.Brightness * 0.8,
	}):Play()

	local cloudColor = Color3.fromRGB(150, 160, 175)
	local clouds = terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		cloudsBackup = { Cover = clouds.Cover, Density = clouds.Density, Color = clouds.Color }
	else
		clouds = create("Clouds", { Name = CONFIG.Tag .. "Clouds", Cover = 0, Density = 0, Color = cloudColor, Parent = terrain })
	end
	TweenService:Create(clouds, fade, { Cover = 0.7, Density = 0.65, Color = cloudColor }):Play()

	startShaderLoop()
end

makeSwitch(shaderCard, UDim2.fromOffset(290, 15), false, setShader)

-- Personaj va animatsiya ------------------------------------------------------

local function bindCharacter(character)
	rig.character = character
	rig.humanoid = character:WaitForChild("Humanoid")
	rig.root = character:WaitForChild("HumanoidRootPart")

	local animator = rig.humanoid:FindFirstChildOfClass("Animator") or create("Animator", { Parent = rig.humanoid })
	local animation = create("Animation", { AnimationId = CONFIG.AnimationId })
	local loaded, track = pcall(function()
		return animator:LoadAnimation(animation)
	end)

	rig.track = loaded and track or nil
	if rig.track then
		rig.track.Priority = Enum.AnimationPriority.Action4
		rig.track.Looped = true
	end
end

-- O'z uchish pozasi (animatsiya ID ishlamasa) ------------------------------------

local pose = { active = false, motors = {}, originals = {}, connection = nil, time = 0 }

local R15_JOINTS = { "RightShoulder", "LeftShoulder", "RightHip", "LeftHip", "RightKnee", "LeftKnee", "Neck" }
local R6_JOINTS = { "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip", "Neck" }

local function leanAmount(moving)
	if pose.active then
		return math.rad(65) * math.max(moving, 0.4)
	end
	return math.rad(35) * moving
end

local function applyPose(deltaTime)
	if not rig.humanoid then
		return
	end
	pose.time += deltaTime

	local moving = math.clamp(flight.current.Magnitude / math.max(state.speed, 1), 0, 1)
	local sway = math.sin(pose.time * 2) * math.rad(3)
	local flutter = math.sin(pose.time * 9) * math.rad(5) * moving
	local armRaise = math.rad(110 + 55 * moving)
	local neckTilt = leanAmount(moving) * 0.6

	local function set(name, transform)
		local motor = pose.motors[name]
		if motor and motor.Parent then
			motor.C0 = pose.originals[name] * transform
		end
	end

	if rig.humanoid.RigType == Enum.HumanoidRigType.R15 then
		set("RightShoulder", CFrame.Angles(armRaise + sway, 0, math.rad(8)))
		set("LeftShoulder", CFrame.Angles(armRaise - sway, 0, math.rad(-8)))
		set("RightHip", CFrame.Angles(math.rad(-8) + flutter, 0, math.rad(3)))
		set("LeftHip", CFrame.Angles(math.rad(-8) - flutter, 0, math.rad(-3)))
		set("RightKnee", CFrame.Angles(math.rad(-12), 0, 0))
		set("LeftKnee", CFrame.Angles(math.rad(-12), 0, 0))
		set("Neck", CFrame.Angles(neckTilt, 0, 0))
	else
		set("Right Shoulder", CFrame.Angles(0, 0, armRaise + sway))
		set("Left Shoulder", CFrame.Angles(0, 0, -(armRaise - sway)))
		set("Right Hip", CFrame.Angles(0, 0, math.rad(-8) + flutter))
		set("Left Hip", CFrame.Angles(0, 0, -(math.rad(-8) - flutter)))
		set("Neck", CFrame.Angles(-neckTilt, 0, 0))
	end
end

local function startPose()
	if pose.active or not rig.humanoid or not rig.character then
		return
	end
	local names = rig.humanoid.RigType == Enum.HumanoidRigType.R15 and R15_JOINTS or R6_JOINTS
	pose.motors, pose.originals = {}, {}
	for _, descendant in ipairs(rig.character:GetDescendants()) do
		if descendant:IsA("Motor6D") and table.find(names, descendant.Name) then
			pose.motors[descendant.Name] = descendant
			pose.originals[descendant.Name] = descendant.C0
		end
	end
	pose.active = true
	pose.time = 0
	pose.connection = RunService.RenderStepped:Connect(applyPose)
end

local function stopPose()
	if pose.connection then
		pose.connection:Disconnect()
		pose.connection = nil
	end
	for name, motor in pairs(pose.motors) do
		if motor.Parent then
			motor.C0 = pose.originals[name]
		end
	end
	pose.motors, pose.originals = {}, {}
	pose.active = false
end

-- Uchish ---------------------------------------------------------------------

local function readDirection(camera)
	local direction = Vector3.zero
	local look, right = camera.CFrame.LookVector, camera.CFrame.RightVector
	local bindings = {
		{ Enum.KeyCode.W, look },
		{ Enum.KeyCode.S, -look },
		{ Enum.KeyCode.D, right },
		{ Enum.KeyCode.A, -right },
		{ Enum.KeyCode.Space, Vector3.yAxis },
		{ Enum.KeyCode.LeftControl, -Vector3.yAxis },
	}
	for _, binding in ipairs(bindings) do
		if UserInputService:IsKeyDown(binding[1]) then
			direction += binding[2]
		end
	end
	return direction
end

local function stopFlight()
	state.flying = false

	if flight.loop then
		flight.loop:Disconnect()
		flight.loop = nil
	end
	for _, object in ipairs({ flight.velocity, flight.align, flight.attachment }) do
		if object then
			object:Destroy()
		end
	end
	flight.velocity, flight.align, flight.attachment = nil, nil, nil
	flight.current = Vector3.zero

	stopPose()

	if rig.track and rig.track.IsPlaying then
		rig.track:Stop(0.25)
	end
	if rig.animate and rig.animate.Parent then
		rig.animate.Enabled = true
	end
	rig.animate = nil

	for part, original in pairs(flight.massless) do
		if part.Parent then
			part.Massless = original
		end
	end
	flight.massless = {}

	if rig.root and rig.root.Parent then
		rig.root.AssemblyLinearVelocity = Vector3.zero
		rig.root.AssemblyAngularVelocity = Vector3.zero
		rig.root.CFrame = CFrame.new(rig.root.Position) * flight.yaw.Rotation
	end

	if rig.humanoid then
		rig.humanoid.PlatformStand = false
		rig.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end

	flyButton.Text = "FLY  ·  OFF"
	TweenService:Create(flyButton, TweenInfo.new(0.2), { BackgroundColor3 = THEME.FlyOff }):Play()
	setStatus("READY", THEME.Ready)
end

local function startFlight()
	if state.flying or not rig.root or not rig.humanoid or rig.humanoid.Health <= 0 then
		return
	end
	state.flying = true

	flight.attachment = create("Attachment", { Name = CONFIG.Tag .. "FlightAttachment", Parent = rig.root })
	flight.velocity = create("LinearVelocity", {
		Name = CONFIG.Tag .. "FlightVelocity",
		Parent = rig.root,
		Attachment0 = flight.attachment,
		RelativeTo = Enum.ActuatorRelativeTo.World,
		VelocityConstraintMode = Enum.VelocityConstraintMode.Vector,
		MaxForce = 1e7,
		VectorVelocity = Vector3.zero,
	})
	flight.align = create("AlignOrientation", {
		Name = CONFIG.Tag .. "FlightAlign",
		Parent = rig.root,
		Mode = Enum.OrientationAlignmentMode.OneAttachment,
		Attachment0 = flight.attachment,
		MaxTorque = 1e7,
		Responsiveness = 25,
		CFrame = rig.root.CFrame.Rotation,
	})

	flight.massless = {}
	for _, part in ipairs(rig.character:GetDescendants()) do
		if part:IsA("BasePart") and part ~= rig.root then
			flight.massless[part] = part.Massless
			part.Massless = true
		end
	end

	rig.humanoid.PlatformStand = true
	rig.humanoid:ChangeState(Enum.HumanoidStateType.Physics)

	rig.animate = rig.character and rig.character:FindFirstChild("Animate")
	if rig.animate then
		rig.animate.Enabled = false
	end
	local animator = rig.humanoid:FindFirstChildOfClass("Animator")
	if animator then
		for _, playing in ipairs(animator:GetPlayingAnimationTracks()) do
			if playing ~= rig.track then
				playing:Stop(0.15)
			end
		end
	end

	local animated = false
	if rig.track then
		animated = pcall(function()
			rig.track:Play(0.25)
		end)
		task.delay(0.8, function()
			if state.flying and rig.track and rig.track.Length == 0 then
				startPose()
				setStatus("FLYING  (animatsiya yuklanmadi, o'z pozasi)", THEME.Warn)
			end
		end)
	else
		startPose()
	end

	flyButton.Text = "FLY  ·  ON"
	TweenService:Create(flyButton, TweenInfo.new(0.2), { BackgroundColor3 = THEME.FlyOn }):Play()
	if animated then
		setStatus("FLYING", THEME.Flying)
	else
		setStatus("FLYING  (o'z pozasi)", THEME.Warn)
	end

	flight.loop = RunService.RenderStepped:Connect(function(deltaTime)
		if not state.flying or not flight.velocity or not rig.root then
			return
		end

		local camera = workspace.CurrentCamera
		local direction = readDirection(camera)
		local target = direction.Magnitude > 0 and direction.Unit * state.speed or Vector3.zero
		flight.current = flight.current:Lerp(target, 1 - math.exp(-CONFIG.Smoothing * deltaTime))
		flight.velocity.VectorVelocity = flight.current

		local look = camera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0.01 then
			flight.yaw = CFrame.lookAt(Vector3.zero, flat.Unit)
		end
		local lean = leanAmount(math.clamp(flight.current.Magnitude / state.speed, 0, 1))
		flight.align.CFrame = flight.yaw * CFrame.Angles(-lean, 0, 0)

	end)
end

local function toggleFlight()
	if state.flying then
		stopFlight()
	else
		startFlight()
	end
end

flyButton.MouseButton1Click:Connect(toggleFlight)

-- Bind -----------------------------------------------------------------------

local function refreshBind()
	bindButton.Text = state.waitingBind and "..." or ("BIND: " .. state.bind.Name)
end

bindButton.MouseButton1Click:Connect(function()
	state.waitingBind = true
	refreshBind()
	setStatus("klavishani bosing (Esc: bekor)", THEME.Warn)
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end

	if state.waitingBind then
		state.waitingBind = false
		if input.KeyCode == Enum.KeyCode.Escape then
			setStatus(state.flying and "FLYING" or "READY", state.flying and THEME.Flying or THEME.Ready)
		elseif RESERVED_KEYS[input.KeyCode] then
			setStatus("bu klavisha harakat uchun band", THEME.Warn)
		else
			state.bind = input.KeyCode
			setStatus(state.flying and "FLYING" or "READY", state.flying and THEME.Flying or THEME.Ready)
		end
		refreshBind()
		return
	end

	if not processed and input.KeyCode == state.bind then
		toggleFlight()
	end
end)

LocalPlayer.CharacterAdded:Connect(function(character)
	if state.flying then
		stopFlight()
	end
	bindCharacter(character)
end)

if LocalPlayer.Character then
	bindCharacter(LocalPlayer.Character)
end

refreshBind()
setStatus("READY", THEME.Ready)
