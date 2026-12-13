if not game:IsLoaded() then game.Loaded:Wait() end
do -- running it twice would stack two copies
	local e = (getgenv and getgenv()) or _G
	if e.SpidermanLoaded then return end
	e.SpidermanLoaded = true
end
-- ===== SETTINGS (the SM button changes these) =====
_G.SpiderCfg = { speed = 140, turn = 110, sink = 9, charge = 1.2, hold = 0.35, idle = 3,
	height = 0.4, reach = 1000, fx = {}, fp = false, fpBody = "arms", endless = false, jumpLine = true, vfx = true, flip = true, zoom = true, antifall = true, antifling = true, dive = true, sense = false, airswing = false, doubleTapZip = true, webSwing = true, diveBtn = true, sprintBtn = true, sprintSpeed = 34, theme = true, autoTricks = true }
pcall(function()
	for k, v in pairs(game:GetService("HttpService"):JSONDecode(readfile("spiderman_cfg.json"))) do
		if (k == "height" or k == "reach" or k == "fp" or k == "fpBody" or k == "endless" or k == "jumpLine" or k == "vfx" or k == "airswing" or k == "doubleTapZip" or k == "webSwing" or k == "sense" or k == "dive" or k == "diveBtn" or k == "sprintBtn" or k == "sprintSpeed" or k == "theme" or k == "autoTricks") and type(v) == type(_G.SpiderCfg[k]) then _G.SpiderCfg[k] = v end
		if k == "fx" and type(v) == "table" then
			for fk, fv in pairs(v) do if type(fv) == "boolean" then _G.SpiderCfg.fx[fk] = fv end end
		end
	end
end)
_G.SpidermanLift = _G.SpiderCfg.height

-- ===== SOUNDS =====
do
	local SoundService = game:GetService("SoundService")
	local function make(name, id, volume, looped)
		local old = SoundService:FindFirstChild(name)
		if old then old:Destroy() end
		local s = Instance.new("Sound")
		s.Name, s.SoundId, s.Volume, s.Looped = name, "rbxassetid://" .. id, volume, looped or false
		s.Parent = SoundService
		return s
	end
	local sfx = {
		swing = make("SpiderSwingSfx", "4919529864", 0.7),
		leap = make("SpiderLeapSfx", "107530256008041", 0.8),
		zip = make("SpiderZipSfx", "115670833666378", 0.8),
	}
	local theme = make("SpiderThemeSong", "116378050797799", 0.35, true)

	_G.SpiderSfx = function(name)
		local s = sfx[name]
		if s then s.TimePosition = 0; s:Play() end
	end
	_G.SpiderTheme = function(on)
		if on then
			if not theme.IsPlaying then theme:Play() end
		else
			theme:Stop()
		end
	end
	_G.SpiderTheme(_G.SpiderCfg.theme)

	-- wind: louder and higher the faster you move
	local wind = make("SpiderWindSfx", "93035214379043", 0, true)
	local player = game:GetService("Players").LocalPlayer
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local speed = root and root.AssemblyLinearVelocity.Magnitude or 0
		local a = math.clamp((speed - 45) / 150, 0, 1) -- silent when walking / sprinting
		wind.Volume = wind.Volume + (a * 0.9 - wind.Volume) * math.min(1, dt * 5)
		wind.PlaybackSpeed = 0.85 + 0.45 * a
		if wind.Volume > 0.01 then
			if not wind.IsPlaying then wind:Play() end
		elseif wind.IsPlaying then
			wind:Stop()
		end
	end)
end
script = Instance.new("LocalScript")

repeat wait()
	a = pcall(function()
		game:WaitForChild("Players").LocalPlayer:WaitForChild("PlayerScripts").ChildAdded:Connect(function(c)
			if c.Name == "PlayerScriptsLoader"then
				c.Disabled = true
			end
		end)
	end)
	if a == true then break end
until true == false

game:WaitForChild("Players").LocalPlayer:WaitForChild("PlayerScripts").ChildAdded:Connect(function(c)
	if c.Name == "PlayerScriptsLoader"then
		c.Disabled = true
	end
end)

function _CameraUI()
	local Players = game:GetService("Players")
	local TweenService = game:GetService("TweenService")

	local LocalPlayer = Players.LocalPlayer
	if not LocalPlayer then
		Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
		LocalPlayer = Players.LocalPlayer
	end

	local function waitForChildOfClass(parent, class)
		local child = parent:FindFirstChildOfClass(class)
		while not child or child.ClassName ~= class do
			child = parent.ChildAdded:Wait()
		end
		return child
	end

	local PlayerGui = waitForChildOfClass(LocalPlayer, "PlayerGui")

	local TOAST_OPEN_SIZE = UDim2.new(0, 326, 0, 58)
	local TOAST_CLOSED_SIZE = UDim2.new(0, 80, 0, 58)
	local TOAST_BACKGROUND_COLOR = Color3.fromRGB(32, 32, 32)
	local TOAST_BACKGROUND_TRANS = 0.4
	local TOAST_FOREGROUND_COLOR = Color3.fromRGB(200, 200, 200)
	local TOAST_FOREGROUND_TRANS = 0

	-- Convenient syntax for creating a tree of instanes
	local function create(className)
		return function(props)
			local inst = Instance.new(className)
			local parent = props.Parent
			props.Parent = nil
			for name, val in pairs(props) do
				if type(name) == "string" then
					inst[name] = val
				else
					val.Parent = inst
				end
			end
			-- Only set parent after all other properties are initialized
			inst.Parent = parent
			return inst
		end
	end

	local initialized = false

	local uiRoot
	local toast
	local toastIcon
	local toastUpperText
	local toastLowerText

	local function initializeUI()
		assert(not initialized)

		uiRoot = create("ScreenGui"){
			Name = "RbxCameraUI",
			AutoLocalize = false,
			Enabled = true,
			DisplayOrder = -1, -- Appears behind default developer UI
			IgnoreGuiInset = false,
			ResetOnSpawn = false,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,

			create("ImageLabel"){
				Name = "Toast",
				Visible = false,
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.new(0.5, 0, 0, 8),
				Size = TOAST_CLOSED_SIZE,
				Image = "rbxasset://textures/ui/Camera/CameraToast9Slice.png",
				ImageColor3 = TOAST_BACKGROUND_COLOR,
				ImageRectSize = Vector2.new(6, 6),
				ImageTransparency = 1,
				ScaleType = Enum.ScaleType.Slice,
				SliceCenter = Rect.new(3, 3, 3, 3),
				ClipsDescendants = true,

				create("Frame"){
					Name = "IconBuffer",
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Position = UDim2.new(0, 0, 0, 0),
					Size = UDim2.new(0, 80, 1, 0),

					create("ImageLabel"){
						Name = "Icon",
						AnchorPoint = Vector2.new(0.5, 0.5),
						BackgroundTransparency = 1,
						Position = UDim2.new(0.5, 0, 0.5, 0),
						Size = UDim2.new(0, 48, 0, 48),
						ZIndex = 2,
						Image = "rbxasset://textures/ui/Camera/CameraToastIcon.png",
						ImageColor3 = TOAST_FOREGROUND_COLOR,
						ImageTransparency = 1,
					}
				},

				create("Frame"){
					Name = "TextBuffer",
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Position = UDim2.new(0, 80, 0, 0),
					Size = UDim2.new(1, -80, 1, 0),
					ClipsDescendants = true,

					create("TextLabel"){
						Name = "Upper",
						AnchorPoint = Vector2.new(0, 1),
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 0, 0.5, 0),
						Size = UDim2.new(1, 0, 0, 19),
						Font = Enum.Font.GothamSemibold,
						Text = "Camera control enabled",
						TextColor3 = TOAST_FOREGROUND_COLOR,
						TextTransparency = 1,
						TextSize = 19,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextYAlignment = Enum.TextYAlignment.Center,
					},

					create("TextLabel"){
						Name = "Lower",
						AnchorPoint = Vector2.new(0, 0),
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 0, 0.5, 3),
						Size = UDim2.new(1, 0, 0, 15),
						Font = Enum.Font.Gotham,
						Text = "Right mouse button to toggle",
						TextColor3 = TOAST_FOREGROUND_COLOR,
						TextTransparency = 1,
						TextSize = 15,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextYAlignment = Enum.TextYAlignment.Center,
					},
				},
			},

			Parent = PlayerGui,
		}

		toast = uiRoot.Toast
		toastIcon = toast.IconBuffer.Icon
		toastUpperText = toast.TextBuffer.Upper
		toastLowerText = toast.TextBuffer.Lower

		initialized = true
	end

	local CameraUI = {}

	do
		-- Instantaneously disable the toast or enable for opening later on. Used when switching camera modes.
		function CameraUI.setCameraModeToastEnabled(enabled)
			if not enabled and not initialized then
				return
			end

			if not initialized then
				initializeUI()
			end

			toast.Visible = enabled
			if not enabled then
				CameraUI.setCameraModeToastOpen(false)
			end
		end

		local tweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

		-- Tween the toast in or out. Toast must be enabled with setCameraModeToastEnabled.
		function CameraUI.setCameraModeToastOpen(open)
			assert(initialized)

			TweenService:Create(toast, tweenInfo, {
				Size = open and TOAST_OPEN_SIZE or TOAST_CLOSED_SIZE,
				ImageTransparency = open and TOAST_BACKGROUND_TRANS or 1,
			}):Play()

			TweenService:Create(toastIcon, tweenInfo, {
				ImageTransparency = open and TOAST_FOREGROUND_TRANS or 1,
			}):Play()

			TweenService:Create(toastUpperText, tweenInfo, {
				TextTransparency = open and TOAST_FOREGROUND_TRANS or 1,
			}):Play()

			TweenService:Create(toastLowerText, tweenInfo, {
				TextTransparency = open and TOAST_FOREGROUND_TRANS or 1,
			}):Play()
		end
	end

	return CameraUI
end

function _CameraToggleStateController()
	local Players = game:GetService("Players")
	local UserInputService = game:GetService("UserInputService")
	local GameSettings = UserSettings():GetService("UserGameSettings")

	local LocalPlayer = Players.LocalPlayer
	if not LocalPlayer then
		Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
		LocalPlayer = Players.LocalPlayer
	end

	local Mouse = LocalPlayer:GetMouse()

	local Input = _CameraInput()
	local CameraUI = _CameraUI()

	local lastTogglePan = false
	local lastTogglePanChange = tick()

	local CROSS_MOUSE_ICON = "rbxasset://textures/Cursors/CrossMouseIcon.png"

	local lockStateDirty = false
	local wasTogglePanOnTheLastTimeYouWentIntoFirstPerson = false
	local lastFirstPerson = false

	CameraUI.setCameraModeToastEnabled(false)

	return function(isFirstPerson)
		local togglePan = Input.getTogglePan()
		local toastTimeout = 3

		if isFirstPerson and togglePan ~= lastTogglePan then
			lockStateDirty = true
		end

		if lastTogglePan ~= togglePan or tick() - lastTogglePanChange > toastTimeout then
			local doShow = togglePan and tick() - lastTogglePanChange < toastTimeout

			CameraUI.setCameraModeToastOpen(doShow)

			if togglePan then
				lockStateDirty = false
			end
			lastTogglePanChange = tick()
			lastTogglePan = togglePan
		end

		if isFirstPerson ~= lastFirstPerson then
			if isFirstPerson then
				wasTogglePanOnTheLastTimeYouWentIntoFirstPerson = Input.getTogglePan()
				Input.setTogglePan(true)
			elseif not lockStateDirty then
				Input.setTogglePan(wasTogglePanOnTheLastTimeYouWentIntoFirstPerson)
			end
		end

		if isFirstPerson then
			if Input.getTogglePan() then
				Mouse.Icon = CROSS_MOUSE_ICON
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
				--GameSettings.RotationType = Enum.RotationType.CameraRelative
			else
				Mouse.Icon = ""
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				--GameSettings.RotationType = Enum.RotationType.CameraRelative
			end

		elseif Input.getTogglePan() then
			Mouse.Icon = CROSS_MOUSE_ICON
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			GameSettings.RotationType = Enum.RotationType.MovementRelative

		elseif Input.getHoldPan() then
			Mouse.Icon = ""
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			GameSettings.RotationType = Enum.RotationType.MovementRelative

		else
			Mouse.Icon = ""
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			GameSettings.RotationType = Enum.RotationType.MovementRelative
		end

		lastFirstPerson = isFirstPerson
	end
end

function _CameraInput()
	local UserInputService = game:GetService("UserInputService")

	local MB_TAP_LENGTH = 0.3 -- length of time for a short mouse button tap to be registered

	local rmbDown, rmbUp
	do
		local rmbDownBindable = Instance.new("BindableEvent")
		local rmbUpBindable = Instance.new("BindableEvent")

		rmbDown = rmbDownBindable.Event
		rmbUp = rmbUpBindable.Event

		UserInputService.InputBegan:Connect(function(input, gpe)
			if not gpe and input.UserInputType == Enum.UserInputType.MouseButton2 then
				rmbDownBindable:Fire()
			end
		end)

		UserInputService.InputEnded:Connect(function(input, gpe)
			if input.UserInputType == Enum.UserInputType.MouseButton2 then
				rmbUpBindable:Fire()
			end
		end)
	end

	local holdPan = false
	local togglePan = false
	local lastRmbDown = 0 -- tick() timestamp of the last right mouse button down event

	local CameraInput = {}

	function CameraInput.getHoldPan()
		return holdPan
	end

	function CameraInput.getTogglePan()
		return togglePan
	end

	function CameraInput.getPanning()
		return togglePan or holdPan
	end

	function CameraInput.setTogglePan(value)
		togglePan = value
	end

	local cameraToggleInputEnabled = false
	local rmbDownConnection
	local rmbUpConnection

	function CameraInput.enableCameraToggleInput()
		if cameraToggleInputEnabled then
			return
		end
		cameraToggleInputEnabled = true

		holdPan = false
		togglePan = false

		if rmbDownConnection then
			rmbDownConnection:Disconnect()
		end

		if rmbUpConnection then
			rmbUpConnection:Disconnect()
		end

		rmbDownConnection = rmbDown:Connect(function()
			holdPan = true
			lastRmbDown = tick()
		end)

		rmbUpConnection = rmbUp:Connect(function()
			holdPan = false
			if tick() - lastRmbDown < MB_TAP_LENGTH and (togglePan or UserInputService:GetMouseDelta().Magnitude < 2) then
				togglePan = not togglePan
			end
		end)
	end

	function CameraInput.disableCameraToggleInput()
		if not cameraToggleInputEnabled then
			return
		end
		cameraToggleInputEnabled = false

		if rmbDownConnection then
			rmbDownConnection:Disconnect()
			rmbDownConnection = nil
		end
		if rmbUpConnection then
			rmbUpConnection:Disconnect()
			rmbUpConnection = nil
		end
	end

	return CameraInput
end

function _BaseCamera()
        --[[
            BaseCamera - Abstract base class for camera control modules
            2018 Camera Update - AllYourBlox
        --]]

	--[[ Local Constants ]]--
	local UNIT_Z = Vector3.new(0,0,1)
	local X1_Y0_Z1 = Vector3.new(1,0,1)	--Note: not a unit vector, used for projecting onto XZ plane

	local THUMBSTICK_DEADZONE = 0.2
	local DEFAULT_DISTANCE = 12.5	-- Studs
	local PORTRAIT_DEFAULT_DISTANCE = 25		-- Studs
	local FIRST_PERSON_DISTANCE_THRESHOLD = 1.0 -- Below this value, snap into first person

	local CAMERA_ACTION_PRIORITY = Enum.ContextActionPriority.Default.Value

	-- Note: DotProduct check in CoordinateFrame::lookAt() prevents using values within about
	-- 8.11 degrees of the +/- Y axis, that's why these limits are currently 80 degrees
	local MIN_Y = math.rad(-80)
	local MAX_Y = math.rad(80)

	local TOUCH_ADJUST_AREA_UP = math.rad(30)
	local TOUCH_ADJUST_AREA_DOWN = math.rad(-15)

	local TOUCH_SENSITIVTY_ADJUST_MAX_Y = 2.1
	local TOUCH_SENSITIVTY_ADJUST_MIN_Y = 0.5

	local VR_ANGLE = math.rad(15)
	local VR_LOW_INTENSITY_ROTATION = Vector2.new(math.rad(15), 0)
	local VR_HIGH_INTENSITY_ROTATION = Vector2.new(math.rad(45), 0)
	local VR_LOW_INTENSITY_REPEAT = 0.1
	local VR_HIGH_INTENSITY_REPEAT = 0.4

	local ZERO_VECTOR2 = Vector2.new(0,0)
	local ZERO_VECTOR3 = Vector3.new(0,0,0)

	local TOUCH_SENSITIVTY = Vector2.new(0.00945 * math.pi, 0.003375 * math.pi)
	local MOUSE_SENSITIVITY = Vector2.new( 0.002 * math.pi, 0.0015 * math.pi )

	local SEAT_OFFSET = Vector3.new(0,5,0)
	local VR_SEAT_OFFSET = Vector3.new(0,4,0)
	local HEAD_OFFSET = Vector3.new(0,1.5,0)
	local R15_HEAD_OFFSET = Vector3.new(0, 1.5, 0)
	local R15_HEAD_OFFSET_NO_SCALING = Vector3.new(0, 2, 0)
	local HUMANOID_ROOT_PART_SIZE = Vector3.new(2, 2, 1)

	local GAMEPAD_ZOOM_STEP_1 = 0
	local GAMEPAD_ZOOM_STEP_2 = 10
	local GAMEPAD_ZOOM_STEP_3 = 20

	local PAN_SENSITIVITY = 20
	local ZOOM_SENSITIVITY_CURVATURE = 0.5

	local abs = math.abs
	local sign = math.sign

	local FFlagUserCameraToggle do
		local success, result = pcall(function()
			return UserSettings():IsUserFeatureEnabled("UserCameraToggle")
		end)
		FFlagUserCameraToggle = success and result
	end

	local FFlagUserDontAdjustSensitvityForPortrait do
		local success, result = pcall(function()
			return UserSettings():IsUserFeatureEnabled("UserDontAdjustSensitvityForPortrait")
		end)
		FFlagUserDontAdjustSensitvityForPortrait = success and result
	end

	local FFlagUserFixZoomInZoomOutDiscrepancy do
		local success, result = pcall(function()
			return UserSettings():IsUserFeatureEnabled("UserFixZoomInZoomOutDiscrepancy")
		end)
		FFlagUserFixZoomInZoomOutDiscrepancy = success and result
	end

	local Util = _CameraUtils()
	local ZoomController = _ZoomController()
	local CameraToggleStateController = _CameraToggleStateController()
	local CameraInput = _CameraInput()
	local CameraUI = _CameraUI()

	--[[ Roblox Services ]]--
	local Players = game:GetService("Players")
	local UserInputService = game:GetService("UserInputService")
	local StarterGui = game:GetService("StarterGui")
	local GuiService = game:GetService("GuiService")
	local ContextActionService = game:GetService("ContextActionService")
	local VRService = game:GetService("VRService")
	local UserGameSettings = UserSettings():GetService("UserGameSettings")

	local player = Players.LocalPlayer 

	--[[ The Module ]]--
	local BaseCamera = {}
	BaseCamera.__index = BaseCamera

	function BaseCamera.new()
		local self = setmetatable({}, BaseCamera)

		-- So that derived classes have access to this
		self.FIRST_PERSON_DISTANCE_THRESHOLD = FIRST_PERSON_DISTANCE_THRESHOLD

		self.cameraType = nil
		self.cameraMovementMode = nil

		self.lastCameraTransform = nil
		self.rotateInput = ZERO_VECTOR2
		self.userPanningCamera = false
		self.lastUserPanCamera = tick()

		self.humanoidRootPart = nil
		self.humanoidCache = {}

		-- Subject and position on last update call
		self.lastSubject = nil
		self.lastSubjectPosition = Vector3.new(0,5,0)

		-- These subject distance members refer to the nominal camera-to-subject follow distance that the camera
		-- is trying to maintain, not the actual measured value.
		-- The default is updated when screen orientation or the min/max distances change,
		-- to be sure the default is always in range and appropriate for the orientation.
		self.defaultSubjectDistance = math.clamp(DEFAULT_DISTANCE, player.CameraMinZoomDistance, player.CameraMaxZoomDistance)
		self.currentSubjectDistance = math.clamp(DEFAULT_DISTANCE, player.CameraMinZoomDistance, player.CameraMaxZoomDistance)

		self.inFirstPerson = false
		self.inMouseLockedMode = false
		self.portraitMode = false
		self.isSmallTouchScreen = false

		-- Used by modules which want to reset the camera angle on respawn.
		self.resetCameraAngle = true

		self.enabled = false

		-- Input Event Connections
		self.inputBeganConn = nil
		self.inputChangedConn = nil
		self.inputEndedConn = nil

		self.startPos = nil
		self.lastPos = nil
		self.panBeginLook = nil

		self.panEnabled = true
		self.keyPanEnabled = true
		self.distanceChangeEnabled = true

		self.PlayerGui = nil

		self.cameraChangedConn = nil
		self.viewportSizeChangedConn = nil

		self.boundContextActions = {}

		-- VR Support
		self.shouldUseVRRotation = false
		self.VRRotationIntensityAvailable = false
		self.lastVRRotationIntensityCheckTime = 0
		self.lastVRRotationTime = 0
		self.vrRotateKeyCooldown = {}
		self.cameraTranslationConstraints = Vector3.new(1, 1, 1)
		self.humanoidJumpOrigin = nil
		self.trackingHumanoid = nil
		self.cameraFrozen = false
		self.subjectStateChangedConn = nil

		-- Gamepad support
		self.activeGamepad = nil
		self.gamepadPanningCamera = false
		self.lastThumbstickRotate = nil
		self.numOfSeconds = 0.7
		self.currentSpeed = 0
		self.maxSpeed = 6
		self.vrMaxSpeed = 4
		self.lastThumbstickPos = Vector2.new(0,0)
		self.ySensitivity = 0.65
		self.lastVelocity = nil
		self.gamepadConnectedConn = nil
		self.gamepadDisconnectedConn = nil
		self.currentZoomSpeed = 1.0
		self.L3ButtonDown = false
		self.dpadLeftDown = false
		self.dpadRightDown = false

		-- Touch input support
		self.isDynamicThumbstickEnabled = false
		self.fingerTouches = {}
		self.dynamicTouchInput = nil
		self.numUnsunkTouches = 0
		self.inputStartPositions = {}
		self.inputStartTimes = {}
		self.startingDiff = nil
		self.pinchBeginZoom = nil
		self.userPanningTheCamera = false
		self.touchActivateConn = nil

		-- Mouse locked formerly known as shift lock mode
		self.mouseLockOffset = ZERO_VECTOR3

		-- [[ NOTICE ]] --
		-- Initialization things used to always execute at game load time, but now these camera modules are instantiated
		-- when needed, so the code here may run well after the start of the game

		if player.Character then
			self:OnCharacterAdded(player.Character)
		end

		player.CharacterAdded:Connect(function(char)
			self:OnCharacterAdded(char)
		end)

		if self.cameraChangedConn then self.cameraChangedConn:Disconnect() end
		self.cameraChangedConn = workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
			self:OnCurrentCameraChanged()
		end)
		self:OnCurrentCameraChanged()

		if self.playerCameraModeChangeConn then self.playerCameraModeChangeConn:Disconnect() end
		self.playerCameraModeChangeConn = player:GetPropertyChangedSignal("CameraMode"):Connect(function()
			self:OnPlayerCameraPropertyChange()
		end)

		if self.minDistanceChangeConn then self.minDistanceChangeConn:Disconnect() end
		self.minDistanceChangeConn = player:GetPropertyChangedSignal("CameraMinZoomDistance"):Connect(function()
			self:OnPlayerCameraPropertyChange()
		end)

		if self.maxDistanceChangeConn then self.maxDistanceChangeConn:Disconnect() end
		self.maxDistanceChangeConn = player:GetPropertyChangedSignal("CameraMaxZoomDistance"):Connect(function()
			self:OnPlayerCameraPropertyChange()
		end)

		if self.playerDevTouchMoveModeChangeConn then self.playerDevTouchMoveModeChangeConn:Disconnect() end
		self.playerDevTouchMoveModeChangeConn = player:GetPropertyChangedSignal("DevTouchMovementMode"):Connect(function()
			self:OnDevTouchMovementModeChanged()
		end)
		self:OnDevTouchMovementModeChanged() -- Init

		if self.gameSettingsTouchMoveMoveChangeConn then self.gameSettingsTouchMoveMoveChangeConn:Disconnect() end
		self.gameSettingsTouchMoveMoveChangeConn = UserGameSettings:GetPropertyChangedSignal("TouchMovementMode"):Connect(function()
			self:OnGameSettingsTouchMovementModeChanged()
		end)
		self:OnGameSettingsTouchMovementModeChanged() -- Init

		UserGameSettings:SetCameraYInvertVisible()
		UserGameSettings:SetGamepadCameraSensitivityVisible()

		self.hasGameLoaded = game:IsLoaded()
		if not self.hasGameLoaded then
			self.gameLoadedConn = game.Loaded:Connect(function()
				self.hasGameLoaded = true
				self.gameLoadedConn:Disconnect()
				self.gameLoadedConn = nil
			end)
		end

		self:OnPlayerCameraPropertyChange()

		return self
	end

	function BaseCamera:GetModuleName()
		return "BaseCamera"
	end

	function BaseCamera:OnCharacterAdded(char)
		self.resetCameraAngle = self.resetCameraAngle or self:GetEnabled()
		self.humanoidRootPart = nil
		if UserInputService.TouchEnabled then
			self.PlayerGui = player:WaitForChild("PlayerGui")
			for _, child in ipairs(char:GetChildren()) do
				if child:IsA("Tool") then
					self.isAToolEquipped = true
				end
			end
			char.ChildAdded:Connect(function(child)
				if child:IsA("Tool") then
					self.isAToolEquipped = true
				end
			end)
			char.ChildRemoved:Connect(function(child)
				if child:IsA("Tool") then
					self.isAToolEquipped = false
				end
			end)
		end
	end

	function BaseCamera:GetHumanoidRootPart()
		if not self.humanoidRootPart then
			if player.Character then
				local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
				if humanoid then
					self.humanoidRootPart = humanoid.RootPart
				end
			end
		end
		return self.humanoidRootPart
	end

	function BaseCamera:GetBodyPartToFollow(humanoid, isDead)
		-- If the humanoid is dead, prefer the head part if one still exists as a sibling of the humanoid
		if humanoid:GetState() == Enum.HumanoidStateType.Dead then
			local character = humanoid.Parent
			if character and character:IsA("Model") then
				return character:FindFirstChild("Head") or humanoid.RootPart
			end
		end

		return humanoid.RootPart
	end

	function BaseCamera:GetSubjectPosition()
		local result = self.lastSubjectPosition
		local camera = game.Workspace.CurrentCamera
		local cameraSubject = camera and camera.CameraSubject

		if cameraSubject then
			if cameraSubject:IsA("Humanoid") then
				local humanoid = cameraSubject
				local humanoidIsDead = humanoid:GetState() == Enum.HumanoidStateType.Dead

				if VRService.VREnabled and humanoidIsDead and humanoid == self.lastSubject then
					result = self.lastSubjectPosition
				else
					local bodyPartToFollow = humanoid.RootPart

					-- If the humanoid is dead, prefer their head part as a follow target, if it exists
					if humanoidIsDead then
						if humanoid.Parent and humanoid.Parent:IsA("Model") then
							bodyPartToFollow = humanoid.Parent:FindFirstChild("Head") or bodyPartToFollow
						end
					end

					if bodyPartToFollow and bodyPartToFollow:IsA("BasePart") then
						local heightOffset
						if humanoid.RigType == Enum.HumanoidRigType.R15 then
							if humanoid.AutomaticScalingEnabled then
								heightOffset = R15_HEAD_OFFSET
								if bodyPartToFollow == humanoid.RootPart then
									local rootPartSizeOffset = (humanoid.RootPart.Size.Y/2) - (HUMANOID_ROOT_PART_SIZE.Y/2)
									heightOffset = heightOffset + Vector3.new(0, rootPartSizeOffset, 0)
								end
							else
								heightOffset = R15_HEAD_OFFSET_NO_SCALING
							end
						else
							heightOffset = HEAD_OFFSET
						end

						if humanoidIsDead then
							heightOffset = ZERO_VECTOR3
						end

						result = bodyPartToFollow.CFrame.p + bodyPartToFollow.CFrame:vectorToWorldSpace(heightOffset + humanoid.CameraOffset)
					end
				end

			elseif cameraSubject:IsA("VehicleSeat") then
				local offset = SEAT_OFFSET
				if VRService.VREnabled then
					offset = VR_SEAT_OFFSET
				end
				result = cameraSubject.CFrame.p + cameraSubject.CFrame:vectorToWorldSpace(offset)
			elseif cameraSubject:IsA("SkateboardPlatform") then
				result = cameraSubject.CFrame.p + SEAT_OFFSET
			elseif cameraSubject:IsA("BasePart") then
				result = cameraSubject.CFrame.p
			elseif cameraSubject:IsA("Model") then
				if cameraSubject.PrimaryPart then
					result = cameraSubject:GetPrimaryPartCFrame().p
				else
					result = cameraSubject:GetModelCFrame().p
				end
			end
		else
			-- cameraSubject is nil
			-- Note: Previous RootCamera did not have this else case and let self.lastSubject and self.lastSubjectPosition
			-- both get set to nil in the case of cameraSubject being nil. This function now exits here to preserve the
			-- last set valid values for these, as nil values are not handled cases
			return
		end

		self.lastSubject = cameraSubject
		self.lastSubjectPosition = result

		return result
	end

	function BaseCamera:UpdateDefaultSubjectDistance()
		if self.portraitMode then
			self.defaultSubjectDistance = math.clamp(PORTRAIT_DEFAULT_DISTANCE, player.CameraMinZoomDistance, player.CameraMaxZoomDistance)
		else
			self.defaultSubjectDistance = math.clamp(DEFAULT_DISTANCE, player.CameraMinZoomDistance, player.CameraMaxZoomDistance)
		end
	end

	function BaseCamera:OnViewportSizeChanged()
		local camera = game.Workspace.CurrentCamera
		local size = camera.ViewportSize
		self.portraitMode = size.X < size.Y
		self.isSmallTouchScreen = UserInputService.TouchEnabled and (size.Y < 500 or size.X < 700)

		self:UpdateDefaultSubjectDistance()
	end

	-- Listener for changes to workspace.CurrentCamera
	function BaseCamera:OnCurrentCameraChanged()
		if UserInputService.TouchEnabled then
			if self.viewportSizeChangedConn then
				self.viewportSizeChangedConn:Disconnect()
				self.viewportSizeChangedConn = nil
			end

			local newCamera = game.Workspace.CurrentCamera

			if newCamera then
				self:OnViewportSizeChanged()
				self.viewportSizeChangedConn = newCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
					self:OnViewportSizeChanged()
				end)
			end
		end

		-- VR support additions
		if self.cameraSubjectChangedConn then
			self.cameraSubjectChangedConn:Disconnect()
			self.cameraSubjectChangedConn = nil
		end

		local camera = game.Workspace.CurrentCamera
		if camera then
			self.cameraSubjectChangedConn = camera:GetPropertyChangedSignal("CameraSubject"):Connect(function()
				self:OnNewCameraSubject()
			end)
			self:OnNewCameraSubject()
		end
	end

	function BaseCamera:OnDynamicThumbstickEnabled()
		if UserInputService.TouchEnabled then
			self.isDynamicThumbstickEnabled = true
		end
	end

	function BaseCamera:OnDynamicThumbstickDisabled()
		self.isDynamicThumbstickEnabled = false
	end

	function BaseCamera:OnGameSettingsTouchMovementModeChanged()
		if player.DevTouchMovementMode == Enum.DevTouchMovementMode.UserChoice then
			if (UserGameSettings.TouchMovementMode == Enum.TouchMovementMode.DynamicThumbstick
				or UserGameSettings.TouchMovementMode == Enum.TouchMovementMode.Default) then
				self:OnDynamicThumbstickEnabled()
			else
				self:OnDynamicThumbstickDisabled()
			end
		end
	end

	function BaseCamera:OnDevTouchMovementModeChanged()
		if player.DevTouchMovementMode.Name == "DynamicThumbstick" then
			self:OnDynamicThumbstickEnabled()
		else
			self:OnGameSettingsTouchMovementModeChanged()
		end
	end

	function BaseCamera:OnPlayerCameraPropertyChange()
		-- This call forces re-evaluation of player.CameraMode and clamping to min/max distance which may have changed
		self:SetCameraToSubjectDistance(self.currentSubjectDistance)
	end

	function BaseCamera:GetCameraHeight()
		if VRService.VREnabled and not self.inFirstPerson then
			return math.sin(VR_ANGLE) * self.currentSubjectDistance
		end
		return 0
	end

	function BaseCamera:InputTranslationToCameraAngleChange(translationVector, sensitivity)
		sensitivity = sensitivity * (_G.SpiderLookScale or 1) -- slows down while charging a leap
		if not FFlagUserDontAdjustSensitvityForPortrait then
			local camera = game.Workspace.CurrentCamera
			if camera and camera.ViewportSize.X > 0 and camera.ViewportSize.Y > 0 and (camera.ViewportSize.Y > camera.ViewportSize.X) then
				-- Screen has portrait orientation, swap X and Y sensitivity
				return translationVector * Vector2.new( sensitivity.Y, sensitivity.X)
			end
		end
		return translationVector * sensitivity
	end

	function BaseCamera:Enable(enable)
		if self.enabled ~= enable then
			self.enabled = enable
			if self.enabled then
				self:ConnectInputEvents()
				self:BindContextActions()

				if player.CameraMode == Enum.CameraMode.LockFirstPerson then
					self.currentSubjectDistance = 0.5
					if not self.inFirstPerson then
						self:EnterFirstPerson()
					end
				end
			else
				self:DisconnectInputEvents()
				self:UnbindContextActions()
				-- Clean up additional event listeners and reset a bunch of properties
				self:Cleanup()
			end
		end
	end

	function BaseCamera:GetEnabled()
		return self.enabled
	end

	function BaseCamera:OnInputBegan(input, processed)
		if input.UserInputType == Enum.UserInputType.Touch then
			self:OnTouchBegan(input, processed)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			self:OnMouse2Down(input, processed)
		elseif input.UserInputType == Enum.UserInputType.MouseButton3 then
			self:OnMouse3Down(input, processed)
		end
	end

	function BaseCamera:OnInputChanged(input, processed)
		if input.UserInputType == Enum.UserInputType.Touch then
			self:OnTouchChanged(input, processed)
		elseif input.UserInputType == Enum.UserInputType.MouseMovement then
			self:OnMouseMoved(input, processed)
		end
	end

	function BaseCamera:OnInputEnded(input, processed)
		if input.UserInputType == Enum.UserInputType.Touch then
			self:OnTouchEnded(input, processed)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			self:OnMouse2Up(input, processed)
		elseif input.UserInputType == Enum.UserInputType.MouseButton3 then
			self:OnMouse3Up(input, processed)
		end
	end

	function BaseCamera:OnPointerAction(wheel, pan, pinch, processed)
		if processed then
			return
		end

		if pan.Magnitude > 0 then
			local inversionVector = Vector2.new(1, UserGameSettings:GetCameraYInvertValue())
			local rotateDelta = self:InputTranslationToCameraAngleChange(PAN_SENSITIVITY*pan, MOUSE_SENSITIVITY)*inversionVector
			self.rotateInput = self.rotateInput + rotateDelta
		end

		local zoom = self.currentSubjectDistance
		local zoomDelta = -(wheel + pinch)

		if abs(zoomDelta) > 0 then
			local newZoom
			if self.inFirstPerson and zoomDelta > 0 then
				newZoom = FIRST_PERSON_DISTANCE_THRESHOLD
			else
				if FFlagUserFixZoomInZoomOutDiscrepancy then
					if (zoomDelta > 0) then
						newZoom = zoom + zoomDelta*(1 + zoom*ZOOM_SENSITIVITY_CURVATURE)
					else
						newZoom = (zoom + zoomDelta) / (1 - zoomDelta*ZOOM_SENSITIVITY_CURVATURE)
					end
				else
					newZoom = zoom + zoomDelta*(1 + zoom*ZOOM_SENSITIVITY_CURVATURE)
				end
			end

			self:SetCameraToSubjectDistance(newZoom)
		end
	end

	function BaseCamera:ConnectInputEvents()
		self.pointerActionConn = UserInputService.PointerAction:Connect(function(wheel, pan, pinch, processed)
			self:OnPointerAction(wheel, pan, pinch, processed)
		end)

		self.inputBeganConn = UserInputService.InputBegan:Connect(function(input, processed)
			self:OnInputBegan(input, processed)
		end)

		self.inputChangedConn = UserInputService.InputChanged:Connect(function(input, processed)
			self:OnInputChanged(input, processed)
		end)

		self.inputEndedConn = UserInputService.InputEnded:Connect(function(input, processed)
			self:OnInputEnded(input, processed)
		end)

		self.menuOpenedConn = GuiService.MenuOpened:connect(function()
			self:ResetInputStates()
		end)

		self.gamepadConnectedConn = UserInputService.GamepadDisconnected:connect(function(gamepadEnum)
			if self.activeGamepad ~= gamepadEnum then return end
			self.activeGamepad = nil
			self:AssignActivateGamepad()
		end)

		self.gamepadDisconnectedConn = UserInputService.GamepadConnected:connect(function(gamepadEnum)
			if self.activeGamepad == nil then
				self:AssignActivateGamepad()
			end
		end)

		self:AssignActivateGamepad()
		if not FFlagUserCameraToggle then
			self:UpdateMouseBehavior()
		end
	end

	function BaseCamera:BindContextActions()
		self:BindGamepadInputActions()
		self:BindKeyboardInputActions()
	end

	function BaseCamera:AssignActivateGamepad()
		local connectedGamepads = UserInputService:GetConnectedGamepads()
		if #connectedGamepads > 0 then
			for i = 1, #connectedGamepads do
				if self.activeGamepad == nil then
					self.activeGamepad = connectedGamepads[i]
				elseif connectedGamepads[i].Value < self.activeGamepad.Value then
					self.activeGamepad = connectedGamepads[i]
				end
			end
		end

		if self.activeGamepad == nil then -- nothing is connected, at least set up for gamepad1
			self.activeGamepad = Enum.UserInputType.Gamepad1
		end
	end

	function BaseCamera:DisconnectInputEvents()
		if self.inputBeganConn then
			self.inputBeganConn:Disconnect()
			self.inputBeganConn = nil
		end
		if self.inputChangedConn then
			self.inputChangedConn:Disconnect()
			self.inputChangedConn = nil
		end
		if self.inputEndedConn then
			self.inputEndedConn:Disconnect()
			self.inputEndedConn = nil
		end
	end

	function BaseCamera:UnbindContextActions()
		for i = 1, #self.boundContextActions do
			ContextActionService:UnbindAction(self.boundContextActions[i])
		end
		self.boundContextActions = {}
	end

	function BaseCamera:Cleanup()
		if self.pointerActionConn then
			self.pointerActionConn:Disconnect()
			self.pointerActionConn = nil
		end
		if self.menuOpenedConn then
			self.menuOpenedConn:Disconnect()
			self.menuOpenedConn = nil
		end
		if self.mouseLockToggleConn then
			self.mouseLockToggleConn:Disconnect()
			self.mouseLockToggleConn = nil
		end
		if self.gamepadConnectedConn then
			self.gamepadConnectedConn:Disconnect()
			self.gamepadConnectedConn = nil
		end
		if self.gamepadDisconnectedConn then
			self.gamepadDisconnectedConn:Disconnect()
			self.gamepadDisconnectedConn = nil
		end
		if self.subjectStateChangedConn then
			self.subjectStateChangedConn:Disconnect()
			self.subjectStateChangedConn = nil
		end
		if self.viewportSizeChangedConn then
			self.viewportSizeChangedConn:Disconnect()
			self.viewportSizeChangedConn = nil
		end
		if self.touchActivateConn then
			self.touchActivateConn:Disconnect()
			self.touchActivateConn = nil
		end

		self.turningLeft = false
		self.turningRight = false
		self.lastCameraTransform = nil
		self.lastSubjectCFrame = nil
		self.userPanningTheCamera = false
		self.rotateInput = Vector2.new()
		self.gamepadPanningCamera = Vector2.new(0,0)

		-- Reset input states
		self.startPos = nil
		self.lastPos = nil
		self.panBeginLook = nil
		self.isRightMouseDown = false
		self.isMiddleMouseDown = false

		self.fingerTouches = {}
		self.dynamicTouchInput = nil
		self.numUnsunkTouches = 0

		self.startingDiff = nil
		self.pinchBeginZoom = nil

		-- Unlock mouse for example if right mouse button was being held down
		if UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
	end

	-- This is called when settings menu is opened
	function BaseCamera:ResetInputStates()
		self.isRightMouseDown = false
		self.isMiddleMouseDown = false
		self:OnMousePanButtonReleased() -- this function doesn't seem to actually need parameters

		if UserInputService.TouchEnabled then
                --[[menu opening was causing serious touch issues
                this should disable all active touch events if
                they're active when menu opens.]]
			for inputObject in pairs(self.fingerTouches) do
				self.fingerTouches[inputObject] = nil
			end
			self.dynamicTouchInput = nil
			self.panBeginLook = nil
			self.startPos = nil
			self.lastPos = nil
			self.userPanningTheCamera = false
			self.startingDiff = nil
			self.pinchBeginZoom = nil
			self.numUnsunkTouches = 0
		end
	end

	function BaseCamera:GetGamepadPan(name, state, input)
		if input.UserInputType == self.activeGamepad and input.KeyCode == Enum.KeyCode.Thumbstick2 then
			--		if self.L3ButtonDown then
			--			-- L3 Thumbstick is depressed, right stick controls dolly in/out
			--			if (input.Position.Y > THUMBSTICK_DEADZONE) then
			--				self.currentZoomSpeed = 0.96
			--			elseif (input.Position.Y < -THUMBSTICK_DEADZONE) then
			--				self.currentZoomSpeed = 1.04
			--			else
			--				self.currentZoomSpeed = 1.00
			--			end
			--		else
			if state == Enum.UserInputState.Cancel then
				self.gamepadPanningCamera = ZERO_VECTOR2
				return
			end

			local inputVector = Vector2.new(input.Position.X, -input.Position.Y)
			if inputVector.magnitude > THUMBSTICK_DEADZONE then
				self.gamepadPanningCamera = Vector2.new(input.Position.X, -input.Position.Y)
			else
				self.gamepadPanningCamera = ZERO_VECTOR2
			end
			--end
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end

	function BaseCamera:DoKeyboardPanTurn(name, state, input)
		if not self.hasGameLoaded and VRService.VREnabled then
			return Enum.ContextActionResult.Pass
		end

		if state == Enum.UserInputState.Cancel then
			self.turningLeft = false
			self.turningRight = false
			return Enum.ContextActionResult.Sink
		end

		if self.panBeginLook == nil and self.keyPanEnabled then
			if input.KeyCode == Enum.KeyCode.Left then
				self.turningLeft = state == Enum.UserInputState.Begin
			elseif input.KeyCode == Enum.KeyCode.Right then
				self.turningRight = state == Enum.UserInputState.Begin
			end
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end

	function BaseCamera:DoPanRotateCamera(rotateAngle)
		local angle = Util.RotateVectorByAngleAndRound(self:GetCameraLookVector() * Vector3.new(1,0,1), rotateAngle, math.pi*0.25)
		if angle ~= 0 then
			self.rotateInput = self.rotateInput + Vector2.new(angle, 0)
			self.lastUserPanCamera = tick()
			self.lastCameraTransform = nil
		end
	end

	function BaseCamera:DoGamepadZoom(name, state, input)
		if input.UserInputType == self.activeGamepad then
			if input.KeyCode == Enum.KeyCode.ButtonR3 then
				if state == Enum.UserInputState.Begin then
					if self.distanceChangeEnabled then
						local dist = self:GetCameraToSubjectDistance()

						if dist > (GAMEPAD_ZOOM_STEP_2 + GAMEPAD_ZOOM_STEP_3)/2 then
							self:SetCameraToSubjectDistance(GAMEPAD_ZOOM_STEP_2)
						elseif dist > (GAMEPAD_ZOOM_STEP_1 + GAMEPAD_ZOOM_STEP_2)/2 then
							self:SetCameraToSubjectDistance(GAMEPAD_ZOOM_STEP_1)
						else
							self:SetCameraToSubjectDistance(GAMEPAD_ZOOM_STEP_3)
						end
					end
				end
			elseif input.KeyCode == Enum.KeyCode.DPadLeft then
				self.dpadLeftDown = (state == Enum.UserInputState.Begin)
			elseif input.KeyCode == Enum.KeyCode.DPadRight then
				self.dpadRightDown = (state == Enum.UserInputState.Begin)
			end

			if self.dpadLeftDown then
				self.currentZoomSpeed = 1.04
			elseif self.dpadRightDown then
				self.currentZoomSpeed = 0.96
			else
				self.currentZoomSpeed = 1.00
			end
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
		--	elseif input.UserInputType == self.activeGamepad and input.KeyCode == Enum.KeyCode.ButtonL3 then
		--		if (state == Enum.UserInputState.Begin) then
		--			self.L3ButtonDown = true
		--		elseif (state == Enum.UserInputState.End) then
		--			self.L3ButtonDown = false
		--			self.currentZoomSpeed = 1.00
		--		end
		--	end
	end

	function BaseCamera:DoKeyboardZoom(name, state, input)
		if not self.hasGameLoaded and VRService.VREnabled then
			return Enum.ContextActionResult.Pass
		end

		if state ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end

		if self.distanceChangeEnabled and player.CameraMode ~= Enum.CameraMode.LockFirstPerson then
			if input.KeyCode == Enum.KeyCode.I then
				self:SetCameraToSubjectDistance( self.currentSubjectDistance - 5 )
			elseif input.KeyCode == Enum.KeyCode.O then
				self:SetCameraToSubjectDistance( self.currentSubjectDistance + 5 )
			end
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end

	function BaseCamera:BindAction(actionName, actionFunc, createTouchButton, ...)
		table.insert(self.boundContextActions, actionName)
		ContextActionService:BindActionAtPriority(actionName, actionFunc, createTouchButton,
			CAMERA_ACTION_PRIORITY, ...)
	end

	function BaseCamera:BindGamepadInputActions()
		self:BindAction("BaseCameraGamepadPan", function(name, state, input) return self:GetGamepadPan(name, state, input) end,
		false, Enum.KeyCode.Thumbstick2)
		self:BindAction("BaseCameraGamepadZoom", function(name, state, input) return self:DoGamepadZoom(name, state, input) end,
		false, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight, Enum.KeyCode.ButtonR3)
	end

	function BaseCamera:BindKeyboardInputActions()
		self:BindAction("BaseCameraKeyboardPanArrowKeys", function(name, state, input) return self:DoKeyboardPanTurn(name, state, input) end,
		false, Enum.KeyCode.Left, Enum.KeyCode.Right)
		self:BindAction("BaseCameraKeyboardZoom", function(name, state, input) return self:DoKeyboardZoom(name, state, input) end,
		false, Enum.KeyCode.I, Enum.KeyCode.O)
	end

	local function isInDynamicThumbstickArea(input)
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
		local touchFrame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
		local thumbstickFrame = touchFrame and touchFrame:FindFirstChild("DynamicThumbstickFrame")

		if not thumbstickFrame then
			return false
		end

		local frameCornerTopLeft = thumbstickFrame.AbsolutePosition
		local frameCornerBottomRight = frameCornerTopLeft + thumbstickFrame.AbsoluteSize
		if input.Position.X >= frameCornerTopLeft.X and input.Position.Y >= frameCornerTopLeft.Y then
			if input.Position.X <= frameCornerBottomRight.X and input.Position.Y <= frameCornerBottomRight.Y then
				return true
			end
		end

		return false
	end

	---Adjusts the camera Y touch Sensitivity when moving away from the center and in the TOUCH_SENSITIVTY_ADJUST_AREA
	function BaseCamera:AdjustTouchSensitivity(delta, sensitivity)
		local cameraCFrame = game.Workspace.CurrentCamera and game.Workspace.CurrentCamera.CFrame
		if not cameraCFrame then
			return sensitivity
		end
		local currPitchAngle = cameraCFrame:ToEulerAnglesYXZ()

		local multiplierY = TOUCH_SENSITIVTY_ADJUST_MAX_Y
		if currPitchAngle > TOUCH_ADJUST_AREA_UP and delta.Y < 0 then
			local fractionAdjust = (currPitchAngle - TOUCH_ADJUST_AREA_UP)/(MAX_Y - TOUCH_ADJUST_AREA_UP)
			fractionAdjust = 1 - (1 - fractionAdjust)^3
			multiplierY = TOUCH_SENSITIVTY_ADJUST_MAX_Y - fractionAdjust * (
				TOUCH_SENSITIVTY_ADJUST_MAX_Y - TOUCH_SENSITIVTY_ADJUST_MIN_Y)
		elseif currPitchAngle < TOUCH_ADJUST_AREA_DOWN and delta.Y > 0 then
			local fractionAdjust = (currPitchAngle - TOUCH_ADJUST_AREA_DOWN)/(MIN_Y - TOUCH_ADJUST_AREA_DOWN)
			fractionAdjust = 1 - (1 - fractionAdjust)^3
			multiplierY = TOUCH_SENSITIVTY_ADJUST_MAX_Y - fractionAdjust * (
				TOUCH_SENSITIVTY_ADJUST_MAX_Y - TOUCH_SENSITIVTY_ADJUST_MIN_Y)
		end

		return Vector2.new(
			sensitivity.X,
			sensitivity.Y * multiplierY
		)
	end

	function BaseCamera:OnTouchBegan(input, processed)
		local canUseDynamicTouch = self.isDynamicThumbstickEnabled and not processed
		if canUseDynamicTouch then
			if self.dynamicTouchInput == nil and isInDynamicThumbstickArea(input) then
				-- First input in the dynamic thumbstick area should always be ignored for camera purposes
				-- Even if the dynamic thumbstick does not process it immediately
				self.dynamicTouchInput = input
				return
			end
			self.fingerTouches[input] = processed
			self.inputStartPositions[input] = input.Position
			self.inputStartTimes[input] = tick()
			self.numUnsunkTouches = self.numUnsunkTouches + 1
		end
	end

	function BaseCamera:OnTouchChanged(input, processed)
		if self.fingerTouches[input] == nil then
			if self.isDynamicThumbstickEnabled then
				return
			end
			self.fingerTouches[input] = processed
			if not processed then
				self.numUnsunkTouches = self.numUnsunkTouches + 1
			end
		end

		if self.numUnsunkTouches == 1 then
			if self.fingerTouches[input] == false then
				self.panBeginLook = self.panBeginLook or self:GetCameraLookVector()
				self.startPos = self.startPos or input.Position
				self.lastPos = self.lastPos or self.startPos
				self.userPanningTheCamera = true

				local delta = input.Position - self.lastPos
				delta = Vector2.new(delta.X, delta.Y * UserGameSettings:GetCameraYInvertValue())
				if self.panEnabled then
					local adjustedTouchSensitivity = TOUCH_SENSITIVTY
					self:AdjustTouchSensitivity(delta, TOUCH_SENSITIVTY)

					local desiredXYVector = self:InputTranslationToCameraAngleChange(delta, adjustedTouchSensitivity)
					self.rotateInput = self.rotateInput + desiredXYVector
				end
				self.lastPos = input.Position
			end
		else
			self.panBeginLook = nil
			self.startPos = nil
			self.lastPos = nil
			self.userPanningTheCamera = false
		end
		if self.numUnsunkTouches == 2 then
			local unsunkTouches = {}
			for touch, wasSunk in pairs(self.fingerTouches) do
				if not wasSunk then
					table.insert(unsunkTouches, touch)
				end
			end
			if #unsunkTouches == 2 then
				local difference = (unsunkTouches[1].Position - unsunkTouches[2].Position).magnitude
				if self.startingDiff and self.pinchBeginZoom then
					local scale = difference / math.max(0.01, self.startingDiff)
					local clampedScale = math.clamp(scale, 0.1, 10)
					if self.distanceChangeEnabled then
						self:SetCameraToSubjectDistance(self.pinchBeginZoom / clampedScale)
					end
				else
					self.startingDiff = difference
					self.pinchBeginZoom = self:GetCameraToSubjectDistance()
				end
			end
		else
			self.startingDiff = nil
			self.pinchBeginZoom = nil
		end
	end

	function BaseCamera:OnTouchEnded(input, processed)
		if input == self.dynamicTouchInput then
			self.dynamicTouchInput = nil
			return
		end

		if self.fingerTouches[input] == false then
			if self.numUnsunkTouches == 1 then
				self.panBeginLook = nil
				self.startPos = nil
				self.lastPos = nil
				self.userPanningTheCamera = false
			elseif self.numUnsunkTouches == 2 then
				self.startingDiff = nil
				self.pinchBeginZoom = nil
			end
		end

		if self.fingerTouches[input] ~= nil and self.fingerTouches[input] == false then
			self.numUnsunkTouches = self.numUnsunkTouches - 1
		end
		self.fingerTouches[input] = nil
		self.inputStartPositions[input] = nil
		self.inputStartTimes[input] = nil
	end

	function BaseCamera:OnMouse2Down(input, processed)
		if processed then return end

		self.isRightMouseDown = true
		self:OnMousePanButtonPressed(input, processed)
	end

	function BaseCamera:OnMouse2Up(input, processed)
		self.isRightMouseDown = false
		self:OnMousePanButtonReleased(input, processed)
	end

	function BaseCamera:OnMouse3Down(input, processed)
		if processed then return end

		self.isMiddleMouseDown = true
		self:OnMousePanButtonPressed(input, processed)
	end

	function BaseCamera:OnMouse3Up(input, processed)
		self.isMiddleMouseDown = false
		self:OnMousePanButtonReleased(input, processed)
	end

	function BaseCamera:OnMouseMoved(input, processed)
		if not self.hasGameLoaded and VRService.VREnabled then
			return
		end

		local inputDelta = input.Delta
		inputDelta = Vector2.new(inputDelta.X, inputDelta.Y * UserGameSettings:GetCameraYInvertValue())

		local isInputPanning = FFlagUserCameraToggle and CameraInput.getPanning()
		local isBeginLook = self.startPos and self.lastPos and self.panBeginLook
		local isPanning = isBeginLook or self.inFirstPerson or self.inMouseLockedMode or isInputPanning

		if self.panEnabled and isPanning then
			local desiredXYVector = self:InputTranslationToCameraAngleChange(inputDelta, MOUSE_SENSITIVITY)
			self.rotateInput = self.rotateInput + desiredXYVector
		end

		if self.startPos and self.lastPos and self.panBeginLook then
			self.lastPos = self.lastPos + input.Delta
		end
	end

	function BaseCamera:OnMousePanButtonPressed(input, processed)
		if processed then return end
		if not FFlagUserCameraToggle then
			self:UpdateMouseBehavior()
		end
		self.panBeginLook = self.panBeginLook or self:GetCameraLookVector()
		self.startPos = self.startPos or input.Position
		self.lastPos = self.lastPos or self.startPos
		self.userPanningTheCamera = true
	end

	function BaseCamera:OnMousePanButtonReleased(input, processed)
		if not FFlagUserCameraToggle then
			self:UpdateMouseBehavior()
		end
		if not (self.isRightMouseDown or self.isMiddleMouseDown) then
			self.panBeginLook = nil
			self.startPos = nil
			self.lastPos = nil
			self.userPanningTheCamera = false
		end
	end

	function BaseCamera:UpdateMouseBehavior()
		if FFlagUserCameraToggle and self.isCameraToggle then
			CameraUI.setCameraModeToastEnabled(true)
			CameraInput.enableCameraToggleInput()
			CameraToggleStateController(self.inFirstPerson)
		else
			if FFlagUserCameraToggle then
				CameraUI.setCameraModeToastEnabled(false)
				CameraInput.disableCameraToggleInput()
			end
			-- first time transition to first person mode or mouse-locked third person
			if self.inFirstPerson or self.inMouseLockedMode then
				--UserGameSettings.RotationType = Enum.RotationType.CameraRelative
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			else
				UserGameSettings.RotationType = Enum.RotationType.MovementRelative
				if self.isRightMouseDown or self.isMiddleMouseDown then
					UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
				else
					UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				end
			end
		end
	end

	function BaseCamera:UpdateForDistancePropertyChange()
		-- Calling this setter with the current value will force checking that it is still
		-- in range after a change to the min/max distance limits
		self:SetCameraToSubjectDistance(self.currentSubjectDistance)
	end

	function BaseCamera:SetCameraToSubjectDistance(desiredSubjectDistance)
		local lastSubjectDistance = self.currentSubjectDistance

		-- By default, camera modules will respect LockFirstPerson and override the currentSubjectDistance with 0
		-- regardless of what Player.CameraMinZoomDistance is set to, so that first person can be made
		-- available by the developer without needing to allow players to mousewheel dolly into first person.
		-- Some modules will override this function to remove or change first-person capability.
		if player.CameraMode == Enum.CameraMode.LockFirstPerson then
			self.currentSubjectDistance = 0.5
			if not self.inFirstPerson then
				self:EnterFirstPerson()
			end
		else
			local newSubjectDistance = math.clamp(desiredSubjectDistance, player.CameraMinZoomDistance, player.CameraMaxZoomDistance)
			if newSubjectDistance < FIRST_PERSON_DISTANCE_THRESHOLD then
				self.currentSubjectDistance = 0.5
				if not self.inFirstPerson then
					self:EnterFirstPerson()
				end
			else
				self.currentSubjectDistance = newSubjectDistance
				if self.inFirstPerson then
					self:LeaveFirstPerson()
				end
			end
		end

		-- Pass target distance and zoom direction to the zoom controller
		ZoomController.SetZoomParameters(self.currentSubjectDistance, math.sign(desiredSubjectDistance - lastSubjectDistance))

		-- Returned only for convenience to the caller to know the outcome
		return self.currentSubjectDistance
	end

	function BaseCamera:SetCameraType( cameraType )
		--Used by derived classes
		self.cameraType = cameraType
	end

	function BaseCamera:GetCameraType()
		return self.cameraType
	end

	-- Movement mode standardized to Enum.ComputerCameraMovementMode values
	function BaseCamera:SetCameraMovementMode( cameraMovementMode )
		self.cameraMovementMode = cameraMovementMode
	end

	function BaseCamera:GetCameraMovementMode()
		return self.cameraMovementMode
	end

	function BaseCamera:SetIsMouseLocked(mouseLocked)
		self.inMouseLockedMode = mouseLocked
		if not FFlagUserCameraToggle then
			self:UpdateMouseBehavior()
		end
	end

	function BaseCamera:GetIsMouseLocked()
		return self.inMouseLockedMode
	end

	function BaseCamera:SetMouseLockOffset(offsetVector)
		self.mouseLockOffset = offsetVector
	end

	function BaseCamera:GetMouseLockOffset()
		return self.mouseLockOffset
	end

	function BaseCamera:InFirstPerson()
		return self.inFirstPerson
	end

	function BaseCamera:EnterFirstPerson()
		-- Overridden in ClassicCamera, the only module which supports FirstPerson
	end

	function BaseCamera:LeaveFirstPerson()
		-- Overridden in ClassicCamera, the only module which supports FirstPerson
	end

	-- Nominal distance, set by dollying in and out with the mouse wheel or equivalent, not measured distance
	function BaseCamera:GetCameraToSubjectDistance()
		return self.currentSubjectDistance
	end

	-- Actual measured distance to the camera Focus point, which may be needed in special circumstances, but should
	-- never be used as the starting point for updating the nominal camera-to-subject distance (self.currentSubjectDistance)
	-- since that is a desired target value set only by mouse wheel (or equivalent) input, PopperCam, and clamped to min max camera distance
	function BaseCamera:GetMeasuredDistanceToFocus()
		local camera = game.Workspace.CurrentCamera
		if camera then
			return (camera.CoordinateFrame.p - camera.Focus.p).magnitude
		end
		return nil
	end

	function BaseCamera:GetCameraLookVector()
		return game.Workspace.CurrentCamera and game.Workspace.CurrentCamera.CFrame.lookVector or UNIT_Z
	end

	-- Replacements for RootCamera:RotateCamera() which did not actually rotate the camera
	-- suppliedLookVector is not normally passed in, it's used only by Watch camera
	function BaseCamera:CalculateNewLookCFrame(suppliedLookVector)
		local currLookVector = suppliedLookVector or self:GetCameraLookVector()
		local currPitchAngle = math.asin(currLookVector.y)
		local yTheta = math.clamp(self.rotateInput.y, -MAX_Y + currPitchAngle, -MIN_Y + currPitchAngle)
		local constrainedRotateInput = Vector2.new(self.rotateInput.x, yTheta)
		local startCFrame = CFrame.new(ZERO_VECTOR3, currLookVector)
		local newLookCFrame = CFrame.Angles(0, -constrainedRotateInput.x, 0) * startCFrame * CFrame.Angles(-constrainedRotateInput.y,0,0)
		return newLookCFrame
	end
	function BaseCamera:CalculateNewLookVector(suppliedLookVector)
		local newLookCFrame = self:CalculateNewLookCFrame(suppliedLookVector)
		return newLookCFrame.lookVector
	end

	function BaseCamera:CalculateNewLookVectorVR()
		local subjectPosition = self:GetSubjectPosition()
		local vecToSubject = (subjectPosition - game.Workspace.CurrentCamera.CFrame.p)
		local currLookVector = (vecToSubject * X1_Y0_Z1).unit
		local vrRotateInput = Vector2.new(self.rotateInput.x, 0)
		local startCFrame = CFrame.new(ZERO_VECTOR3, currLookVector)
		local yawRotatedVector = (CFrame.Angles(0, -vrRotateInput.x, 0) * startCFrame * CFrame.Angles(-vrRotateInput.y,0,0)).lookVector
		return (yawRotatedVector * X1_Y0_Z1).unit
	end

	function BaseCamera:GetHumanoid()
		local character = player and player.Character
		if character then
			local resultHumanoid = self.humanoidCache[player]
			if resultHumanoid and resultHumanoid.Parent == character then
				return resultHumanoid
			else
				self.humanoidCache[player] = nil -- Bust Old Cache
				local humanoid = character:FindFirstChildOfClass("Humanoid")
				if humanoid then
					self.humanoidCache[player] = humanoid
				end
				return humanoid
			end
		end
		return nil
	end

	function BaseCamera:GetHumanoidPartToFollow(humanoid, humanoidStateType)
		if humanoidStateType == Enum.HumanoidStateType.Dead then
			local character = humanoid.Parent
			if character then
				return character:FindFirstChild("Head") or humanoid.Torso
			else
				return humanoid.Torso
			end
		else
			return humanoid.Torso
		end
	end

	function BaseCamera:UpdateGamepad()
		local gamepadPan = self.gamepadPanningCamera
		if gamepadPan and (self.hasGameLoaded or not VRService.VREnabled) then
			gamepadPan = Util.GamepadLinearToCurve(gamepadPan)
			local currentTime = tick()
			if gamepadPan.X ~= 0 or gamepadPan.Y ~= 0 then
				self.userPanningTheCamera = true
			elseif gamepadPan == ZERO_VECTOR2 then
				self.lastThumbstickRotate = nil
				if self.lastThumbstickPos == ZERO_VECTOR2 then
					self.currentSpeed = 0
				end
			end

			local finalConstant = 0

			if self.lastThumbstickRotate then
				if VRService.VREnabled then
					self.currentSpeed = self.vrMaxSpeed
				else
					local elapsedTime = (currentTime - self.lastThumbstickRotate) * 10
					self.currentSpeed = self.currentSpeed + (self.maxSpeed * ((elapsedTime*elapsedTime)/self.numOfSeconds))

					if self.currentSpeed > self.maxSpeed then self.currentSpeed = self.maxSpeed end

					if self.lastVelocity then
						local velocity = (gamepadPan - self.lastThumbstickPos)/(currentTime - self.lastThumbstickRotate)
						local velocityDeltaMag = (velocity - self.lastVelocity).magnitude

						if velocityDeltaMag > 12 then
							self.currentSpeed = self.currentSpeed * (20/velocityDeltaMag)
							if self.currentSpeed > self.maxSpeed then self.currentSpeed = self.maxSpeed end
						end
					end
				end

				finalConstant = UserGameSettings.GamepadCameraSensitivity * self.currentSpeed
				self.lastVelocity = (gamepadPan - self.lastThumbstickPos)/(currentTime - self.lastThumbstickRotate)
			end

			self.lastThumbstickPos = gamepadPan
			self.lastThumbstickRotate = currentTime

			local lookScale = _G.SpiderLookScale or 1
			return Vector2.new( gamepadPan.X * finalConstant * lookScale, gamepadPan.Y * finalConstant * self.ySensitivity * UserGameSettings:GetCameraYInvertValue() * lookScale)
		end

		return ZERO_VECTOR2
	end

	-- [[ VR Support Section ]] --

	function BaseCamera:ApplyVRTransform()
		if not VRService.VREnabled then
			return
		end

		--we only want this to happen in first person VR
		local rootJoint = self.humanoidRootPart and self.humanoidRootPart:FindFirstChild("RootJoint")
		if not rootJoint then
			return
		end

		local cameraSubject = game.Workspace.CurrentCamera.CameraSubject
		local isInVehicle = cameraSubject and cameraSubject:IsA("VehicleSeat")

		if self.inFirstPerson and not isInVehicle then
			local vrFrame = VRService:GetUserCFrame(Enum.UserCFrame.Head)
			local vrRotation = vrFrame - vrFrame.p
			rootJoint.C0 = CFrame.new(vrRotation:vectorToObjectSpace(vrFrame.p)) * CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
		else
			rootJoint.C0 = CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
		end
	end

	function BaseCamera:IsInFirstPerson()
		return self.inFirstPerson
	end

	function BaseCamera:ShouldUseVRRotation()
		if not VRService.VREnabled then
			return false
		end

		if not self.VRRotationIntensityAvailable and tick() - self.lastVRRotationIntensityCheckTime < 1 then
			return false
		end

		local success, vrRotationIntensity = pcall(function() return StarterGui:GetCore("VRRotationIntensity") end)
		self.VRRotationIntensityAvailable = success and vrRotationIntensity ~= nil
		self.lastVRRotationIntensityCheckTime = tick()

		self.shouldUseVRRotation = success and vrRotationIntensity ~= nil and vrRotationIntensity ~= "Smooth"

		return self.shouldUseVRRotation
	end

	function BaseCamera:GetVRRotationInput()
		local vrRotateSum = ZERO_VECTOR2
		local success, vrRotationIntensity = pcall(function() return StarterGui:GetCore("VRRotationIntensity") end)

		if not success then
			return
		end

		local vrGamepadRotation = self.GamepadPanningCamera or ZERO_VECTOR2
		local delayExpired = (tick() - self.lastVRRotationTime) >= self:GetRepeatDelayValue(vrRotationIntensity)

		if math.abs(vrGamepadRotation.x) >= self:GetActivateValue() then
			if (delayExpired or not self.vrRotateKeyCooldown[Enum.KeyCode.Thumbstick2]) then
				local sign = 1
				if vrGamepadRotation.x < 0 then
					sign = -1
				end
				vrRotateSum = vrRotateSum + self:GetRotateAmountValue(vrRotationIntensity) * sign
				self.vrRotateKeyCooldown[Enum.KeyCode.Thumbstick2] = true
			end
		elseif math.abs(vrGamepadRotation.x) < self:GetActivateValue() - 0.1 then
			self.vrRotateKeyCooldown[Enum.KeyCode.Thumbstick2] = nil
		end
		if self.turningLeft then
			if delayExpired or not self.vrRotateKeyCooldown[Enum.KeyCode.Left] then
				vrRotateSum = vrRotateSum - self:GetRotateAmountValue(vrRotationIntensity)
				self.vrRotateKeyCooldown[Enum.KeyCode.Left] = true
			end
		else
			self.vrRotateKeyCooldown[Enum.KeyCode.Left] = nil
		end
		if self.turningRight then
			if (delayExpired or not self.vrRotateKeyCooldown[Enum.KeyCode.Right]) then
				vrRotateSum = vrRotateSum + self:GetRotateAmountValue(vrRotationIntensity)
				self.vrRotateKeyCooldown[Enum.KeyCode.Right] = true
			end
		else
			self.vrRotateKeyCooldown[Enum.KeyCode.Right] = nil
		end

		if vrRotateSum ~= ZERO_VECTOR2 then
			self.lastVRRotationTime = tick()
		end

		return vrRotateSum
	end

	function BaseCamera:CancelCameraFreeze(keepConstraints)
		if not keepConstraints then
			self.cameraTranslationConstraints = Vector3.new(self.cameraTranslationConstraints.x, 1, self.cameraTranslationConstraints.z)
		end
		if self.cameraFrozen then
			self.trackingHumanoid = nil
			self.cameraFrozen = false
		end
	end

	function BaseCamera:StartCameraFreeze(subjectPosition, humanoidToTrack)
		if not self.cameraFrozen then
			self.humanoidJumpOrigin = subjectPosition
			self.trackingHumanoid = humanoidToTrack
			self.cameraTranslationConstraints = Vector3.new(self.cameraTranslationConstraints.x, 0, self.cameraTranslationConstraints.z)
			self.cameraFrozen = true
		end
	end

	function BaseCamera:OnNewCameraSubject()
		if self.subjectStateChangedConn then
			self.subjectStateChangedConn:Disconnect()
			self.subjectStateChangedConn = nil
		end

		local humanoid = workspace.CurrentCamera and workspace.CurrentCamera.CameraSubject
		if self.trackingHumanoid ~= humanoid then
			self:CancelCameraFreeze()
		end
		if humanoid and humanoid:IsA("Humanoid") then
			self.subjectStateChangedConn = humanoid.StateChanged:Connect(function(oldState, newState)
				if VRService.VREnabled and newState == Enum.HumanoidStateType.Jumping and not self.inFirstPerson then
					self:StartCameraFreeze(self:GetSubjectPosition(), humanoid)
				elseif newState ~= Enum.HumanoidStateType.Jumping and newState ~= Enum.HumanoidStateType.Freefall then
					self:CancelCameraFreeze(true)
				end
			end)
		end
	end

	function BaseCamera:GetVRFocus(subjectPosition, timeDelta)
		local lastFocus = self.LastCameraFocus or subjectPosition
		if not self.cameraFrozen then
			self.cameraTranslationConstraints = Vector3.new(self.cameraTranslationConstraints.x, math.min(1, self.cameraTranslationConstraints.y + 0.42 * timeDelta), self.cameraTranslationConstraints.z)
		end

		local newFocus
		if self.cameraFrozen and self.humanoidJumpOrigin and self.humanoidJumpOrigin.y > lastFocus.y then
			newFocus = CFrame.new(Vector3.new(subjectPosition.x, math.min(self.humanoidJumpOrigin.y, lastFocus.y + 5 * timeDelta), subjectPosition.z))
		else
			newFocus = CFrame.new(Vector3.new(subjectPosition.x, lastFocus.y, subjectPosition.z):lerp(subjectPosition, self.cameraTranslationConstraints.y))
		end

		if self.cameraFrozen then
			-- No longer in 3rd person
			if self.inFirstPerson then -- not VRService.VREnabled
				self:CancelCameraFreeze()
			end
			-- This case you jumped off a cliff and want to keep your character in view
			-- 0.5 is to fix floating point error when not jumping off cliffs
			if self.humanoidJumpOrigin and subjectPosition.y < (self.humanoidJumpOrigin.y - 0.5) then
				self:CancelCameraFreeze()
			end
		end

		return newFocus
	end

	function BaseCamera:GetRotateAmountValue(vrRotationIntensity)
		vrRotationIntensity = vrRotationIntensity or StarterGui:GetCore("VRRotationIntensity")
		if vrRotationIntensity then
			if vrRotationIntensity == "Low" then
				return VR_LOW_INTENSITY_ROTATION
			elseif vrRotationIntensity == "High" then
				return VR_HIGH_INTENSITY_ROTATION
			end
		end
		return ZERO_VECTOR2
	end

	function BaseCamera:GetRepeatDelayValue(vrRotationIntensity)
		vrRotationIntensity = vrRotationIntensity or StarterGui:GetCore("VRRotationIntensity")
		if vrRotationIntensity then
			if vrRotationIntensity == "Low" then
				return VR_LOW_INTENSITY_REPEAT
			elseif vrRotationIntensity == "High" then
				return VR_HIGH_INTENSITY_REPEAT
			end
		end
		return 0
	end

	function BaseCamera:Update(dt)
		error("BaseCamera:Update() This is a virtual function that should never be getting called.", 2)
	end

	BaseCamera.UpCFrame = CFrame.new()

	function BaseCamera:UpdateUpCFrame(cf)
		self.UpCFrame = cf
	end
	local ZERO = Vector3.new(0, 0, 0)
	function BaseCamera:CalculateNewLookCFrame(suppliedLookVector)
		local currLookVector = suppliedLookVector or self:GetCameraLookVector()
		currLookVector = self.UpCFrame:VectorToObjectSpace(currLookVector)

		local currPitchAngle = math.asin(currLookVector.y)
		local yTheta = math.clamp(self.rotateInput.y, -MAX_Y + currPitchAngle, -MIN_Y + currPitchAngle)
		local constrainedRotateInput = Vector2.new(self.rotateInput.x, yTheta)
		local startCFrame = CFrame.new(ZERO, currLookVector)
		local newLookCFrame = CFrame.Angles(0, -constrainedRotateInput.x, 0) * startCFrame * CFrame.Angles(-constrainedRotateInput.y,0,0)

		return newLookCFrame
	end

	return BaseCamera
end

function _BaseOcclusion()
	--[[ The Module ]]--
	local BaseOcclusion = {}
	BaseOcclusion.__index = BaseOcclusion
	setmetatable(BaseOcclusion, {
		__call = function(_, ...)
			return BaseOcclusion.new(...)
		end
	})

	function BaseOcclusion.new()
		local self = setmetatable({}, BaseOcclusion)
		return self
	end

	-- Called when character is added
	function BaseOcclusion:CharacterAdded(char, player)
	end

	-- Called when character is about to be removed
	function BaseOcclusion:CharacterRemoving(char, player)
	end

	function BaseOcclusion:OnCameraSubjectChanged(newSubject)
	end

	--[[ Derived classes are required to override and implement all of the following functions ]]--
	function BaseOcclusion:GetOcclusionMode()
		-- Must be overridden in derived classes to return an Enum.DevCameraOcclusionMode value
		warn("BaseOcclusion GetOcclusionMode must be overridden by derived classes")
		return nil
	end

	function BaseOcclusion:Enable(enabled)
		warn("BaseOcclusion Enable must be overridden by derived classes")
	end

	function BaseOcclusion:Update(dt, desiredCameraCFrame, desiredCameraFocus)
		warn("BaseOcclusion Update must be overridden by derived classes")
		return desiredCameraCFrame, desiredCameraFocus
	end

	return BaseOcclusion
end

function _Popper()

	local Players = game:GetService("Players")

	local camera = game.Workspace.CurrentCamera

	local min = math.min
	local tan = math.tan
	local rad = math.rad
	local inf = math.huge
	local ray = Ray.new

	local function getTotalTransparency(part)
		return 1 - (1 - part.Transparency)*(1 - part.LocalTransparencyModifier)
	end

	local function eraseFromEnd(t, toSize)
		for i = #t, toSize + 1, -1 do
			t[i] = nil
		end
	end

	local nearPlaneZ, projX, projY do
		local function updateProjection()
			local fov = rad(camera.FieldOfView)
			local view = camera.ViewportSize
			local ar = view.X/view.Y

			projY = 2*tan(fov/2)
			projX = ar*projY
		end

		camera:GetPropertyChangedSignal("FieldOfView"):Connect(updateProjection)
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateProjection)

		updateProjection()

		nearPlaneZ = camera.NearPlaneZ
		camera:GetPropertyChangedSignal("NearPlaneZ"):Connect(function()
			nearPlaneZ = camera.NearPlaneZ
		end)
	end

	local blacklist = {} do
		local charMap = {}

		local function refreshIgnoreList()
			local n = 1
			blacklist = {}
			for _, character in pairs(charMap) do
				blacklist[n] = character
				n = n + 1
			end
		end

		local function playerAdded(player)
			local function characterAdded(character)
				charMap[player] = character
				refreshIgnoreList()
			end
			local function characterRemoving()
				charMap[player] = nil
				refreshIgnoreList()
			end

			player.CharacterAdded:Connect(characterAdded)
			player.CharacterRemoving:Connect(characterRemoving)
			if player.Character then
				characterAdded(player.Character)
			end
		end

		local function playerRemoving(player)
			charMap[player] = nil
			refreshIgnoreList()
		end

		Players.PlayerAdded:Connect(playerAdded)
		Players.PlayerRemoving:Connect(playerRemoving)

		for _, player in ipairs(Players:GetPlayers()) do
			playerAdded(player)
		end
		refreshIgnoreList()
	end

	--------------------------------------------------------------------------------------------
	-- Popper uses the level geometry find an upper bound on subject-to-camera distance.
	--
	-- Hard limits are applied immediately and unconditionally. They are generally caused
	-- when level geometry intersects with the near plane (with exceptions, see below).
	--
	-- Soft limits are only applied under certain conditions.
	-- They are caused when level geometry occludes the subject without actually intersecting
	-- with the near plane at the target distance.
	--
	-- Soft limits can be promoted to hard limits and hard limits can be demoted to soft limits.
	-- We usually don"t want the latter to happen.
	--
	-- A soft limit will be promoted to a hard limit if an obstruction
	-- lies between the current and target camera positions.
	--------------------------------------------------------------------------------------------

	local subjectRoot
	local subjectPart

	camera:GetPropertyChangedSignal("CameraSubject"):Connect(function()
		local subject = camera.CameraSubject
		if subject:IsA("Humanoid") then
			subjectPart = subject.RootPart
		elseif subject:IsA("BasePart") then
			subjectPart = subject
		else
			subjectPart = nil
		end
	end)

	local function canOcclude(part)
		-- Occluders must be:
		-- 1. Opaque
		-- 2. Interactable
		-- 3. Not in the same assembly as the subject

		return
			getTotalTransparency(part) < 0.25 and
			part.CanCollide and
			subjectRoot ~= (part:GetRootPart() or part) and
			not part:IsA("TrussPart")
	end

	-- Offsets for the volume visibility test
	local SCAN_SAMPLE_OFFSETS = {
		Vector2.new( 0.4, 0.0),
		Vector2.new(-0.4, 0.0),
		Vector2.new( 0.0,-0.4),
		Vector2.new( 0.0, 0.4),
		Vector2.new( 0.0, 0.2),
	}

	--------------------------------------------------------------------------------
	-- Piercing raycasts

	local function getCollisionPoint(origin, dir)
		local originalSize = #blacklist
		repeat
			local hitPart, hitPoint = workspace:FindPartOnRayWithIgnoreList(
				ray(origin, dir), blacklist, false, true
			)

			if hitPart then
				if hitPart.CanCollide then
					eraseFromEnd(blacklist, originalSize)
					return hitPoint, true
				end
				blacklist[#blacklist + 1] = hitPart
			end
		until not hitPart

		eraseFromEnd(blacklist, originalSize)
		return origin + dir, false
	end

	--------------------------------------------------------------------------------

	local function queryPoint(origin, unitDir, dist, lastPos)
		debug.profilebegin("queryPoint")

		local originalSize = #blacklist

		dist = dist + nearPlaneZ
		local target = origin + unitDir*dist

		local softLimit = inf
		local hardLimit = inf
		local movingOrigin = origin

		repeat
			local entryPart, entryPos = workspace:FindPartOnRayWithIgnoreList(ray(movingOrigin, target - movingOrigin), blacklist, false, true)

			if entryPart then
				if canOcclude(entryPart) then
					local wl = {entryPart}
					local exitPart = workspace:FindPartOnRayWithWhitelist(ray(target, entryPos - target), wl, true)

					local lim = (entryPos - origin).Magnitude

					if exitPart then
						local promote = false
						if lastPos then
							promote =
								workspace:FindPartOnRayWithWhitelist(ray(lastPos, target - lastPos), wl, true) or
								workspace:FindPartOnRayWithWhitelist(ray(target, lastPos - target), wl, true)
						end

						if promote then
							-- Ostensibly a soft limit, but the camera has passed through it in the last frame, so promote to a hard limit.
							hardLimit = lim
						elseif dist < softLimit then
							-- Trivial soft limit
							softLimit = lim
						end
					else
						-- Trivial hard limit
						hardLimit = lim
					end
				end

				blacklist[#blacklist + 1] = entryPart
				movingOrigin = entryPos - unitDir*1e-3
			end
		until hardLimit < inf or not entryPart

		eraseFromEnd(blacklist, originalSize)

		debug.profileend()
		return softLimit - nearPlaneZ, hardLimit - nearPlaneZ
	end

	local function queryViewport(focus, dist)
		debug.profilebegin("queryViewport")

		local fP =  focus.p
		local fX =  focus.rightVector
		local fY =  focus.upVector
		local fZ = -focus.lookVector

		local viewport = camera.ViewportSize

		local hardBoxLimit = inf
		local softBoxLimit = inf

		-- Center the viewport on the PoI, sweep points on the edge towards the target, and take the minimum limits
		for viewX = 0, 1 do
			local worldX = fX*((viewX - 0.5)*projX)

			for viewY = 0, 1 do
				local worldY = fY*((viewY - 0.5)*projY)

				local origin = fP + nearPlaneZ*(worldX + worldY)
				local lastPos = camera:ViewportPointToRay(
					viewport.x*viewX,
					viewport.y*viewY
				).Origin

				local softPointLimit, hardPointLimit = queryPoint(origin, fZ, dist, lastPos)

				if hardPointLimit < hardBoxLimit then
					hardBoxLimit = hardPointLimit
				end
				if softPointLimit < softBoxLimit then
					softBoxLimit = softPointLimit
				end
			end
		end
		debug.profileend()

		return softBoxLimit, hardBoxLimit
	end

	local function testPromotion(focus, dist, focusExtrapolation)
		debug.profilebegin("testPromotion")

		local fP = focus.p
		local fX = focus.rightVector
		local fY = focus.upVector
		local fZ = -focus.lookVector

		do
			-- Dead reckoning the camera rotation and focus
			debug.profilebegin("extrapolate")

			local SAMPLE_DT = 0.0625
			local SAMPLE_MAX_T = 1.25

			local maxDist = (getCollisionPoint(fP, focusExtrapolation.posVelocity*SAMPLE_MAX_T) - fP).Magnitude
			-- Metric that decides how many samples to take
			local combinedSpeed = focusExtrapolation.posVelocity.magnitude

			for dt = 0, min(SAMPLE_MAX_T, focusExtrapolation.rotVelocity.magnitude + maxDist/combinedSpeed), SAMPLE_DT do
				local cfDt = focusExtrapolation.extrapolate(dt) -- Extrapolated CFrame at time dt

				if queryPoint(cfDt.p, -cfDt.lookVector, dist) >= dist then
					return false
				end
			end

			debug.profileend()
		end

		do
			-- Test screen-space offsets from the focus for the presence of soft limits
			debug.profilebegin("testOffsets")

			for _, offset in ipairs(SCAN_SAMPLE_OFFSETS) do
				local scaledOffset = offset
				local pos = getCollisionPoint(fP, fX*scaledOffset.x + fY*scaledOffset.y)
				if queryPoint(pos, (fP + fZ*dist - pos).Unit, dist) == inf then
					return false
				end
			end

			debug.profileend()
		end

		debug.profileend()
		return true
	end

	local function Popper(focus, targetDist, focusExtrapolation)
		debug.profilebegin("popper")

		subjectRoot = subjectPart and subjectPart:GetRootPart() or subjectPart

		local dist = targetDist
		local soft, hard = queryViewport(focus, targetDist)
		if hard < dist then
			dist = hard
		end
		if soft < dist and testPromotion(focus, targetDist, focusExtrapolation) then
			dist = soft
		end

		subjectRoot = nil

		debug.profileend()
		return dist
	end

	return Popper
end

-- ONE shared zoom spring (like the real ZoomController module): the input code sets the target distance,
-- the occlusion camera (Poppercam) reads it. Before, each of them built its own copy, so zooming never moved the camera.
local _zoomInstance
function _ZoomController()
	if _zoomInstance then return _zoomInstance end
	local ZOOM_STIFFNESS = 4.5
	local ZOOM_DEFAULT = 12.5
	local ZOOM_ACCELERATION = 0.0375

	local MIN_FOCUS_DIST = 0.5
	local DIST_OPAQUE = 1

	local Popper = _Popper()

	local clamp = math.clamp
	local exp = math.exp
	local min = math.min
	local max = math.max
	local pi = math.pi

	local cameraMinZoomDistance, cameraMaxZoomDistance do
		local Player = game:GetService("Players").LocalPlayer

		local function updateBounds()
			cameraMinZoomDistance = Player.CameraMinZoomDistance
			cameraMaxZoomDistance = Player.CameraMaxZoomDistance
		end

		updateBounds()

		Player:GetPropertyChangedSignal("CameraMinZoomDistance"):Connect(updateBounds)
		Player:GetPropertyChangedSignal("CameraMaxZoomDistance"):Connect(updateBounds)
	end

	local ConstrainedSpring = {} do
		ConstrainedSpring.__index = ConstrainedSpring

		function ConstrainedSpring.new(freq, x, minValue, maxValue)
			x = clamp(x, minValue, maxValue)
			return setmetatable({
				freq = freq, -- Undamped frequency (Hz)
				x = x, -- Current position
				v = 0, -- Current velocity
				minValue = minValue, -- Minimum bound
				maxValue = maxValue, -- Maximum bound
				goal = x, -- Goal position
			}, ConstrainedSpring)
		end

		function ConstrainedSpring:Step(dt)
			local freq = self.freq*2*pi -- Convert from Hz to rad/s
			local x = self.x
			local v = self.v
			local minValue = self.minValue
			local maxValue = self.maxValue
			local goal = self.goal

			-- Solve the spring ODE for position and velocity after time t, assuming critical damping:
			--   2*f*x'[t] + x''[t] = f^2*(g - x[t])
			-- Knowns are x[0] and x'[0].
			-- Solve for x[t] and x'[t].

			local offset = goal - x
			local step = freq*dt
			local decay = exp(-step)

			local x1 = goal + (v*dt - offset*(step + 1))*decay
			local v1 = ((offset*freq - v)*step + v)*decay

			-- Constrain
			if x1 < minValue then
				x1 = minValue
				v1 = 0
			elseif x1 > maxValue then
				x1 = maxValue
				v1 = 0
			end

			self.x = x1
			self.v = v1

			return x1
		end
	end

	local zoomSpring = ConstrainedSpring.new(ZOOM_STIFFNESS, ZOOM_DEFAULT, MIN_FOCUS_DIST, cameraMaxZoomDistance)

	local function stepTargetZoom(z, dz, zoomMin, zoomMax)
		z = clamp(z + dz*(1 + z*ZOOM_ACCELERATION), zoomMin, zoomMax)
		if z < DIST_OPAQUE then
			z = dz <= 0 and zoomMin or DIST_OPAQUE
		end
		return z
	end

	local zoomDelta = 0

	local Zoom = {} do
		function Zoom.Update(renderDt, focus, extrapolation)
			local poppedZoom = math.huge

			if zoomSpring.goal > DIST_OPAQUE then
				-- Make a pessimistic estimate of zoom distance for this step without accounting for poppercam
				local maxPossibleZoom = max(
					zoomSpring.x,
					stepTargetZoom(zoomSpring.goal, zoomDelta, cameraMinZoomDistance, cameraMaxZoomDistance)
				)

				-- Run the Popper algorithm on the feasible zoom range, [MIN_FOCUS_DIST, maxPossibleZoom]
				poppedZoom = Popper(
					focus*CFrame.new(0, 0, MIN_FOCUS_DIST),
					maxPossibleZoom - MIN_FOCUS_DIST,
					extrapolation
				) + MIN_FOCUS_DIST
			end

			zoomSpring.minValue = MIN_FOCUS_DIST
			zoomSpring.maxValue = min(cameraMaxZoomDistance, poppedZoom)

			return zoomSpring:Step(renderDt)
		end

		function Zoom.SetZoomParameters(targetZoom, newZoomDelta)
			zoomSpring.goal = targetZoom
			zoomDelta = newZoomDelta
		end
	end

	_zoomInstance = Zoom
	return Zoom
end

function _MouseLockController()
	--[[ Constants ]]--
	local DEFAULT_MOUSE_LOCK_CURSOR = "rbxasset://textures/MouseLockedCursor.png"

	local CONTEXT_ACTION_NAME = "MouseLockSwitchAction"
	local MOUSELOCK_ACTION_PRIORITY = Enum.ContextActionPriority.Default.Value

	--[[ Services ]]--
	local PlayersService = game:GetService("Players")
	local ContextActionService = game:GetService("ContextActionService")
	local Settings = UserSettings()	-- ignore warning
	local GameSettings = Settings.GameSettings
	local Mouse = PlayersService.LocalPlayer:GetMouse()

	--[[ The Module ]]--
	local MouseLockController = {}
	MouseLockController.__index = MouseLockController

	function MouseLockController.new()
		local self = setmetatable({}, MouseLockController)

		self.isMouseLocked = false
		self.savedMouseCursor = nil
		self.boundKeys = {Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift} -- defaults

		self.mouseLockToggledEvent = Instance.new("BindableEvent")

		local boundKeysObj = script:FindFirstChild("BoundKeys")
		if (not boundKeysObj) or (not boundKeysObj:IsA("StringValue")) then
			-- If object with correct name was found, but it's not a StringValue, destroy and replace
			if boundKeysObj then
				boundKeysObj:Destroy()
			end

			boundKeysObj = Instance.new("StringValue")
			boundKeysObj.Name = "BoundKeys"
			boundKeysObj.Value = "LeftShift,RightShift"
			boundKeysObj.Parent = script
		end

		if boundKeysObj then
			boundKeysObj.Changed:Connect(function(value)
				self:OnBoundKeysObjectChanged(value)
			end)
			self:OnBoundKeysObjectChanged(boundKeysObj.Value) -- Initial setup call
		end

		-- Watch for changes to user's ControlMode and ComputerMovementMode settings and update the feature availability accordingly
		GameSettings.Changed:Connect(function(property)
			if property == "ControlMode" or property == "ComputerMovementMode" then
				self:UpdateMouseLockAvailability()
			end
		end)

		-- Watch for changes to DevEnableMouseLock and update the feature availability accordingly
		PlayersService.LocalPlayer:GetPropertyChangedSignal("DevEnableMouseLock"):Connect(function()
			self:UpdateMouseLockAvailability()
		end)

		-- Watch for changes to DevEnableMouseLock and update the feature availability accordingly
		PlayersService.LocalPlayer:GetPropertyChangedSignal("DevComputerMovementMode"):Connect(function()
			self:UpdateMouseLockAvailability()
		end)

		self:UpdateMouseLockAvailability()

		return self
	end

	function MouseLockController:GetIsMouseLocked()
		return self.isMouseLocked
	end

	function MouseLockController:GetBindableToggleEvent()
		return self.mouseLockToggledEvent.Event
	end

	function MouseLockController:GetMouseLockOffset()
		local offsetValueObj = script:FindFirstChild("CameraOffset")
		if offsetValueObj and offsetValueObj:IsA("Vector3Value") then
			return offsetValueObj.Value
		else
			-- If CameraOffset object was found but not correct type, destroy
			if offsetValueObj then
				offsetValueObj:Destroy()
			end
			offsetValueObj = Instance.new("Vector3Value")
			offsetValueObj.Name = "CameraOffset"
			offsetValueObj.Value = Vector3.new(1.75,0,0) -- Legacy Default Value
			offsetValueObj.Parent = script
		end

		if offsetValueObj and offsetValueObj.Value then
			return offsetValueObj.Value
		end

		return Vector3.new(1.75,0,0)
	end

	function MouseLockController:UpdateMouseLockAvailability()
		local devAllowsMouseLock = PlayersService.LocalPlayer.DevEnableMouseLock
		local devMovementModeIsScriptable = PlayersService.LocalPlayer.DevComputerMovementMode == Enum.DevComputerMovementMode.Scriptable
		local userHasMouseLockModeEnabled = GameSettings.ControlMode == Enum.ControlMode.MouseLockSwitch
		local userHasClickToMoveEnabled =  GameSettings.ComputerMovementMode == Enum.ComputerMovementMode.ClickToMove
		local MouseLockAvailable = devAllowsMouseLock and userHasMouseLockModeEnabled and not userHasClickToMoveEnabled and not devMovementModeIsScriptable

		if MouseLockAvailable~=self.enabled then
			self:EnableMouseLock(MouseLockAvailable)
		end
	end

	function MouseLockController:OnBoundKeysObjectChanged(newValue)
		self.boundKeys = {} -- Overriding defaults, note: possibly with nothing at all if boundKeysObj.Value is "" or contains invalid values
		for token in string.gmatch(newValue,"[^%s,]+") do
			for _, keyEnum in pairs(Enum.KeyCode:GetEnumItems()) do
				if token == keyEnum.Name then
					self.boundKeys[#self.boundKeys+1] = keyEnum
					break
				end
			end
		end
		self:UnbindContextActions()
		self:BindContextActions()
	end

	--[[ Local Functions ]]--
	function MouseLockController:OnMouseLockToggled()
		self.isMouseLocked = not self.isMouseLocked

		if self.isMouseLocked then
			local cursorImageValueObj = script:FindFirstChild("CursorImage")
			if cursorImageValueObj and cursorImageValueObj:IsA("StringValue") and cursorImageValueObj.Value then
				self.savedMouseCursor = Mouse.Icon
				Mouse.Icon = cursorImageValueObj.Value
			else
				if cursorImageValueObj then
					cursorImageValueObj:Destroy()
				end
				cursorImageValueObj = Instance.new("StringValue")
				cursorImageValueObj.Name = "CursorImage"
				cursorImageValueObj.Value = DEFAULT_MOUSE_LOCK_CURSOR
				cursorImageValueObj.Parent = script
				self.savedMouseCursor = Mouse.Icon
				Mouse.Icon = DEFAULT_MOUSE_LOCK_CURSOR
			end
		else
			if self.savedMouseCursor then
				Mouse.Icon = self.savedMouseCursor
				self.savedMouseCursor = nil
			end
		end

		self.mouseLockToggledEvent:Fire()
	end

	function MouseLockController:DoMouseLockSwitch(name, state, input)
		if state == Enum.UserInputState.Begin then
			self:OnMouseLockToggled()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end

	function MouseLockController:BindContextActions()
		ContextActionService:BindActionAtPriority(CONTEXT_ACTION_NAME, function(name, state, input)
			return self:DoMouseLockSwitch(name, state, input)
		end, false, MOUSELOCK_ACTION_PRIORITY, unpack(self.boundKeys))
	end

	function MouseLockController:UnbindContextActions()
		ContextActionService:UnbindAction(CONTEXT_ACTION_NAME)
	end

	function MouseLockController:IsMouseLocked()
		return self.enabled and self.isMouseLocked
	end

	function MouseLockController:EnableMouseLock(enable)
		if enable ~= self.enabled then

			self.enabled = enable

			if self.enabled then
				-- Enabling the mode
				self:BindContextActions()
			else
				-- Disabling
				-- Restore mouse cursor
				if Mouse.Icon~="" then
					Mouse.Icon = ""
				end

				self:UnbindContextActions()

				-- If the mode is disabled while being used, fire the event to toggle it off
				if self.isMouseLocked then
					self.mouseLockToggledEvent:Fire()
				end

				self.isMouseLocked = false
			end

		end
	end

	return MouseLockController
end

function _TransparencyController()

	local MAX_TWEEN_RATE = 2.8 -- per second

	local Util = _CameraUtils()

	--[[ The Module ]]--
	local TransparencyController = {}
	TransparencyController.__index = TransparencyController

	function TransparencyController.new()
		local self = setmetatable({}, TransparencyController)

		self.lastUpdate = tick()
		self.transparencyDirty = false
		self.enabled = false
		self.lastTransparency = nil

		self.descendantAddedConn, self.descendantRemovingConn = nil, nil
		self.toolDescendantAddedConns = {}
		self.toolDescendantRemovingConns = {}
		self.cachedParts = {}

		return self
	end


	function TransparencyController:HasToolAncestor(object)
		if object.Parent == nil then return false end
		return object.Parent:IsA('Tool') or self:HasToolAncestor(object.Parent)
	end

	function TransparencyController:IsValidPartToModify(part)
		if part:IsA('BasePart') or part:IsA('Decal') then
			return not self:HasToolAncestor(part)
		end
		return false
	end

	function TransparencyController:CachePartsRecursive(object)
		if object then
			if self:IsValidPartToModify(object) then
				self.cachedParts[object] = true
				self.transparencyDirty = true
			end
			for _, child in pairs(object:GetChildren()) do
				self:CachePartsRecursive(child)
			end
		end
	end

	function TransparencyController:TeardownTransparency()
		for child, _ in pairs(self.cachedParts) do
			child.LocalTransparencyModifier = 0
		end
		self.cachedParts = {}
		self.transparencyDirty = true
		self.lastTransparency = nil

		if self.descendantAddedConn then
			self.descendantAddedConn:disconnect()
			self.descendantAddedConn = nil
		end
		if self.descendantRemovingConn then
			self.descendantRemovingConn:disconnect()
			self.descendantRemovingConn = nil
		end
		for object, conn in pairs(self.toolDescendantAddedConns) do
			conn:Disconnect()
			self.toolDescendantAddedConns[object] = nil
		end
		for object, conn in pairs(self.toolDescendantRemovingConns) do
			conn:Disconnect()
			self.toolDescendantRemovingConns[object] = nil
		end
	end

	function TransparencyController:SetupTransparency(character)
		self:TeardownTransparency()

		if self.descendantAddedConn then self.descendantAddedConn:disconnect() end
		self.descendantAddedConn = character.DescendantAdded:Connect(function(object)
			-- This is a part we want to invisify
			if self:IsValidPartToModify(object) then
				self.cachedParts[object] = true
				self.transparencyDirty = true
				-- There is now a tool under the character
			elseif object:IsA('Tool') then
				if self.toolDescendantAddedConns[object] then self.toolDescendantAddedConns[object]:Disconnect() end
				self.toolDescendantAddedConns[object] = object.DescendantAdded:Connect(function(toolChild)
					self.cachedParts[toolChild] = nil
					if toolChild:IsA('BasePart') or toolChild:IsA('Decal') then
						-- Reset the transparency
						toolChild.LocalTransparencyModifier = 0
					end
				end)
				if self.toolDescendantRemovingConns[object] then self.toolDescendantRemovingConns[object]:disconnect() end
				self.toolDescendantRemovingConns[object] = object.DescendantRemoving:Connect(function(formerToolChild)
					wait() -- wait for new parent
					if character and formerToolChild and formerToolChild:IsDescendantOf(character) then
						if self:IsValidPartToModify(formerToolChild) then
							self.cachedParts[formerToolChild] = true
							self.transparencyDirty = true
						end
					end
				end)
			end
		end)
		if self.descendantRemovingConn then self.descendantRemovingConn:disconnect() end
		self.descendantRemovingConn = character.DescendantRemoving:connect(function(object)
			if self.cachedParts[object] then
				self.cachedParts[object] = nil
				-- Reset the transparency
				object.LocalTransparencyModifier = 0
			end
		end)
		self:CachePartsRecursive(character)
	end


	function TransparencyController:Enable(enable)
		if self.enabled ~= enable then
			self.enabled = enable
			self:Update()
		end
	end

	function TransparencyController:SetSubject(subject)
		local character = nil
		if subject and subject:IsA("Humanoid") then
			character = subject.Parent
		end
		if subject and subject:IsA("VehicleSeat") and subject.Occupant then
			character = subject.Occupant.Parent
		end
		if character then
			self:SetupTransparency(character)
		else
			self:TeardownTransparency()
		end
	end

	function TransparencyController:Update()
		local instant = false
		local now = tick()
		local currentCamera = workspace.CurrentCamera

		if currentCamera then
			local transparency = 0
			if not self.enabled then
				instant = true
			else
				local distance = (currentCamera.Focus.p - currentCamera.CoordinateFrame.p).magnitude
				transparency = (distance<2) and (1.0-(distance-0.5)/1.5) or 0 --(7 - distance) / 5
				if transparency < 0.5 then
					transparency = 0
				end

				if self.lastTransparency then
					local deltaTransparency = transparency - self.lastTransparency

					-- Don't tween transparency if it is instant or your character was fully invisible last frame
					if not instant and transparency < 1 and self.lastTransparency < 0.95 then
						local maxDelta = MAX_TWEEN_RATE * (now - self.lastUpdate)
						deltaTransparency = math.clamp(deltaTransparency, -maxDelta, maxDelta)
					end
					transparency = self.lastTransparency + deltaTransparency
				else
					self.transparencyDirty = true
				end

				transparency = math.clamp(Util.Round(transparency, 2), 0, 1)
			end

			if self.transparencyDirty or self.lastTransparency ~= transparency then
				for child, _ in pairs(self.cachedParts) do
					child.LocalTransparencyModifier = transparency
				end
				self.transparencyDirty = false
				self.lastTransparency = transparency
			end
		end
		self.lastUpdate = now
	end

	return TransparencyController
end

function _Poppercam()
	local ZoomController =  _ZoomController()

	local TransformExtrapolator = {} do
		TransformExtrapolator.__index = TransformExtrapolator

		local CF_IDENTITY = CFrame.new()

		local function cframeToAxis(cframe)
			local axis, angle = cframe:toAxisAngle()
			return axis*angle
		end

		local function axisToCFrame(axis)
			local angle = axis.magnitude
			if angle > 1e-5 then
				return CFrame.fromAxisAngle(axis, angle)
			end
			return CF_IDENTITY
		end

		local function extractRotation(cf)
			local _, _, _, xx, yx, zx, xy, yy, zy, xz, yz, zz = cf:components()
			return CFrame.new(0, 0, 0, xx, yx, zx, xy, yy, zy, xz, yz, zz)
		end

		function TransformExtrapolator.new()
			return setmetatable({
				lastCFrame = nil,
			}, TransformExtrapolator)
		end

		function TransformExtrapolator:Step(dt, currentCFrame)
			local lastCFrame = self.lastCFrame or currentCFrame
			self.lastCFrame = currentCFrame

			local currentPos = currentCFrame.p
			local currentRot = extractRotation(currentCFrame)

			local lastPos = lastCFrame.p
			local lastRot = extractRotation(lastCFrame)

			-- Estimate velocities from the delta between now and the last frame
			-- This estimation can be a little noisy.
			local dp = (currentPos - lastPos)/dt
			local dr = cframeToAxis(currentRot*lastRot:inverse())/dt

			local function extrapolate(t)
				local p = dp*t + currentPos
				local r = axisToCFrame(dr*t)*currentRot
				return r + p
			end

			return {
				extrapolate = extrapolate,
				posVelocity = dp,
				rotVelocity = dr,
			}
		end

		function TransformExtrapolator:Reset()
			self.lastCFrame = nil
		end
	end

	--[[ The Module ]]--
	local BaseOcclusion = _BaseOcclusion()
	local Poppercam = setmetatable({}, BaseOcclusion)
	Poppercam.__index = Poppercam

	function Poppercam.new()
		local self = setmetatable(BaseOcclusion.new(), Poppercam)
		self.focusExtrapolator = TransformExtrapolator.new()
		return self
	end

	function Poppercam:GetOcclusionMode()
		return Enum.DevCameraOcclusionMode.Zoom
	end

	function Poppercam:Enable(enable)
		self.focusExtrapolator:Reset()
	end

	function Poppercam:Update(renderDt, desiredCameraCFrame, desiredCameraFocus, cameraController)
		local rotatedFocus = CFrame.new(desiredCameraFocus.p, desiredCameraCFrame.p)*CFrame.new(
		0, 0, 0,
		-1, 0, 0,
		0, 1, 0,
		0, 0, -1
		)
		local extrapolation = self.focusExtrapolator:Step(renderDt, rotatedFocus)
		local zoom = ZoomController.Update(renderDt, rotatedFocus, extrapolation)
		return rotatedFocus*CFrame.new(0, 0, zoom), desiredCameraFocus
	end

	-- Called when character is added
	function Poppercam:CharacterAdded(character, player)
	end

	-- Called when character is about to be removed
	function Poppercam:CharacterRemoving(character, player)
	end

	function Poppercam:OnCameraSubjectChanged(newSubject)
	end

	local ZoomController = _ZoomController()

	function Poppercam:Update(renderDt, desiredCameraCFrame, desiredCameraFocus, cameraController)
		local rotatedFocus = desiredCameraFocus * (desiredCameraCFrame - desiredCameraCFrame.p)
		local extrapolation = self.focusExtrapolator:Step(renderDt, rotatedFocus)
		local zoom = ZoomController.Update(renderDt, rotatedFocus, extrapolation)
		return rotatedFocus*CFrame.new(0, 0, zoom), desiredCameraFocus
	end

	return Poppercam
end

function _Invisicam()

	--[[ Top Level Roblox Services ]]--
	local PlayersService = game:GetService("Players")

	--[[ Constants ]]--
	local ZERO_VECTOR3 = Vector3.new(0,0,0)
	local USE_STACKING_TRANSPARENCY = true	-- Multiple items between the subject and camera get transparency values that add up to TARGET_TRANSPARENCY
	local TARGET_TRANSPARENCY = 0.75 -- Classic Invisicam's Value, also used by new invisicam for parts hit by head and torso rays
	local TARGET_TRANSPARENCY_PERIPHERAL = 0.5 -- Used by new SMART_CIRCLE mode for items not hit by head and torso rays

	local MODE = {
		--CUSTOM = 1, 		-- Retired, unused
		LIMBS = 2, 			-- Track limbs
		MOVEMENT = 3, 		-- Track movement
		CORNERS = 4, 		-- Char model corners
		CIRCLE1 = 5, 		-- Circle of casts around character
		CIRCLE2 = 6, 		-- Circle of casts around character, camera relative
		LIMBMOVE = 7, 		-- LIMBS mode + MOVEMENT mode
		SMART_CIRCLE = 8, 	-- More sample points on and around character
		CHAR_OUTLINE = 9,	-- Dynamic outline around the character
	}

	local LIMB_TRACKING_SET = {
		-- Body parts common to R15 and R6
		['Head'] = true,

		-- Body parts unique to R6
		['Left Arm'] = true,
		['Right Arm'] = true,
		['Left Leg'] = true,
		['Right Leg'] = true,

		-- Body parts unique to R15
		['LeftLowerArm'] = true,
		['RightLowerArm'] = true,
		['LeftUpperLeg'] = true,
		['RightUpperLeg'] = true
	}

	local CORNER_FACTORS = {
		Vector3.new(1,1,-1),
		Vector3.new(1,-1,-1),
		Vector3.new(-1,-1,-1),
		Vector3.new(-1,1,-1)
	}

	local CIRCLE_CASTS = 10
	local MOVE_CASTS = 3
	local SMART_CIRCLE_CASTS = 24
	local SMART_CIRCLE_INCREMENT = 2.0 * math.pi / SMART_CIRCLE_CASTS
	local CHAR_OUTLINE_CASTS = 24

	-- Used to sanitize user-supplied functions
	local function AssertTypes(param, ...)
		local allowedTypes = {}
		local typeString = ''
		for _, typeName in pairs({...}) do
			allowedTypes[typeName] = true
			typeString = typeString .. (typeString == '' and '' or ' or ') .. typeName
		end
		local theType = type(param)
		assert(allowedTypes[theType], typeString .. " type expected, got: " .. theType)
	end

	-- Helper function for Determinant of 3x3, not in CameraUtils for performance reasons
	local function Det3x3(a,b,c,d,e,f,g,h,i)
		return (a*(e*i-f*h)-b*(d*i-f*g)+c*(d*h-e*g))
	end

	-- Smart Circle mode needs the intersection of 2 rays that are known to be in the same plane
	-- because they are generated from cross products with a common vector. This function is computing
	-- that intersection, but it's actually the general solution for the point halfway between where
	-- two skew lines come nearest to each other, which is more forgiving.
	local function RayIntersection(p0, v0, p1, v1)
		local v2 = v0:Cross(v1)
		local d1 = p1.x - p0.x
		local d2 = p1.y - p0.y
		local d3 = p1.z - p0.z
		local denom = Det3x3(v0.x,-v1.x,v2.x,v0.y,-v1.y,v2.y,v0.z,-v1.z,v2.z)

		if (denom == 0) then
			return ZERO_VECTOR3 -- No solution (rays are parallel)
		end

		local t0 = Det3x3(d1,-v1.x,v2.x,d2,-v1.y,v2.y,d3,-v1.z,v2.z) / denom
		local t1 = Det3x3(v0.x,d1,v2.x,v0.y,d2,v2.y,v0.z,d3,v2.z) / denom
		local s0 = p0 + t0 * v0
		local s1 = p1 + t1 * v1
		local s = s0 + 0.5 * ( s1 - s0 )

		-- 0.25 studs is a threshold for deciding if the rays are
		-- close enough to be considered intersecting, found through testing 
		if (s1-s0).Magnitude < 0.25 then
			return s
		else
			return ZERO_VECTOR3
		end
	end



	--[[ The Module ]]--
	local BaseOcclusion = _BaseOcclusion()
	local Invisicam = setmetatable({}, BaseOcclusion)
	Invisicam.__index = Invisicam

	function Invisicam.new()
		local self = setmetatable(BaseOcclusion.new(), Invisicam)

		self.char = nil
		self.humanoidRootPart = nil
		self.torsoPart = nil
		self.headPart = nil

		self.childAddedConn = nil
		self.childRemovedConn = nil

		self.behaviors = {} 	-- Map of modes to behavior fns
		self.behaviors[MODE.LIMBS] = self.LimbBehavior
		self.behaviors[MODE.MOVEMENT] = self.MoveBehavior
		self.behaviors[MODE.CORNERS] = self.CornerBehavior
		self.behaviors[MODE.CIRCLE1] = self.CircleBehavior
		self.behaviors[MODE.CIRCLE2] = self.CircleBehavior
		self.behaviors[MODE.LIMBMOVE] = self.LimbMoveBehavior
		self.behaviors[MODE.SMART_CIRCLE] = self.SmartCircleBehavior
		self.behaviors[MODE.CHAR_OUTLINE] = self.CharacterOutlineBehavior

		self.mode = MODE.SMART_CIRCLE
		self.behaviorFunction = self.SmartCircleBehavior

		self.savedHits = {} 	-- Objects currently being faded in/out
		self.trackedLimbs = {}	-- Used in limb-tracking casting modes

		self.camera = game.Workspace.CurrentCamera

		self.enabled = false
		return self
	end

	function Invisicam:Enable(enable)
		self.enabled = enable

		if not enable then
			self:Cleanup()
		end
	end

	function Invisicam:GetOcclusionMode()
		return Enum.DevCameraOcclusionMode.Invisicam
	end

	--[[ Module functions ]]--
	function Invisicam:LimbBehavior(castPoints)
		for limb, _ in pairs(self.trackedLimbs) do
			castPoints[#castPoints + 1] = limb.Position
		end
	end

	function Invisicam:MoveBehavior(castPoints)
		for i = 1, MOVE_CASTS do
			local position, velocity = self.humanoidRootPart.Position, self.humanoidRootPart.Velocity
			local horizontalSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude / 2
			local offsetVector = (i - 1) * self.humanoidRootPart.CFrame.lookVector * horizontalSpeed
			castPoints[#castPoints + 1] = position + offsetVector
		end
	end

	function Invisicam:CornerBehavior(castPoints)
		local cframe = self.humanoidRootPart.CFrame
		local centerPoint = cframe.p
		local rotation = cframe - centerPoint
		local halfSize = self.char:GetExtentsSize() / 2 --NOTE: Doesn't update w/ limb animations
		castPoints[#castPoints + 1] = centerPoint
		for i = 1, #CORNER_FACTORS do
			castPoints[#castPoints + 1] = centerPoint + (rotation * (halfSize * CORNER_FACTORS[i]))
		end
	end

	function Invisicam:CircleBehavior(castPoints)
		local cframe
		if self.mode == MODE.CIRCLE1 then
			cframe = self.humanoidRootPart.CFrame
		else
			local camCFrame = self.camera.CoordinateFrame
			cframe = camCFrame - camCFrame.p + self.humanoidRootPart.Position
		end
		castPoints[#castPoints + 1] = cframe.p
		for i = 0, CIRCLE_CASTS - 1 do
			local angle = (2 * math.pi / CIRCLE_CASTS) * i
			local offset = 3 * Vector3.new(math.cos(angle), math.sin(angle), 0)
			castPoints[#castPoints + 1] = cframe * offset
		end
	end

	function Invisicam:LimbMoveBehavior(castPoints)
		self:LimbBehavior(castPoints)
		self:MoveBehavior(castPoints)
	end

	function Invisicam:CharacterOutlineBehavior(castPoints)
		local torsoUp = self.torsoPart.CFrame.upVector.unit
		local torsoRight = self.torsoPart.CFrame.rightVector.unit

		-- Torso cross of points for interior coverage
		castPoints[#castPoints + 1] = self.torsoPart.CFrame.p
		castPoints[#castPoints + 1] = self.torsoPart.CFrame.p + torsoUp
		castPoints[#castPoints + 1] = self.torsoPart.CFrame.p - torsoUp
		castPoints[#castPoints + 1] = self.torsoPart.CFrame.p + torsoRight
		castPoints[#castPoints + 1] = self.torsoPart.CFrame.p - torsoRight
		if self.headPart then
			castPoints[#castPoints + 1] = self.headPart.CFrame.p
		end

		local cframe = CFrame.new(ZERO_VECTOR3,Vector3.new(self.camera.CoordinateFrame.lookVector.X,0,self.camera.CoordinateFrame.lookVector.Z))
		local centerPoint = (self.torsoPart and self.torsoPart.Position or self.humanoidRootPart.Position)

		local partsWhitelist = {self.torsoPart}
		if self.headPart then
			partsWhitelist[#partsWhitelist + 1] = self.headPart
		end

		for i = 1, CHAR_OUTLINE_CASTS do
			local angle = (2 * math.pi * i / CHAR_OUTLINE_CASTS)
			local offset = cframe * (3 * Vector3.new(math.cos(angle), math.sin(angle), 0))

			offset = Vector3.new(offset.X, math.max(offset.Y, -2.25), offset.Z)	

			local ray = Ray.new(centerPoint + offset, -3 * offset)
			local hit, hitPoint = game.Workspace:FindPartOnRayWithWhitelist(ray, partsWhitelist, false, false)

			if hit then
				-- Use hit point as the cast point, but nudge it slightly inside the character so that bumping up against
				-- walls is less likely to cause a transparency glitch
				castPoints[#castPoints + 1] = hitPoint + 0.2 * (centerPoint - hitPoint).unit
			end
		end
	end

	function Invisicam:SmartCircleBehavior(castPoints)
		local torsoUp = self.torsoPart.CFrame.upVector.unit
		local torsoRight = self.torsoPart.CFrame.rightVector.unit

		-- SMART_CIRCLE mode includes rays to head and 5 to the torso.
		-- Hands, arms, legs and feet are not included since they
		-- are not canCollide and can therefore go inside of parts
		castPoints[#castPoints + 1] = self.torsoPart.CFrame.p
		castPoints[#castPoints + 1] = self.torsoPart.CFrame.p + torsoUp
		castPoints[#castPoints + 1] = self.torsoPart.CFrame.p - torsoUp
		castPoints[#castPoints + 1] = self.torsoPart.CFrame.p + torsoRight
		castPoints[#castPoints + 1] = self.torsoPart.CFrame.p - torsoRight
		if self.headPart then
			castPoints[#castPoints + 1] = self.headPart.CFrame.p
		end

		local cameraOrientation = self.camera.CFrame - self.camera.CFrame.p
		local torsoPoint = Vector3.new(0,0.5,0) + (self.torsoPart and self.torsoPart.Position or self.humanoidRootPart.Position)
		local radius = 2.5

		-- This loop first calculates points in a circle of radius 2.5 around the torso of the character, in the
		-- plane orthogonal to the camera's lookVector. Each point is then raycast to, to determine if it is within
		-- the free space surrounding the player (not inside anything). Two iterations are done to adjust points that
		-- are inside parts, to try to move them to valid locations that are still on their camera ray, so that the
		-- circle remains circular from the camera's perspective, but does not cast rays into walls or parts that are
		-- behind, below or beside the character and not really obstructing view of the character. This minimizes
		-- the undesirable situation where the character walks up to an exterior wall and it is made invisible even
		-- though it is behind the character.
		for i = 1, SMART_CIRCLE_CASTS do
			local angle = SMART_CIRCLE_INCREMENT * i - 0.5 * math.pi
			local offset = radius * Vector3.new(math.cos(angle), math.sin(angle), 0)
			local circlePoint = torsoPoint + cameraOrientation * offset

			-- Vector from camera to point on the circle being tested
			local vp = circlePoint - self.camera.CFrame.p

			local ray = Ray.new(torsoPoint, circlePoint - torsoPoint)
			local hit, hp, hitNormal = game.Workspace:FindPartOnRayWithIgnoreList(ray, {self.char}, false, false )
			local castPoint = circlePoint

			if hit then
				local hprime = hp + 0.1 * hitNormal.unit -- Slightly offset hit point from the hit surface
				local v0 = hprime - torsoPoint -- Vector from torso to offset hit point

				local perp = (v0:Cross(vp)).unit

				-- Vector from the offset hit point, along the hit surface
				local v1 = (perp:Cross(hitNormal)).unit

				-- Vector from camera to offset hit
				local vprime = (hprime - self.camera.CFrame.p).unit

				-- This dot product checks to see if the vector along the hit surface would hit the correct
				-- side of the invisicam cone, or if it would cross the camera look vector and hit the wrong side
				if ( v0.unit:Dot(-v1) < v0.unit:Dot(vprime)) then
					castPoint = RayIntersection(hprime, v1, circlePoint, vp)

					if castPoint.Magnitude > 0 then
						local ray = Ray.new(hprime, castPoint - hprime)
						local hit, hitPoint, hitNormal = game.Workspace:FindPartOnRayWithIgnoreList(ray, {self.char}, false, false )

						if hit then
							local hprime2 = hitPoint + 0.1 * hitNormal.unit
							castPoint = hprime2
						end
					else
						castPoint = hprime
					end
				else
					castPoint = hprime
				end

				local ray = Ray.new(torsoPoint, (castPoint - torsoPoint))
				local hit, hitPoint, hitNormal = game.Workspace:FindPartOnRayWithIgnoreList(ray, {self.char}, false, false )

				if hit then
					local castPoint2 = hitPoint - 0.1 * (castPoint - torsoPoint).unit
					castPoint = castPoint2
				end
			end

			castPoints[#castPoints + 1] = castPoint
		end
	end

	function Invisicam:CheckTorsoReference()
		if self.char then
			self.torsoPart = self.char:FindFirstChild("Torso")
			if not self.torsoPart then
				self.torsoPart = self.char:FindFirstChild("UpperTorso")
				if not self.torsoPart then
					self.torsoPart = self.char:FindFirstChild("HumanoidRootPart")
				end
			end

			self.headPart = self.char:FindFirstChild("Head")
		end
	end

	function Invisicam:CharacterAdded(char, player)
		-- We only want the LocalPlayer's character
		if player~=PlayersService.LocalPlayer then return end

		if self.childAddedConn then
			self.childAddedConn:Disconnect()
			self.childAddedConn = nil
		end
		if self.childRemovedConn then
			self.childRemovedConn:Disconnect()
			self.childRemovedConn = nil
		end

		self.char = char

		self.trackedLimbs = {}
		local function childAdded(child)
			if child:IsA("BasePart") then
				if LIMB_TRACKING_SET[child.Name] then
					self.trackedLimbs[child] = true
				end

				if child.Name == "Torso" or child.Name == "UpperTorso" then
					self.torsoPart = child
				end

				if child.Name == "Head" then
					self.headPart = child
				end
			end
		end

		local function childRemoved(child)
			self.trackedLimbs[child] = nil

			-- If removed/replaced part is 'Torso' or 'UpperTorso' double check that we still have a TorsoPart to use
			self:CheckTorsoReference()
		end

		self.childAddedConn = char.ChildAdded:Connect(childAdded)
		self.childRemovedConn = char.ChildRemoved:Connect(childRemoved)
		for _, child in pairs(self.char:GetChildren()) do
			childAdded(child)
		end
	end

	function Invisicam:SetMode(newMode)
		AssertTypes(newMode, 'number')
		for _, modeNum in pairs(MODE) do
			if modeNum == newMode then
				self.mode = newMode
				self.behaviorFunction = self.behaviors[self.mode]
				return
			end
		end
		error("Invalid mode number")
	end

	function Invisicam:GetObscuredParts()
		return self.savedHits
	end

	-- Want to turn off Invisicam? Be sure to call this after.
	function Invisicam:Cleanup()
		for hit, originalFade in pairs(self.savedHits) do
			hit.LocalTransparencyModifier = originalFade
		end
	end

	function Invisicam:Update(dt, desiredCameraCFrame, desiredCameraFocus)
		-- Bail if there is no Character
		if not self.enabled or not self.char then
			return desiredCameraCFrame, desiredCameraFocus
		end

		self.camera = game.Workspace.CurrentCamera

		-- TODO: Move this to a GetHumanoidRootPart helper, probably combine with CheckTorsoReference
		-- Make sure we still have a HumanoidRootPart
		if not self.humanoidRootPart then
			local humanoid = self.char:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.RootPart then
				self.humanoidRootPart = humanoid.RootPart
			else
				-- Not set up with Humanoid? Try and see if there's one in the Character at all:
				self.humanoidRootPart = self.char:FindFirstChild("HumanoidRootPart")
				if not self.humanoidRootPart then
					-- Bail out, since we're relying on HumanoidRootPart existing
					return desiredCameraCFrame, desiredCameraFocus
				end
			end

			-- TODO: Replace this with something more sensible
			local ancestryChangedConn
			ancestryChangedConn = self.humanoidRootPart.AncestryChanged:Connect(function(child, parent)
				if child == self.humanoidRootPart and not parent then 
					self.humanoidRootPart = nil
					if ancestryChangedConn and ancestryChangedConn.Connected then
						ancestryChangedConn:Disconnect()
						ancestryChangedConn = nil
					end
				end
			end)
		end

		if not self.torsoPart then
			self:CheckTorsoReference()
			if not self.torsoPart then
				-- Bail out, since we're relying on Torso existing, should never happen since we fall back to using HumanoidRootPart as torso
				return desiredCameraCFrame, desiredCameraFocus
			end
		end

		-- Make a list of world points to raycast to
		local castPoints = {}
		self.behaviorFunction(self, castPoints)

		-- Cast to get a list of objects between the camera and the cast points
		local currentHits = {}
		local ignoreList = {self.char}
		local function add(hit)
			currentHits[hit] = true
			if not self.savedHits[hit] then
				self.savedHits[hit] = hit.LocalTransparencyModifier
			end
		end

		local hitParts
		local hitPartCount = 0

		-- Hash table to treat head-ray-hit parts differently than the rest of the hit parts hit by other rays
		-- head/torso ray hit parts will be more transparent than peripheral parts when USE_STACKING_TRANSPARENCY is enabled
		local headTorsoRayHitParts = {}

		local perPartTransparencyHeadTorsoHits = TARGET_TRANSPARENCY
		local perPartTransparencyOtherHits = TARGET_TRANSPARENCY

		if USE_STACKING_TRANSPARENCY then

			-- This first call uses head and torso rays to find out how many parts are stacked up
			-- for the purpose of calculating required per-part transparency
			local headPoint = self.headPart and self.headPart.CFrame.p or castPoints[1]
			local torsoPoint = self.torsoPart and self.torsoPart.CFrame.p or castPoints[2]
			hitParts = self.camera:GetPartsObscuringTarget({headPoint, torsoPoint}, ignoreList)

			-- Count how many things the sample rays passed through, including decals. This should only
			-- count decals facing the camera, but GetPartsObscuringTarget does not return surface normals,
			-- so my compromise for now is to just let any decal increase the part count by 1. Only one
			-- decal per part will be considered.
			for i = 1, #hitParts do
				local hitPart = hitParts[i]
				hitPartCount = hitPartCount + 1 -- count the part itself
				headTorsoRayHitParts[hitPart] = true
				for _, child in pairs(hitPart:GetChildren()) do
					if child:IsA('Decal') or child:IsA('Texture') then
						hitPartCount = hitPartCount + 1 -- count first decal hit, then break
						break
					end
				end
			end

			if (hitPartCount > 0) then
				perPartTransparencyHeadTorsoHits = math.pow( ((0.5 * TARGET_TRANSPARENCY) + (0.5 * TARGET_TRANSPARENCY / hitPartCount)), 1 / hitPartCount )
				perPartTransparencyOtherHits = math.pow( ((0.5 * TARGET_TRANSPARENCY_PERIPHERAL) + (0.5 * TARGET_TRANSPARENCY_PERIPHERAL / hitPartCount)), 1 / hitPartCount )
			end
		end

		-- Now get all the parts hit by all the rays
		hitParts = self.camera:GetPartsObscuringTarget(castPoints, ignoreList)

		local partTargetTransparency = {}

		-- Include decals and textures
		for i = 1, #hitParts do
			local hitPart = hitParts[i]

			partTargetTransparency[hitPart] =headTorsoRayHitParts[hitPart] and perPartTransparencyHeadTorsoHits or perPartTransparencyOtherHits

			-- If the part is not already as transparent or more transparent than what invisicam requires, add it to the list of
			-- parts to be modified by invisicam
			if hitPart.Transparency < partTargetTransparency[hitPart] then
				add(hitPart)
			end

			-- Check all decals and textures on the part
			for _, child in pairs(hitPart:GetChildren()) do
				if child:IsA('Decal') or child:IsA('Texture') then
					if (child.Transparency < partTargetTransparency[hitPart]) then
						partTargetTransparency[child] = partTargetTransparency[hitPart]
						add(child)
					end
				end
			end
		end

		-- Invisibilize objects that are in the way, restore those that aren't anymore
		for hitPart, originalLTM in pairs(self.savedHits) do
			if currentHits[hitPart] then
				-- LocalTransparencyModifier gets whatever value is required to print the part's total transparency to equal perPartTransparency
				hitPart.LocalTransparencyModifier = (hitPart.Transparency < 1) and ((partTargetTransparency[hitPart] - hitPart.Transparency) / (1.0 - hitPart.Transparency)) or 0
			else -- Restore original pre-invisicam value of LTM
				hitPart.LocalTransparencyModifier = originalLTM
				self.savedHits[hitPart] = nil
			end
		end

		-- Invisicam does not change the camera values
		return desiredCameraCFrame, desiredCameraFocus
	end

	return Invisicam
end

function _LegacyCamera()

	local ZERO_VECTOR2 = Vector2.new(0,0)

	local Util = _CameraUtils()

	--[[ Services ]]--
	local PlayersService = game:GetService('Players')

	--[[ The Module ]]--
	local BaseCamera = _BaseCamera()
	local LegacyCamera = setmetatable({}, BaseCamera)
	LegacyCamera.__index = LegacyCamera

	function LegacyCamera.new()
		local self = setmetatable(BaseCamera.new(), LegacyCamera)

		self.cameraType = Enum.CameraType.Fixed
		self.lastUpdate = tick()
		self.lastDistanceToSubject = nil

		return self
	end

	function LegacyCamera:GetModuleName()
		return "LegacyCamera"
	end

	--[[ Functions overridden from BaseCamera ]]--
	function LegacyCamera:SetCameraToSubjectDistance(desiredSubjectDistance)
		return BaseCamera.SetCameraToSubjectDistance(self,desiredSubjectDistance)
	end

	function LegacyCamera:Update(dt)

		-- Cannot update until cameraType has been set
		if not self.cameraType then return end

		local now = tick()
		local timeDelta = (now - self.lastUpdate)
		local camera = 	workspace.CurrentCamera
		local newCameraCFrame = camera.CFrame
		local newCameraFocus = camera.Focus
		local player = PlayersService.LocalPlayer

		if self.lastUpdate == nil or timeDelta > 1 then
			self.lastDistanceToSubject = nil
		end
		local subjectPosition = self:GetSubjectPosition()

		if self.cameraType == Enum.CameraType.Fixed then
			if self.lastUpdate then
				-- Cap out the delta to 0.1 so we don't get some crazy things when we re-resume from
				local delta = math.min(0.1, now - self.lastUpdate)
				local gamepadRotation = self:UpdateGamepad()
				self.rotateInput = self.rotateInput + (gamepadRotation * delta)
			end

			if subjectPosition and player and camera then
				local distanceToSubject = self:GetCameraToSubjectDistance()
				local newLookVector = self:CalculateNewLookVector()
				self.rotateInput = ZERO_VECTOR2

				newCameraFocus = camera.Focus -- Fixed camera does not change focus
				newCameraCFrame = CFrame.new(camera.CFrame.p, camera.CFrame.p + (distanceToSubject * newLookVector))
			end
		elseif self.cameraType == Enum.CameraType.Attach then
			if subjectPosition and camera then
				local distanceToSubject = self:GetCameraToSubjectDistance()
				local humanoid = self:GetHumanoid()
				if self.lastUpdate and humanoid and humanoid.RootPart then

					-- Cap out the delta to 0.1 so we don't get some crazy things when we re-resume from
					local delta = math.min(0.1, now - self.lastUpdate)
					local gamepadRotation = self:UpdateGamepad()
					self.rotateInput = self.rotateInput + (gamepadRotation * delta)

					local forwardVector = humanoid.RootPart.CFrame.lookVector

					local y = Util.GetAngleBetweenXZVectors(forwardVector, self:GetCameraLookVector())
					if Util.IsFinite(y) then
						-- Preserve vertical rotation from user input
						self.rotateInput = Vector2.new(y, self.rotateInput.Y)
					end
				end

				local newLookVector = self:CalculateNewLookVector()
				self.rotateInput = ZERO_VECTOR2

				newCameraFocus = CFrame.new(subjectPosition)
				newCameraCFrame = CFrame.new(subjectPosition - (distanceToSubject * newLookVector), subjectPosition)
			end
		elseif self.cameraType == Enum.CameraType.Watch then
			if subjectPosition and player and camera then
				local cameraLook = nil

				local humanoid = self:GetHumanoid()
				if humanoid and humanoid.RootPart then
					local diffVector = subjectPosition - camera.CFrame.p
					cameraLook = diffVector.unit

					if self.lastDistanceToSubject and self.lastDistanceToSubject == self:GetCameraToSubjectDistance() then
						-- Don't clobber the zoom if they zoomed the camera
						local newDistanceToSubject = diffVector.magnitude
						self:SetCameraToSubjectDistance(newDistanceToSubject)
					end
				end

				local distanceToSubject = self:GetCameraToSubjectDistance()
				local newLookVector = self:CalculateNewLookVector(cameraLook)
				self.rotateInput = ZERO_VECTOR2

				newCameraFocus = CFrame.new(subjectPosition)
				newCameraCFrame = CFrame.new(subjectPosition - (distanceToSubject * newLookVector), subjectPosition)

				self.lastDistanceToSubject = distanceToSubject
			end
		else
			-- Unsupported type, return current values unchanged
			return camera.CFrame, camera.Focus
		end

		self.lastUpdate = now
		return newCameraCFrame, newCameraFocus
	end

	return LegacyCamera
end

function _OrbitalCamera()

	-- Local private variables and constants
	local UNIT_Z = Vector3.new(0,0,1)
	local X1_Y0_Z1 = Vector3.new(1,0,1)	--Note: not a unit vector, used for projecting onto XZ plane
	local ZERO_VECTOR3 = Vector3.new(0,0,0)
	local ZERO_VECTOR2 = Vector2.new(0,0)
	local TAU = 2 * math.pi

	--[[ Gamepad Support ]]--
	local THUMBSTICK_DEADZONE = 0.2

	-- Do not edit these values, they are not the developer-set limits, they are limits
	-- to the values the camera system equations can correctly handle
	local MIN_ALLOWED_ELEVATION_DEG = -80
	local MAX_ALLOWED_ELEVATION_DEG = 80

	local externalProperties = {}
	externalProperties["InitialDistance"]  = 25
	externalProperties["MinDistance"]      = 10
	externalProperties["MaxDistance"]      = 100
	externalProperties["InitialElevation"] = 35
	externalProperties["MinElevation"]     = 35
	externalProperties["MaxElevation"]     = 35
	externalProperties["ReferenceAzimuth"] = -45	-- Angle around the Y axis where the camera starts. -45 offsets the camera in the -X and +Z directions equally
	externalProperties["CWAzimuthTravel"]  = 90	-- How many degrees the camera is allowed to rotate from the reference position, CW as seen from above
	externalProperties["CCWAzimuthTravel"] = 90	-- How many degrees the camera is allowed to rotate from the reference position, CCW as seen from above
	externalProperties["UseAzimuthLimits"] = false -- Full rotation around Y axis available by default

	local Util = _CameraUtils()

	--[[ Services ]]--
	local PlayersService = game:GetService('Players')
	local VRService = game:GetService("VRService")

	--[[ The Module ]]--
	local BaseCamera = _BaseCamera()
	local OrbitalCamera = setmetatable({}, BaseCamera)
	OrbitalCamera.__index = OrbitalCamera


	function OrbitalCamera.new()
		local self = setmetatable(BaseCamera.new(), OrbitalCamera)

		self.lastUpdate = tick()

		-- OrbitalCamera-specific members
		self.changedSignalConnections = {}
		self.refAzimuthRad = nil
		self.curAzimuthRad = nil
		self.minAzimuthAbsoluteRad = nil
		self.maxAzimuthAbsoluteRad = nil
		self.useAzimuthLimits = nil
		self.curElevationRad = nil
		self.minElevationRad = nil
		self.maxElevationRad = nil
		self.curDistance = nil
		self.minDistance = nil
		self.maxDistance = nil

		-- Gamepad
		self.r3ButtonDown = false
		self.l3ButtonDown = false
		self.gamepadDollySpeedMultiplier = 1

		self.lastUserPanCamera = tick()

		self.externalProperties = {}
		self.externalProperties["InitialDistance"] 	= 25
		self.externalProperties["MinDistance"] 		= 10
		self.externalProperties["MaxDistance"] 		= 100
		self.externalProperties["InitialElevation"] 	= 35
		self.externalProperties["MinElevation"] 		= 35
		self.externalProperties["MaxElevation"] 		= 35
		self.externalProperties["ReferenceAzimuth"] 	= -45	-- Angle around the Y axis where the camera starts. -45 offsets the camera in the -X and +Z directions equally
		self.externalProperties["CWAzimuthTravel"] 	= 90	-- How many degrees the camera is allowed to rotate from the reference position, CW as seen from above
		self.externalProperties["CCWAzimuthTravel"] 	= 90	-- How many degrees the camera is allowed to rotate from the reference position, CCW as seen from above
		self.externalProperties["UseAzimuthLimits"] 	= false -- Full rotation around Y axis available by default
		self:LoadNumberValueParameters()

		return self
	end

	function OrbitalCamera:LoadOrCreateNumberValueParameter(name, valueType, updateFunction)
		local valueObj = script:FindFirstChild(name)

		if valueObj and valueObj:isA(valueType) then
			-- Value object exists and is the correct type, use its value
			self.externalProperties[name] = valueObj.Value
		elseif self.externalProperties[name] ~= nil then
			-- Create missing (or replace incorrectly-typed) valueObject with default value
			valueObj = Instance.new(valueType)
			valueObj.Name = name
			valueObj.Parent = script
			valueObj.Value = self.externalProperties[name]
		else
			-- print("externalProperties table has no entry for ",name)
			return
		end

		if updateFunction then
			if self.changedSignalConnections[name] then
				self.changedSignalConnections[name]:Disconnect()
			end
			self.changedSignalConnections[name] = valueObj.Changed:Connect(function(newValue)
				self.externalProperties[name] = newValue
				updateFunction(self)
			end)
		end
	end

	function OrbitalCamera:SetAndBoundsCheckAzimuthValues()
		self.minAzimuthAbsoluteRad = math.rad(self.externalProperties["ReferenceAzimuth"]) - math.abs(math.rad(self.externalProperties["CWAzimuthTravel"]))
		self.maxAzimuthAbsoluteRad = math.rad(self.externalProperties["ReferenceAzimuth"]) + math.abs(math.rad(self.externalProperties["CCWAzimuthTravel"]))
		self.useAzimuthLimits = self.externalProperties["UseAzimuthLimits"]
		if self.useAzimuthLimits then
			self.curAzimuthRad = math.max(self.curAzimuthRad, self.minAzimuthAbsoluteRad)
			self.curAzimuthRad = math.min(self.curAzimuthRad, self.maxAzimuthAbsoluteRad)
		end
	end

	function OrbitalCamera:SetAndBoundsCheckElevationValues()
		-- These degree values are the direct user input values. It is deliberate that they are
		-- ranged checked only against the extremes, and not against each other. Any time one
		-- is changed, both of the internal values in radians are recalculated. This allows for
		-- A developer to change the values in any order and for the end results to be that the
		-- internal values adjust to match intent as best as possible.
		local minElevationDeg = math.max(self.externalProperties["MinElevation"], MIN_ALLOWED_ELEVATION_DEG)
		local maxElevationDeg = math.min(self.externalProperties["MaxElevation"], MAX_ALLOWED_ELEVATION_DEG)

		-- Set internal values in radians
		self.minElevationRad = math.rad(math.min(minElevationDeg, maxElevationDeg))
		self.maxElevationRad = math.rad(math.max(minElevationDeg, maxElevationDeg))
		self.curElevationRad = math.max(self.curElevationRad, self.minElevationRad)
		self.curElevationRad = math.min(self.curElevationRad, self.maxElevationRad)
	end

	function OrbitalCamera:SetAndBoundsCheckDistanceValues()
		self.minDistance = self.externalProperties["MinDistance"]
		self.maxDistance = self.externalProperties["MaxDistance"]
		self.curDistance = math.max(self.curDistance, self.minDistance)
		self.curDistance = math.min(self.curDistance, self.maxDistance)
	end

	-- This loads from, or lazily creates, NumberValue objects for exposed parameters
	function OrbitalCamera:LoadNumberValueParameters()
		-- These initial values do not require change listeners since they are read only once
		self:LoadOrCreateNumberValueParameter("InitialElevation", "NumberValue", nil)
		self:LoadOrCreateNumberValueParameter("InitialDistance", "NumberValue", nil)

		-- Note: ReferenceAzimuth is also used as an initial value, but needs a change listener because it is used in the calculation of the limits
		self:LoadOrCreateNumberValueParameter("ReferenceAzimuth", "NumberValue", self.SetAndBoundsCheckAzimuthValue)
		self:LoadOrCreateNumberValueParameter("CWAzimuthTravel", "NumberValue", self.SetAndBoundsCheckAzimuthValues)
		self:LoadOrCreateNumberValueParameter("CCWAzimuthTravel", "NumberValue", self.SetAndBoundsCheckAzimuthValues)
		self:LoadOrCreateNumberValueParameter("MinElevation", "NumberValue", self.SetAndBoundsCheckElevationValues)
		self:LoadOrCreateNumberValueParameter("MaxElevation", "NumberValue", self.SetAndBoundsCheckElevationValues)
		self:LoadOrCreateNumberValueParameter("MinDistance", "NumberValue", self.SetAndBoundsCheckDistanceValues)
		self:LoadOrCreateNumberValueParameter("MaxDistance", "NumberValue", self.SetAndBoundsCheckDistanceValues)
		self:LoadOrCreateNumberValueParameter("UseAzimuthLimits", "BoolValue", self.SetAndBoundsCheckAzimuthValues)

		-- Internal values set (in radians, from degrees), plus sanitization
		self.curAzimuthRad = math.rad(self.externalProperties["ReferenceAzimuth"])
		self.curElevationRad = math.rad(self.externalProperties["InitialElevation"])
		self.curDistance = self.externalProperties["InitialDistance"]

		self:SetAndBoundsCheckAzimuthValues()
		self:SetAndBoundsCheckElevationValues()
		self:SetAndBoundsCheckDistanceValues()
	end

	function OrbitalCamera:GetModuleName()
		return "OrbitalCamera"
	end

	function OrbitalCamera:SetInitialOrientation(humanoid)
		if not humanoid or not humanoid.RootPart then
			warn("OrbitalCamera could not set initial orientation due to missing humanoid")
			return
		end
		local newDesiredLook = (humanoid.RootPart.CFrame.lookVector - Vector3.new(0,0.23,0)).unit
		local horizontalShift = Util.GetAngleBetweenXZVectors(newDesiredLook, self:GetCameraLookVector())
		local vertShift = math.asin(self:GetCameraLookVector().y) - math.asin(newDesiredLook.y)
		if not Util.IsFinite(horizontalShift) then
			horizontalShift = 0
		end
		if not Util.IsFinite(vertShift) then
			vertShift = 0
		end
		self.rotateInput = Vector2.new(horizontalShift, vertShift)
	end

	--[[ Functions of BaseCamera that are overridden by OrbitalCamera ]]--
	function OrbitalCamera:GetCameraToSubjectDistance()
		return self.curDistance
	end

	function OrbitalCamera:SetCameraToSubjectDistance(desiredSubjectDistance)
		-- print("OrbitalCamera SetCameraToSubjectDistance ",desiredSubjectDistance)
		local player = PlayersService.LocalPlayer
		if player then
			self.currentSubjectDistance = math.clamp(desiredSubjectDistance, self.minDistance, self.maxDistance)

			-- OrbitalCamera is not allowed to go into the first-person range
			self.currentSubjectDistance = math.max(self.currentSubjectDistance, self.FIRST_PERSON_DISTANCE_THRESHOLD)
		end
		self.inFirstPerson = false
		self:UpdateMouseBehavior()
		return self.currentSubjectDistance
	end

	function OrbitalCamera:CalculateNewLookVector(suppliedLookVector, xyRotateVector)
		local currLookVector = suppliedLookVector or self:GetCameraLookVector()
		local currPitchAngle = math.asin(currLookVector.y)
		local yTheta = math.clamp(xyRotateVector.y, currPitchAngle - math.rad(MAX_ALLOWED_ELEVATION_DEG), currPitchAngle - math.rad(MIN_ALLOWED_ELEVATION_DEG))
		local constrainedRotateInput = Vector2.new(xyRotateVector.x, yTheta)
		local startCFrame = CFrame.new(ZERO_VECTOR3, currLookVector)
		local newLookVector = (CFrame.Angles(0, -constrainedRotateInput.x, 0) * startCFrame * CFrame.Angles(-constrainedRotateInput.y,0,0)).lookVector
		return newLookVector
	end

	function OrbitalCamera:GetGamepadPan(name, state, input)
		if input.UserInputType == self.activeGamepad and input.KeyCode == Enum.KeyCode.Thumbstick2 then
			if self.r3ButtonDown or self.l3ButtonDown then
				-- R3 or L3 Thumbstick is depressed, right stick controls dolly in/out
				if (input.Position.Y > THUMBSTICK_DEADZONE) then
					self.gamepadDollySpeedMultiplier = 0.96
				elseif (input.Position.Y < -THUMBSTICK_DEADZONE) then
					self.gamepadDollySpeedMultiplier = 1.04
				else
					self.gamepadDollySpeedMultiplier = 1.00
				end
			else
				if state == Enum.UserInputState.Cancel then
					self.gamepadPanningCamera = ZERO_VECTOR2
					return
				end

				local inputVector = Vector2.new(input.Position.X, -input.Position.Y)
				if inputVector.magnitude > THUMBSTICK_DEADZONE then
					self.gamepadPanningCamera = Vector2.new(input.Position.X, -input.Position.Y)
				else
					self.gamepadPanningCamera = ZERO_VECTOR2
				end
			end
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end

	function OrbitalCamera:DoGamepadZoom(name, state, input)
		if input.UserInputType == self.activeGamepad and (input.KeyCode == Enum.KeyCode.ButtonR3 or input.KeyCode == Enum.KeyCode.ButtonL3) then
			if (state == Enum.UserInputState.Begin) then
				self.r3ButtonDown = input.KeyCode == Enum.KeyCode.ButtonR3
				self.l3ButtonDown = input.KeyCode == Enum.KeyCode.ButtonL3
			elseif (state == Enum.UserInputState.End) then
				if (input.KeyCode == Enum.KeyCode.ButtonR3) then
					self.r3ButtonDown = false
				elseif (input.KeyCode == Enum.KeyCode.ButtonL3) then
					self.l3ButtonDown = false
				end
				if (not self.r3ButtonDown) and (not self.l3ButtonDown) then
					self.gamepadDollySpeedMultiplier = 1.00
				end
			end
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end

	function OrbitalCamera:BindGamepadInputActions()
		self:BindAction("OrbitalCamGamepadPan", function(name, state, input) return self:GetGamepadPan(name, state, input) end,
		false, Enum.KeyCode.Thumbstick2)
		self:BindAction("OrbitalCamGamepadZoom", function(name, state, input) return self:DoGamepadZoom(name, state, input) end,
		false, Enum.KeyCode.ButtonR3, Enum.KeyCode.ButtonL3)
	end


	-- [[ Update ]]--
	function OrbitalCamera:Update(dt)
		local now = tick()
		local timeDelta = (now - self.lastUpdate)
		local userPanningTheCamera = (self.UserPanningTheCamera == true)
		local camera = 	workspace.CurrentCamera
		local newCameraCFrame = camera.CFrame
		local newCameraFocus = camera.Focus
		local player = PlayersService.LocalPlayer
		local cameraSubject = camera and camera.CameraSubject
		local isInVehicle = cameraSubject and cameraSubject:IsA('VehicleSeat')
		local isOnASkateboard = cameraSubject and cameraSubject:IsA('SkateboardPlatform')

		if self.lastUpdate == nil or timeDelta > 1 then
			self.lastCameraTransform = nil
		end

		if self.lastUpdate then
			local gamepadRotation = self:UpdateGamepad()

			if self:ShouldUseVRRotation() then
				self.RotateInput = self.RotateInput + self:GetVRRotationInput()
			else
				-- Cap out the delta to 0.1 so we don't get some crazy things when we re-resume from
				local delta = math.min(0.1, timeDelta)

				if gamepadRotation ~= ZERO_VECTOR2 then
					userPanningTheCamera = true
					self.rotateInput = self.rotateInput + (gamepadRotation * delta)
				end

				local angle = 0
				if not (isInVehicle or isOnASkateboard) then
					angle = angle + (self.TurningLeft and -120 or 0)
					angle = angle + (self.TurningRight and 120 or 0)
				end

				if angle ~= 0 then
					self.rotateInput = self.rotateInput +  Vector2.new(math.rad(angle * delta), 0)
					userPanningTheCamera = true
				end
			end
		end

		-- Reset tween speed if user is panning
		if userPanningTheCamera then
			self.lastUserPanCamera = tick()
		end

		local subjectPosition = self:GetSubjectPosition()

		if subjectPosition and player and camera then

			-- Process any dollying being done by gamepad
			-- TODO: Move this
			if self.gamepadDollySpeedMultiplier ~= 1 then
				self:SetCameraToSubjectDistance(self.currentSubjectDistance * self.gamepadDollySpeedMultiplier)
			end

			local VREnabled = VRService.VREnabled
			newCameraFocus = VREnabled and self:GetVRFocus(subjectPosition, timeDelta) or CFrame.new(subjectPosition)

			local cameraFocusP = newCameraFocus.p
			if VREnabled and not self:IsInFirstPerson() then
				local cameraHeight = self:GetCameraHeight()
				local vecToSubject = (subjectPosition - camera.CFrame.p)
				local distToSubject = vecToSubject.magnitude

				-- Only move the camera if it exceeded a maximum distance to the subject in VR
				if distToSubject > self.currentSubjectDistance or self.rotateInput.x ~= 0 then
					local desiredDist = math.min(distToSubject, self.currentSubjectDistance)

					-- Note that CalculateNewLookVector is overridden from BaseCamera
					vecToSubject = self:CalculateNewLookVector(vecToSubject.unit * X1_Y0_Z1, Vector2.new(self.rotateInput.x, 0)) * desiredDist

					local newPos = cameraFocusP - vecToSubject
					local desiredLookDir = camera.CFrame.lookVector
					if self.rotateInput.x ~= 0 then
						desiredLookDir = vecToSubject
					end
					local lookAt = Vector3.new(newPos.x + desiredLookDir.x, newPos.y, newPos.z + desiredLookDir.z)
					self.RotateInput = ZERO_VECTOR2

					newCameraCFrame = CFrame.new(newPos, lookAt) + Vector3.new(0, cameraHeight, 0)
				end
			else
				-- self.RotateInput is a Vector2 of mouse movement deltas since last update
				self.curAzimuthRad = self.curAzimuthRad - self.rotateInput.x

				if self.useAzimuthLimits then
					self.curAzimuthRad = math.clamp(self.curAzimuthRad, self.minAzimuthAbsoluteRad, self.maxAzimuthAbsoluteRad)
				else
					self.curAzimuthRad = (self.curAzimuthRad ~= 0) and (math.sign(self.curAzimuthRad) * (math.abs(self.curAzimuthRad) % TAU)) or 0
				end

				self.curElevationRad = math.clamp(self.curElevationRad + self.rotateInput.y, self.minElevationRad, self.maxElevationRad)

				local cameraPosVector = self.currentSubjectDistance * ( CFrame.fromEulerAnglesYXZ( -self.curElevationRad, self.curAzimuthRad, 0 ) * UNIT_Z )
				local camPos = subjectPosition + cameraPosVector

				newCameraCFrame = CFrame.new(camPos, subjectPosition)

				self.rotateInput = ZERO_VECTOR2
			end

			self.lastCameraTransform = newCameraCFrame
			self.lastCameraFocus = newCameraFocus
			if (isInVehicle or isOnASkateboard) and cameraSubject:IsA('BasePart') then
				self.lastSubjectCFrame = cameraSubject.CFrame
			else
				self.lastSubjectCFrame = nil
			end
		end

		self.lastUpdate = now
		return newCameraCFrame, newCameraFocus
	end

	return OrbitalCamera
end

function _ClassicCamera()

	-- Local private variables and constants
	local ZERO_VECTOR2 = Vector2.new(0,0)

	local tweenAcceleration = math.rad(220)		--Radians/Second^2
	local tweenSpeed = math.rad(0)				--Radians/Second
	local tweenMaxSpeed = math.rad(250)			--Radians/Second
	local TIME_BEFORE_AUTO_ROTATE = 2.0 		--Seconds, used when auto-aligning camera with vehicles

	local INITIAL_CAMERA_ANGLE = CFrame.fromOrientation(math.rad(-15), 0, 0)

	local FFlagUserCameraToggle do
		local success, result = pcall(function()
			return UserSettings():IsUserFeatureEnabled("UserCameraToggle")
		end)
		FFlagUserCameraToggle = success and result
	end

	--[[ Services ]]--
	local PlayersService = game:GetService('Players')
	local VRService = game:GetService("VRService")

	local CameraInput = _CameraInput()
	local Util = _CameraUtils()

	--[[ The Module ]]--
	local BaseCamera = _BaseCamera()
	local ClassicCamera = setmetatable({}, BaseCamera)
	ClassicCamera.__index = ClassicCamera

	function ClassicCamera.new()
		local self = setmetatable(BaseCamera.new(), ClassicCamera)

		self.isFollowCamera = false
		self.isCameraToggle = false
		self.lastUpdate = tick()
		self.cameraToggleSpring = Util.Spring.new(5, 0)

		return self
	end

	function ClassicCamera:GetCameraToggleOffset(dt)
		assert(FFlagUserCameraToggle)

		if self.isCameraToggle then
			local zoom = self.currentSubjectDistance

			if CameraInput.getTogglePan() then
				self.cameraToggleSpring.goal = math.clamp(Util.map(zoom, 0.5, self.FIRST_PERSON_DISTANCE_THRESHOLD, 0, 1), 0, 1)
			else
				self.cameraToggleSpring.goal = 0
			end

			local distanceOffset = math.clamp(Util.map(zoom, 0.5, 64, 0, 1), 0, 1) + 1
			return Vector3.new(0, self.cameraToggleSpring:step(dt)*distanceOffset, 0)
		end

		return Vector3.new()
	end

	-- Movement mode standardized to Enum.ComputerCameraMovementMode values
	function ClassicCamera:SetCameraMovementMode(cameraMovementMode)
		BaseCamera.SetCameraMovementMode(self, cameraMovementMode)

		self.isFollowCamera = cameraMovementMode == Enum.ComputerCameraMovementMode.Follow
		self.isCameraToggle = cameraMovementMode == Enum.ComputerCameraMovementMode.CameraToggle
	end

	function ClassicCamera:Update()
		local now = tick()
		local timeDelta = now - self.lastUpdate

		local camera = workspace.CurrentCamera
		local newCameraCFrame = camera.CFrame
		local newCameraFocus = camera.Focus

		local overrideCameraLookVector = nil
		if self.resetCameraAngle then
			local rootPart = self:GetHumanoidRootPart()
			if rootPart then
				overrideCameraLookVector = (rootPart.CFrame * INITIAL_CAMERA_ANGLE).lookVector
			else
				overrideCameraLookVector = INITIAL_CAMERA_ANGLE.lookVector
			end
			self.resetCameraAngle = false
		end

		local player = PlayersService.LocalPlayer
		local humanoid = self:GetHumanoid()
		local cameraSubject = camera.CameraSubject
		local isInVehicle = cameraSubject and cameraSubject:IsA('VehicleSeat')
		local isOnASkateboard = cameraSubject and cameraSubject:IsA('SkateboardPlatform')
		local isClimbing = humanoid and humanoid:GetState() == Enum.HumanoidStateType.Climbing

		if self.lastUpdate == nil or timeDelta > 1 then
			self.lastCameraTransform = nil
		end

		if self.lastUpdate then
			local gamepadRotation = self:UpdateGamepad()

			if self:ShouldUseVRRotation() then
				self.rotateInput = self.rotateInput + self:GetVRRotationInput()
			else
				-- Cap out the delta to 0.1 so we don't get some crazy things when we re-resume from
				local delta = math.min(0.1, timeDelta)

				if gamepadRotation ~= ZERO_VECTOR2 then
					self.rotateInput = self.rotateInput + (gamepadRotation * delta)
				end

				local angle = 0
				if not (isInVehicle or isOnASkateboard) then
					angle = angle + (self.turningLeft and -120 or 0)
					angle = angle + (self.turningRight and 120 or 0)
				end

				if angle ~= 0 then
					self.rotateInput = self.rotateInput +  Vector2.new(math.rad(angle * delta), 0)
				end
			end
		end

		local cameraHeight = self:GetCameraHeight()

		-- Reset tween speed if user is panning
		if self.userPanningTheCamera then
			tweenSpeed = 0
			self.lastUserPanCamera = tick()
		end

		local userRecentlyPannedCamera = now - self.lastUserPanCamera < TIME_BEFORE_AUTO_ROTATE
		local subjectPosition = self:GetSubjectPosition()

		if subjectPosition and player and camera then
			local zoom = self:GetCameraToSubjectDistance()
			if zoom < 0.5 then
				zoom = 0.5
			end

			if self:GetIsMouseLocked() and not self:IsInFirstPerson() then
				-- We need to use the right vector of the camera after rotation, not before
				local newLookCFrame = self:CalculateNewLookCFrame(overrideCameraLookVector)

				local offset = self:GetMouseLockOffset()
				local cameraRelativeOffset = offset.X * newLookCFrame.rightVector + offset.Y * newLookCFrame.upVector + offset.Z * newLookCFrame.lookVector

				--offset can be NAN, NAN, NAN if newLookVector has only y component
				if Util.IsFiniteVector3(cameraRelativeOffset) then
					subjectPosition = subjectPosition + cameraRelativeOffset
				end
			else
				if not self.userPanningTheCamera and self.lastCameraTransform then

					local isInFirstPerson = self:IsInFirstPerson()

					if (isInVehicle or isOnASkateboard or (self.isFollowCamera and isClimbing)) and self.lastUpdate and humanoid and humanoid.Torso then
						if isInFirstPerson then
							if self.lastSubjectCFrame and (isInVehicle or isOnASkateboard) and cameraSubject:IsA('BasePart') then
								local y = -Util.GetAngleBetweenXZVectors(self.lastSubjectCFrame.lookVector, cameraSubject.CFrame.lookVector)
								if Util.IsFinite(y) then
									self.rotateInput = self.rotateInput + Vector2.new(y, 0)
								end
								tweenSpeed = 0
							end
						elseif not userRecentlyPannedCamera then
							local forwardVector = humanoid.Torso.CFrame.lookVector
							if isOnASkateboard then
								forwardVector = cameraSubject.CFrame.lookVector
							end

							tweenSpeed = math.clamp(tweenSpeed + tweenAcceleration * timeDelta, 0, tweenMaxSpeed)

							local percent = math.clamp(tweenSpeed * timeDelta, 0, 1)
							if self:IsInFirstPerson() and not (self.isFollowCamera and self.isClimbing) then
								percent = 1
							end

							local y = Util.GetAngleBetweenXZVectors(forwardVector, self:GetCameraLookVector())
							if Util.IsFinite(y) and math.abs(y) > 0.0001 then
								self.rotateInput = self.rotateInput + Vector2.new(y * percent, 0)
							end
						end

					elseif self.isFollowCamera and (not (isInFirstPerson or userRecentlyPannedCamera) and not VRService.VREnabled) then
						-- Logic that was unique to the old FollowCamera module
						local lastVec = -(self.lastCameraTransform.p - subjectPosition)

						local y = Util.GetAngleBetweenXZVectors(lastVec, self:GetCameraLookVector())

						-- This cutoff is to decide if the humanoid's angle of movement,
						-- relative to the camera's look vector, is enough that
						-- we want the camera to be following them. The point is to provide
						-- a sizable dead zone to allow more precise forward movements.
						local thetaCutoff = 0.4

						-- Check for NaNs
						if Util.IsFinite(y) and math.abs(y) > 0.0001 and math.abs(y) > thetaCutoff * timeDelta then
							self.rotateInput = self.rotateInput + Vector2.new(y, 0)
						end
					end
				end
			end

			if not self.isFollowCamera then
				local VREnabled = VRService.VREnabled

				if VREnabled then
					newCameraFocus = self:GetVRFocus(subjectPosition, timeDelta)
				else
					newCameraFocus = CFrame.new(subjectPosition)
				end

				local cameraFocusP = newCameraFocus.p
				if VREnabled and not self:IsInFirstPerson() then
					local vecToSubject = (subjectPosition - camera.CFrame.p)
					local distToSubject = vecToSubject.magnitude

					-- Only move the camera if it exceeded a maximum distance to the subject in VR
					if distToSubject > zoom or self.rotateInput.x ~= 0 then
						local desiredDist = math.min(distToSubject, zoom)
						vecToSubject = self:CalculateNewLookVectorVR() * desiredDist
						local newPos = cameraFocusP - vecToSubject
						local desiredLookDir = camera.CFrame.lookVector
						if self.rotateInput.x ~= 0 then
							desiredLookDir = vecToSubject
						end
						local lookAt = Vector3.new(newPos.x + desiredLookDir.x, newPos.y, newPos.z + desiredLookDir.z)
						self.rotateInput = ZERO_VECTOR2

						newCameraCFrame = CFrame.new(newPos, lookAt) + Vector3.new(0, cameraHeight, 0)
					end
				else
					local newLookVector = self:CalculateNewLookVector(overrideCameraLookVector)
					self.rotateInput = ZERO_VECTOR2
					newCameraCFrame = CFrame.new(cameraFocusP - (zoom * newLookVector), cameraFocusP)
				end
			else -- is FollowCamera
				local newLookVector = self:CalculateNewLookVector(overrideCameraLookVector)
				self.rotateInput = ZERO_VECTOR2

				if VRService.VREnabled then
					newCameraFocus = self:GetVRFocus(subjectPosition, timeDelta)
				else
					newCameraFocus = CFrame.new(subjectPosition)
				end
				newCameraCFrame = CFrame.new(newCameraFocus.p - (zoom * newLookVector), newCameraFocus.p) + Vector3.new(0, cameraHeight, 0)
			end

			if FFlagUserCameraToggle then
				local toggleOffset = self:GetCameraToggleOffset(timeDelta)
				newCameraFocus = newCameraFocus + toggleOffset
				newCameraCFrame = newCameraCFrame + toggleOffset
			end

			self.lastCameraTransform = newCameraCFrame
			self.lastCameraFocus = newCameraFocus
			if (isInVehicle or isOnASkateboard) and cameraSubject:IsA('BasePart') then
				self.lastSubjectCFrame = cameraSubject.CFrame
			else
				self.lastSubjectCFrame = nil
			end
		end

		self.lastUpdate = now
		return newCameraCFrame, newCameraFocus
	end

	function ClassicCamera:EnterFirstPerson()
		self.inFirstPerson = true
		self:UpdateMouseBehavior()
	end

	function ClassicCamera:LeaveFirstPerson()
		self.inFirstPerson = false
		self:UpdateMouseBehavior()
	end

	return ClassicCamera
end

function _CameraUtils()

	local CameraUtils = {}

	local FFlagUserCameraToggle do
		local success, result = pcall(function()
			return UserSettings():IsUserFeatureEnabled("UserCameraToggle")
		end)
		FFlagUserCameraToggle = success and result
	end

	local function round(num)
		return math.floor(num + 0.5)
	end

	-- Critically damped spring class for fluid motion effects
	local Spring = {} do
		Spring.__index = Spring

		-- Initialize to a given undamped frequency and default position
		function Spring.new(freq, pos)
			return setmetatable({
				freq = freq,
				goal = pos,
				pos = pos,
				vel = 0,
			}, Spring)
		end

		-- Advance the spring simulation by `dt` seconds
		function Spring:step(dt)
			local f = self.freq*2*math.pi
			local g = self.goal
			local p0 = self.pos
			local v0 = self.vel

			local offset = p0 - g
			local decay = math.exp(-f*dt)

			local p1 = (offset*(1 + f*dt) + v0*dt)*decay + g
			local v1 = (v0*(1 - f*dt) - offset*(f*f*dt))*decay

			self.pos = p1
			self.vel = v1

			return p1
		end
	end

	CameraUtils.Spring = Spring

	-- map a value from one range to another
	function CameraUtils.map(x, inMin, inMax, outMin, outMax)
		return (x - inMin)*(outMax - outMin)/(inMax - inMin) + outMin
	end

	-- From TransparencyController
	function CameraUtils.Round(num, places)
		local decimalPivot = 10^places
		return math.floor(num * decimalPivot + 0.5) / decimalPivot
	end

	function CameraUtils.IsFinite(val)
		return val == val and val ~= math.huge and val ~= -math.huge
	end

	function CameraUtils.IsFiniteVector3(vec3)
		return CameraUtils.IsFinite(vec3.X) and CameraUtils.IsFinite(vec3.Y) and CameraUtils.IsFinite(vec3.Z)
	end

	-- Legacy implementation renamed
	function CameraUtils.GetAngleBetweenXZVectors(v1, v2)
		return math.atan2(v2.X*v1.Z-v2.Z*v1.X, v2.X*v1.X+v2.Z*v1.Z)
	end

	function  CameraUtils.RotateVectorByAngleAndRound(camLook, rotateAngle, roundAmount)
		if camLook.Magnitude > 0 then
			camLook = camLook.unit
			local currAngle = math.atan2(camLook.z, camLook.x)
			local newAngle = round((math.atan2(camLook.z, camLook.x) + rotateAngle) / roundAmount) * roundAmount
			return newAngle - currAngle
		end
		return 0
	end

	-- K is a tunable parameter that changes the shape of the S-curve
	-- the larger K is the more straight/linear the curve gets
	local k = 0.35
	local lowerK = 0.8
	local function SCurveTranform(t)
		t = math.clamp(t, -1, 1)
		if t >= 0 then
			return (k*t) / (k - t + 1)
		end
		return -((lowerK*-t) / (lowerK + t + 1))
	end

	local DEADZONE = 0.1
	local function toSCurveSpace(t)
		return (1 + DEADZONE) * (2*math.abs(t) - 1) - DEADZONE
	end

	local function fromSCurveSpace(t)
		return t/2 + 0.5
	end

	function CameraUtils.GamepadLinearToCurve(thumbstickPosition)
		local function onAxis(axisValue)
			local sign = 1
			if axisValue < 0 then
				sign = -1
			end
			local point = fromSCurveSpace(SCurveTranform(toSCurveSpace(math.abs(axisValue))))
			point = point * sign
			return math.clamp(point, -1, 1)
		end
		return Vector2.new(onAxis(thumbstickPosition.x), onAxis(thumbstickPosition.y))
	end

	-- This function converts 4 different, redundant enumeration types to one standard so the values can be compared
	function CameraUtils.ConvertCameraModeEnumToStandard(enumValue)
		if enumValue == Enum.TouchCameraMovementMode.Default then
			return Enum.ComputerCameraMovementMode.Follow
		end

		if enumValue == Enum.ComputerCameraMovementMode.Default then
			return Enum.ComputerCameraMovementMode.Classic
		end

		if enumValue == Enum.TouchCameraMovementMode.Classic or
			enumValue == Enum.DevTouchCameraMovementMode.Classic or
			enumValue == Enum.DevComputerCameraMovementMode.Classic or
			enumValue == Enum.ComputerCameraMovementMode.Classic then
			return Enum.ComputerCameraMovementMode.Classic
		end

		if enumValue == Enum.TouchCameraMovementMode.Follow or
			enumValue == Enum.DevTouchCameraMovementMode.Follow or
			enumValue == Enum.DevComputerCameraMovementMode.Follow or
			enumValue == Enum.ComputerCameraMovementMode.Follow then
			return Enum.ComputerCameraMovementMode.Follow
		end

		if enumValue == Enum.TouchCameraMovementMode.Orbital or
			enumValue == Enum.DevTouchCameraMovementMode.Orbital or
			enumValue == Enum.DevComputerCameraMovementMode.Orbital or
			enumValue == Enum.ComputerCameraMovementMode.Orbital then
			return Enum.ComputerCameraMovementMode.Orbital
		end

		if FFlagUserCameraToggle then
			if enumValue == Enum.ComputerCameraMovementMode.CameraToggle or
				enumValue == Enum.DevComputerCameraMovementMode.CameraToggle then
				return Enum.ComputerCameraMovementMode.CameraToggle
			end
		end

		-- Note: Only the Dev versions of the Enums have UserChoice as an option
		if enumValue == Enum.DevTouchCameraMovementMode.UserChoice or
			enumValue == Enum.DevComputerCameraMovementMode.UserChoice then
			return Enum.DevComputerCameraMovementMode.UserChoice
		end

		-- For any unmapped options return Classic camera
		return Enum.ComputerCameraMovementMode.Classic
	end

	return CameraUtils
end

function _CameraModule()
	local CameraModule = {}
	CameraModule.__index = CameraModule

	local FFlagUserCameraToggle do
		local success, result = pcall(function()
			return UserSettings():IsUserFeatureEnabled("UserCameraToggle")
		end)
		FFlagUserCameraToggle = success and result
	end

	local FFlagUserRemoveTheCameraApi do
		local success, result = pcall(function()
			return UserSettings():IsUserFeatureEnabled("UserRemoveTheCameraApi")
		end)
		FFlagUserRemoveTheCameraApi = success and result
	end

	-- NOTICE: Player property names do not all match their StarterPlayer equivalents,
	-- with the differences noted in the comments on the right
	local PLAYER_CAMERA_PROPERTIES =
		{
			"CameraMinZoomDistance",
			"CameraMaxZoomDistance",
			"CameraMode",
			"DevCameraOcclusionMode",
			"DevComputerCameraMode",			-- Corresponds to StarterPlayer.DevComputerCameraMovementMode
			"DevTouchCameraMode",				-- Corresponds to StarterPlayer.DevTouchCameraMovementMode

			-- Character movement mode
			"DevComputerMovementMode",
			"DevTouchMovementMode",
			"DevEnableMouseLock",				-- Corresponds to StarterPlayer.EnableMouseLockOption
		}

	local USER_GAME_SETTINGS_PROPERTIES =
		{
			"ComputerCameraMovementMode",
			"ComputerMovementMode",
			"ControlMode",
			"GamepadCameraSensitivity",
			"MouseSensitivity",
			"RotationType",
			"TouchCameraMovementMode",
			"TouchMovementMode",
		}

	--[[ Roblox Services ]]--
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UserInputService = game:GetService("UserInputService")
	local UserGameSettings = UserSettings():GetService("UserGameSettings")

	-- Camera math utility library
	local CameraUtils = _CameraUtils()

	-- Load Roblox Camera Controller Modules
	local ClassicCamera = _ClassicCamera()
	local OrbitalCamera = _OrbitalCamera()
	local LegacyCamera = _LegacyCamera()

	-- Load Roblox Occlusion Modules
	local Invisicam = _Invisicam()
	local Poppercam = _Poppercam()

	-- Load the near-field character transparency controller and the mouse lock "shift lock" controller
	local TransparencyController = _TransparencyController()
	local MouseLockController = _MouseLockController()

	-- Table of camera controllers that have been instantiated. They are instantiated as they are used.
	local instantiatedCameraControllers = {}
	local instantiatedOcclusionModules = {}

	-- Management of which options appear on the Roblox User Settings screen
	do
		local PlayerScripts = Players.LocalPlayer:WaitForChild("PlayerScripts")

		PlayerScripts:RegisterTouchCameraMovementMode(Enum.TouchCameraMovementMode.Default)
		PlayerScripts:RegisterTouchCameraMovementMode(Enum.TouchCameraMovementMode.Follow)
		PlayerScripts:RegisterTouchCameraMovementMode(Enum.TouchCameraMovementMode.Classic)

		PlayerScripts:RegisterComputerCameraMovementMode(Enum.ComputerCameraMovementMode.Default)
		PlayerScripts:RegisterComputerCameraMovementMode(Enum.ComputerCameraMovementMode.Follow)
		PlayerScripts:RegisterComputerCameraMovementMode(Enum.ComputerCameraMovementMode.Classic)
		if FFlagUserCameraToggle then
			PlayerScripts:RegisterComputerCameraMovementMode(Enum.ComputerCameraMovementMode.CameraToggle)
		end
	end

	CameraModule.FFlagUserCameraToggle = FFlagUserCameraToggle


	function CameraModule.new()
		local self = setmetatable({},CameraModule)

		-- Current active controller instances
		self.activeCameraController = nil
		self.activeOcclusionModule = nil
		self.activeTransparencyController = nil
		self.activeMouseLockController = nil

		self.currentComputerCameraMovementMode = nil

		-- Connections to events
		self.cameraSubjectChangedConn = nil
		self.cameraTypeChangedConn = nil

		-- Adds CharacterAdded and CharacterRemoving event handlers for all current players
		for _,player in pairs(Players:GetPlayers()) do
			self:OnPlayerAdded(player)
		end

		-- Adds CharacterAdded and CharacterRemoving event handlers for all players who join in the future
		Players.PlayerAdded:Connect(function(player)
			self:OnPlayerAdded(player)
		end)

		self.activeTransparencyController = TransparencyController.new()
		self.activeTransparencyController:Enable(true)

		if not UserInputService.TouchEnabled then
			self.activeMouseLockController = MouseLockController.new()
			local toggleEvent = self.activeMouseLockController:GetBindableToggleEvent()
			if toggleEvent then
				toggleEvent:Connect(function()
					self:OnMouseLockToggled()
				end)
			end
		end

		self:ActivateCameraController(self:GetCameraControlChoice())
		self:ActivateOcclusionModule(Players.LocalPlayer.DevCameraOcclusionMode)
		self:OnCurrentCameraChanged() -- Does initializations and makes first camera controller
		RunService:BindToRenderStep("cameraRenderUpdate", Enum.RenderPriority.Camera.Value, function(dt) self:Update(dt) end)

		-- Connect listeners to camera-related properties
		for _, propertyName in pairs(PLAYER_CAMERA_PROPERTIES) do
			Players.LocalPlayer:GetPropertyChangedSignal(propertyName):Connect(function()
				self:OnLocalPlayerCameraPropertyChanged(propertyName)
			end)
		end

		for _, propertyName in pairs(USER_GAME_SETTINGS_PROPERTIES) do
			UserGameSettings:GetPropertyChangedSignal(propertyName):Connect(function()
				self:OnUserGameSettingsPropertyChanged(propertyName)
			end)
		end
		game.Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
			self:OnCurrentCameraChanged()
		end)

		self.lastInputType = UserInputService:GetLastInputType()
		UserInputService.LastInputTypeChanged:Connect(function(newLastInputType)
			self.lastInputType = newLastInputType
		end)

		return self
	end

	function CameraModule:GetCameraMovementModeFromSettings()
		local cameraMode = Players.LocalPlayer.CameraMode

		-- Lock First Person trumps all other settings and forces ClassicCamera
		if cameraMode == Enum.CameraMode.LockFirstPerson then
			return CameraUtils.ConvertCameraModeEnumToStandard(Enum.ComputerCameraMovementMode.Classic)
		end

		local devMode, userMode
		if UserInputService.TouchEnabled then
			devMode = CameraUtils.ConvertCameraModeEnumToStandard(Players.LocalPlayer.DevTouchCameraMode)
			userMode = CameraUtils.ConvertCameraModeEnumToStandard(UserGameSettings.TouchCameraMovementMode)
		else
			devMode = CameraUtils.ConvertCameraModeEnumToStandard(Players.LocalPlayer.DevComputerCameraMode)
			userMode = CameraUtils.ConvertCameraModeEnumToStandard(UserGameSettings.ComputerCameraMovementMode)
		end

		if devMode == Enum.DevComputerCameraMovementMode.UserChoice then
			-- Developer is allowing user choice, so user setting is respected
			return userMode
		end

		return devMode
	end

	function CameraModule:ActivateOcclusionModule( occlusionMode )
		local newModuleCreator
		if occlusionMode == Enum.DevCameraOcclusionMode.Zoom then
			newModuleCreator = Poppercam
		elseif occlusionMode == Enum.DevCameraOcclusionMode.Invisicam then
			newModuleCreator = Invisicam
		else
			warn("CameraScript ActivateOcclusionModule called with unsupported mode")
			return
		end

		-- First check to see if there is actually a change. If the module being requested is already
		-- the currently-active solution then just make sure it's enabled and exit early
		if self.activeOcclusionModule and self.activeOcclusionModule:GetOcclusionMode() == occlusionMode then
			if not self.activeOcclusionModule:GetEnabled() then
				self.activeOcclusionModule:Enable(true)
			end
			return
		end

		-- Save a reference to the current active module (may be nil) so that we can disable it if
		-- we are successful in activating its replacement
		local prevOcclusionModule = self.activeOcclusionModule

		-- If there is no active module, see if the one we need has already been instantiated
		self.activeOcclusionModule = instantiatedOcclusionModules[newModuleCreator]

		-- If the module was not already instantiated and selected above, instantiate it
		if not self.activeOcclusionModule then
			self.activeOcclusionModule = newModuleCreator.new()
			if self.activeOcclusionModule then
				instantiatedOcclusionModules[newModuleCreator] = self.activeOcclusionModule
			end
		end

		-- If we were successful in either selecting or instantiating the module,
		-- enable it if it's not already the currently-active enabled module
		if self.activeOcclusionModule then
			local newModuleOcclusionMode = self.activeOcclusionModule:GetOcclusionMode()
			-- Sanity check that the module we selected or instantiated actually supports the desired occlusionMode
			if newModuleOcclusionMode ~= occlusionMode then
				warn("CameraScript ActivateOcclusionModule mismatch: ",self.activeOcclusionModule:GetOcclusionMode(),"~=",occlusionMode)
			end

			-- Deactivate current module if there is one
			if prevOcclusionModule then
				-- Sanity check that current module is not being replaced by itself (that should have been handled above)
				if prevOcclusionModule ~= self.activeOcclusionModule then
					prevOcclusionModule:Enable(false)
				else
					warn("CameraScript ActivateOcclusionModule failure to detect already running correct module")
				end
			end

			-- Occlusion modules need to be initialized with information about characters and cameraSubject
			-- Invisicam needs the LocalPlayer's character
			-- Poppercam needs all player characters and the camera subject
			if occlusionMode == Enum.DevCameraOcclusionMode.Invisicam then
				-- Optimization to only send Invisicam what we know it needs
				if Players.LocalPlayer.Character then
					self.activeOcclusionModule:CharacterAdded(Players.LocalPlayer.Character, Players.LocalPlayer )
				end
			else
				-- When Poppercam is enabled, we send it all existing player characters for its raycast ignore list
				for _, player in pairs(Players:GetPlayers()) do
					if player and player.Character then
						self.activeOcclusionModule:CharacterAdded(player.Character, player)
					end
				end
				self.activeOcclusionModule:OnCameraSubjectChanged(game.Workspace.CurrentCamera.CameraSubject)
			end

			-- Activate new choice
			self.activeOcclusionModule:Enable(true)
		end
	end

	-- When supplied, legacyCameraType is used and cameraMovementMode is ignored (should be nil anyways)
	-- Next, if userCameraCreator is passed in, that is used as the cameraCreator
	function CameraModule:ActivateCameraController(cameraMovementMode, legacyCameraType)
		local newCameraCreator = nil

		if legacyCameraType~=nil then
                --[[
                    This function has been passed a CameraType enum value. Some of these map to the use of
                    the LegacyCamera module, the value "Custom" will be translated to a movementMode enum
                    value based on Dev and User settings, and "Scriptable" will disable the camera controller.
                --]]

			if legacyCameraType == Enum.CameraType.Scriptable then
				if self.activeCameraController then
					self.activeCameraController:Enable(false)
					self.activeCameraController = nil
					return
				end
			elseif legacyCameraType == Enum.CameraType.Custom then
				cameraMovementMode = self:GetCameraMovementModeFromSettings()

			elseif legacyCameraType == Enum.CameraType.Track then
				-- Note: The TrackCamera module was basically an older, less fully-featured
				-- version of ClassicCamera, no longer actively maintained, but it is re-implemented in
				-- case a game was dependent on its lack of ClassicCamera's extra functionality.
				cameraMovementMode = Enum.ComputerCameraMovementMode.Classic

			elseif legacyCameraType == Enum.CameraType.Follow then
				cameraMovementMode = Enum.ComputerCameraMovementMode.Follow

			elseif legacyCameraType == Enum.CameraType.Orbital then
				cameraMovementMode = Enum.ComputerCameraMovementMode.Orbital

			elseif legacyCameraType == Enum.CameraType.Attach or
				legacyCameraType == Enum.CameraType.Watch or
				legacyCameraType == Enum.CameraType.Fixed then
				newCameraCreator = LegacyCamera
			else
				warn("CameraScript encountered an unhandled Camera.CameraType value: ",legacyCameraType)
			end
		end

		if not newCameraCreator then
			if cameraMovementMode == Enum.ComputerCameraMovementMode.Classic or
				cameraMovementMode == Enum.ComputerCameraMovementMode.Follow or
				cameraMovementMode == Enum.ComputerCameraMovementMode.Default or
				(FFlagUserCameraToggle and cameraMovementMode == Enum.ComputerCameraMovementMode.CameraToggle) then
				newCameraCreator = ClassicCamera
			elseif cameraMovementMode == Enum.ComputerCameraMovementMode.Orbital then
				newCameraCreator = OrbitalCamera
			else
				warn("ActivateCameraController did not select a module.")
				return
			end
		end

		-- Create the camera control module we need if it does not already exist in instantiatedCameraControllers
		local newCameraController
		if not instantiatedCameraControllers[newCameraCreator] then
			newCameraController = newCameraCreator.new()
			instantiatedCameraControllers[newCameraCreator] = newCameraController
		else
			newCameraController = instantiatedCameraControllers[newCameraCreator]
		end

		-- If there is a controller active and it's not the one we need, disable it,
		-- if it is the one we need, make sure it's enabled
		if self.activeCameraController then
			if self.activeCameraController ~= newCameraController then
				self.activeCameraController:Enable(false)
				self.activeCameraController = newCameraController
				self.activeCameraController:Enable(true)
			elseif not self.activeCameraController:GetEnabled() then
				self.activeCameraController:Enable(true)
			end
		elseif newCameraController ~= nil then
			self.activeCameraController = newCameraController
			self.activeCameraController:Enable(true)
		end

		if self.activeCameraController then
			if cameraMovementMode~=nil then
				self.activeCameraController:SetCameraMovementMode(cameraMovementMode)
			elseif legacyCameraType~=nil then
				-- Note that this is only called when legacyCameraType is not a type that
				-- was convertible to a ComputerCameraMovementMode value, i.e. really only applies to LegacyCamera
				self.activeCameraController:SetCameraType(legacyCameraType)
			end
		end
	end

	-- Note: The active transparency controller could be made to listen for this event itself.
	function CameraModule:OnCameraSubjectChanged()
		if self.activeTransparencyController then
			self.activeTransparencyController:SetSubject(game.Workspace.CurrentCamera.CameraSubject)
		end

		if self.activeOcclusionModule then
			self.activeOcclusionModule:OnCameraSubjectChanged(game.Workspace.CurrentCamera.CameraSubject)
		end
	end

	function CameraModule:OnCameraTypeChanged(newCameraType)
		if newCameraType == Enum.CameraType.Scriptable then
			if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			end
		end

		-- Forward the change to ActivateCameraController to handle
		self:ActivateCameraController(nil, newCameraType)
	end

	-- Note: Called whenever workspace.CurrentCamera changes, but also on initialization of this script
	function CameraModule:OnCurrentCameraChanged()
		local currentCamera = game.Workspace.CurrentCamera
		if not currentCamera then return end

		if self.cameraSubjectChangedConn then
			self.cameraSubjectChangedConn:Disconnect()
		end

		if self.cameraTypeChangedConn then
			self.cameraTypeChangedConn:Disconnect()
		end

		self.cameraSubjectChangedConn = currentCamera:GetPropertyChangedSignal("CameraSubject"):Connect(function()
			self:OnCameraSubjectChanged(currentCamera.CameraSubject)
		end)

		self.cameraTypeChangedConn = currentCamera:GetPropertyChangedSignal("CameraType"):Connect(function()
			self:OnCameraTypeChanged(currentCamera.CameraType)
		end)

		self:OnCameraSubjectChanged(currentCamera.CameraSubject)
		self:OnCameraTypeChanged(currentCamera.CameraType)
	end

	function CameraModule:OnLocalPlayerCameraPropertyChanged(propertyName)
		if propertyName == "CameraMode" then
			-- CameraMode is only used to turn on/off forcing the player into first person view. The
			-- Note: The case "Classic" is used for all other views and does not correspond only to the ClassicCamera module
			if Players.LocalPlayer.CameraMode == Enum.CameraMode.LockFirstPerson then
				-- Locked in first person, use ClassicCamera which supports this
				if not self.activeCameraController or self.activeCameraController:GetModuleName() ~= "ClassicCamera" then
					self:ActivateCameraController(CameraUtils.ConvertCameraModeEnumToStandard(Enum.DevComputerCameraMovementMode.Classic))
				end

				if self.activeCameraController then
					self.activeCameraController:UpdateForDistancePropertyChange()
				end
			elseif Players.LocalPlayer.CameraMode == Enum.CameraMode.Classic then
				-- Not locked in first person view
				local cameraMovementMode =self: GetCameraMovementModeFromSettings()
				self:ActivateCameraController(CameraUtils.ConvertCameraModeEnumToStandard(cameraMovementMode))
			else
				warn("Unhandled value for property player.CameraMode: ",Players.LocalPlayer.CameraMode)
			end

		elseif propertyName == "DevComputerCameraMode" or 
			propertyName == "DevTouchCameraMode" then
			local cameraMovementMode = self:GetCameraMovementModeFromSettings()
			self:ActivateCameraController(CameraUtils.ConvertCameraModeEnumToStandard(cameraMovementMode))

		elseif propertyName == "DevCameraOcclusionMode" then
			self:ActivateOcclusionModule(Players.LocalPlayer.DevCameraOcclusionMode)

		elseif propertyName == "CameraMinZoomDistance" or propertyName == "CameraMaxZoomDistance" then
			if self.activeCameraController then
				self.activeCameraController:UpdateForDistancePropertyChange()
			end
		elseif propertyName == "DevTouchMovementMode" then
		elseif propertyName == "DevComputerMovementMode" then
		elseif propertyName == "DevEnableMouseLock" then
			-- This is the enabling/disabling of "Shift Lock" mode, not LockFirstPerson (which is a CameraMode)
			-- Note: Enabling and disabling of MouseLock mode is normally only a publish-time choice made via
			-- the corresponding EnableMouseLockOption checkbox of StarterPlayer, and this script does not have
			-- support for changing the availability of MouseLock at runtime (this would require listening to
			-- Player.DevEnableMouseLock changes)
		end
	end

	function CameraModule:OnUserGameSettingsPropertyChanged(propertyName)
		if propertyName == 	"ComputerCameraMovementMode" then
			local cameraMovementMode = self:GetCameraMovementModeFromSettings()
			self:ActivateCameraController(CameraUtils.ConvertCameraModeEnumToStandard(cameraMovementMode))
		end
	end

        --[[
            Main RenderStep Update. The camera controller and occlusion module both have opportunities
            to set and modify (respectively) the CFrame and Focus before it is set once on CurrentCamera.
            The camera and occlusion modules should only return CFrames, not set the CFrame property of
            CurrentCamera directly.
        --]]
	function CameraModule:Update(dt)
		if self.activeCameraController then
			if FFlagUserCameraToggle then
				self.activeCameraController:UpdateMouseBehavior()
			end

			local newCameraCFrame, newCameraFocus = self.activeCameraController:Update(dt)
			self.activeCameraController:ApplyVRTransform()
			if self.activeOcclusionModule then
				newCameraCFrame, newCameraFocus = self.activeOcclusionModule:Update(dt, newCameraCFrame, newCameraFocus)
			end

			-- Here is where the new CFrame and Focus are set for this render frame
			game.Workspace.CurrentCamera.CFrame = newCameraCFrame
			game.Workspace.CurrentCamera.Focus = newCameraFocus

			-- Update to character local transparency as needed based on camera-to-subject distance
			if self.activeTransparencyController then
				self.activeTransparencyController:Update()
			end
		end
	end

	-- Formerly getCurrentCameraMode, this function resolves developer and user camera control settings to
	-- decide which camera control module should be instantiated. The old method of converting redundant enum types
	function CameraModule:GetCameraControlChoice()
		local player = Players.LocalPlayer

		if player then
			if self.lastInputType == Enum.UserInputType.Touch or UserInputService.TouchEnabled then
				-- Touch
				if player.DevTouchCameraMode == Enum.DevTouchCameraMovementMode.UserChoice then
					return CameraUtils.ConvertCameraModeEnumToStandard( UserGameSettings.TouchCameraMovementMode )
				else
					return CameraUtils.ConvertCameraModeEnumToStandard( player.DevTouchCameraMode )
				end
			else
				-- Computer
				if player.DevComputerCameraMode == Enum.DevComputerCameraMovementMode.UserChoice then
					local computerMovementMode = CameraUtils.ConvertCameraModeEnumToStandard(UserGameSettings.ComputerCameraMovementMode)
					return CameraUtils.ConvertCameraModeEnumToStandard(computerMovementMode)
				else
					return CameraUtils.ConvertCameraModeEnumToStandard(player.DevComputerCameraMode)
				end
			end
		end
	end

	function CameraModule:OnCharacterAdded(char, player)
		if self.activeOcclusionModule then
			self.activeOcclusionModule:CharacterAdded(char, player)
		end
	end

	function CameraModule:OnCharacterRemoving(char, player)
		if self.activeOcclusionModule then
			self.activeOcclusionModule:CharacterRemoving(char, player)
		end
	end

	function CameraModule:OnPlayerAdded(player)
		player.CharacterAdded:Connect(function(char)
			self:OnCharacterAdded(char, player)
		end)
		player.CharacterRemoving:Connect(function(char)
			self:OnCharacterRemoving(char, player)
		end)
	end

	function CameraModule:OnMouseLockToggled()
		if self.activeMouseLockController then
			local mouseLocked = self.activeMouseLockController:GetIsMouseLocked()
			local mouseLockOffset = self.activeMouseLockController:GetMouseLockOffset()
			if self.activeCameraController then
				self.activeCameraController:SetIsMouseLocked(mouseLocked)
				self.activeCameraController:SetMouseLockOffset(mouseLockOffset)
			end
		end
	end
	--begin edit
	local Camera = CameraModule
	local IDENTITYCF = CFrame.new()
	local lastUpCFrame = IDENTITYCF

	Camera.UpVector = Vector3.new(0, 1, 0)
	Camera.TransitionRate = 0.15
	Camera.UpCFrame = IDENTITYCF

	function Camera:GetUpVector(oldUpVector)
		return oldUpVector
	end
	local function getRotationBetween(u, v, axis)
		local dot, uxv = u:Dot(v), u:Cross(v)
		if (dot < -0.99999) then return CFrame.fromAxisAngle(axis, math.pi) end
		return CFrame.new(0, 0, 0, uxv.x, uxv.y, uxv.z, 1 + dot)
	end
	function Camera:CalculateUpCFrame()
		local oldUpVector = self.UpVector
		local newUpVector = self:GetUpVector(oldUpVector)

		local backup = game.Workspace.CurrentCamera.CFrame.RightVector
		local transitionCF = getRotationBetween(oldUpVector, newUpVector, backup)
		local vecSlerpCF = IDENTITYCF:Lerp(transitionCF, self.TransitionRate)

		self.UpVector = vecSlerpCF * oldUpVector
		self.UpCFrame = vecSlerpCF * self.UpCFrame

		lastUpCFrame = self.UpCFrame
	end

	function Camera:Update(dt)
		if self.activeCameraController then
			if Camera.FFlagUserCameraToggle then
				self.activeCameraController:UpdateMouseBehavior()
			end

			local newCameraCFrame, newCameraFocus = self.activeCameraController:Update(dt)
			self.activeCameraController:ApplyVRTransform()

			self:CalculateUpCFrame()
			self.activeCameraController:UpdateUpCFrame(self.UpCFrame)

			-- undo shift-lock offset

			local lockOffset = Vector3.new(0, 0, 0)
			if (self.activeMouseLockController and self.activeMouseLockController:GetIsMouseLocked()) then
				lockOffset = self.activeMouseLockController:GetMouseLockOffset()
			end

			local offset = newCameraFocus:ToObjectSpace(newCameraCFrame)
			local camRotation = self.UpCFrame * offset
			newCameraFocus = newCameraFocus - newCameraCFrame:VectorToWorldSpace(lockOffset) + camRotation:VectorToWorldSpace(lockOffset)
			newCameraCFrame = newCameraFocus * camRotation

			--local offset = newCameraFocus:Inverse() * newCameraCFrame
			--newCameraCFrame = newCameraFocus * self.UpCFrame * offset

			if (self.activeCameraController.lastCameraTransform) then
				self.activeCameraController.lastCameraTransform = newCameraCFrame
				self.activeCameraController.lastCameraFocus = newCameraFocus
			end

			if self.activeOcclusionModule then
				newCameraCFrame, newCameraFocus = self.activeOcclusionModule:Update(dt, newCameraCFrame, newCameraFocus)
			end

			game.Workspace.CurrentCamera.CFrame = newCameraCFrame
			game.Workspace.CurrentCamera.Focus = newCameraFocus

			if self.activeTransparencyController then
				self.activeTransparencyController:Update()
			end
		end
	end

	function Camera:IsFirstPerson()
		if self.activeCameraController then
			return self.activeCameraController:InFirstPerson()
		end
		return false
	end

	function Camera:IsMouseLocked()
		if self.activeCameraController then
			return self.activeCameraController:GetIsMouseLocked()
		end
		return false
	end
	function Camera:IsToggleMode()
		if self.activeCameraController then
			return self.activeCameraController.isCameraToggle
		end
		return false
	end
	function Camera:IsCamRelative()
		return self:IsMouseLocked() or self:IsFirstPerson()
		--return self:IsToggleMode(), self:IsMouseLocked(), self:IsFirstPerson()
	end
	--
	local Utils = _CameraUtils()
	function Utils.GetAngleBetweenXZVectors(v1, v2)
		local upCFrame = lastUpCFrame
		v1 = upCFrame:VectorToObjectSpace(v1)
		v2 = upCFrame:VectorToObjectSpace(v2)
		return math.atan2(v2.X*v1.Z-v2.Z*v1.X, v2.X*v1.X+v2.Z*v1.Z)
	end
	--end edit
	local cameraModuleObject = CameraModule.new()
	local cameraApi = {}
	return cameraModuleObject
end

function _ClickToMoveDisplay()
	local ClickToMoveDisplay = {}

	local FAILURE_ANIMATION_ID = "rbxassetid://2874840706"

	local TrailDotIcon = "rbxasset://textures/ui/traildot.png"
	local EndWaypointIcon = "rbxasset://textures/ui/waypoint.png"

	local WaypointsAlwaysOnTop = false

	local WAYPOINT_INCLUDE_FACTOR = 2
	local LAST_DOT_DISTANCE = 3

	local WAYPOINT_BILLBOARD_SIZE = UDim2.new(0, 1.68 * 25, 0, 2 * 25)

	local ENDWAYPOINT_SIZE_OFFSET_MIN = Vector2.new(0, 0.5)
	local ENDWAYPOINT_SIZE_OFFSET_MAX = Vector2.new(0, 1)

	local FAIL_WAYPOINT_SIZE_OFFSET_CENTER = Vector2.new(0, 0.5)
	local FAIL_WAYPOINT_SIZE_OFFSET_LEFT = Vector2.new(0.1, 0.5)
	local FAIL_WAYPOINT_SIZE_OFFSET_RIGHT = Vector2.new(-0.1, 0.5)

	local FAILURE_TWEEN_LENGTH = 0.125
	local FAILURE_TWEEN_COUNT = 4

	local TWEEN_WAYPOINT_THRESHOLD = 5

	local TRAIL_DOT_PARENT_NAME = "ClickToMoveDisplay"

	local TrailDotSize = Vector2.new(1.5, 1.5)

	local TRAIL_DOT_MIN_SCALE = 1
	local TRAIL_DOT_MIN_DISTANCE = 10
	local TRAIL_DOT_MAX_SCALE = 2.5
	local TRAIL_DOT_MAX_DISTANCE = 100

	local PlayersService = game:GetService("Players")
	local TweenService = game:GetService("TweenService")
	local RunService = game:GetService("RunService")
	local Workspace = game:GetService("Workspace")

	local LocalPlayer = PlayersService.LocalPlayer

	local function CreateWaypointTemplates()
		local TrailDotTemplate = Instance.new("Part")
		TrailDotTemplate.Size = Vector3.new(1, 1, 1)
		TrailDotTemplate.Anchored = true
		TrailDotTemplate.CanCollide = false
		TrailDotTemplate.Name = "TrailDot"
		TrailDotTemplate.Transparency = 1
		local TrailDotImage = Instance.new("ImageHandleAdornment")
		TrailDotImage.Name = "TrailDotImage"
		TrailDotImage.Size = TrailDotSize
		TrailDotImage.SizeRelativeOffset = Vector3.new(0, 0, -0.1)
		TrailDotImage.AlwaysOnTop = WaypointsAlwaysOnTop
		TrailDotImage.Image = TrailDotIcon
		TrailDotImage.Adornee = TrailDotTemplate
		TrailDotImage.Parent = TrailDotTemplate

		local EndWaypointTemplate = Instance.new("Part")
		EndWaypointTemplate.Size = Vector3.new(2, 2, 2)
		EndWaypointTemplate.Anchored = true
		EndWaypointTemplate.CanCollide = false
		EndWaypointTemplate.Name = "EndWaypoint"
		EndWaypointTemplate.Transparency = 1
		local EndWaypointImage = Instance.new("ImageHandleAdornment")
		EndWaypointImage.Name = "TrailDotImage"
		EndWaypointImage.Size = TrailDotSize
		EndWaypointImage.SizeRelativeOffset = Vector3.new(0, 0, -0.1)
		EndWaypointImage.AlwaysOnTop = WaypointsAlwaysOnTop
		EndWaypointImage.Image = TrailDotIcon
		EndWaypointImage.Adornee = EndWaypointTemplate
		EndWaypointImage.Parent = EndWaypointTemplate
		local EndWaypointBillboard = Instance.new("BillboardGui")
		EndWaypointBillboard.Name = "EndWaypointBillboard"
		EndWaypointBillboard.Size = WAYPOINT_BILLBOARD_SIZE
		EndWaypointBillboard.LightInfluence = 0
		EndWaypointBillboard.SizeOffset = ENDWAYPOINT_SIZE_OFFSET_MIN
		EndWaypointBillboard.AlwaysOnTop = true
		EndWaypointBillboard.Adornee = EndWaypointTemplate
		EndWaypointBillboard.Parent = EndWaypointTemplate
		local EndWaypointImageLabel = Instance.new("ImageLabel")
		EndWaypointImageLabel.Image = EndWaypointIcon
		EndWaypointImageLabel.BackgroundTransparency = 1
		EndWaypointImageLabel.Size = UDim2.new(1, 0, 1, 0)
		EndWaypointImageLabel.Parent = EndWaypointBillboard


		local FailureWaypointTemplate = Instance.new("Part")
		FailureWaypointTemplate.Size = Vector3.new(2, 2, 2)
		FailureWaypointTemplate.Anchored = true
		FailureWaypointTemplate.CanCollide = false
		FailureWaypointTemplate.Name = "FailureWaypoint"
		FailureWaypointTemplate.Transparency = 1
		local FailureWaypointImage = Instance.new("ImageHandleAdornment")
		FailureWaypointImage.Name = "TrailDotImage"
		FailureWaypointImage.Size = TrailDotSize
		FailureWaypointImage.SizeRelativeOffset = Vector3.new(0, 0, -0.1)
		FailureWaypointImage.AlwaysOnTop = WaypointsAlwaysOnTop
		FailureWaypointImage.Image = TrailDotIcon
		FailureWaypointImage.Adornee = FailureWaypointTemplate
		FailureWaypointImage.Parent = FailureWaypointTemplate
		local FailureWaypointBillboard = Instance.new("BillboardGui")
		FailureWaypointBillboard.Name = "FailureWaypointBillboard"
		FailureWaypointBillboard.Size = WAYPOINT_BILLBOARD_SIZE
		FailureWaypointBillboard.LightInfluence = 0
		FailureWaypointBillboard.SizeOffset = FAIL_WAYPOINT_SIZE_OFFSET_CENTER
		FailureWaypointBillboard.AlwaysOnTop = true
		FailureWaypointBillboard.Adornee = FailureWaypointTemplate
		FailureWaypointBillboard.Parent = FailureWaypointTemplate
		local FailureWaypointFrame = Instance.new("Frame")
		FailureWaypointFrame.BackgroundTransparency = 1
		FailureWaypointFrame.Size = UDim2.new(0, 0, 0, 0)
		FailureWaypointFrame.Position = UDim2.new(0.5, 0, 1, 0)
		FailureWaypointFrame.Parent = FailureWaypointBillboard
		local FailureWaypointImageLabel = Instance.new("ImageLabel")
		FailureWaypointImageLabel.Image = EndWaypointIcon
		FailureWaypointImageLabel.BackgroundTransparency = 1
		FailureWaypointImageLabel.Position = UDim2.new(
			0, -WAYPOINT_BILLBOARD_SIZE.X.Offset/2, 0, -WAYPOINT_BILLBOARD_SIZE.Y.Offset
		)
		FailureWaypointImageLabel.Size = WAYPOINT_BILLBOARD_SIZE
		FailureWaypointImageLabel.Parent = FailureWaypointFrame

		return TrailDotTemplate, EndWaypointTemplate, FailureWaypointTemplate
	end

	local TrailDotTemplate, EndWaypointTemplate, FailureWaypointTemplate = CreateWaypointTemplates()

	local function getTrailDotParent()
		local camera = Workspace.CurrentCamera
		local trailParent = camera:FindFirstChild(TRAIL_DOT_PARENT_NAME)
		if not trailParent then
			trailParent = Instance.new("Model")
			trailParent.Name = TRAIL_DOT_PARENT_NAME
			trailParent.Parent = camera
		end
		return trailParent
	end

	local function placePathWaypoint(waypointModel, position)
		local ray = Ray.new(position + Vector3.new(0, 2.5, 0), Vector3.new(0, -10, 0))
		local hitPart, hitPoint, hitNormal = Workspace:FindPartOnRayWithIgnoreList(
			ray,
			{ Workspace.CurrentCamera, LocalPlayer.Character }
		)
		if hitPart then
			waypointModel.CFrame = CFrame.new(hitPoint, hitPoint + hitNormal)
			waypointModel.Parent = getTrailDotParent()
		end
	end

	local TrailDot = {}
	TrailDot.__index = TrailDot

	function TrailDot:Destroy()
		self.DisplayModel:Destroy()
	end

	function TrailDot:NewDisplayModel(position)
		local newDisplayModel = TrailDotTemplate:Clone()
		placePathWaypoint(newDisplayModel, position)
		return newDisplayModel
	end

	function TrailDot.new(position, closestWaypoint)
		local self = setmetatable({}, TrailDot)

		self.DisplayModel = self:NewDisplayModel(position)
		self.ClosestWayPoint = closestWaypoint

		return self
	end

	local EndWaypoint = {}
	EndWaypoint.__index = EndWaypoint

	function EndWaypoint:Destroy()
		self.Destroyed = true
		self.Tween:Cancel()
		self.DisplayModel:Destroy()
	end

	function EndWaypoint:NewDisplayModel(position)
		local newDisplayModel = EndWaypointTemplate:Clone()
		placePathWaypoint(newDisplayModel, position)
		return newDisplayModel
	end

	function EndWaypoint:CreateTween()
		local tweenInfo = TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1, true)
		local tween = TweenService:Create(
			self.DisplayModel.EndWaypointBillboard,
			tweenInfo,
			{ SizeOffset = ENDWAYPOINT_SIZE_OFFSET_MAX }
		)
		tween:Play()
		return tween
	end

	function EndWaypoint:TweenInFrom(originalPosition)
		local currentPositon = self.DisplayModel.Position
		local studsOffset = originalPosition - currentPositon
		self.DisplayModel.EndWaypointBillboard.StudsOffset = Vector3.new(0, studsOffset.Y, 0)
		local tweenInfo = TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		local tween = TweenService:Create(
			self.DisplayModel.EndWaypointBillboard,
			tweenInfo,
			{ StudsOffset = Vector3.new(0, 0, 0) }
		)
		tween:Play()
		return tween
	end

	function EndWaypoint.new(position, closestWaypoint, originalPosition)
		local self = setmetatable({}, EndWaypoint)

		self.DisplayModel = self:NewDisplayModel(position)
		self.Destroyed = false
		if originalPosition and (originalPosition - position).magnitude > TWEEN_WAYPOINT_THRESHOLD then
			self.Tween = self:TweenInFrom(originalPosition)
			coroutine.wrap(function()
				self.Tween.Completed:Wait()
				if not self.Destroyed then
					self.Tween = self:CreateTween()
				end
			end)()
		else
			self.Tween = self:CreateTween()
		end
		self.ClosestWayPoint = closestWaypoint

		return self
	end

	local FailureWaypoint = {}
	FailureWaypoint.__index = FailureWaypoint

	function FailureWaypoint:Hide()
		self.DisplayModel.Parent = nil
	end

	function FailureWaypoint:Destroy()
		self.DisplayModel:Destroy()
	end

	function FailureWaypoint:NewDisplayModel(position)
		local newDisplayModel = FailureWaypointTemplate:Clone()
		placePathWaypoint(newDisplayModel, position)
		local ray = Ray.new(position + Vector3.new(0, 2.5, 0), Vector3.new(0, -10, 0))
		local hitPart, hitPoint, hitNormal = Workspace:FindPartOnRayWithIgnoreList(
			ray, { Workspace.CurrentCamera, LocalPlayer.Character }
		)
		if hitPart then
			newDisplayModel.CFrame = CFrame.new(hitPoint, hitPoint + hitNormal)
			newDisplayModel.Parent = getTrailDotParent()
		end
		return newDisplayModel
	end

	function FailureWaypoint:RunFailureTween()
		wait(FAILURE_TWEEN_LENGTH) -- Delay one tween length betfore starting tweening
		-- Tween out from center
		local tweenInfo = TweenInfo.new(FAILURE_TWEEN_LENGTH/2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		local tweenLeft = TweenService:Create(self.DisplayModel.FailureWaypointBillboard, tweenInfo,
			{ SizeOffset = FAIL_WAYPOINT_SIZE_OFFSET_LEFT })
		tweenLeft:Play()

		local tweenLeftRoation = TweenService:Create(self.DisplayModel.FailureWaypointBillboard.Frame, tweenInfo,
			{ Rotation = 10 })
		tweenLeftRoation:Play()

		tweenLeft.Completed:wait()

		-- Tween back and forth
		tweenInfo = TweenInfo.new(FAILURE_TWEEN_LENGTH, Enum.EasingStyle.Sine, Enum.EasingDirection.Out,
			FAILURE_TWEEN_COUNT - 1, true)
		local tweenSideToSide = TweenService:Create(self.DisplayModel.FailureWaypointBillboard, tweenInfo,
			{ SizeOffset = FAIL_WAYPOINT_SIZE_OFFSET_RIGHT})
		tweenSideToSide:Play()

		-- Tween flash dark and roate left and right
		tweenInfo = TweenInfo.new(FAILURE_TWEEN_LENGTH, Enum.EasingStyle.Sine, Enum.EasingDirection.Out,
			FAILURE_TWEEN_COUNT - 1, true)
		local tweenFlash = TweenService:Create(self.DisplayModel.FailureWaypointBillboard.Frame.ImageLabel, tweenInfo,
			{ ImageColor3 = Color3.new(0.75, 0.75, 0.75)})
		tweenFlash:Play()

		local tweenRotate = TweenService:Create(self.DisplayModel.FailureWaypointBillboard.Frame, tweenInfo,
			{ Rotation = -10 })
		tweenRotate:Play()

		tweenSideToSide.Completed:wait()

		-- Tween back to center
		tweenInfo = TweenInfo.new(FAILURE_TWEEN_LENGTH/2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		local tweenCenter = TweenService:Create(self.DisplayModel.FailureWaypointBillboard, tweenInfo,
			{ SizeOffset = FAIL_WAYPOINT_SIZE_OFFSET_CENTER })
		tweenCenter:Play()

		local tweenRoation = TweenService:Create(self.DisplayModel.FailureWaypointBillboard.Frame, tweenInfo,
			{ Rotation = 0 })
		tweenRoation:Play()

		tweenCenter.Completed:wait()

		wait(FAILURE_TWEEN_LENGTH) -- Delay one tween length betfore removing
	end

	function FailureWaypoint.new(position)
		local self = setmetatable({}, FailureWaypoint)

		self.DisplayModel = self:NewDisplayModel(position)

		return self
	end

	local failureAnimation = Instance.new("Animation")
	failureAnimation.AnimationId = FAILURE_ANIMATION_ID

	local lastHumanoid = nil
	local lastFailureAnimationTrack = nil

	local function getFailureAnimationTrack(myHumanoid)
		if myHumanoid == lastHumanoid then
			return lastFailureAnimationTrack
		end
		lastFailureAnimationTrack = myHumanoid:LoadAnimation(failureAnimation)
		lastFailureAnimationTrack.Priority = Enum.AnimationPriority.Action
		lastFailureAnimationTrack.Looped = false
		return lastFailureAnimationTrack
	end

	local function findPlayerHumanoid()
		local character = LocalPlayer.Character
		if character then
			return character:FindFirstChildOfClass("Humanoid")
		end
	end

	local function createTrailDots(wayPoints, originalEndWaypoint)
		local newTrailDots = {}
		local count = 1
		for i = 1, #wayPoints - 1 do
			local closeToEnd = (wayPoints[i].Position - wayPoints[#wayPoints].Position).magnitude < LAST_DOT_DISTANCE
			local includeWaypoint = i % WAYPOINT_INCLUDE_FACTOR == 0 and not closeToEnd
			if includeWaypoint then
				local trailDot = TrailDot.new(wayPoints[i].Position, i)
				newTrailDots[count] = trailDot
				count = count + 1
			end
		end

		local newEndWaypoint = EndWaypoint.new(wayPoints[#wayPoints].Position, #wayPoints, originalEndWaypoint)
		table.insert(newTrailDots, newEndWaypoint)

		local reversedTrailDots = {}
		count = 1
		for i = #newTrailDots, 1, -1 do
			reversedTrailDots[count] = newTrailDots[i]
			count = count + 1
		end
		return reversedTrailDots
	end

	local function getTrailDotScale(distanceToCamera, defaultSize)
		local rangeLength = TRAIL_DOT_MAX_DISTANCE - TRAIL_DOT_MIN_DISTANCE
		local inRangePoint = math.clamp(distanceToCamera - TRAIL_DOT_MIN_DISTANCE, 0, rangeLength)/rangeLength
		local scale = TRAIL_DOT_MIN_SCALE + (TRAIL_DOT_MAX_SCALE - TRAIL_DOT_MIN_SCALE)*inRangePoint
		return defaultSize * scale
	end

	local createPathCount = 0
	-- originalEndWaypoint is optional, causes the waypoint to tween from that position.
	function ClickToMoveDisplay.CreatePathDisplay(wayPoints, originalEndWaypoint)
		createPathCount = createPathCount + 1
		local trailDots = createTrailDots(wayPoints, originalEndWaypoint)

		local function removePathBeforePoint(wayPointNumber)
			-- kill all trailDots before and at wayPointNumber
			for i = #trailDots, 1, -1 do
				local trailDot = trailDots[i]
				if trailDot.ClosestWayPoint <= wayPointNumber then
					trailDot:Destroy()
					trailDots[i] = nil
				else
					break
				end
			end
		end

		local reiszeTrailDotsUpdateName = "ClickToMoveResizeTrail" ..createPathCount
		local function resizeTrailDots()
			if #trailDots == 0 then
				RunService:UnbindFromRenderStep(reiszeTrailDotsUpdateName)
				return
			end
			local cameraPos = Workspace.CurrentCamera.CFrame.p
			for i = 1, #trailDots do
				local trailDotImage = trailDots[i].DisplayModel:FindFirstChild("TrailDotImage")
				if trailDotImage then
					local distanceToCamera = (trailDots[i].DisplayModel.Position - cameraPos).magnitude
					trailDotImage.Size = getTrailDotScale(distanceToCamera, TrailDotSize)
				end
			end
		end
		RunService:BindToRenderStep(reiszeTrailDotsUpdateName, Enum.RenderPriority.Camera.Value - 1, resizeTrailDots)

		local function removePath()
			removePathBeforePoint(#wayPoints)
		end

		return removePath, removePathBeforePoint
	end

	local lastFailureWaypoint = nil
	function ClickToMoveDisplay.DisplayFailureWaypoint(position)
		if lastFailureWaypoint then
			lastFailureWaypoint:Hide()
		end
		local failureWaypoint = FailureWaypoint.new(position)
		lastFailureWaypoint = failureWaypoint
		coroutine.wrap(function()
			failureWaypoint:RunFailureTween()
			failureWaypoint:Destroy()
			failureWaypoint = nil
		end)()
	end

	function ClickToMoveDisplay.CreateEndWaypoint(position)
		return EndWaypoint.new(position)
	end

	function ClickToMoveDisplay.PlayFailureAnimation()
		local myHumanoid = findPlayerHumanoid()
		if myHumanoid then
			local animationTrack = getFailureAnimationTrack(myHumanoid)
			animationTrack:Play()
		end
	end

	function ClickToMoveDisplay.CancelFailureAnimation()
		if lastFailureAnimationTrack ~= nil and lastFailureAnimationTrack.IsPlaying then
			lastFailureAnimationTrack:Stop()
		end
	end

	function ClickToMoveDisplay.SetWaypointTexture(texture)
		TrailDotIcon = texture
		TrailDotTemplate, EndWaypointTemplate, FailureWaypointTemplate = CreateWaypointTemplates()
	end

	function ClickToMoveDisplay.GetWaypointTexture()
		return TrailDotIcon
	end

	function ClickToMoveDisplay.SetWaypointRadius(radius)
		TrailDotSize = Vector2.new(radius, radius)
		TrailDotTemplate, EndWaypointTemplate, FailureWaypointTemplate = CreateWaypointTemplates()
	end

	function ClickToMoveDisplay.GetWaypointRadius()
		return TrailDotSize.X
	end

	function ClickToMoveDisplay.SetEndWaypointTexture(texture)
		EndWaypointIcon = texture
		TrailDotTemplate, EndWaypointTemplate, FailureWaypointTemplate = CreateWaypointTemplates()
	end

	function ClickToMoveDisplay.GetEndWaypointTexture()
		return EndWaypointIcon
	end

	function ClickToMoveDisplay.SetWaypointsAlwaysOnTop(alwaysOnTop)
		WaypointsAlwaysOnTop = alwaysOnTop
		TrailDotTemplate, EndWaypointTemplate, FailureWaypointTemplate = CreateWaypointTemplates()
	end

	function ClickToMoveDisplay.GetWaypointsAlwaysOnTop()
		return WaypointsAlwaysOnTop
	end

	return ClickToMoveDisplay
end

function _BaseCharacterController()

	local ZERO_VECTOR3 = Vector3.new(0,0,0)

	--[[ The Module ]]--
	local BaseCharacterController = {}
	BaseCharacterController.__index = BaseCharacterController

	function BaseCharacterController.new()
		local self = setmetatable({}, BaseCharacterController)
		self.enabled = false
		self.moveVector = ZERO_VECTOR3
		self.moveVectorIsCameraRelative = true
		self.isJumping = false
		return self
	end

	function BaseCharacterController:OnRenderStepped(dt)
		-- By default, nothing to do
	end

	function BaseCharacterController:GetMoveVector()
		return self.moveVector
	end

	function BaseCharacterController:IsMoveVectorCameraRelative()
		return self.moveVectorIsCameraRelative
	end

	function BaseCharacterController:GetIsJumping()
		return self.isJumping
	end

	-- Override in derived classes to set self.enabled and return boolean indicating
	-- whether Enable/Disable was successful. Return true if controller is already in the requested state.
	function BaseCharacterController:Enable(enable)
		error("BaseCharacterController:Enable must be overridden in derived classes and should not be called.")
		return false
	end

	return BaseCharacterController
end

function _VehicleController()
	local ContextActionService = game:GetService("ContextActionService")

	--[[ Constants ]]--
	-- Set this to true if you want to instead use the triggers for the throttle
	local useTriggersForThrottle = true
	-- Also set this to true if you want the thumbstick to not affect throttle, only triggers when a gamepad is conected
	local onlyTriggersForThrottle = false
	local ZERO_VECTOR3 = Vector3.new(0,0,0)

	local AUTO_PILOT_DEFAULT_MAX_STEERING_ANGLE = 35


	-- Note that VehicleController does not derive from BaseCharacterController, it is a special case
	local VehicleController = {}
	VehicleController.__index = VehicleController

	function VehicleController.new(CONTROL_ACTION_PRIORITY)
		local self = setmetatable({}, VehicleController)

		self.CONTROL_ACTION_PRIORITY = CONTROL_ACTION_PRIORITY

		self.enabled = false
		self.vehicleSeat = nil
		self.throttle = 0
		self.steer = 0

		self.acceleration = 0
		self.decceleration = 0
		self.turningRight = 0
		self.turningLeft = 0

		self.vehicleMoveVector = ZERO_VECTOR3

		self.autoPilot = {}
		self.autoPilot.MaxSpeed = 0
		self.autoPilot.MaxSteeringAngle = 0

		return self
	end

	function VehicleController:BindContextActions()
		if useTriggersForThrottle then
			ContextActionService:BindActionAtPriority("throttleAccel", (function(actionName, inputState, inputObject)
				self:OnThrottleAccel(actionName, inputState, inputObject)
				return Enum.ContextActionResult.Pass
			end), false, self.CONTROL_ACTION_PRIORITY, Enum.KeyCode.ButtonR2)
			ContextActionService:BindActionAtPriority("throttleDeccel", (function(actionName, inputState, inputObject)
				self:OnThrottleDeccel(actionName, inputState, inputObject)
				return Enum.ContextActionResult.Pass
			end), false, self.CONTROL_ACTION_PRIORITY, Enum.KeyCode.ButtonL2)
		end
		ContextActionService:BindActionAtPriority("arrowSteerRight", (function(actionName, inputState, inputObject)
			self:OnSteerRight(actionName, inputState, inputObject)
			return Enum.ContextActionResult.Pass
		end), false, self.CONTROL_ACTION_PRIORITY, Enum.KeyCode.Right)
		ContextActionService:BindActionAtPriority("arrowSteerLeft", (function(actionName, inputState, inputObject)
			self:OnSteerLeft(actionName, inputState, inputObject)
			return Enum.ContextActionResult.Pass
		end), false, self.CONTROL_ACTION_PRIORITY, Enum.KeyCode.Left)
	end

	function VehicleController:Enable(enable, vehicleSeat)
		if enable == self.enabled and vehicleSeat == self.vehicleSeat then
			return
		end

		self.enabled = enable
		self.vehicleMoveVector = ZERO_VECTOR3

		if enable then
			if vehicleSeat then
				self.vehicleSeat = vehicleSeat

				self:SetupAutoPilot()
				self:BindContextActions()
			end
		else
			if useTriggersForThrottle then
				ContextActionService:UnbindAction("throttleAccel")
				ContextActionService:UnbindAction("throttleDeccel")
			end
			ContextActionService:UnbindAction("arrowSteerRight")
			ContextActionService:UnbindAction("arrowSteerLeft")
			self.vehicleSeat = nil
		end
	end

	function VehicleController:OnThrottleAccel(actionName, inputState, inputObject)
		if inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
			self.acceleration = 0
		else
			self.acceleration = -1
		end
		self.throttle = self.acceleration + self.decceleration
	end

	function VehicleController:OnThrottleDeccel(actionName, inputState, inputObject)
		if inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
			self.decceleration = 0
		else
			self.decceleration = 1
		end
		self.throttle = self.acceleration + self.decceleration
	end

	function VehicleController:OnSteerRight(actionName, inputState, inputObject)
		if inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
			self.turningRight = 0
		else
			self.turningRight = 1
		end
		self.steer = self.turningRight + self.turningLeft
	end

	function VehicleController:OnSteerLeft(actionName, inputState, inputObject)
		if inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
			self.turningLeft = 0
		else
			self.turningLeft = -1
		end
		self.steer = self.turningRight + self.turningLeft
	end

	-- Call this from a function bound to Renderstep with Input Priority
	function VehicleController:Update(moveVector, cameraRelative, usingGamepad)
		if self.vehicleSeat then
			if cameraRelative then
				-- This is the default steering mode
				moveVector = moveVector + Vector3.new(self.steer, 0, self.throttle)
				if usingGamepad and onlyTriggersForThrottle and useTriggersForThrottle then
					self.vehicleSeat.ThrottleFloat = -self.throttle
				else
					self.vehicleSeat.ThrottleFloat = -moveVector.Z
				end
				self.vehicleSeat.SteerFloat = moveVector.X

				return moveVector, true
			else
				-- This is the path following mode
				local localMoveVector = self.vehicleSeat.Occupant.RootPart.CFrame:VectorToObjectSpace(moveVector)

				self.vehicleSeat.ThrottleFloat = self:ComputeThrottle(localMoveVector)
				self.vehicleSeat.SteerFloat = self:ComputeSteer(localMoveVector)

				return ZERO_VECTOR3, true
			end
		end
		return moveVector, false
	end

	function VehicleController:ComputeThrottle(localMoveVector)
		if localMoveVector ~= ZERO_VECTOR3 then
			local throttle = -localMoveVector.Z
			return throttle
		else
			return 0.0
		end
	end

	function VehicleController:ComputeSteer(localMoveVector)
		if localMoveVector ~= ZERO_VECTOR3 then
			local steerAngle = -math.atan2(-localMoveVector.x, -localMoveVector.z) * (180 / math.pi)
			return steerAngle / self.autoPilot.MaxSteeringAngle
		else
			return 0.0
		end
	end

	function VehicleController:SetupAutoPilot()
		-- Setup default
		self.autoPilot.MaxSpeed = self.vehicleSeat.MaxSpeed
		self.autoPilot.MaxSteeringAngle = AUTO_PILOT_DEFAULT_MAX_STEERING_ANGLE

		-- VehicleSeat should have a MaxSteeringAngle as well.
		-- Or we could look for a child "AutoPilotConfigModule" to find these values
		-- Or allow developer to set them through the API as like the CLickToMove customization API
	end

	return VehicleController
end

function _TouchJump()

	local Players = game:GetService("Players")
	local GuiService = game:GetService("GuiService")

	--[[ Constants ]]--
	local TOUCH_CONTROL_SHEET = "rbxasset://textures/ui/Input/TouchControlsSheetV2.png"

	--[[ The Module ]]--
	local BaseCharacterController = _BaseCharacterController()
	local TouchJump = setmetatable({}, BaseCharacterController)
	TouchJump.__index = TouchJump

	function TouchJump.new()
		local self = setmetatable(BaseCharacterController.new(), TouchJump)

		self.parentUIFrame = nil
		self.jumpButton = nil
		self.characterAddedConn = nil
		self.humanoidStateEnabledChangedConn = nil
		self.humanoidJumpPowerConn = nil
		self.humanoidParentConn = nil
		self.externallyEnabled = false
		self.jumpPower = 0
		self.jumpStateEnabled = true
		self.isJumping = false
		self.humanoid = nil -- saved reference because property change connections are made using it

		return self
	end

	function TouchJump:EnableButton(enable)
		if enable then
			if not self.jumpButton then
				self:Create()
			end
			local humanoid = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if humanoid and self.externallyEnabled then
				if self.externallyEnabled then
					if humanoid.JumpPower > 0 then
						self.jumpButton.Visible = true
					end
				end
			end
		else
			self.jumpButton.Visible = false
			self.isJumping = false
			self.jumpButton.ImageRectOffset = Vector2.new(1, 146)
		end
	end

	function TouchJump:UpdateEnabled()
		if self.jumpPower > 0 and self.jumpStateEnabled then
			self:EnableButton(true)
		else
			self:EnableButton(false)
		end
	end

	function TouchJump:HumanoidChanged(prop)
		local humanoid = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			if prop == "JumpPower" then
				self.jumpPower =  humanoid.JumpPower
				self:UpdateEnabled()
			elseif prop == "Parent" then
				if not humanoid.Parent then
					self.humanoidChangeConn:Disconnect()
				end
			end
		end
	end

	function TouchJump:HumanoidStateEnabledChanged(state, isEnabled)
		if state == Enum.HumanoidStateType.Jumping then
			self.jumpStateEnabled = isEnabled
			self:UpdateEnabled()
		end
	end

	function TouchJump:CharacterAdded(char)
		if self.humanoidChangeConn then
			self.humanoidChangeConn:Disconnect()
			self.humanoidChangeConn = nil
		end

		self.humanoid = char:FindFirstChildOfClass("Humanoid")
		while not self.humanoid do
			char.ChildAdded:wait()
			self.humanoid = char:FindFirstChildOfClass("Humanoid")
		end

		self.humanoidJumpPowerConn = self.humanoid:GetPropertyChangedSignal("JumpPower"):Connect(function()
			self.jumpPower =  self.humanoid.JumpPower
			self:UpdateEnabled()
		end)

		self.humanoidParentConn = self.humanoid:GetPropertyChangedSignal("Parent"):Connect(function()
			if not self.humanoid.Parent then
				self.humanoidJumpPowerConn:Disconnect()
				self.humanoidJumpPowerConn = nil
				self.humanoidParentConn:Disconnect()
				self.humanoidParentConn = nil
			end
		end)

		self.humanoidStateEnabledChangedConn = self.humanoid.StateEnabledChanged:Connect(function(state, enabled)
			self:HumanoidStateEnabledChanged(state, enabled)
		end)

		self.jumpPower = self.humanoid.JumpPower
		self.jumpStateEnabled = self.humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping)
		self:UpdateEnabled()
	end

	function TouchJump:SetupCharacterAddedFunction()
		self.characterAddedConn = Players.LocalPlayer.CharacterAdded:Connect(function(char)
			self:CharacterAdded(char)
		end)
		if Players.LocalPlayer.Character then
			self:CharacterAdded(Players.LocalPlayer.Character)
		end
	end

	function TouchJump:Enable(enable, parentFrame)
		if parentFrame then
			self.parentUIFrame = parentFrame
		end
		self.externallyEnabled = enable
		self:EnableButton(enable)
	end

	function TouchJump:Create()
		if not self.parentUIFrame then
			return
		end

		if self.jumpButton then
			self.jumpButton:Destroy()
			self.jumpButton = nil
		end

		local minAxis = math.min(self.parentUIFrame.AbsoluteSize.x, self.parentUIFrame.AbsoluteSize.y)
		local isSmallScreen = minAxis <= 500
		local jumpButtonSize = isSmallScreen and 70 or 120

		self.jumpButton = Instance.new("ImageButton")
		self.jumpButton.Name = "JumpButton"
		self.jumpButton.Visible = false
		self.jumpButton.BackgroundTransparency = 1
		self.jumpButton.Image = TOUCH_CONTROL_SHEET
		self.jumpButton.ImageRectOffset = Vector2.new(1, 146)
		self.jumpButton.ImageRectSize = Vector2.new(144, 144)
		self.jumpButton.Size = UDim2.new(0, jumpButtonSize, 0, jumpButtonSize)

		self.jumpButton.Position = isSmallScreen and UDim2.new(1, -(jumpButtonSize*1.5-10), 1, -jumpButtonSize - 20) or
			UDim2.new(1, -(jumpButtonSize*1.5-10), 1, -jumpButtonSize * 1.75)

		local touchObject = nil
		self.jumpButton.InputBegan:connect(function(inputObject)
			--A touch that starts elsewhere on the screen will be sent to a frame's InputBegan event
			--if it moves over the frame. So we check that this is actually a new touch (inputObject.UserInputState ~= Enum.UserInputState.Begin)
			if touchObject or inputObject.UserInputType ~= Enum.UserInputType.Touch
				or inputObject.UserInputState ~= Enum.UserInputState.Begin then
				return
			end

			touchObject = inputObject
			self.jumpButton.ImageRectOffset = Vector2.new(146, 146)
			self.isJumping = true
		end)

		local OnInputEnded = function()
			touchObject = nil
			self.isJumping = false
			self.jumpButton.ImageRectOffset = Vector2.new(1, 146)
		end

		self.jumpButton.InputEnded:connect(function(inputObject)
			if inputObject == touchObject then
				OnInputEnded()
			end
		end)

		GuiService.MenuOpened:connect(function()
			if touchObject then
				OnInputEnded()
			end
		end)

		if not self.characterAddedConn then
			self:SetupCharacterAddedFunction()
		end

		self.jumpButton.Parent = self.parentUIFrame
	end

	return TouchJump
end

function _ClickToMoveController()
	--[[ Roblox Services ]]--
	local UserInputService = game:GetService("UserInputService")
	local PathfindingService = game:GetService("PathfindingService")
	local Players = game:GetService("Players")
	local DebrisService = game:GetService('Debris')
	local StarterGui = game:GetService("StarterGui")
	local Workspace = game:GetService("Workspace")
	local CollectionService = game:GetService("CollectionService")
	local GuiService = game:GetService("GuiService")

	--[[ Configuration ]]
	local ShowPath = true
	local PlayFailureAnimation = true
	local UseDirectPath = false
	local UseDirectPathForVehicle = true
	local AgentSizeIncreaseFactor = 1.0
	local UnreachableWaypointTimeout = 8

	--[[ Constants ]]--
	local movementKeys = {
		[Enum.KeyCode.W] = true;
		[Enum.KeyCode.A] = true;
		[Enum.KeyCode.S] = true;
		[Enum.KeyCode.D] = true;
		[Enum.KeyCode.Up] = true;
		[Enum.KeyCode.Down] = true;
	}

	local FFlagUserNavigationClickToMoveSkipPassedWaypointsSuccess, FFlagUserNavigationClickToMoveSkipPassedWaypointsResult = pcall(function() return UserSettings():IsUserFeatureEnabled("UserNavigationClickToMoveSkipPassedWaypoints") end)
	local FFlagUserNavigationClickToMoveSkipPassedWaypoints = FFlagUserNavigationClickToMoveSkipPassedWaypointsSuccess and FFlagUserNavigationClickToMoveSkipPassedWaypointsResult

	local Player = Players.LocalPlayer

	local ClickToMoveDisplay = _ClickToMoveDisplay()

	local ZERO_VECTOR3 = Vector3.new(0,0,0)
	local ALMOST_ZERO = 0.000001


	--------------------------UTIL LIBRARY-------------------------------
	local Utility = {}
	do
		local function FindCharacterAncestor(part)
			if part then
				local humanoid = part:FindFirstChildOfClass("Humanoid")
				if humanoid then
					return part, humanoid
				else
					return FindCharacterAncestor(part.Parent)
				end
			end
		end
		Utility.FindCharacterAncestor = FindCharacterAncestor

		local function Raycast(ray, ignoreNonCollidable, ignoreList)
			ignoreList = ignoreList or {}
			local hitPart, hitPos, hitNorm, hitMat = Workspace:FindPartOnRayWithIgnoreList(ray, ignoreList)
			if hitPart then
				if ignoreNonCollidable and hitPart.CanCollide == false then
					-- We always include character parts so a user can click on another character
					-- to walk to them.
					local _, humanoid = FindCharacterAncestor(hitPart)
					if humanoid == nil then
						table.insert(ignoreList, hitPart)
						return Raycast(ray, ignoreNonCollidable, ignoreList)
					end
				end
				return hitPart, hitPos, hitNorm, hitMat
			end
			return nil, nil
		end
		Utility.Raycast = Raycast
	end

	local humanoidCache = {}
	local function findPlayerHumanoid(player)
		local character = player and player.Character
		if character then
			local resultHumanoid = humanoidCache[player]
			if resultHumanoid and resultHumanoid.Parent == character then
				return resultHumanoid
			else
				humanoidCache[player] = nil -- Bust Old Cache
				local humanoid = character:FindFirstChildOfClass("Humanoid")
				if humanoid then
					humanoidCache[player] = humanoid
				end
				return humanoid
			end
		end
	end

	--------------------------CHARACTER CONTROL-------------------------------
	local CurrentIgnoreList
	local CurrentIgnoreTag = nil

	local TaggedInstanceAddedConnection = nil
	local TaggedInstanceRemovedConnection = nil

	local function GetCharacter()
		return Player and Player.Character
	end

	local function UpdateIgnoreTag(newIgnoreTag)
		if newIgnoreTag == CurrentIgnoreTag then
			return
		end
		if TaggedInstanceAddedConnection then
			TaggedInstanceAddedConnection:Disconnect()
			TaggedInstanceAddedConnection = nil
		end
		if TaggedInstanceRemovedConnection then
			TaggedInstanceRemovedConnection:Disconnect()
			TaggedInstanceRemovedConnection = nil
		end
		CurrentIgnoreTag = newIgnoreTag
		CurrentIgnoreList = {GetCharacter()}
		if CurrentIgnoreTag ~= nil then
			local ignoreParts = CollectionService:GetTagged(CurrentIgnoreTag)
			for _, ignorePart in ipairs(ignoreParts) do
				table.insert(CurrentIgnoreList, ignorePart)
			end
			TaggedInstanceAddedConnection = CollectionService:GetInstanceAddedSignal(
				CurrentIgnoreTag):Connect(function(ignorePart)
				table.insert(CurrentIgnoreList, ignorePart)
			end)
			TaggedInstanceRemovedConnection = CollectionService:GetInstanceRemovedSignal(
				CurrentIgnoreTag):Connect(function(ignorePart)
				for i = 1, #CurrentIgnoreList do
					if CurrentIgnoreList[i] == ignorePart then
						CurrentIgnoreList[i] = CurrentIgnoreList[#CurrentIgnoreList]
						table.remove(CurrentIgnoreList)
						break
					end
				end
			end)
		end
	end

	local function getIgnoreList()
		if CurrentIgnoreList then
			return CurrentIgnoreList
		end
		CurrentIgnoreList = {}
		table.insert(CurrentIgnoreList, GetCharacter())
		return CurrentIgnoreList
	end

	-----------------------------------PATHER--------------------------------------

	local function Pather(endPoint, surfaceNormal, overrideUseDirectPath)
		local this = {}

		local directPathForHumanoid
		local directPathForVehicle
		if overrideUseDirectPath ~= nil then
			directPathForHumanoid = overrideUseDirectPath
			directPathForVehicle = overrideUseDirectPath
		else
			directPathForHumanoid = UseDirectPath
			directPathForVehicle = UseDirectPathForVehicle
		end

		this.Cancelled = false
		this.Started = false

		this.Finished = Instance.new("BindableEvent")
		this.PathFailed = Instance.new("BindableEvent")

		this.PathComputing = false
		this.PathComputed = false

		this.OriginalTargetPoint = endPoint
		this.TargetPoint = endPoint
		this.TargetSurfaceNormal = surfaceNormal

		this.DiedConn = nil
		this.SeatedConn = nil
		this.BlockedConn = nil
		this.TeleportedConn = nil

		this.CurrentPoint = 0

		this.HumanoidOffsetFromPath = ZERO_VECTOR3

		this.CurrentWaypointPosition = nil
		this.CurrentWaypointPlaneNormal = ZERO_VECTOR3
		this.CurrentWaypointPlaneDistance = 0
		this.CurrentWaypointNeedsJump = false;

		this.CurrentHumanoidPosition = ZERO_VECTOR3
		this.CurrentHumanoidVelocity = 0

		this.NextActionMoveDirection = ZERO_VECTOR3
		this.NextActionJump = false

		this.Timeout = 0

		this.Humanoid = findPlayerHumanoid(Player)
		this.OriginPoint = nil
		this.AgentCanFollowPath = false
		this.DirectPath = false
		this.DirectPathRiseFirst = false

		local rootPart = this.Humanoid and this.Humanoid.RootPart
		if rootPart then
			-- Setup origin
			this.OriginPoint = rootPart.CFrame.p

			-- Setup agent
			local agentRadius = 2
			local agentHeight = 5
			local agentCanJump = true

			local seat = this.Humanoid.SeatPart
			if seat and seat:IsA("VehicleSeat") then
				-- Humanoid is seated on a vehicle
				local vehicle = seat:FindFirstAncestorOfClass("Model")
				if vehicle then
					-- Make sure the PrimaryPart is set to the vehicle seat while we compute the extends.
					local tempPrimaryPart = vehicle.PrimaryPart
					vehicle.PrimaryPart = seat

					-- For now, only direct path
					if directPathForVehicle then
						local extents = vehicle:GetExtentsSize()
						agentRadius = AgentSizeIncreaseFactor * 0.5 * math.sqrt(extents.X * extents.X + extents.Z * extents.Z)
						agentHeight = AgentSizeIncreaseFactor * extents.Y
						agentCanJump = false
						this.AgentCanFollowPath = true
						this.DirectPath = directPathForVehicle
					end

					-- Reset PrimaryPart
					vehicle.PrimaryPart = tempPrimaryPart
				end
			else
				local extents = GetCharacter():GetExtentsSize()
				agentRadius = AgentSizeIncreaseFactor * 0.5 * math.sqrt(extents.X * extents.X + extents.Z * extents.Z)
				agentHeight = AgentSizeIncreaseFactor * extents.Y
				agentCanJump = (this.Humanoid.JumpPower > 0)
				this.AgentCanFollowPath = true
				this.DirectPath = directPathForHumanoid
				this.DirectPathRiseFirst = this.Humanoid.Sit
			end

			-- Build path object
			this.pathResult = PathfindingService:CreatePath({AgentRadius = agentRadius, AgentHeight = agentHeight, AgentCanJump = agentCanJump})
		end

		function this:Cleanup()
			if this.stopTraverseFunc then
				this.stopTraverseFunc()
				this.stopTraverseFunc = nil
			end

			if this.MoveToConn then
				this.MoveToConn:Disconnect()
				this.MoveToConn = nil
			end

			if this.BlockedConn then
				this.BlockedConn:Disconnect()
				this.BlockedConn = nil
			end

			if this.DiedConn then
				this.DiedConn:Disconnect()
				this.DiedConn = nil
			end

			if this.SeatedConn then
				this.SeatedConn:Disconnect()
				this.SeatedConn = nil
			end

			if this.TeleportedConn then
				this.TeleportedConn:Disconnect()
				this.TeleportedConn = nil
			end

			this.Started = false
		end

		function this:Cancel()
			this.Cancelled = true
			this:Cleanup()
		end

		function this:IsActive()
			return this.AgentCanFollowPath and this.Started and not this.Cancelled
		end

		function this:OnPathInterrupted()
			-- Stop moving
			this.Cancelled = true
			this:OnPointReached(false)
		end

		function this:ComputePath()
			if this.OriginPoint then
				if this.PathComputed or this.PathComputing then return end
				this.PathComputing = true
				if this.AgentCanFollowPath then
					if this.DirectPath then
						this.pointList = {
							PathWaypoint.new(this.OriginPoint, Enum.PathWaypointAction.Walk),
							PathWaypoint.new(this.TargetPoint, this.DirectPathRiseFirst and Enum.PathWaypointAction.Jump or Enum.PathWaypointAction.Walk)
						}
						this.PathComputed = true
					else
						this.pathResult:ComputeAsync(this.OriginPoint, this.TargetPoint)
						this.pointList = this.pathResult:GetWaypoints()
						this.BlockedConn = this.pathResult.Blocked:Connect(function(blockedIdx) this:OnPathBlocked(blockedIdx) end)
						this.PathComputed = this.pathResult.Status == Enum.PathStatus.Success
					end
				end
				this.PathComputing = false
			end
		end

		function this:IsValidPath()
			this:ComputePath()
			return this.PathComputed and this.AgentCanFollowPath
		end

		this.Recomputing = false
		function this:OnPathBlocked(blockedWaypointIdx)
			local pathBlocked = blockedWaypointIdx >= this.CurrentPoint
			if not pathBlocked or this.Recomputing then
				return
			end

			this.Recomputing = true

			if this.stopTraverseFunc then
				this.stopTraverseFunc()
				this.stopTraverseFunc = nil
			end

			this.OriginPoint = this.Humanoid.RootPart.CFrame.p

			this.pathResult:ComputeAsync(this.OriginPoint, this.TargetPoint)
			this.pointList = this.pathResult:GetWaypoints()
			if #this.pointList > 0 then
				this.HumanoidOffsetFromPath = this.pointList[1].Position - this.OriginPoint
			end
			this.PathComputed = this.pathResult.Status == Enum.PathStatus.Success

			if ShowPath then
				this.stopTraverseFunc, this.setPointFunc = ClickToMoveDisplay.CreatePathDisplay(this.pointList)
			end
			if this.PathComputed then
				this.CurrentPoint = 1 -- The first waypoint is always the start location. Skip it.
				this:OnPointReached(true) -- Move to first point
			else
				this.PathFailed:Fire()
				this:Cleanup()
			end

			this.Recomputing = false
		end

		function this:OnRenderStepped(dt)
			if this.Started and not this.Cancelled then
				-- Check for Timeout (if a waypoint is not reached within the delay, we fail)
				this.Timeout = this.Timeout + dt
				if this.Timeout > UnreachableWaypointTimeout then
					this:OnPointReached(false)
					return
				end

				-- Get Humanoid position and velocity
				this.CurrentHumanoidPosition = this.Humanoid.RootPart.Position + this.HumanoidOffsetFromPath
				this.CurrentHumanoidVelocity = this.Humanoid.RootPart.Velocity

				-- Check if it has reached some waypoints
				while this.Started and this:IsCurrentWaypointReached() do
					this:OnPointReached(true)
				end

				-- If still started, update actions
				if this.Started then
					-- Move action
					this.NextActionMoveDirection = this.CurrentWaypointPosition - this.CurrentHumanoidPosition
					if this.NextActionMoveDirection.Magnitude > ALMOST_ZERO then
						this.NextActionMoveDirection = this.NextActionMoveDirection.Unit
					else
						this.NextActionMoveDirection = ZERO_VECTOR3
					end
					-- Jump action
					if this.CurrentWaypointNeedsJump then
						this.NextActionJump = true
						this.CurrentWaypointNeedsJump = false	-- Request jump only once
					else
						this.NextActionJump = false
					end
				end
			end
		end

		function this:IsCurrentWaypointReached()
			local reached = false

			-- Check we do have a plane, if not, we consider the waypoint reached
			if this.CurrentWaypointPlaneNormal ~= ZERO_VECTOR3 then
				-- Compute distance of Humanoid from destination plane
				local dist = this.CurrentWaypointPlaneNormal:Dot(this.CurrentHumanoidPosition) - this.CurrentWaypointPlaneDistance
				-- Compute the component of the Humanoid velocity that is towards the plane
				local velocity = -this.CurrentWaypointPlaneNormal:Dot(this.CurrentHumanoidVelocity)
				-- Compute the threshold from the destination plane based on Humanoid velocity
				local threshold = math.max(1.0, 0.0625 * velocity)
				-- If we are less then threshold in front of the plane (between 0 and threshold) or if we are behing the plane (less then 0), we consider we reached it
				reached = dist < threshold
			else
				reached = true
			end

			if reached then
				this.CurrentWaypointPosition = nil
				this.CurrentWaypointPlaneNormal	= ZERO_VECTOR3
				this.CurrentWaypointPlaneDistance = 0
			end

			return reached
		end

		function this:OnPointReached(reached)

			if reached and not this.Cancelled then
				-- First, destroyed the current displayed waypoint
				if this.setPointFunc then
					this.setPointFunc(this.CurrentPoint)
				end

				local nextWaypointIdx = this.CurrentPoint + 1

				if nextWaypointIdx > #this.pointList then
					-- End of path reached
					if this.stopTraverseFunc then
						this.stopTraverseFunc()
					end
					this.Finished:Fire()
					this:Cleanup()
				else
					local currentWaypoint = this.pointList[this.CurrentPoint]
					local nextWaypoint = this.pointList[nextWaypointIdx]

					-- If airborne, only allow to keep moving
					-- if nextWaypoint.Action ~= Jump, or path mantains a direction
					-- Otherwise, wait until the humanoid gets to the ground
					local currentState = this.Humanoid:GetState()
					local isInAir = currentState == Enum.HumanoidStateType.FallingDown
						or currentState == Enum.HumanoidStateType.Freefall
						or currentState == Enum.HumanoidStateType.Jumping

					if isInAir then
						local shouldWaitForGround = nextWaypoint.Action == Enum.PathWaypointAction.Jump
						if not shouldWaitForGround and this.CurrentPoint > 1 then
							local prevWaypoint = this.pointList[this.CurrentPoint - 1]

							local prevDir = currentWaypoint.Position - prevWaypoint.Position
							local currDir = nextWaypoint.Position - currentWaypoint.Position

							local prevDirXZ = Vector2.new(prevDir.x, prevDir.z).Unit
							local currDirXZ = Vector2.new(currDir.x, currDir.z).Unit

							local THRESHOLD_COS = 0.996 -- ~cos(5 degrees)
							shouldWaitForGround = prevDirXZ:Dot(currDirXZ) < THRESHOLD_COS
						end

						if shouldWaitForGround then
							this.Humanoid.FreeFalling:Wait()

							-- Give time to the humanoid's state to change
							-- Otherwise, the jump flag in Humanoid
							-- will be reset by the state change
							wait(0.1)
						end
					end

					-- Move to the next point
					if FFlagUserNavigationClickToMoveSkipPassedWaypoints then
						this:MoveToNextWayPoint(currentWaypoint, nextWaypoint, nextWaypointIdx)
					else
						if this.setPointFunc then
							this.setPointFunc(nextWaypointIdx)
						end
						if nextWaypoint.Action == Enum.PathWaypointAction.Jump then
							this.Humanoid.Jump = true
						end
						this.Humanoid:MoveTo(nextWaypoint.Position)

						this.CurrentPoint = nextWaypointIdx
					end
				end
			else
				this.PathFailed:Fire()
				this:Cleanup()
			end
		end

		function this:MoveToNextWayPoint(currentWaypoint, nextWaypoint, nextWaypointIdx)
			-- Build next destination plane
			-- (plane normal is perpendicular to the y plane and is from next waypoint towards current one (provided the two waypoints are not at the same location))
			-- (plane location is at next waypoint)
			this.CurrentWaypointPlaneNormal = currentWaypoint.Position - nextWaypoint.Position
			this.CurrentWaypointPlaneNormal = Vector3.new(this.CurrentWaypointPlaneNormal.X, 0, this.CurrentWaypointPlaneNormal.Z)
			if this.CurrentWaypointPlaneNormal.Magnitude > ALMOST_ZERO then
				this.CurrentWaypointPlaneNormal	= this.CurrentWaypointPlaneNormal.Unit
				this.CurrentWaypointPlaneDistance = this.CurrentWaypointPlaneNormal:Dot(nextWaypoint.Position)
			else
				-- Next waypoint is the same as current waypoint so no plane
				this.CurrentWaypointPlaneNormal	= ZERO_VECTOR3
				this.CurrentWaypointPlaneDistance = 0
			end

			-- Should we jump
			this.CurrentWaypointNeedsJump = nextWaypoint.Action == Enum.PathWaypointAction.Jump;

			-- Remember next waypoint position
			this.CurrentWaypointPosition = nextWaypoint.Position

			-- Move to next point
			this.CurrentPoint = nextWaypointIdx

			-- Finally reset Timeout
			this.Timeout = 0
		end

		function this:Start(overrideShowPath)
			if not this.AgentCanFollowPath then
				this.PathFailed:Fire()
				return
			end

			if this.Started then return end
			this.Started = true

			ClickToMoveDisplay.CancelFailureAnimation()

			if ShowPath then
				if overrideShowPath == nil or overrideShowPath then
					this.stopTraverseFunc, this.setPointFunc = ClickToMoveDisplay.CreatePathDisplay(this.pointList, this.OriginalTargetPoint)
				end
			end

			if #this.pointList > 0 then
				-- Determine the humanoid offset from the path's first point
				-- Offset of the first waypoint from the path's origin point
				this.HumanoidOffsetFromPath = Vector3.new(0, this.pointList[1].Position.Y - this.OriginPoint.Y, 0)

				-- As well as its current position and velocity
				this.CurrentHumanoidPosition = this.Humanoid.RootPart.Position + this.HumanoidOffsetFromPath
				this.CurrentHumanoidVelocity = this.Humanoid.RootPart.Velocity

				-- Connect to events
				this.SeatedConn = this.Humanoid.Seated:Connect(function(isSeated, seat) this:OnPathInterrupted() end)
				this.DiedConn = this.Humanoid.Died:Connect(function() this:OnPathInterrupted() end)
				this.TeleportedConn = this.Humanoid.RootPart:GetPropertyChangedSignal("CFrame"):Connect(function() this:OnPathInterrupted() end)

				-- Actually start
				this.CurrentPoint = 1 -- The first waypoint is always the start location. Skip it.
				this:OnPointReached(true) -- Move to first point
			else
				this.PathFailed:Fire()
				if this.stopTraverseFunc then
					this.stopTraverseFunc()
				end
			end
		end

		--We always raycast to the ground in the case that the user clicked a wall.
		local offsetPoint = this.TargetPoint + this.TargetSurfaceNormal*1.5
		local ray = Ray.new(offsetPoint, Vector3.new(0,-1,0)*50)
		local newHitPart, newHitPos = Workspace:FindPartOnRayWithIgnoreList(ray, getIgnoreList())
		if newHitPart then
			this.TargetPoint = newHitPos
		end
		this:ComputePath()

		return this
	end

	-------------------------------------------------------------------------

	local function CheckAlive()
		local humanoid = findPlayerHumanoid(Player)
		return humanoid ~= nil and humanoid.Health > 0
	end

	local function GetEquippedTool(character)
		if character ~= nil then
			for _, child in pairs(character:GetChildren()) do
				if child:IsA('Tool') then
					return child
				end
			end
		end
	end

	local ExistingPather = nil
	local ExistingIndicator = nil
	local PathCompleteListener = nil
	local PathFailedListener = nil

	local function CleanupPath()
		if ExistingPather then
			ExistingPather:Cancel()
			ExistingPather = nil
		end
		if PathCompleteListener then
			PathCompleteListener:Disconnect()
			PathCompleteListener = nil
		end
		if PathFailedListener then
			PathFailedListener:Disconnect()
			PathFailedListener = nil
		end
		if ExistingIndicator then
			ExistingIndicator:Destroy()
		end
	end

	local function HandleMoveTo(thisPather, hitPt, hitChar, character, overrideShowPath)
		if ExistingPather then
			CleanupPath()
		end
		ExistingPather = thisPather
		thisPather:Start(overrideShowPath)

		PathCompleteListener = thisPather.Finished.Event:Connect(function()
			CleanupPath()
			if hitChar then
				local currentWeapon = GetEquippedTool(character)
				if currentWeapon then
					currentWeapon:Activate()
				end
			end
		end)
		PathFailedListener = thisPather.PathFailed.Event:Connect(function()
			CleanupPath()
			if overrideShowPath == nil or overrideShowPath then
				local shouldPlayFailureAnim = PlayFailureAnimation and not (ExistingPather and ExistingPather:IsActive())
				if shouldPlayFailureAnim then
					ClickToMoveDisplay.PlayFailureAnimation()
				end
				ClickToMoveDisplay.DisplayFailureWaypoint(hitPt)
			end
		end)
	end

	local function ShowPathFailedFeedback(hitPt)
		if ExistingPather and ExistingPather:IsActive() then
			ExistingPather:Cancel()
		end
		if PlayFailureAnimation then
			ClickToMoveDisplay.PlayFailureAnimation()
		end
		ClickToMoveDisplay.DisplayFailureWaypoint(hitPt)
	end

	function OnTap(tapPositions, goToPoint, wasTouchTap)
		-- Good to remember if this is the latest tap event
		local camera = Workspace.CurrentCamera
		local character = Player.Character

		if not CheckAlive() then return end

		-- This is a path tap position
		if #tapPositions == 1 or goToPoint then
			if camera then
				local unitRay = camera:ScreenPointToRay(tapPositions[1].x, tapPositions[1].y)
				local ray = Ray.new(unitRay.Origin, unitRay.Direction*1000)

				local myHumanoid = findPlayerHumanoid(Player)
				local hitPart, hitPt, hitNormal = Utility.Raycast(ray, true, getIgnoreList())

				local hitChar, hitHumanoid = Utility.FindCharacterAncestor(hitPart)
				if wasTouchTap and hitHumanoid and StarterGui:GetCore("AvatarContextMenuEnabled") then
					local clickedPlayer = Players:GetPlayerFromCharacter(hitHumanoid.Parent)
					if clickedPlayer then
						CleanupPath()
						return
					end
				end
				if goToPoint then
					hitPt = goToPoint
					hitChar = nil
				end
				if hitPt and character then
					-- Clean up current path
					CleanupPath()
					local thisPather = Pather(hitPt, hitNormal)
					if thisPather:IsValidPath() then
						HandleMoveTo(thisPather, hitPt, hitChar, character)
					else
						-- Clean up
						thisPather:Cleanup()
						-- Feedback here for when we don't have a good path
						ShowPathFailedFeedback(hitPt)
					end
				end
			end
		elseif #tapPositions >= 2 then
			if camera then
				-- Do shoot
				local currentWeapon = GetEquippedTool(character)
				if currentWeapon then
					currentWeapon:Activate()
				end
			end
		end
	end

	local function DisconnectEvent(event)
		if event then
			event:Disconnect()
		end
	end

	--[[ The ClickToMove Controller Class ]]--
	local KeyboardController = _Keyboard()
	local ClickToMove = setmetatable({}, KeyboardController)
	ClickToMove.__index = ClickToMove

	function ClickToMove.new(CONTROL_ACTION_PRIORITY)
		local self = setmetatable(KeyboardController.new(CONTROL_ACTION_PRIORITY), ClickToMove)

		self.fingerTouches = {}
		self.numUnsunkTouches = 0
		-- PC simulation
		self.mouse1Down = tick()
		self.mouse1DownPos = Vector2.new()
		self.mouse2DownTime = tick()
		self.mouse2DownPos = Vector2.new()
		self.mouse2UpTime = tick()

		self.keyboardMoveVector = ZERO_VECTOR3

		self.tapConn = nil
		self.inputBeganConn = nil
		self.inputChangedConn = nil
		self.inputEndedConn = nil
		self.humanoidDiedConn = nil
		self.characterChildAddedConn = nil
		self.onCharacterAddedConn = nil
		self.characterChildRemovedConn = nil
		self.renderSteppedConn = nil
		self.menuOpenedConnection = nil

		self.running = false

		self.wasdEnabled = false

		return self
	end

	function ClickToMove:DisconnectEvents()
		DisconnectEvent(self.tapConn)
		DisconnectEvent(self.inputBeganConn)
		DisconnectEvent(self.inputChangedConn)
		DisconnectEvent(self.inputEndedConn)
		DisconnectEvent(self.humanoidDiedConn)
		DisconnectEvent(self.characterChildAddedConn)
		DisconnectEvent(self.onCharacterAddedConn)
		DisconnectEvent(self.renderSteppedConn)
		DisconnectEvent(self.characterChildRemovedConn)
		DisconnectEvent(self.menuOpenedConnection)
	end

	function ClickToMove:OnTouchBegan(input, processed)
		if self.fingerTouches[input] == nil and not processed then
			self.numUnsunkTouches = self.numUnsunkTouches + 1
		end
		self.fingerTouches[input] = processed
	end

	function ClickToMove:OnTouchChanged(input, processed)
		if self.fingerTouches[input] == nil then
			self.fingerTouches[input] = processed
			if not processed then
				self.numUnsunkTouches = self.numUnsunkTouches + 1
			end
		end
	end

	function ClickToMove:OnTouchEnded(input, processed)
		if self.fingerTouches[input] ~= nil and self.fingerTouches[input] == false then
			self.numUnsunkTouches = self.numUnsunkTouches - 1
		end
		self.fingerTouches[input] = nil
	end


	function ClickToMove:OnCharacterAdded(character)
		self:DisconnectEvents()

		self.inputBeganConn = UserInputService.InputBegan:Connect(function(input, processed)
			if input.UserInputType == Enum.UserInputType.Touch then
				self:OnTouchBegan(input, processed)
			end

			-- Cancel path when you use the keyboard controls if wasd is enabled.
			if self.wasdEnabled and processed == false and input.UserInputType == Enum.UserInputType.Keyboard
				and movementKeys[input.KeyCode] then
				CleanupPath()
				ClickToMoveDisplay.CancelFailureAnimation()
			end
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				self.mouse1DownTime = tick()
				self.mouse1DownPos = input.Position
			end
			if input.UserInputType == Enum.UserInputType.MouseButton2 then
				self.mouse2DownTime = tick()
				self.mouse2DownPos = input.Position
			end
		end)

		self.inputChangedConn = UserInputService.InputChanged:Connect(function(input, processed)
			if input.UserInputType == Enum.UserInputType.Touch then
				self:OnTouchChanged(input, processed)
			end
		end)

		self.inputEndedConn = UserInputService.InputEnded:Connect(function(input, processed)
			if input.UserInputType == Enum.UserInputType.Touch then
				self:OnTouchEnded(input, processed)
			end

			if input.UserInputType == Enum.UserInputType.MouseButton2 then
				self.mouse2UpTime = tick()
				local currPos = input.Position
				-- We allow click to move during path following or if there is no keyboard movement
				local allowed = ExistingPather or self.keyboardMoveVector.Magnitude <= 0
				if self.mouse2UpTime - self.mouse2DownTime < 0.25 and (currPos - self.mouse2DownPos).magnitude < 5 and allowed then
					local positions = {currPos}
					OnTap(positions)
				end
			end
		end)

		self.tapConn = UserInputService.TouchTap:Connect(function(touchPositions, processed)
			if not processed then
				OnTap(touchPositions, nil, true)
			end
		end)

		self.menuOpenedConnection = GuiService.MenuOpened:Connect(function()
			CleanupPath()
		end)

		local function OnCharacterChildAdded(child)
			if UserInputService.TouchEnabled then
				if child:IsA('Tool') then
					child.ManualActivationOnly = true
				end
			end
			if child:IsA('Humanoid') then
				DisconnectEvent(self.humanoidDiedConn)
				self.humanoidDiedConn = child.Died:Connect(function()
					if ExistingIndicator then
						DebrisService:AddItem(ExistingIndicator.Model, 1)
					end
				end)
			end
		end

		self.characterChildAddedConn = character.ChildAdded:Connect(function(child)
			OnCharacterChildAdded(child)
		end)
		self.characterChildRemovedConn = character.ChildRemoved:Connect(function(child)
			if UserInputService.TouchEnabled then
				if child:IsA('Tool') then
					child.ManualActivationOnly = false
				end
			end
		end)
		for _, child in pairs(character:GetChildren()) do
			OnCharacterChildAdded(child)
		end
	end

	function ClickToMove:Start()
		self:Enable(true)
	end

	function ClickToMove:Stop()
		self:Enable(false)
	end

	function ClickToMove:CleanupPath()
		CleanupPath()
	end

	function ClickToMove:Enable(enable, enableWASD, touchJumpController)
		if enable then
			if not self.running then
				if Player.Character then -- retro-listen
					self:OnCharacterAdded(Player.Character)
				end
				self.onCharacterAddedConn = Player.CharacterAdded:Connect(function(char)
					self:OnCharacterAdded(char)
				end)
				self.running = true
			end
			self.touchJumpController = touchJumpController
			if self.touchJumpController then
				self.touchJumpController:Enable(self.jumpEnabled)
			end
		else
			if self.running then
				self:DisconnectEvents()
				CleanupPath()
				-- Restore tool activation on shutdown
				if UserInputService.TouchEnabled then
					local character = Player.Character
					if character then
						for _, child in pairs(character:GetChildren()) do
							if child:IsA('Tool') then
								child.ManualActivationOnly = false
							end
						end
					end
				end
				self.running = false
			end
			if self.touchJumpController and not self.jumpEnabled then
				self.touchJumpController:Enable(true)
			end
			self.touchJumpController = nil
		end

		-- Extension for initializing Keyboard input as this class now derives from Keyboard
		if UserInputService.KeyboardEnabled and enable ~= self.enabled then

			self.forwardValue  = 0
			self.backwardValue = 0
			self.leftValue = 0
			self.rightValue = 0

			self.moveVector = ZERO_VECTOR3

			if enable then
				self:BindContextActions()
				self:ConnectFocusEventListeners()
			else
				self:UnbindContextActions()
				self:DisconnectFocusEventListeners()
			end
		end

		self.wasdEnabled = enable and enableWASD or false
		self.enabled = enable
	end

	function ClickToMove:OnRenderStepped(dt)
		-- Reset jump
		self.isJumping = false

		-- Handle Pather
		if ExistingPather then
			-- Let the Pather update
			ExistingPather:OnRenderStepped(dt)

			-- If we still have a Pather, set the resulting actions
			if ExistingPather then
				-- Setup move (NOT relative to camera)
				self.moveVector = ExistingPather.NextActionMoveDirection
				self.moveVectorIsCameraRelative = false

				-- Setup jump (but do NOT prevent the base Keayboard class from requesting jumps as well)
				if ExistingPather.NextActionJump then
					self.isJumping = true
				end
			else
				self.moveVector = self.keyboardMoveVector
				self.moveVectorIsCameraRelative = true
			end
		else
			self.moveVector = self.keyboardMoveVector
			self.moveVectorIsCameraRelative = true
		end

		-- Handle Keyboard's jump
		if self.jumpRequested then
			self.isJumping = true
		end
	end

	-- Overrides Keyboard:UpdateMovement(inputState) to conditionally consider self.wasdEnabled and let OnRenderStepped handle the movement
	function ClickToMove:UpdateMovement(inputState)
		if inputState == Enum.UserInputState.Cancel then
			self.keyboardMoveVector = ZERO_VECTOR3
		elseif self.wasdEnabled then
			self.keyboardMoveVector = Vector3.new(self.leftValue + self.rightValue, 0, self.forwardValue + self.backwardValue)
		end
	end

	-- Overrides Keyboard:UpdateJump() because jump is handled in OnRenderStepped
	function ClickToMove:UpdateJump()
		-- Nothing to do (handled in OnRenderStepped)
	end

	--Public developer facing functions
	function ClickToMove:SetShowPath(value)
		ShowPath = value
	end

	function ClickToMove:GetShowPath()
		return ShowPath
	end

	function ClickToMove:SetWaypointTexture(texture)
		ClickToMoveDisplay.SetWaypointTexture(texture)
	end

	function ClickToMove:GetWaypointTexture()
		return ClickToMoveDisplay.GetWaypointTexture()
	end

	function ClickToMove:SetWaypointRadius(radius)
		ClickToMoveDisplay.SetWaypointRadius(radius)
	end

	function ClickToMove:GetWaypointRadius()
		return ClickToMoveDisplay.GetWaypointRadius()
	end

	function ClickToMove:SetEndWaypointTexture(texture)
		ClickToMoveDisplay.SetEndWaypointTexture(texture)
	end

	function ClickToMove:GetEndWaypointTexture()
		return ClickToMoveDisplay.GetEndWaypointTexture()
	end

	function ClickToMove:SetWaypointsAlwaysOnTop(alwaysOnTop)
		ClickToMoveDisplay.SetWaypointsAlwaysOnTop(alwaysOnTop)
	end

	function ClickToMove:GetWaypointsAlwaysOnTop()
		return ClickToMoveDisplay.GetWaypointsAlwaysOnTop()
	end

	function ClickToMove:SetFailureAnimationEnabled(enabled)
		PlayFailureAnimation = enabled
	end

	function ClickToMove:GetFailureAnimationEnabled()
		return PlayFailureAnimation
	end

	function ClickToMove:SetIgnoredPartsTag(tag)
		UpdateIgnoreTag(tag)
	end

	function ClickToMove:GetIgnoredPartsTag()
		return CurrentIgnoreTag
	end

	function ClickToMove:SetUseDirectPath(directPath)
		UseDirectPath = directPath
	end

	function ClickToMove:GetUseDirectPath()
		return UseDirectPath
	end

	function ClickToMove:SetAgentSizeIncreaseFactor(increaseFactorPercent)
		AgentSizeIncreaseFactor = 1.0 + (increaseFactorPercent / 100.0)
	end

	function ClickToMove:GetAgentSizeIncreaseFactor()
		return (AgentSizeIncreaseFactor - 1.0) * 100.0
	end

	function ClickToMove:SetUnreachableWaypointTimeout(timeoutInSec)
		UnreachableWaypointTimeout = timeoutInSec
	end

	function ClickToMove:GetUnreachableWaypointTimeout()
		return UnreachableWaypointTimeout
	end

	function ClickToMove:SetUserJumpEnabled(jumpEnabled)
		self.jumpEnabled = jumpEnabled
		if self.touchJumpController then
			self.touchJumpController:Enable(jumpEnabled)
		end
	end

	function ClickToMove:GetUserJumpEnabled()
		return self.jumpEnabled
	end

	function ClickToMove:MoveTo(position, showPath, useDirectPath)
		local character = Player.Character
		if character == nil then
			return false
		end
		local thisPather = Pather(position, Vector3.new(0, 1, 0), useDirectPath)
		if thisPather and thisPather:IsValidPath() then
			HandleMoveTo(thisPather, position, nil, character, showPath)
			return true
		end
		return false
	end

	return ClickToMove
end

function _TouchThumbstick()
	local Players = game:GetService("Players")
	local GuiService = game:GetService("GuiService")
	local UserInputService = game:GetService("UserInputService")
	--[[ Constants ]]--
	local ZERO_VECTOR3 = Vector3.new(0,0,0)
	local TOUCH_CONTROL_SHEET = "rbxasset://textures/ui/TouchControlsSheet.png"
	--[[ The Module ]]--
	local BaseCharacterController = _BaseCharacterController()
	local TouchThumbstick = setmetatable({}, BaseCharacterController)
	TouchThumbstick.__index = TouchThumbstick
	function TouchThumbstick.new()
		local self = setmetatable(BaseCharacterController.new(), TouchThumbstick)

		self.isFollowStick = false

		self.thumbstickFrame = nil
		self.moveTouchObject = nil
		self.onTouchMovedConn = nil
		self.onTouchEndedConn = nil
		self.screenPos = nil
		self.stickImage = nil
		self.thumbstickSize = nil -- Float

		return self
	end
	function TouchThumbstick:Enable(enable, uiParentFrame)
		if enable == nil then return false end			-- If nil, return false (invalid argument)
		enable = enable and true or false				-- Force anything non-nil to boolean before comparison
		if self.enabled == enable then return true end	-- If no state change, return true indicating already in requested state

		self.moveVector = ZERO_VECTOR3
		self.isJumping = false

		if enable then
			-- Enable
			if not self.thumbstickFrame then
				self:Create(uiParentFrame)
			end
			self.thumbstickFrame.Visible = true
		else 
			-- Disable
			self.thumbstickFrame.Visible = false
			self:OnInputEnded()
		end
		self.enabled = enable
	end
	function TouchThumbstick:OnInputEnded()
		self.thumbstickFrame.Position = self.screenPos
		self.stickImage.Position = UDim2.new(0, self.thumbstickFrame.Size.X.Offset/2 - self.thumbstickSize/4, 0, self.thumbstickFrame.Size.Y.Offset/2 - self.thumbstickSize/4)

		self.moveVector = ZERO_VECTOR3
		self.isJumping = false
		self.thumbstickFrame.Position = self.screenPos
		self.moveTouchObject = nil
	end
	function TouchThumbstick:Create(parentFrame)

		if self.thumbstickFrame then
			self.thumbstickFrame:Destroy()
			self.thumbstickFrame = nil
			if self.onTouchMovedConn then
				self.onTouchMovedConn:Disconnect()
				self.onTouchMovedConn = nil
			end
			if self.onTouchEndedConn then
				self.onTouchEndedConn:Disconnect()
				self.onTouchEndedConn = nil
			end
		end

		local minAxis = math.min(parentFrame.AbsoluteSize.x, parentFrame.AbsoluteSize.y)
		local isSmallScreen = minAxis <= 500
		self.thumbstickSize = isSmallScreen and 70 or 120
		self.screenPos = isSmallScreen and UDim2.new(0, (self.thumbstickSize/2) - 10, 1, -self.thumbstickSize - 20) or
			UDim2.new(0, self.thumbstickSize/2, 1, -self.thumbstickSize * 1.75)

		self.thumbstickFrame = Instance.new("Frame")
		self.thumbstickFrame.Name = "ThumbstickFrame"
		self.thumbstickFrame.Active = true
		self.thumbstickFrame.Visible = false
		self.thumbstickFrame.Size = UDim2.new(0, self.thumbstickSize, 0, self.thumbstickSize)
		self.thumbstickFrame.Position = self.screenPos
		self.thumbstickFrame.BackgroundTransparency = 1

		local outerImage = Instance.new("ImageLabel")
		outerImage.Name = "OuterImage"
		outerImage.Image = TOUCH_CONTROL_SHEET
		outerImage.ImageRectOffset = Vector2.new()
		outerImage.ImageRectSize = Vector2.new(220, 220)
		outerImage.BackgroundTransparency = 1
		outerImage.Size = UDim2.new(0, self.thumbstickSize, 0, self.thumbstickSize)
		outerImage.Position = UDim2.new(0, 0, 0, 0)
		outerImage.Parent = self.thumbstickFrame

		self.stickImage = Instance.new("ImageLabel")
		self.stickImage.Name = "StickImage"
		self.stickImage.Image = TOUCH_CONTROL_SHEET
		self.stickImage.ImageRectOffset = Vector2.new(220, 0)
		self.stickImage.ImageRectSize = Vector2.new(111, 111)
		self.stickImage.BackgroundTransparency = 1
		self.stickImage.Size = UDim2.new(0, self.thumbstickSize/2, 0, self.thumbstickSize/2)
		self.stickImage.Position = UDim2.new(0, self.thumbstickSize/2 - self.thumbstickSize/4, 0, self.thumbstickSize/2 - self.thumbstickSize/4)
		self.stickImage.ZIndex = 2
		self.stickImage.Parent = self.thumbstickFrame

		local centerPosition = nil
		local deadZone = 0.05

		local function DoMove(direction)

			local currentMoveVector = direction / (self.thumbstickSize/2)

			-- Scaled Radial Dead Zone
			local inputAxisMagnitude = currentMoveVector.magnitude
			if inputAxisMagnitude < deadZone then
				currentMoveVector = Vector3.new()
			else
				currentMoveVector = currentMoveVector.unit * ((inputAxisMagnitude - deadZone) / (1 - deadZone))
				-- NOTE: Making currentMoveVector a unit vector will cause the player to instantly go max speed
				-- must check for zero length vector is using unit
				currentMoveVector = Vector3.new(currentMoveVector.x, 0, currentMoveVector.y)
			end

			self.moveVector = currentMoveVector
		end

		local function MoveStick(pos)
			local relativePosition = Vector2.new(pos.x - centerPosition.x, pos.y - centerPosition.y)
			local length = relativePosition.magnitude
			local maxLength = self.thumbstickFrame.AbsoluteSize.x/2
			if self.isFollowStick and length > maxLength then
				local offset = relativePosition.unit * maxLength
				self.thumbstickFrame.Position = UDim2.new(
					0, pos.x - self.thumbstickFrame.AbsoluteSize.x/2 - offset.x,
					0, pos.y - self.thumbstickFrame.AbsoluteSize.y/2 - offset.y)
			else
				length = math.min(length, maxLength)
				relativePosition = relativePosition.unit * length
			end
			self.stickImage.Position = UDim2.new(0, relativePosition.x + self.stickImage.AbsoluteSize.x/2, 0, relativePosition.y + self.stickImage.AbsoluteSize.y/2)
		end

		-- input connections
		self.thumbstickFrame.InputBegan:Connect(function(inputObject)
			--A touch that starts elsewhere on the screen will be sent to a frame's InputBegan event
			--if it moves over the frame. So we check that this is actually a new touch (inputObject.UserInputState ~= Enum.UserInputState.Begin)
			if self.moveTouchObject or inputObject.UserInputType ~= Enum.UserInputType.Touch
				or inputObject.UserInputState ~= Enum.UserInputState.Begin then
				return
			end

			self.moveTouchObject = inputObject
			self.thumbstickFrame.Position = UDim2.new(0, inputObject.Position.x - self.thumbstickFrame.Size.X.Offset/2, 0, inputObject.Position.y - self.thumbstickFrame.Size.Y.Offset/2)
			centerPosition = Vector2.new(self.thumbstickFrame.AbsolutePosition.x + self.thumbstickFrame.AbsoluteSize.x/2,
				self.thumbstickFrame.AbsolutePosition.y + self.thumbstickFrame.AbsoluteSize.y/2)
			local direction = Vector2.new(inputObject.Position.x - centerPosition.x, inputObject.Position.y - centerPosition.y)
		end)

		self.onTouchMovedConn = UserInputService.TouchMoved:Connect(function(inputObject, isProcessed)
			if inputObject == self.moveTouchObject then
				centerPosition = Vector2.new(self.thumbstickFrame.AbsolutePosition.x + self.thumbstickFrame.AbsoluteSize.x/2,
					self.thumbstickFrame.AbsolutePosition.y + self.thumbstickFrame.AbsoluteSize.y/2)
				local direction = Vector2.new(inputObject.Position.x - centerPosition.x, inputObject.Position.y - centerPosition.y)
				DoMove(direction)
				MoveStick(inputObject.Position)
			end
		end)

		self.onTouchEndedConn = UserInputService.TouchEnded:Connect(function(inputObject, isProcessed)
			if inputObject == self.moveTouchObject then
				self:OnInputEnded()
			end
		end)

		GuiService.MenuOpened:Connect(function()
			if self.moveTouchObject then
				self:OnInputEnded()
			end
		end)	

		self.thumbstickFrame.Parent = parentFrame
	end
	return TouchThumbstick
end

function _DynamicThumbstick()
	local ZERO_VECTOR3 = Vector3.new(0,0,0)
	local TOUCH_CONTROLS_SHEET = "rbxasset://textures/ui/Input/TouchControlsSheetV2.png"

	local DYNAMIC_THUMBSTICK_ACTION_NAME = "DynamicThumbstickAction"
	local DYNAMIC_THUMBSTICK_ACTION_PRIORITY = Enum.ContextActionPriority.High.Value

	local MIDDLE_TRANSPARENCIES = {
		1 - 0.89,
		1 - 0.70,
		1 - 0.60,
		1 - 0.50,
		1 - 0.40,
		1 - 0.30,
		1 - 0.25
	}
	local NUM_MIDDLE_IMAGES = #MIDDLE_TRANSPARENCIES

	local FADE_IN_OUT_BACKGROUND = true
	local FADE_IN_OUT_MAX_ALPHA = 0.35

	local FADE_IN_OUT_HALF_DURATION_DEFAULT = 0.3
	local FADE_IN_OUT_BALANCE_DEFAULT = 0.5
	local ThumbstickFadeTweenInfo = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)

	local Players = game:GetService("Players")
	local GuiService = game:GetService("GuiService")
	local UserInputService = game:GetService("UserInputService")
	local ContextActionService = game:GetService("ContextActionService")
	local RunService = game:GetService("RunService")
	local TweenService = game:GetService("TweenService")

	local LocalPlayer = Players.LocalPlayer
	if not LocalPlayer then
		Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
		LocalPlayer = Players.LocalPlayer
	end

	--[[ The Module ]]--
	local BaseCharacterController = _BaseCharacterController()
	local DynamicThumbstick = setmetatable({}, BaseCharacterController)
	DynamicThumbstick.__index = DynamicThumbstick

	function DynamicThumbstick.new()
		local self = setmetatable(BaseCharacterController.new(), DynamicThumbstick)

		self.moveTouchObject = nil
		self.moveTouchLockedIn = false
		self.moveTouchFirstChanged = false
		self.moveTouchStartPosition = nil

		self.startImage = nil
		self.endImage = nil
		self.middleImages = {}

		self.startImageFadeTween = nil
		self.endImageFadeTween = nil
		self.middleImageFadeTweens = {}

		self.isFirstTouch = true

		self.thumbstickFrame = nil

		self.onRenderSteppedConn = nil

		self.fadeInAndOutBalance = FADE_IN_OUT_BALANCE_DEFAULT
		self.fadeInAndOutHalfDuration = FADE_IN_OUT_HALF_DURATION_DEFAULT
		self.hasFadedBackgroundInPortrait = false
		self.hasFadedBackgroundInLandscape = false

		self.tweenInAlphaStart = nil
		self.tweenOutAlphaStart = nil

		return self
	end

	-- Note: Overrides base class GetIsJumping with get-and-clear behavior to do a single jump
	-- rather than sustained jumping. This is only to preserve the current behavior through the refactor.
	function DynamicThumbstick:GetIsJumping()
		local wasJumping = self.isJumping
		self.isJumping = false
		return wasJumping
	end

	function DynamicThumbstick:Enable(enable, uiParentFrame)
		if enable == nil then return false end			-- If nil, return false (invalid argument)
		enable = enable and true or false				-- Force anything non-nil to boolean before comparison
		if self.enabled == enable then return true end	-- If no state change, return true indicating already in requested state

		if enable then
			-- Enable
			if not self.thumbstickFrame then
				self:Create(uiParentFrame)
			end

			self:BindContextActions()
		else
			ContextActionService:UnbindAction(DYNAMIC_THUMBSTICK_ACTION_NAME)
			-- Disable
			self:OnInputEnded() -- Cleanup
		end

		self.enabled = enable
		self.thumbstickFrame.Visible = enable
	end

	-- Was called OnMoveTouchEnded in previous version
	function DynamicThumbstick:OnInputEnded()
		self.moveTouchObject = nil
		self.moveVector = ZERO_VECTOR3
		self:FadeThumbstick(false)
	end

	function DynamicThumbstick:FadeThumbstick(visible)
		if not visible and self.moveTouchObject then
			return
		end
		if self.isFirstTouch then return end

		if self.startImageFadeTween then
			self.startImageFadeTween:Cancel()
		end
		if self.endImageFadeTween then
			self.endImageFadeTween:Cancel()
		end
		for i = 1, #self.middleImages do
			if self.middleImageFadeTweens[i] then
				self.middleImageFadeTweens[i]:Cancel()
			end
		end

		if visible then
			self.startImageFadeTween = TweenService:Create(self.startImage, ThumbstickFadeTweenInfo, { ImageTransparency = 0 })
			self.startImageFadeTween:Play()

			self.endImageFadeTween = TweenService:Create(self.endImage, ThumbstickFadeTweenInfo, { ImageTransparency = 0.2 })
			self.endImageFadeTween:Play()

			for i = 1, #self.middleImages do
				self.middleImageFadeTweens[i] = TweenService:Create(self.middleImages[i], ThumbstickFadeTweenInfo, { ImageTransparency = MIDDLE_TRANSPARENCIES[i] })
				self.middleImageFadeTweens[i]:Play()
			end
		else
			self.startImageFadeTween = TweenService:Create(self.startImage, ThumbstickFadeTweenInfo, { ImageTransparency = 1 })
			self.startImageFadeTween:Play()

			self.endImageFadeTween = TweenService:Create(self.endImage, ThumbstickFadeTweenInfo, { ImageTransparency = 1 })
			self.endImageFadeTween:Play()

			for i = 1, #self.middleImages do
				self.middleImageFadeTweens[i] = TweenService:Create(self.middleImages[i], ThumbstickFadeTweenInfo, { ImageTransparency = 1 })
				self.middleImageFadeTweens[i]:Play()
			end
		end
	end

	function DynamicThumbstick:FadeThumbstickFrame(fadeDuration, fadeRatio)
		self.fadeInAndOutHalfDuration = fadeDuration * 0.5
		self.fadeInAndOutBalance = fadeRatio
		self.tweenInAlphaStart = tick()
	end

	function DynamicThumbstick:InputInFrame(inputObject)
		local frameCornerTopLeft = self.thumbstickFrame.AbsolutePosition
		local frameCornerBottomRight = frameCornerTopLeft + self.thumbstickFrame.AbsoluteSize
		local inputPosition = inputObject.Position
		if inputPosition.X >= frameCornerTopLeft.X and inputPosition.Y >= frameCornerTopLeft.Y then
			if inputPosition.X <= frameCornerBottomRight.X and inputPosition.Y <= frameCornerBottomRight.Y then
				return true
			end
		end
		return false
	end

	function DynamicThumbstick:DoFadeInBackground()
		local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local hasFadedBackgroundInOrientation = false

		-- only fade in/out the background once per orientation
		if playerGui then
			if playerGui.CurrentScreenOrientation == Enum.ScreenOrientation.LandscapeLeft or
				playerGui.CurrentScreenOrientation == Enum.ScreenOrientation.LandscapeRight then
				hasFadedBackgroundInOrientation = self.hasFadedBackgroundInLandscape
				self.hasFadedBackgroundInLandscape = true
			elseif playerGui.CurrentScreenOrientation == Enum.ScreenOrientation.Portrait then
				hasFadedBackgroundInOrientation = self.hasFadedBackgroundInPortrait
				self.hasFadedBackgroundInPortrait = true
			end
		end

		if not hasFadedBackgroundInOrientation then
			self.fadeInAndOutHalfDuration = FADE_IN_OUT_HALF_DURATION_DEFAULT
			self.fadeInAndOutBalance = FADE_IN_OUT_BALANCE_DEFAULT
			self.tweenInAlphaStart = tick()
		end
	end

	function DynamicThumbstick:DoMove(direction)
		local currentMoveVector = direction

		-- Scaled Radial Dead Zone
		local inputAxisMagnitude = currentMoveVector.magnitude
		if inputAxisMagnitude < self.radiusOfDeadZone then
			currentMoveVector = ZERO_VECTOR3
		else
			currentMoveVector = currentMoveVector.unit*(
				1 - math.max(0, (self.radiusOfMaxSpeed - currentMoveVector.magnitude)/self.radiusOfMaxSpeed)
			)
			currentMoveVector = Vector3.new(currentMoveVector.x, 0, currentMoveVector.y)
		end

		self.moveVector = currentMoveVector
	end


	function DynamicThumbstick:LayoutMiddleImages(startPos, endPos)
		local startDist = (self.thumbstickSize / 2) + self.middleSize
		local vector = endPos - startPos
		local distAvailable = vector.magnitude - (self.thumbstickRingSize / 2) - self.middleSize
		local direction = vector.unit

		local distNeeded = self.middleSpacing * NUM_MIDDLE_IMAGES
		local spacing = self.middleSpacing

		if distNeeded < distAvailable then
			spacing = distAvailable / NUM_MIDDLE_IMAGES
		end

		for i = 1, NUM_MIDDLE_IMAGES do
			local image = self.middleImages[i]
			local distWithout = startDist + (spacing * (i - 2))
			local currentDist = startDist + (spacing * (i - 1))

			if distWithout < distAvailable then
				local pos = endPos - direction * currentDist
				local exposedFraction = math.clamp(1 - ((currentDist - distAvailable) / spacing), 0, 1)

				image.Visible = true
				image.Position = UDim2.new(0, pos.X, 0, pos.Y)
				image.Size = UDim2.new(0, self.middleSize * exposedFraction, 0, self.middleSize * exposedFraction)
			else
				image.Visible = false
			end
		end
	end

	function DynamicThumbstick:MoveStick(pos)
		local vector2StartPosition = Vector2.new(self.moveTouchStartPosition.X, self.moveTouchStartPosition.Y)
		local startPos = vector2StartPosition - self.thumbstickFrame.AbsolutePosition
		local endPos = Vector2.new(pos.X, pos.Y) - self.thumbstickFrame.AbsolutePosition
		self.endImage.Position = UDim2.new(0, endPos.X, 0, endPos.Y)
		self:LayoutMiddleImages(startPos, endPos)
	end

	function DynamicThumbstick:BindContextActions()
		local function inputBegan(inputObject)
			if self.moveTouchObject then
				return Enum.ContextActionResult.Pass
			end

			if not self:InputInFrame(inputObject) then
				return Enum.ContextActionResult.Pass
			end

			if self.isFirstTouch then
				self.isFirstTouch = false
				local tweenInfo = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out,0,false,0)
				TweenService:Create(self.startImage, tweenInfo, {Size = UDim2.new(0, 0, 0, 0)}):Play()
				TweenService:Create(
					self.endImage,
					tweenInfo,
					{Size = UDim2.new(0, self.thumbstickSize, 0, self.thumbstickSize), ImageColor3 = Color3.new(0,0,0)}
				):Play()
			end

			self.moveTouchLockedIn = false
			self.moveTouchObject = inputObject
			self.moveTouchStartPosition = inputObject.Position
			self.moveTouchFirstChanged = true

			if FADE_IN_OUT_BACKGROUND then
				self:DoFadeInBackground()
			end

			return Enum.ContextActionResult.Pass
		end

		local function inputChanged(inputObject)
			if inputObject == self.moveTouchObject then
				if self.moveTouchFirstChanged then
					self.moveTouchFirstChanged = false

					local startPosVec2 = Vector2.new(
						inputObject.Position.X - self.thumbstickFrame.AbsolutePosition.X,
						inputObject.Position.Y - self.thumbstickFrame.AbsolutePosition.Y
					)
					self.startImage.Visible = true
					self.startImage.Position = UDim2.new(0, startPosVec2.X, 0, startPosVec2.Y)
					self.endImage.Visible = true
					self.endImage.Position = self.startImage.Position

					self:FadeThumbstick(true)
					self:MoveStick(inputObject.Position)
				end

				self.moveTouchLockedIn = true

				local direction = Vector2.new(
					inputObject.Position.x - self.moveTouchStartPosition.x,
					inputObject.Position.y - self.moveTouchStartPosition.y
				)
				if math.abs(direction.x) > 0 or math.abs(direction.y) > 0 then
					self:DoMove(direction)
					self:MoveStick(inputObject.Position)
				end
				return Enum.ContextActionResult.Sink
			end
			return Enum.ContextActionResult.Pass
		end

		local function inputEnded(inputObject)
			if inputObject == self.moveTouchObject then
				self:OnInputEnded()
				if self.moveTouchLockedIn then
					return Enum.ContextActionResult.Sink
				end
			end
			return Enum.ContextActionResult.Pass
		end

		local function handleInput(actionName, inputState, inputObject)
			if inputState == Enum.UserInputState.Begin then
				return inputBegan(inputObject)
			elseif inputState == Enum.UserInputState.Change then
				return inputChanged(inputObject)
			elseif inputState == Enum.UserInputState.End then
				return inputEnded(inputObject)
			elseif inputState == Enum.UserInputState.Cancel then
				self:OnInputEnded()
			end
		end

		ContextActionService:BindActionAtPriority(
			DYNAMIC_THUMBSTICK_ACTION_NAME,
			handleInput,
			false,
			DYNAMIC_THUMBSTICK_ACTION_PRIORITY,
			Enum.UserInputType.Touch)
	end

	function DynamicThumbstick:Create(parentFrame)
		if self.thumbstickFrame then
			self.thumbstickFrame:Destroy()
			self.thumbstickFrame = nil
			if self.onRenderSteppedConn then
				self.onRenderSteppedConn:Disconnect()
				self.onRenderSteppedConn = nil
			end
		end

		self.thumbstickSize = 45
		self.thumbstickRingSize = 20
		self.middleSize = 10
		self.middleSpacing = self.middleSize + 4
		self.radiusOfDeadZone = 2
		self.radiusOfMaxSpeed = 20

		local screenSize = parentFrame.AbsoluteSize
		local isBigScreen = math.min(screenSize.x, screenSize.y) > 500
		if isBigScreen then
			self.thumbstickSize = self.thumbstickSize * 2
			self.thumbstickRingSize = self.thumbstickRingSize * 2
			self.middleSize = self.middleSize * 2
			self.middleSpacing = self.middleSpacing * 2
			self.radiusOfDeadZone = self.radiusOfDeadZone * 2
			self.radiusOfMaxSpeed = self.radiusOfMaxSpeed * 2
		end

		local function layoutThumbstickFrame(portraitMode)
			if portraitMode then
				self.thumbstickFrame.Size = UDim2.new(1, 0, 0.4, 0)
				self.thumbstickFrame.Position = UDim2.new(0, 0, 0.6, 0)
			else
				self.thumbstickFrame.Size = UDim2.new(0.4, 0, 2/3, 0)
				self.thumbstickFrame.Position = UDim2.new(0, 0, 1/3, 0)
			end
		end

		self.thumbstickFrame = Instance.new("Frame")
		self.thumbstickFrame.BorderSizePixel = 0
		self.thumbstickFrame.Name = "DynamicThumbstickFrame"
		self.thumbstickFrame.Visible = false
		self.thumbstickFrame.BackgroundTransparency = 1.0
		self.thumbstickFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		self.thumbstickFrame.Active = false
		layoutThumbstickFrame(false)

		self.startImage = Instance.new("ImageLabel")
		self.startImage.Name = "ThumbstickStart"
		self.startImage.Visible = true
		self.startImage.BackgroundTransparency = 1
		self.startImage.Image = TOUCH_CONTROLS_SHEET
		self.startImage.ImageRectOffset = Vector2.new(1,1)
		self.startImage.ImageRectSize = Vector2.new(144, 144)
		self.startImage.ImageColor3 = Color3.new(0, 0, 0)
		self.startImage.AnchorPoint = Vector2.new(0.5, 0.5)
		self.startImage.Position = UDim2.new(0, self.thumbstickRingSize * 3.3, 1, -self.thumbstickRingSize  * 2.8)
		self.startImage.Size = UDim2.new(0, self.thumbstickRingSize  * 3.7, 0, self.thumbstickRingSize  * 3.7)
		self.startImage.ZIndex = 10
		self.startImage.Parent = self.thumbstickFrame

		self.endImage = Instance.new("ImageLabel")
		self.endImage.Name = "ThumbstickEnd"
		self.endImage.Visible = true
		self.endImage.BackgroundTransparency = 1
		self.endImage.Image = TOUCH_CONTROLS_SHEET
		self.endImage.ImageRectOffset = Vector2.new(1,1)
		self.endImage.ImageRectSize =  Vector2.new(144, 144)
		self.endImage.AnchorPoint = Vector2.new(0.5, 0.5)
		self.endImage.Position = self.startImage.Position
		self.endImage.Size = UDim2.new(0, self.thumbstickSize * 0.8, 0, self.thumbstickSize * 0.8)
		self.endImage.ZIndex = 10
		self.endImage.Parent = self.thumbstickFrame

		for i = 1, NUM_MIDDLE_IMAGES do
			self.middleImages[i] = Instance.new("ImageLabel")
			self.middleImages[i].Name = "ThumbstickMiddle"
			self.middleImages[i].Visible = false
			self.middleImages[i].BackgroundTransparency = 1
			self.middleImages[i].Image = TOUCH_CONTROLS_SHEET
			self.middleImages[i].ImageRectOffset = Vector2.new(1,1)
			self.middleImages[i].ImageRectSize = Vector2.new(144, 144)
			self.middleImages[i].ImageTransparency = MIDDLE_TRANSPARENCIES[i]
			self.middleImages[i].AnchorPoint = Vector2.new(0.5, 0.5)
			self.middleImages[i].ZIndex = 9
			self.middleImages[i].Parent = self.thumbstickFrame
		end

		local CameraChangedConn = nil
		local function onCurrentCameraChanged()
			if CameraChangedConn then
				CameraChangedConn:Disconnect()
				CameraChangedConn = nil
			end
			local newCamera = workspace.CurrentCamera
			if newCamera then
				local function onViewportSizeChanged()
					local size = newCamera.ViewportSize
					local portraitMode = size.X < size.Y
					layoutThumbstickFrame(portraitMode)
				end
				CameraChangedConn = newCamera:GetPropertyChangedSignal("ViewportSize"):Connect(onViewportSizeChanged)
				onViewportSizeChanged()
			end
		end
		workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(onCurrentCameraChanged)
		if workspace.CurrentCamera then
			onCurrentCameraChanged()
		end

		self.moveTouchStartPosition = nil

		self.startImageFadeTween = nil
		self.endImageFadeTween = nil
		self.middleImageFadeTweens = {}

		self.onRenderSteppedConn = RunService.RenderStepped:Connect(function()
			if self.tweenInAlphaStart ~= nil then
				local delta = tick() - self.tweenInAlphaStart
				local fadeInTime = (self.fadeInAndOutHalfDuration * 2 * self.fadeInAndOutBalance)
				self.thumbstickFrame.BackgroundTransparency = 1 - FADE_IN_OUT_MAX_ALPHA*math.min(delta/fadeInTime, 1)
				if delta > fadeInTime then
					self.tweenOutAlphaStart = tick()
					self.tweenInAlphaStart = nil
				end
			elseif self.tweenOutAlphaStart ~= nil then
				local delta = tick() - self.tweenOutAlphaStart
				local fadeOutTime = (self.fadeInAndOutHalfDuration * 2) - (self.fadeInAndOutHalfDuration * 2 * self.fadeInAndOutBalance)
				self.thumbstickFrame.BackgroundTransparency = 1 - FADE_IN_OUT_MAX_ALPHA + FADE_IN_OUT_MAX_ALPHA*math.min(delta/fadeOutTime, 1)
				if delta > fadeOutTime  then
					self.tweenOutAlphaStart = nil
				end
			end
		end)

		self.onTouchEndedConn = UserInputService.TouchEnded:connect(function(inputObject)
			if inputObject == self.moveTouchObject then
				self:OnInputEnded()
			end
		end)

		GuiService.MenuOpened:connect(function()
			if self.moveTouchObject then
				self:OnInputEnded()
			end
		end)

		local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		while not playerGui do
			LocalPlayer.ChildAdded:wait()
			playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		end

		local playerGuiChangedConn = nil
		local originalScreenOrientationWasLandscape =	playerGui.CurrentScreenOrientation == Enum.ScreenOrientation.LandscapeLeft or
			playerGui.CurrentScreenOrientation == Enum.ScreenOrientation.LandscapeRight

		local function longShowBackground()
			self.fadeInAndOutHalfDuration = 2.5
			self.fadeInAndOutBalance = 0.05
			self.tweenInAlphaStart = tick()
		end

		playerGuiChangedConn = playerGui:GetPropertyChangedSignal("CurrentScreenOrientation"):Connect(function()
			if (originalScreenOrientationWasLandscape and playerGui.CurrentScreenOrientation == Enum.ScreenOrientation.Portrait) or
				(not originalScreenOrientationWasLandscape and playerGui.CurrentScreenOrientation ~= Enum.ScreenOrientation.Portrait) then

				playerGuiChangedConn:disconnect()
				longShowBackground()

				if originalScreenOrientationWasLandscape then
					self.hasFadedBackgroundInPortrait = true
				else
					self.hasFadedBackgroundInLandscape = true
				end
			end
		end)

		self.thumbstickFrame.Parent = parentFrame

		if game:IsLoaded() then
			longShowBackground()
		else
			coroutine.wrap(function()
				game.Loaded:Wait()
				longShowBackground()
			end)()
		end
	end

	return DynamicThumbstick
end

function _Gamepad()
	local UserInputService = game:GetService("UserInputService")
	local ContextActionService = game:GetService("ContextActionService")

	--[[ Constants ]]--
	local ZERO_VECTOR3 = Vector3.new(0,0,0)
	local NONE = Enum.UserInputType.None
	local thumbstickDeadzone = 0.2

	--[[ The Module ]]--
	local BaseCharacterController = _BaseCharacterController()
	local Gamepad = setmetatable({}, BaseCharacterController)
	Gamepad.__index = Gamepad

	function Gamepad.new(CONTROL_ACTION_PRIORITY)
		local self = setmetatable(BaseCharacterController.new(), Gamepad)

		self.CONTROL_ACTION_PRIORITY = CONTROL_ACTION_PRIORITY

		self.forwardValue  = 0
		self.backwardValue = 0
		self.leftValue = 0
		self.rightValue = 0

		self.activeGamepad = NONE	-- Enum.UserInputType.Gamepad1, 2, 3...
		self.gamepadConnectedConn = nil
		self.gamepadDisconnectedConn = nil
		return self
	end

	function Gamepad:Enable(enable)
		if not UserInputService.GamepadEnabled then
			return false
		end

		if enable == self.enabled then
			-- Module is already in the state being requested. True is returned here since the module will be in the state
			-- expected by the code that follows the Enable() call. This makes more sense than returning false to indicate
			-- no action was necessary. False indicates failure to be in requested/expected state.
			return true
		end

		self.forwardValue  = 0
		self.backwardValue = 0
		self.leftValue = 0
		self.rightValue = 0
		self.moveVector = ZERO_VECTOR3
		self.isJumping = false

		if enable then
			self.activeGamepad = self:GetHighestPriorityGamepad()
			if self.activeGamepad ~= NONE then
				self:BindContextActions()
				self:ConnectGamepadConnectionListeners()
			else
				-- No connected gamepads, failure to enable
				return false
			end
		else
			self:UnbindContextActions()
			self:DisconnectGamepadConnectionListeners()
			self.activeGamepad = NONE
		end

		self.enabled = enable
		return true
	end

	-- This function selects the lowest number gamepad from the currently-connected gamepad
	-- and sets it as the active gamepad
	function Gamepad:GetHighestPriorityGamepad()
		local connectedGamepads = UserInputService:GetConnectedGamepads()
		local bestGamepad = NONE -- Note that this value is higher than all valid gamepad values
		for _, gamepad in pairs(connectedGamepads) do
			if gamepad.Value < bestGamepad.Value then
				bestGamepad = gamepad
			end
		end
		return bestGamepad
	end

	function Gamepad:BindContextActions()

		if self.activeGamepad == NONE then
			-- There must be an active gamepad to set up bindings
			return false
		end

		local handleJumpAction = function(actionName, inputState, inputObject)
			self.isJumping = (inputState == Enum.UserInputState.Begin)
			return Enum.ContextActionResult.Sink
		end

		local handleThumbstickInput = function(actionName, inputState, inputObject)

			if inputState == Enum.UserInputState.Cancel then
				self.moveVector = ZERO_VECTOR3
				return Enum.ContextActionResult.Sink
			end

			if self.activeGamepad ~= inputObject.UserInputType then
				return Enum.ContextActionResult.Pass
			end
			if inputObject.KeyCode ~= Enum.KeyCode.Thumbstick1 then return end

			if inputObject.Position.magnitude > thumbstickDeadzone then
				self.moveVector  =  Vector3.new(inputObject.Position.X, 0, -inputObject.Position.Y)
			else
				self.moveVector = ZERO_VECTOR3
			end
			return Enum.ContextActionResult.Sink
		end

		ContextActionService:BindActivate(self.activeGamepad, Enum.KeyCode.ButtonR2)
		ContextActionService:BindActionAtPriority("jumpAction", handleJumpAction, false,
			self.CONTROL_ACTION_PRIORITY, Enum.KeyCode.ButtonA)
		ContextActionService:BindActionAtPriority("moveThumbstick", handleThumbstickInput, false,
			self.CONTROL_ACTION_PRIORITY, Enum.KeyCode.Thumbstick1)

		return true
	end

	function Gamepad:UnbindContextActions()
		if self.activeGamepad ~= NONE then
			ContextActionService:UnbindActivate(self.activeGamepad, Enum.KeyCode.ButtonR2)
		end
		ContextActionService:UnbindAction("moveThumbstick")
		ContextActionService:UnbindAction("jumpAction")
	end

	function Gamepad:OnNewGamepadConnected()
		-- A new gamepad has been connected.
		local bestGamepad = self:GetHighestPriorityGamepad()

		if bestGamepad == self.activeGamepad then
			-- A new gamepad was connected, but our active gamepad is not changing
			return
		end

		if bestGamepad == NONE then
			-- There should be an active gamepad when GamepadConnected fires, so this should not
			-- normally be hit. If there is no active gamepad, unbind actions but leave
			-- the module enabled and continue to listen for a new gamepad connection.
			warn("Gamepad:OnNewGamepadConnected found no connected gamepads")
			self:UnbindContextActions()
			return
		end

		if self.activeGamepad ~= NONE then
			-- Switching from one active gamepad to another
			self:UnbindContextActions()
		end

		self.activeGamepad = bestGamepad
		self:BindContextActions()
	end

	function Gamepad:OnCurrentGamepadDisconnected()
		if self.activeGamepad ~= NONE then
			ContextActionService:UnbindActivate(self.activeGamepad, Enum.KeyCode.ButtonR2)
		end

		local bestGamepad = self:GetHighestPriorityGamepad()

		if self.activeGamepad ~= NONE and bestGamepad == self.activeGamepad then
			warn("Gamepad:OnCurrentGamepadDisconnected found the supposedly disconnected gamepad in connectedGamepads.")
			self:UnbindContextActions()
			self.activeGamepad = NONE
			return
		end

		if bestGamepad == NONE then
			-- No active gamepad, unbinding actions but leaving gamepad connection listener active
			self:UnbindContextActions()
			self.activeGamepad = NONE
		else
			-- Set new gamepad as active and bind to tool activation
			self.activeGamepad = bestGamepad
			ContextActionService:BindActivate(self.activeGamepad, Enum.KeyCode.ButtonR2)
		end
	end

	function Gamepad:ConnectGamepadConnectionListeners()
		self.gamepadConnectedConn = UserInputService.GamepadConnected:Connect(function(gamepadEnum)
			self:OnNewGamepadConnected()
		end)

		self.gamepadDisconnectedConn = UserInputService.GamepadDisconnected:Connect(function(gamepadEnum)
			if self.activeGamepad == gamepadEnum then
				self:OnCurrentGamepadDisconnected()
			end
		end)

	end

	function Gamepad:DisconnectGamepadConnectionListeners()
		if self.gamepadConnectedConn then
			self.gamepadConnectedConn:Disconnect()
			self.gamepadConnectedConn = nil
		end

		if self.gamepadDisconnectedConn then
			self.gamepadDisconnectedConn:Disconnect()
			self.gamepadDisconnectedConn = nil
		end
	end

	return Gamepad
end

function _Keyboard()

	--[[ Roblox Services ]]--
	local UserInputService = game:GetService("UserInputService")
	local ContextActionService = game:GetService("ContextActionService")

	--[[ Constants ]]--
	local ZERO_VECTOR3 = Vector3.new(0,0,0)

	--[[ The Module ]]--
	local BaseCharacterController = _BaseCharacterController()
	local Keyboard = setmetatable({}, BaseCharacterController)
	Keyboard.__index = Keyboard

	function Keyboard.new(CONTROL_ACTION_PRIORITY)
		local self = setmetatable(BaseCharacterController.new(), Keyboard)

		self.CONTROL_ACTION_PRIORITY = CONTROL_ACTION_PRIORITY

		self.textFocusReleasedConn = nil
		self.textFocusGainedConn = nil
		self.windowFocusReleasedConn = nil

		self.forwardValue  = 0
		self.backwardValue = 0
		self.leftValue = 0
		self.rightValue = 0

		self.jumpEnabled = true

		return self
	end

	function Keyboard:Enable(enable)
		if not UserInputService.KeyboardEnabled then
			return false
		end

		if enable == self.enabled then
			-- Module is already in the state being requested. True is returned here since the module will be in the state
			-- expected by the code that follows the Enable() call. This makes more sense than returning false to indicate
			-- no action was necessary. False indicates failure to be in requested/expected state.
			return true
		end

		self.forwardValue  = 0
		self.backwardValue = 0
		self.leftValue = 0
		self.rightValue = 0
		self.moveVector = ZERO_VECTOR3
		self.jumpRequested = false
		self:UpdateJump()

		if enable then
			self:BindContextActions()
			self:ConnectFocusEventListeners()
		else
			self:UnbindContextActions()
			self:DisconnectFocusEventListeners()
		end

		self.enabled = enable
		return true
	end

	function Keyboard:UpdateMovement(inputState)
		if inputState == Enum.UserInputState.Cancel then
			self.moveVector = ZERO_VECTOR3
		else
			self.moveVector = Vector3.new(self.leftValue + self.rightValue, 0, self.forwardValue + self.backwardValue)
		end
	end

	function Keyboard:UpdateJump()
		self.isJumping = self.jumpRequested
	end

	function Keyboard:BindContextActions()

		-- Note: In the previous version of this code, the movement values were not zeroed-out on UserInputState. Cancel, now they are,
		-- which fixes them from getting stuck on.
		-- We return ContextActionResult.Pass here for legacy reasons.
		-- Many games rely on gameProcessedEvent being false on UserInputService.InputBegan for these control actions.
		local handleMoveForward = function(actionName, inputState, inputObject)
			self.forwardValue = (inputState == Enum.UserInputState.Begin) and -1 or 0
			self:UpdateMovement(inputState)
			return Enum.ContextActionResult.Pass
		end

		local handleMoveBackward = function(actionName, inputState, inputObject)
			self.backwardValue = (inputState == Enum.UserInputState.Begin) and 1 or 0
			self:UpdateMovement(inputState)
			return Enum.ContextActionResult.Pass
		end

		local handleMoveLeft = function(actionName, inputState, inputObject)
			self.leftValue = (inputState == Enum.UserInputState.Begin) and -1 or 0
			self:UpdateMovement(inputState)
			return Enum.ContextActionResult.Pass
		end

		local handleMoveRight = function(actionName, inputState, inputObject)
			self.rightValue = (inputState == Enum.UserInputState.Begin) and 1 or 0
			self:UpdateMovement(inputState)
			return Enum.ContextActionResult.Pass
		end

		local handleJumpAction = function(actionName, inputState, inputObject)
			self.jumpRequested = self.jumpEnabled and (inputState == Enum.UserInputState.Begin)
			self:UpdateJump()
			return Enum.ContextActionResult.Pass
		end

		-- TODO: Revert to KeyCode bindings so that in the future the abstraction layer from actual keys to
		-- movement direction is done in Lua
		ContextActionService:BindActionAtPriority("moveForwardAction", handleMoveForward, false,
			self.CONTROL_ACTION_PRIORITY, Enum.PlayerActions.CharacterForward)
		ContextActionService:BindActionAtPriority("moveBackwardAction", handleMoveBackward, false,
			self.CONTROL_ACTION_PRIORITY, Enum.PlayerActions.CharacterBackward)
		ContextActionService:BindActionAtPriority("moveLeftAction", handleMoveLeft, false,
			self.CONTROL_ACTION_PRIORITY, Enum.PlayerActions.CharacterLeft)
		ContextActionService:BindActionAtPriority("moveRightAction", handleMoveRight, false,
			self.CONTROL_ACTION_PRIORITY, Enum.PlayerActions.CharacterRight)
		ContextActionService:BindActionAtPriority("jumpAction", handleJumpAction, false,
			self.CONTROL_ACTION_PRIORITY, Enum.PlayerActions.CharacterJump)
	end

	function Keyboard:UnbindContextActions()
		ContextActionService:UnbindAction("moveForwardAction")
		ContextActionService:UnbindAction("moveBackwardAction")
		ContextActionService:UnbindAction("moveLeftAction")
		ContextActionService:UnbindAction("moveRightAction")
		ContextActionService:UnbindAction("jumpAction")
	end

	function Keyboard:ConnectFocusEventListeners()
		local function onFocusReleased()
			self.moveVector = ZERO_VECTOR3
			self.forwardValue  = 0
			self.backwardValue = 0
			self.leftValue = 0
			self.rightValue = 0
			self.jumpRequested = false
			self:UpdateJump()
		end

		local function onTextFocusGained(textboxFocused)
			self.jumpRequested = false
			self:UpdateJump()
		end

		self.textFocusReleasedConn = UserInputService.TextBoxFocusReleased:Connect(onFocusReleased)
		self.textFocusGainedConn = UserInputService.TextBoxFocused:Connect(onTextFocusGained)
		self.windowFocusReleasedConn = UserInputService.WindowFocused:Connect(onFocusReleased)
	end

	function Keyboard:DisconnectFocusEventListeners()
		if self.textFocusReleasedCon then
			self.textFocusReleasedCon:Disconnect()
			self.textFocusReleasedCon = nil
		end
		if self.textFocusGainedConn then
			self.textFocusGainedConn:Disconnect()
			self.textFocusGainedConn = nil
		end
		if self.windowFocusReleasedConn then
			self.windowFocusReleasedConn:Disconnect()
			self.windowFocusReleasedConn = nil
		end
	end

	return Keyboard
end

function _ControlModule()
	local ControlModule = {}
	ControlModule.__index = ControlModule

	--[[ Roblox Services ]]--
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UserInputService = game:GetService("UserInputService")
	local Workspace = game:GetService("Workspace")
	local UserGameSettings = UserSettings():GetService("UserGameSettings")

	-- Roblox User Input Control Modules - each returns a new() constructor function used to create controllers as needed
	local Keyboard = _Keyboard()
	local Gamepad = _Gamepad()
	local DynamicThumbstick = _DynamicThumbstick()

	local FFlagUserMakeThumbstickDynamic do
		local success, value = pcall(function()
			return UserSettings():IsUserFeatureEnabled("UserMakeThumbstickDynamic")
		end)
		FFlagUserMakeThumbstickDynamic = success and value
	end

	local TouchThumbstick = FFlagUserMakeThumbstickDynamic and DynamicThumbstick or _TouchThumbstick()

	-- These controllers handle only walk/run movement, jumping is handled by the
	-- TouchJump controller if any of these are active
	local ClickToMove = _ClickToMoveController()
	local TouchJump = _TouchJump()

	local VehicleController = _VehicleController()

	local CONTROL_ACTION_PRIORITY = Enum.ContextActionPriority.Default.Value

	-- Mapping from movement mode and lastInputType enum values to control modules to avoid huge if elseif switching
	local movementEnumToModuleMap = {
		[Enum.TouchMovementMode.DPad] = DynamicThumbstick,
		[Enum.DevTouchMovementMode.DPad] = DynamicThumbstick,
		[Enum.TouchMovementMode.Thumbpad] = DynamicThumbstick,
		[Enum.DevTouchMovementMode.Thumbpad] = DynamicThumbstick,
		[Enum.TouchMovementMode.Thumbstick] = TouchThumbstick,
		[Enum.DevTouchMovementMode.Thumbstick] = TouchThumbstick,
		[Enum.TouchMovementMode.DynamicThumbstick] = DynamicThumbstick,
		[Enum.DevTouchMovementMode.DynamicThumbstick] = DynamicThumbstick,
		[Enum.TouchMovementMode.ClickToMove] = ClickToMove,
		[Enum.DevTouchMovementMode.ClickToMove] = ClickToMove,

		-- Current default
		[Enum.TouchMovementMode.Default] = DynamicThumbstick,

		[Enum.ComputerMovementMode.Default] = Keyboard,
		[Enum.ComputerMovementMode.KeyboardMouse] = Keyboard,
		[Enum.DevComputerMovementMode.KeyboardMouse] = Keyboard,
		[Enum.DevComputerMovementMode.Scriptable] = nil,
		[Enum.ComputerMovementMode.ClickToMove] = ClickToMove,
		[Enum.DevComputerMovementMode.ClickToMove] = ClickToMove,
	}

	-- Keyboard controller is really keyboard and mouse controller
	local computerInputTypeToModuleMap = {
		[Enum.UserInputType.Keyboard] = Keyboard,
		[Enum.UserInputType.MouseButton1] = Keyboard,
		[Enum.UserInputType.MouseButton2] = Keyboard,
		[Enum.UserInputType.MouseButton3] = Keyboard,
		[Enum.UserInputType.MouseWheel] = Keyboard,
		[Enum.UserInputType.MouseMovement] = Keyboard,
		[Enum.UserInputType.Gamepad1] = Gamepad,
		[Enum.UserInputType.Gamepad2] = Gamepad,
		[Enum.UserInputType.Gamepad3] = Gamepad,
		[Enum.UserInputType.Gamepad4] = Gamepad,
	}

	local lastInputType

	function ControlModule.new()
		local self = setmetatable({},ControlModule)

		-- The Modules above are used to construct controller instances as-needed, and this
		-- table is a map from Module to the instance created from it
		self.controllers = {}

		self.activeControlModule = nil	-- Used to prevent unnecessarily expensive checks on each input event
		self.activeController = nil
		self.touchJumpController = nil
		self.moveFunction = Players.LocalPlayer.Move
		self.humanoid = nil
		self.lastInputType = Enum.UserInputType.None

		-- For Roblox self.vehicleController
		self.humanoidSeatedConn = nil
		self.vehicleController = nil

		self.touchControlFrame = nil

		self.vehicleController = VehicleController.new(CONTROL_ACTION_PRIORITY)

		Players.LocalPlayer.CharacterAdded:Connect(function(char) self:OnCharacterAdded(char) end)
		Players.LocalPlayer.CharacterRemoving:Connect(function(char) self:OnCharacterRemoving(char) end)
		if Players.LocalPlayer.Character then
			self:OnCharacterAdded(Players.LocalPlayer.Character)
		end

		RunService:BindToRenderStep("ControlScriptRenderstep", Enum.RenderPriority.Input.Value, function(dt)
			self:OnRenderStepped(dt)
		end)

		UserInputService.LastInputTypeChanged:Connect(function(newLastInputType)
			self:OnLastInputTypeChanged(newLastInputType)
		end)


		UserGameSettings:GetPropertyChangedSignal("TouchMovementMode"):Connect(function()
			self:OnTouchMovementModeChange()
		end)
		Players.LocalPlayer:GetPropertyChangedSignal("DevTouchMovementMode"):Connect(function()
			self:OnTouchMovementModeChange()
		end)

		UserGameSettings:GetPropertyChangedSignal("ComputerMovementMode"):Connect(function()
			self:OnComputerMovementModeChange()
		end)
		Players.LocalPlayer:GetPropertyChangedSignal("DevComputerMovementMode"):Connect(function()
			self:OnComputerMovementModeChange()
		end)

		--[[ Touch Device UI ]]--
		self.playerGui = nil
		self.touchGui = nil
		self.playerGuiAddedConn = nil

		if UserInputService.TouchEnabled then
			self.playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if self.playerGui then
				self:CreateTouchGuiContainer()
				self:OnLastInputTypeChanged(UserInputService:GetLastInputType())
			else
				self.playerGuiAddedConn = Players.LocalPlayer.ChildAdded:Connect(function(child)
					if child:IsA("PlayerGui") then
						self.playerGui = child
						self:CreateTouchGuiContainer()
						self.playerGuiAddedConn:Disconnect()
						self.playerGuiAddedConn = nil
						self:OnLastInputTypeChanged(UserInputService:GetLastInputType())
					end
				end)
			end
		else
			self:OnLastInputTypeChanged(UserInputService:GetLastInputType())
		end

		return self
	end

	-- Convenience function so that calling code does not have to first get the activeController
	-- and then call GetMoveVector on it. When there is no active controller, this function returns
	-- nil so that this case can be distinguished from no current movement (which returns zero vector).
	function ControlModule:GetMoveVector()
		if self.activeController then
			return self.activeController:GetMoveVector()
		end
		return Vector3.new(0,0,0)
	end

	function ControlModule:GetActiveController()
		return self.activeController
	end

	function ControlModule:EnableActiveControlModule()
		if self.activeControlModule == ClickToMove then
			-- For ClickToMove, when it is the player's choice, we also enable the full keyboard controls.
			-- When the developer is forcing click to move, the most keyboard controls (WASD) are not available, only jump.
			self.activeController:Enable(
				true,
				Players.LocalPlayer.DevComputerMovementMode == Enum.DevComputerMovementMode.UserChoice,
				self.touchJumpController
			)
		elseif self.touchControlFrame then
			self.activeController:Enable(true, self.touchControlFrame)
		else
			self.activeController:Enable(true)
		end
	end

	function ControlModule:Enable(enable)
		if not self.activeController then
			return
		end

		if enable == nil then
			enable = true
		end
		if enable then
			self:EnableActiveControlModule()
		else
			self:Disable()
		end
	end

	-- For those who prefer distinct functions
	function ControlModule:Disable()
		if self.activeController then
			self.activeController:Enable(false)

			if self.moveFunction then
				self.moveFunction(Players.LocalPlayer, Vector3.new(0,0,0), true)
			end
		end
	end


	-- Returns module (possibly nil) and success code to differentiate returning nil due to error vs Scriptable
	function ControlModule:SelectComputerMovementModule()
		if not (UserInputService.KeyboardEnabled or UserInputService.GamepadEnabled) then
			return nil, false
		end

		local computerModule
		local DevMovementMode = Players.LocalPlayer.DevComputerMovementMode

		if DevMovementMode == Enum.DevComputerMovementMode.UserChoice then
			computerModule = computerInputTypeToModuleMap[lastInputType]
			if UserGameSettings.ComputerMovementMode == Enum.ComputerMovementMode.ClickToMove and computerModule == Keyboard then
				-- User has ClickToMove set in Settings, prefer ClickToMove controller for keyboard and mouse lastInputTypes
				computerModule = ClickToMove
			end
		else
			-- Developer has selected a mode that must be used.
			computerModule = movementEnumToModuleMap[DevMovementMode]

			-- computerModule is expected to be nil here only when developer has selected Scriptable
			if (not computerModule) and DevMovementMode ~= Enum.DevComputerMovementMode.Scriptable then
				warn("No character control module is associated with DevComputerMovementMode ", DevMovementMode)
			end
		end

		if computerModule then
			return computerModule, true
		elseif DevMovementMode == Enum.DevComputerMovementMode.Scriptable then
			-- Special case where nil is returned and we actually want to set self.activeController to nil for Scriptable
			return nil, true
		else
			-- This case is for when computerModule is nil because of an error and no suitable control module could
			-- be found.
			return nil, false
		end
	end

	-- Choose current Touch control module based on settings (user, dev)
	-- Returns module (possibly nil) and success code to differentiate returning nil due to error vs Scriptable
	function ControlModule:SelectTouchModule()
		if not UserInputService.TouchEnabled then
			return nil, false
		end
		local touchModule
		local DevMovementMode = Players.LocalPlayer.DevTouchMovementMode
		if DevMovementMode == Enum.DevTouchMovementMode.UserChoice then
			touchModule = movementEnumToModuleMap[UserGameSettings.TouchMovementMode]
		elseif DevMovementMode == Enum.DevTouchMovementMode.Scriptable then
			return nil, true
		else
			touchModule = movementEnumToModuleMap[DevMovementMode]
		end
		return touchModule, true
	end

	local function calculateRawMoveVector(humanoid, cameraRelativeMoveVector)
		local camera = Workspace.CurrentCamera
		if not camera then
			return cameraRelativeMoveVector
		end

		if humanoid:GetState() == Enum.HumanoidStateType.Swimming then
			return camera.CFrame:VectorToWorldSpace(cameraRelativeMoveVector)
		end

		local c, s
		local _, _, _, R00, R01, R02, _, _, R12, _, _, R22 = camera.CFrame:GetComponents()
		if R12 < 1 and R12 > -1 then
			-- X and Z components from back vector.
			c = R22
			s = R02
		else
			-- In this case the camera is looking straight up or straight down.
			-- Use X components from right and up vectors.
			c = R00
			s = -R01*math.sign(R12)
		end
		local norm = math.sqrt(c*c + s*s)
		return Vector3.new(
			(c*cameraRelativeMoveVector.x + s*cameraRelativeMoveVector.z)/norm,
			0,
			(c*cameraRelativeMoveVector.z - s*cameraRelativeMoveVector.x)/norm
		)
	end

	function ControlModule:OnRenderStepped(dt)
		if self.activeController and self.activeController.enabled and self.humanoid then
			-- Give the controller a chance to adjust its state
			self.activeController:OnRenderStepped(dt)

			-- Now retrieve info from the controller
			local moveVector = self.activeController:GetMoveVector()
			local cameraRelative = self.activeController:IsMoveVectorCameraRelative()

			local clickToMoveController = self:GetClickToMoveController()
			if self.activeController ~= clickToMoveController then
				if moveVector.magnitude > 0 then
					-- Clean up any developer started MoveTo path
					clickToMoveController:CleanupPath()
				else
					-- Get move vector for developer started MoveTo
					clickToMoveController:OnRenderStepped(dt)
					moveVector = clickToMoveController:GetMoveVector()
					cameraRelative = clickToMoveController:IsMoveVectorCameraRelative()
				end
			end

			-- Are we driving a vehicle ?
			local vehicleConsumedInput = false
			if self.vehicleController then
				moveVector, vehicleConsumedInput = self.vehicleController:Update(moveVector, cameraRelative, self.activeControlModule==Gamepad)
			end

			-- If not, move the player
			-- Verification of vehicleConsumedInput is commented out to preserve legacy behavior,
			-- in case some game relies on Humanoid.MoveDirection still being set while in a VehicleSeat
			--if not vehicleConsumedInput then
			if cameraRelative then
				moveVector = calculateRawMoveVector(self.humanoid, moveVector)
			end
			self.moveFunction(Players.LocalPlayer, moveVector, false)
			--end

			-- And make them jump if needed
			self.humanoid.Jump = self.activeController:GetIsJumping() or (self.touchJumpController and self.touchJumpController:GetIsJumping())
		end
	end

	function ControlModule:OnHumanoidSeated(active, currentSeatPart)
		if active then
			if currentSeatPart and currentSeatPart:IsA("VehicleSeat") then
				if not self.vehicleController then
					self.vehicleController = self.vehicleController.new(CONTROL_ACTION_PRIORITY)
				end
				self.vehicleController:Enable(true, currentSeatPart)
			end
		else
			if self.vehicleController then
				self.vehicleController:Enable(false, currentSeatPart)
			end
		end
	end

	function ControlModule:OnCharacterAdded(char)
		self.humanoid = char:FindFirstChildOfClass("Humanoid")
		while not self.humanoid do
			char.ChildAdded:wait()
			self.humanoid = char:FindFirstChildOfClass("Humanoid")
		end

		if self.touchGui then
			self.touchGui.Enabled = true
		end

		if self.humanoidSeatedConn then
			self.humanoidSeatedConn:Disconnect()
			self.humanoidSeatedConn = nil
		end
		self.humanoidSeatedConn = self.humanoid.Seated:Connect(function(active, currentSeatPart)
			self:OnHumanoidSeated(active, currentSeatPart)
		end)
	end

	function ControlModule:OnCharacterRemoving(char)
		self.humanoid = nil

		if self.touchGui then
			self.touchGui.Enabled = false
		end
	end

	-- Helper function to lazily instantiate a controller if it does not yet exist,
	-- disable the active controller if it is different from the on being switched to,
	-- and then enable the requested controller. The argument to this function must be
	-- a reference to one of the control modules, i.e. Keyboard, Gamepad, etc.
	function ControlModule:SwitchToController(controlModule)
		if not controlModule then
			if self.activeController then
				self.activeController:Enable(false)
			end
			self.activeController = nil
			self.activeControlModule = nil
		else
			if not self.controllers[controlModule] then
				self.controllers[controlModule] = controlModule.new(CONTROL_ACTION_PRIORITY)
			end

			if self.activeController ~= self.controllers[controlModule] then
				if self.activeController then
					self.activeController:Enable(false)
				end
				self.activeController = self.controllers[controlModule]
				self.activeControlModule = controlModule -- Only used to check if controller switch is necessary

				if self.touchControlFrame and (self.activeControlModule == ClickToMove
					or self.activeControlModule == TouchThumbstick
					or self.activeControlModule == DynamicThumbstick) then
					if not self.controllers[TouchJump] then
						self.controllers[TouchJump] = TouchJump.new()
					end
					self.touchJumpController = self.controllers[TouchJump]
					self.touchJumpController:Enable(true, self.touchControlFrame)
				else
					if self.touchJumpController then
						self.touchJumpController:Enable(false)
					end
				end

				self:EnableActiveControlModule()
			end
		end
	end

	function ControlModule:OnLastInputTypeChanged(newLastInputType)
		if lastInputType == newLastInputType then
			warn("LastInputType Change listener called with current type.")
		end
		lastInputType = newLastInputType

		if lastInputType == Enum.UserInputType.Touch then
			-- TODO: Check if touch module already active
			local touchModule, success = self:SelectTouchModule()
			if success then
				while not self.touchControlFrame do
					wait()
				end
				self:SwitchToController(touchModule)
			end
		elseif computerInputTypeToModuleMap[lastInputType] ~= nil then
			local computerModule = self:SelectComputerMovementModule()
			if computerModule then
				self:SwitchToController(computerModule)
			end
		end
	end

	-- Called when any relevant values of GameSettings or LocalPlayer change, forcing re-evalulation of
	-- current control scheme
	function ControlModule:OnComputerMovementModeChange()
		local controlModule, success =  self:SelectComputerMovementModule()
		if success then
			self:SwitchToController(controlModule)
		end
	end

	function ControlModule:OnTouchMovementModeChange()
		local touchModule, success = self:SelectTouchModule()
		if success then
			while not self.touchControlFrame do
				wait()
			end
			self:SwitchToController(touchModule)
		end
	end

	function ControlModule:CreateTouchGuiContainer()
		if self.touchGui then self.touchGui:Destroy() end

		-- Container for all touch device guis
		self.touchGui = Instance.new("ScreenGui")
		self.touchGui.Name = "TouchGui"
		self.touchGui.ResetOnSpawn = false
		self.touchGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		self.touchGui.Enabled = self.humanoid ~= nil

		self.touchControlFrame = Instance.new("Frame")
		self.touchControlFrame.Name = "TouchControlFrame"
		self.touchControlFrame.Size = UDim2.new(1, 0, 1, 0)
		self.touchControlFrame.BackgroundTransparency = 1
		self.touchControlFrame.Parent = self.touchGui

		self.touchGui.Parent = self.playerGui
	end

	function ControlModule:GetClickToMoveController()
		if not self.controllers[ClickToMove] then
			self.controllers[ClickToMove] = ClickToMove.new(CONTROL_ACTION_PRIORITY)
		end
		return self.controllers[ClickToMove]
	end

	function ControlModule:IsJumping()
		if self.activeController then
			return self.activeController:GetIsJumping() or (self.touchJumpController and self.touchJumpController:GetIsJumping())
		end
		return false
	end

	return ControlModule.new()
end

function _PlayerModule()
	local PlayerModule = {}
	PlayerModule.__index = PlayerModule
	function PlayerModule.new()
		local self = setmetatable({},PlayerModule)
		self.cameras = _CameraModule()
		self.controls = _ControlModule()
		return self
	end
	function PlayerModule:GetCameras()
		return self.cameras
	end
	function PlayerModule:GetControls()
		return self.controls
	end
	function PlayerModule:GetClickToMoveController()
		return self.controls:GetClickToMoveController()
	end
	return PlayerModule.new()
end

function _sounds()

	local SetState = Instance.new("BindableEvent",script)

	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")

	local SOUND_DATA = {
		Climbing = {
			SoundId = "rbxasset://sounds/action_footsteps_plastic.mp3",
			Looped = true,
		},
		Died = {
			SoundId = "rbxasset://sounds/uuhhh.mp3",
		},
		FreeFalling = {
			SoundId = "rbxasset://sounds/action_falling.mp3",
			Looped = true,
		},
		GettingUp = {
			SoundId = "rbxasset://sounds/action_get_up.mp3",
		},
		Jumping = {
			SoundId = "rbxasset://sounds/action_jump.mp3",
		},
		Landing = {
			SoundId = "rbxasset://sounds/action_jump_land.mp3",
		},
		Running = {
			SoundId = "rbxasset://sounds/action_footsteps_plastic.mp3",
			Looped = true,
			Pitch = 1.85,
		},
		Splash = {
			SoundId = "rbxasset://sounds/impact_water.mp3",
		},
		Swimming = {
			SoundId = "rbxasset://sounds/action_swim.mp3",
			Looped = true,
			Pitch = 1.6,
		},
	}

	-- wait for the first of the passed signals to fire
	local function waitForFirst(...)
		local shunt = Instance.new("BindableEvent")
		local slots = {...}

		local function fire(...)
			for i = 1, #slots do
				slots[i]:Disconnect()
			end

			return shunt:Fire(...)
		end

		for i = 1, #slots do
			slots[i] = slots[i]:Connect(fire)
		end

		return shunt.Event:Wait()
	end

	-- map a value from one range to another
	local function map(x, inMin, inMax, outMin, outMax)
		return (x - inMin)*(outMax - outMin)/(inMax - inMin) + outMin
	end

	local function playSound(sound)
		sound.TimePosition = 0
		sound.Playing = true
	end

	local function stopSound(sound)
		sound.Playing = false
		sound.TimePosition = 0
	end

	local function shallowCopy(t)
		local out = {}
		for k, v in pairs(t) do
			out[k] = v
		end
		return out
	end

	local function initializeSoundSystem(player, humanoid, rootPart)
		local sounds = {}

		-- initialize sounds
		for name, props in pairs(SOUND_DATA) do
			local sound = Instance.new("Sound")
			sound.Name = name

			-- set default values
			sound.Archivable = false
			sound.EmitterSize = 5
			sound.MaxDistance = 150
			sound.Volume = 0.65

			for propName, propValue in pairs(props) do
				sound[propName] = propValue
			end

			sound.Parent = rootPart
			sounds[name] = sound
		end

		local playingLoopedSounds = {}

		local function stopPlayingLoopedSounds(except)
			for sound in pairs(shallowCopy(playingLoopedSounds)) do
				if sound ~= except then
					sound.Playing = false
					playingLoopedSounds[sound] = nil
				end
			end
		end

		-- state transition callbacks
		local stateTransitions = {
			[Enum.HumanoidStateType.FallingDown] = function()
				stopPlayingLoopedSounds()
			end,

			[Enum.HumanoidStateType.GettingUp] = function()
				stopPlayingLoopedSounds()
				playSound(sounds.GettingUp)
			end,

			[Enum.HumanoidStateType.Jumping] = function()
				stopPlayingLoopedSounds()
				playSound(sounds.Jumping)
			end,

			[Enum.HumanoidStateType.Swimming] = function()
				local verticalSpeed = math.abs(rootPart.Velocity.Y)
				if verticalSpeed > 0.1 then
					sounds.Splash.Volume = math.clamp(map(verticalSpeed, 100, 350, 0.28, 1), 0, 1)
					playSound(sounds.Splash)
				end
				stopPlayingLoopedSounds(sounds.Swimming)
				sounds.Swimming.Playing = true
				playingLoopedSounds[sounds.Swimming] = true
			end,

			[Enum.HumanoidStateType.Freefall] = function()
				sounds.FreeFalling.Volume = 0
				stopPlayingLoopedSounds(sounds.FreeFalling)
				playingLoopedSounds[sounds.FreeFalling] = true
			end,

			[Enum.HumanoidStateType.Landed] = function()
				stopPlayingLoopedSounds()
				local verticalSpeed = math.abs(rootPart.Velocity.Y)
				if verticalSpeed > 75 then
					sounds.Landing.Volume = math.clamp(map(verticalSpeed, 50, 100, 0, 1), 0, 1)
					playSound(sounds.Landing)
				end
			end,

			[Enum.HumanoidStateType.Running] = function()
				stopPlayingLoopedSounds(sounds.Running)
				sounds.Running.Playing = true
				playingLoopedSounds[sounds.Running] = true
			end,

			[Enum.HumanoidStateType.Climbing] = function()
				local sound = sounds.Climbing
				if math.abs(rootPart.Velocity.Y) > 0.1 then
					sound.Playing = true
					stopPlayingLoopedSounds(sound)
				else
					stopPlayingLoopedSounds()
				end
				playingLoopedSounds[sound] = true
			end,

			[Enum.HumanoidStateType.Seated] = function()
				stopPlayingLoopedSounds()
			end,

			[Enum.HumanoidStateType.Dead] = function()
				stopPlayingLoopedSounds()
				playSound(sounds.Died)
			end,
		}

		-- updaters for looped sounds
		local loopedSoundUpdaters = {
			[sounds.Climbing] = function(dt, sound, vel)
				sound.Playing = vel.Magnitude > 0.1
			end,

			[sounds.FreeFalling] = function(dt, sound, vel)
				if vel.Magnitude > 75 then
					sound.Volume = math.clamp(sound.Volume + 0.9*dt, 0, 1)
				else
					sound.Volume = 0
				end
			end,

			[sounds.Running] = function(dt, sound, vel)
				sound.Playing = vel.Magnitude > 0.5 and humanoid.MoveDirection.Magnitude > 0.5
			end,
		}

		-- state substitutions to avoid duplicating entries in the state table
		local stateRemap = {
			[Enum.HumanoidStateType.RunningNoPhysics] = Enum.HumanoidStateType.Running,
		}

		local activeState = stateRemap[humanoid:GetState()] or humanoid:GetState()
		local activeConnections = {}

		local stateChangedConn = humanoid.StateChanged:Connect(function(_, state)
			state = stateRemap[state] or state

			if state ~= activeState then
				local transitionFunc = stateTransitions[state]

				if transitionFunc then
					transitionFunc()
				end

				activeState = state
			end
		end)

		local customStateChangedConn = SetState.Event:Connect(function(state)
			state = stateRemap[state] or state

			if state ~= activeState then
				local transitionFunc = stateTransitions[state]

				if transitionFunc then
					transitionFunc()
				end

				activeState = state
			end
		end)

		local steppedConn = RunService.Stepped:Connect(function(_, worldDt)
			-- update looped sounds on stepped
			for sound in pairs(playingLoopedSounds) do
				local updater = loopedSoundUpdaters[sound]

				if updater then
					updater(worldDt, sound, rootPart.Velocity)
				end
			end
		end)

		local humanoidAncestryChangedConn
		local rootPartAncestryChangedConn
		local characterAddedConn

		local function terminate()
			stateChangedConn:Disconnect()
			customStateChangedConn:Disconnect()
			steppedConn:Disconnect()
			humanoidAncestryChangedConn:Disconnect()
			rootPartAncestryChangedConn:Disconnect()
			characterAddedConn:Disconnect()
		end

		humanoidAncestryChangedConn = humanoid.AncestryChanged:Connect(function(_, parent)
			if not parent then
				terminate()
			end
		end)

		rootPartAncestryChangedConn = rootPart.AncestryChanged:Connect(function(_, parent)
			if not parent then
				terminate()
			end
		end)

		characterAddedConn = player.CharacterAdded:Connect(terminate)
	end

	local function playerAdded(player)
		local function characterAdded(character)
			-- Avoiding memory leaks in the face of Character/Humanoid/RootPart lifetime has a few complications:
			-- * character deparenting is a Remove instead of a Destroy, so signals are not cleaned up automatically.
			-- ** must use a waitForFirst on everything and listen for hierarchy changes.
			-- * the character might not be in the dm by the time CharacterAdded fires
			-- ** constantly check consistency with player.Character and abort if CharacterAdded is fired again
			-- * Humanoid may not exist immediately, and by the time it's inserted the character might be deparented.
			-- * RootPart probably won't exist immediately.
			-- ** by the time RootPart is inserted and Humanoid.RootPart is set, the character or the humanoid might be deparented.

			if not character.Parent then
				waitForFirst(character.AncestryChanged, player.CharacterAdded)
			end

			if player.Character ~= character or not character.Parent then
				return
			end

			local humanoid = character:FindFirstChildOfClass("Humanoid")
			while character:IsDescendantOf(game) and not humanoid do
				waitForFirst(character.ChildAdded, character.AncestryChanged, player.CharacterAdded)
				humanoid = character:FindFirstChildOfClass("Humanoid")
			end

			if player.Character ~= character or not character:IsDescendantOf(game) then
				return
			end

			-- must rely on HumanoidRootPart naming because Humanoid.RootPart does not fire changed signals
			local rootPart = character:FindFirstChild("HumanoidRootPart")
			while character:IsDescendantOf(game) and not rootPart do
				waitForFirst(character.ChildAdded, character.AncestryChanged, humanoid.AncestryChanged, player.CharacterAdded)
				rootPart = character:FindFirstChild("HumanoidRootPart")
			end

			if rootPart and humanoid:IsDescendantOf(game) and character:IsDescendantOf(game) and player.Character == character then
				initializeSoundSystem(player, humanoid, rootPart)
			end
		end

		if player.Character then
			characterAdded(player.Character)
		end
		player.CharacterAdded:Connect(characterAdded)
	end

	Players.PlayerAdded:Connect(playerAdded)
	for _, player in ipairs(Players:GetPlayers()) do
		playerAdded(player)
	end
	return SetState
end

function _StateTracker()
	local EPSILON = 0.1

	local SPEED = {
		["onRunning"] = true,
		["onClimbing"] = true 
	}

	local INAIR = {
		["onFreeFall"] = true,
		["onJumping"] = true
	}

	local STATEMAP = {
		["onRunning"] = Enum.HumanoidStateType.Running,
		["onJumping"] = Enum.HumanoidStateType.Jumping,
		["onFreeFall"] = Enum.HumanoidStateType.Freefall
	}

	local StateTracker = {}
	StateTracker.__index = StateTracker

	function StateTracker.new(humanoid, soundState)
		local self = setmetatable({}, StateTracker)

		self.Humanoid = humanoid
		self.HRP = humanoid.RootPart

		self.Speed = 0
		self.State = "onRunning"
		self.Jumped = false
		self.JumpTick = tick()

		self.SoundState = soundState

		self._ChangedEvent = Instance.new("BindableEvent")
		self.Changed = self._ChangedEvent.Event

		return self
	end

	function StateTracker:Destroy()
		self._ChangedEvent:Destroy()
	end

	function StateTracker:RequestedJump()
		self.Jumped = true
		self.JumpTick = tick()
	end

	function StateTracker:OnStep(gravityUp, grounded, isMoving)
		local cVelocity = self.HRP.Velocity
		local gVelocity = cVelocity:Dot(gravityUp)

		local oldState, oldSpeed = self.State, self.Speed

		local newState
		local newSpeed = cVelocity.Magnitude

		if (not grounded) then
			if (gVelocity > 0) then
				if (self.Jumped) then
					newState = "onJumping"
				else
					newState = "onFreeFall"
				end
			else
				if (self.Jumped) then
					self.Jumped = false
				end
				newState = "onFreeFall"
			end
		else
			if (self.Jumped and tick() - self.JumpTick > 0.1) then
				self.Jumped = false
			end
			newSpeed = (cVelocity - gVelocity*gravityUp).Magnitude
			newState = "onRunning"
		end

		newSpeed = isMoving and newSpeed or 0

		if (oldState ~= newState or (SPEED[newState] and math.abs(oldSpeed - newSpeed) > EPSILON)) then
			self.State = newState
			self.Speed = newSpeed
			self.SoundState:Fire(STATEMAP[newState])
			self._ChangedEvent:Fire(self.State, self.Speed)
		end
	end

	return StateTracker
end
function _InitObjects()
	local model = game:GetObjects("rbxassetid://17267177523")[1]
	local SPHERE = model:WaitForChild("Sphere")
	local FLOOR = model:WaitForChild("Floor")
	local VFORCE = model:WaitForChild("VectorForce")
	local BGYRO = model:WaitForChild("BodyGyro")
	local function initObjects(self)
		local hrp = self.HRP
		local humanoid = self.Humanoid
		local sphere = SPHERE:Clone()
		sphere.Size = Vector3.new(2, 2, 2)
		sphere.CanCollide = true
		sphere.Parent = self.Character
		local floor = FLOOR:Clone()
		floor.Parent = self.Character
		local isR15 = (humanoid.RigType == Enum.HumanoidRigType.R15)
		local GROUND_LIFT = _G.SpidermanLift or 0.4 -- changed with the Height box
		local height = (isR15 and (humanoid.HipHeight + hrp.Size.Y / 2 - 1 + 0.05) or 2) + GROUND_LIFT
		local weld = Instance.new("Weld")
		weld.Name = "LiftWeld"
		weld.C0 = CFrame.new(0, -height, 0.1)
		weld.Part0 = hrp
		weld.Part1 = sphere
		weld.Parent = sphere
		local weld2 = Instance.new("Weld")
		weld2.Name = "LiftWeld"
		weld2.C0 = CFrame.new(0, -(height + 1.5), 0)
		weld2.Part0 = hrp
		weld2.Part1 = floor
		weld2.Parent = floor
		local gyro = BGYRO:Clone()
		gyro.CFrame = hrp.CFrame
		gyro.Parent = hrp
		local vForce = VFORCE:Clone()
		local rootAtt = isR15 and hrp:WaitForChild("RootRigAttachment") or hrp:WaitForChild("RootAttachment")
		local forceAtt = hrp:FindFirstChild("SpidermanForceAtt") or Instance.new("Attachment")
		forceAtt.Name = "SpidermanForceAtt"
		forceAtt.CFrame = rootAtt.CFrame
		forceAtt.Parent = hrp
		vForce.Attachment0 = forceAtt
		vForce.Parent = hrp
		return sphere, gyro, vForce, floor
	end
	return initObjects
end
local plr = game.Players.LocalPlayer
local ms = plr:GetMouse()
local char
plr.CharacterAdded:Connect(function(c)
	char = c
end)
function _R6()
	function r6()
		local script = char:FindFirstChild("Animate") or script
		local stopped = false
		local Figure = char
		local Torso = Figure:WaitForChild("Torso")
		local RightShoulder = Torso:WaitForChild("Right Shoulder")
		local LeftShoulder = Torso:WaitForChild("Left Shoulder")
		local RightHip = Torso:WaitForChild("Right Hip")
		local LeftHip = Torso:WaitForChild("Left Hip")
		local Neck = Torso:WaitForChild("Neck")
		local Humanoid = Figure:WaitForChild("Humanoid")
		local pose = "Standing"
		local currentAnim = ""
		local currentAnimInstance = nil
		local currentAnimTrack = nil
		local currentAnimKeyframeHandler = nil
		local currentAnimSpeed = 1.0
		local animTable = {}
		local animNames = { 
			idle = 	{	
				{ id = "http://www.roblox.com/asset/?id=180435571", weight = 9 },
				{ id = "http://www.roblox.com/asset/?id=180435792", weight = 1 }
			},
			walk = 	{ 	
				{ id = "http://www.roblox.com/asset/?id=180426354", weight = 10 } 
			}, 
			run = 	{
				{ id = "run.xml", weight = 10 } 
			}, 
			jump = 	{
				{ id = "http://www.roblox.com/asset/?id=125750702", weight = 10 } 
			}, 
			fall = 	{
				{ id = "http://www.roblox.com/asset/?id=180436148", weight = 10 } 
			}, 
			climb = {
				{ id = "http://www.roblox.com/asset/?id=180436334", weight = 10 } 
			}, 
			sit = 	{
				{ id = "http://www.roblox.com/asset/?id=178130996", weight = 10 } 
			},	
			toolnone = {
				{ id = "http://www.roblox.com/asset/?id=182393478", weight = 10 } 
			},
			toolslash = {
				{ id = "http://www.roblox.com/asset/?id=129967390", weight = 10 } 
				--				{ id = "slash.xml", weight = 10 } 
			},
			toollunge = {
				{ id = "http://www.roblox.com/asset/?id=129967478", weight = 10 } 
			},
			wave = {
				{ id = "http://www.roblox.com/asset/?id=128777973", weight = 10 } 
			},
			point = {
				{ id = "http://www.roblox.com/asset/?id=128853357", weight = 10 } 
			},
			dance1 = {
				{ id = "http://www.roblox.com/asset/?id=182435998", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491037", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491065", weight = 10 } 
			},
			dance2 = {
				{ id = "http://www.roblox.com/asset/?id=182436842", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491248", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491277", weight = 10 } 
			},
			dance3 = {
				{ id = "http://www.roblox.com/asset/?id=182436935", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491368", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491423", weight = 10 } 
			},
			laugh = {
				{ id = "http://www.roblox.com/asset/?id=129423131", weight = 10 } 
			},
			cheer = {
				{ id = "http://www.roblox.com/asset/?id=129423030", weight = 10 } 
			},
		}
		local dances = {"dance1", "dance2", "dance3"}
		-- Existance in this list signifies that it is an emote, the value indicates if it is a looping emote
		local emoteNames = { wave = false, point = false, dance1 = true, dance2 = true, dance3 = true, laugh = false, cheer = false}
		function configureAnimationSet(name, fileList)
			if (animTable[name] ~= nil) then
				for _, connection in pairs(animTable[name].connections) do
					connection:disconnect()
				end
			end
			animTable[name] = {}
			animTable[name].count = 0
			animTable[name].totalWeight = 0	
			animTable[name].connections = {}
			-- check for config values
			local config = script:FindFirstChild(name)
			if (config ~= nil) then
				--		print("Loading anims " .. name)
				table.insert(animTable[name].connections, config.ChildAdded:connect(function(child) configureAnimationSet(name, fileList) end))
				table.insert(animTable[name].connections, config.ChildRemoved:connect(function(child) configureAnimationSet(name, fileList) end))
				local idx = 1
				for _, childPart in pairs(config:GetChildren()) do
					if (childPart:IsA("Animation")) then
						table.insert(animTable[name].connections, childPart.Changed:connect(function(property) configureAnimationSet(name, fileList) end))
						animTable[name][idx] = {}
						animTable[name][idx].anim = childPart
						local weightObject = childPart:FindFirstChild("Weight")
						if (weightObject == nil) then
							animTable[name][idx].weight = 1
						else
							animTable[name][idx].weight = weightObject.Value
						end
						animTable[name].count = animTable[name].count + 1
						animTable[name].totalWeight = animTable[name].totalWeight + animTable[name][idx].weight
						--			print(name .. " [" .. idx .. "] " .. animTable[name][idx].anim.AnimationId .. " (" .. animTable[name][idx].weight .. ")")
						idx = idx + 1
					end
				end
			end
			-- fallback to defaults
			if (animTable[name].count <= 0) then
				for idx, anim in pairs(fileList) do
					animTable[name][idx] = {}
					animTable[name][idx].anim = Instance.new("Animation")
					animTable[name][idx].anim.Name = name
					animTable[name][idx].anim.AnimationId = anim.id
					animTable[name][idx].weight = anim.weight
					animTable[name].count = animTable[name].count + 1
					animTable[name].totalWeight = animTable[name].totalWeight + anim.weight
					--			print(name .. " [" .. idx .. "] " .. anim.id .. " (" .. anim.weight .. ")")
				end
			end
		end
		-- Setup animation objects
		function scriptChildModified(child)
			local fileList = animNames[child.Name]
			if (fileList ~= nil) then
				configureAnimationSet(child.Name, fileList)
			end	
		end

		script.ChildAdded:connect(scriptChildModified)
		script.ChildRemoved:connect(scriptChildModified)


		for name, fileList in pairs(animNames) do 
			configureAnimationSet(name, fileList)
		end	

		-- ANIMATION

		-- declarations
		local toolAnim = "None"
		local toolAnimTime = 0

		local jumpAnimTime = 0
		local jumpAnimDuration = 0.3

		local toolTransitionTime = 0.1
		local fallTransitionTime = 0.3
		local jumpMaxLimbVelocity = 0.75

		-- functions

		function stopAllAnimations()
			local oldAnim = currentAnim

			-- return to idle if finishing an emote
			if (emoteNames[oldAnim] ~= nil and emoteNames[oldAnim] == false) then
				oldAnim = "idle"
			end

			currentAnim = ""
			currentAnimInstance = nil
			if (currentAnimKeyframeHandler ~= nil) then
				currentAnimKeyframeHandler:disconnect()
			end

			if (currentAnimTrack ~= nil) then
				currentAnimTrack:Stop()
				currentAnimTrack:Destroy()
				currentAnimTrack = nil
			end
			return oldAnim
		end

		function setAnimationSpeed(speed)
			if speed ~= currentAnimSpeed then
				currentAnimSpeed = speed
				currentAnimTrack:AdjustSpeed(currentAnimSpeed)
			end
		end

		function keyFrameReachedFunc(frameName)
			if (frameName == "End") then

				local repeatAnim = currentAnim
				-- return to idle if finishing an emote
				if (emoteNames[repeatAnim] ~= nil and emoteNames[repeatAnim] == false) then
					repeatAnim = "idle"
				end

				local animSpeed = currentAnimSpeed
				playAnimation(repeatAnim, 0.0, Humanoid)
				setAnimationSpeed(animSpeed)
			end
		end

		-- Preload animations
		function playAnimation(animName, transitionTime, humanoid) 

			local roll = math.random(1, animTable[animName].totalWeight) 
			local origRoll = roll
			local idx = 1
			while (roll > animTable[animName][idx].weight) do
				roll = roll - animTable[animName][idx].weight
				idx = idx + 1
			end
			--		print(animName .. " " .. idx .. " [" .. origRoll .. "]")
			local anim = animTable[animName][idx].anim
			_G.SpiderEmoting = emoteNames[animName] ~= nil

			-- switch animation		
			if (anim ~= currentAnimInstance) then

				if (currentAnimTrack ~= nil) then
					currentAnimTrack:Stop(transitionTime)
					currentAnimTrack:Destroy()
				end

				currentAnimSpeed = 1.0

				-- load it to the humanoid; get AnimationTrack
				currentAnimTrack = humanoid:LoadAnimation(anim)
				currentAnimTrack.Priority = Enum.AnimationPriority.Core

				-- play the animation
				currentAnimTrack:Play(transitionTime)
				currentAnim = animName
				currentAnimInstance = anim

				-- set up keyframe name triggers
				if (currentAnimKeyframeHandler ~= nil) then
					currentAnimKeyframeHandler:disconnect()
				end
				currentAnimKeyframeHandler = currentAnimTrack.KeyframeReached:connect(keyFrameReachedFunc)

			end

		end

		-------------------------------------------------------------------------------------------
		-------------------------------------------------------------------------------------------

		local toolAnimName = ""
		local toolAnimTrack = nil
		local toolAnimInstance = nil
		local currentToolAnimKeyframeHandler = nil

		function toolKeyFrameReachedFunc(frameName)
			if (frameName == "End") then
				--		print("Keyframe : ".. frameName)	
				playToolAnimation(toolAnimName, 0.0, Humanoid)
			end
		end


		function playToolAnimation(animName, transitionTime, humanoid, priority)	 

			local roll = math.random(1, animTable[animName].totalWeight) 
			local origRoll = roll
			local idx = 1
			while (roll > animTable[animName][idx].weight) do
				roll = roll - animTable[animName][idx].weight
				idx = idx + 1
			end
			--		print(animName .. " * " .. idx .. " [" .. origRoll .. "]")
			local anim = animTable[animName][idx].anim

			if (toolAnimInstance ~= anim) then

				if (toolAnimTrack ~= nil) then
					toolAnimTrack:Stop()
					toolAnimTrack:Destroy()
					transitionTime = 0
				end

				-- load it to the humanoid; get AnimationTrack
				toolAnimTrack = humanoid:LoadAnimation(anim)
				if priority then
					toolAnimTrack.Priority = priority
				end

				-- play the animation
				toolAnimTrack:Play(transitionTime)
				toolAnimName = animName
				toolAnimInstance = anim

				currentToolAnimKeyframeHandler = toolAnimTrack.KeyframeReached:connect(toolKeyFrameReachedFunc)
			end
		end

		function stopToolAnimations()
			local oldAnim = toolAnimName

			if (currentToolAnimKeyframeHandler ~= nil) then
				currentToolAnimKeyframeHandler:disconnect()
			end

			toolAnimName = ""
			toolAnimInstance = nil
			if (toolAnimTrack ~= nil) then
				toolAnimTrack:Stop()
				toolAnimTrack:Destroy()
				toolAnimTrack = nil
			end


			return oldAnim
		end

		-------------------------------------------------------------------------------------------
		-------------------------------------------------------------------------------------------


		function onRunning(speed)
			if _G.SpiderAnimCap then speed = math.min(speed, _G.SpiderAnimCap) end
			if speed > 0.01 then
				playAnimation("walk", 0.1, Humanoid)
				if currentAnimInstance and currentAnimInstance.AnimationId == "http://www.roblox.com/asset/?id=180426354" then
					setAnimationSpeed(speed / 14.5)
				end
				pose = "Running"
			else
				if emoteNames[currentAnim] == nil then
					playAnimation("idle", 0.1, Humanoid)
					pose = "Standing"
				end
			end
		end

		function onDied()
			pose = "Dead"
		end

		function onJumping()
			playAnimation("jump", 0.1, Humanoid)
			jumpAnimTime = jumpAnimDuration
			pose = "Jumping"
		end

		function onClimbing(speed)
			playAnimation("climb", 0.1, Humanoid)
			setAnimationSpeed(speed / 12.0)
			pose = "Climbing"
		end

		function onGettingUp()
			pose = "GettingUp"
		end

		function onFreeFall()
			if (jumpAnimTime <= 0) then
				playAnimation("fall", fallTransitionTime, Humanoid)
			end
			pose = "FreeFall"
		end

		function onFallingDown()
			pose = "FallingDown"
		end

		function onSeated()
			pose = "Seated"
		end

		function onPlatformStanding()
			pose = "PlatformStanding"
		end

		function onSwimming(speed)
			if speed > 0 then
				pose = "Running"
			else
				pose = "Standing"
			end
		end

		function getTool()	
			for _, kid in ipairs(Figure:GetChildren()) do
				if kid.className == "Tool" then return kid end
			end
			return nil
		end

		function getToolAnim(tool)
			for _, c in ipairs(tool:GetChildren()) do
				if c.Name == "toolanim" and c.className == "StringValue" then
					return c
				end
			end
			return nil
		end

		function animateTool()

			if (toolAnim == "None") then
				playToolAnimation("toolnone", toolTransitionTime, Humanoid, Enum.AnimationPriority.Idle)
				return
			end

			if (toolAnim == "Slash") then
				playToolAnimation("toolslash", 0, Humanoid, Enum.AnimationPriority.Action)
				return
			end

			if (toolAnim == "Lunge") then
				playToolAnimation("toollunge", 0, Humanoid, Enum.AnimationPriority.Action)
				return
			end
		end

		function moveSit()
			RightShoulder.MaxVelocity = 0.15
			LeftShoulder.MaxVelocity = 0.15
			RightShoulder:SetDesiredAngle(3.14 /2)
			LeftShoulder:SetDesiredAngle(-3.14 /2)
			RightHip:SetDesiredAngle(3.14 /2)
			LeftHip:SetDesiredAngle(-3.14 /2)
		end

		local lastTick = 0

		function move(time)
			local amplitude = 1
			local frequency = 1
			local deltaTime = time - lastTick
			lastTick = time

			local climbFudge = 0
			local setAngles = false

			if (jumpAnimTime > 0) then
				jumpAnimTime = jumpAnimTime - deltaTime
			end

			if (pose == "FreeFall" and jumpAnimTime <= 0) then
				playAnimation("fall", fallTransitionTime, Humanoid)
			elseif (pose == "Seated") then
				playAnimation("sit", 0.5, Humanoid)
				return
			elseif (pose == "Running") then
				playAnimation("walk", 0.1, Humanoid)
			elseif (pose == "Dead" or pose == "GettingUp" or pose == "FallingDown" or pose == "Seated" or pose == "PlatformStanding") then
				--		print("Wha " .. pose)
				stopAllAnimations()
				amplitude = 0.1
				frequency = 1
				setAngles = true
			end

			if (setAngles) then
				local desiredAngle = amplitude * math.sin(time * frequency)

				RightShoulder:SetDesiredAngle(desiredAngle + climbFudge)
				LeftShoulder:SetDesiredAngle(desiredAngle - climbFudge)
				RightHip:SetDesiredAngle(-desiredAngle)
				LeftHip:SetDesiredAngle(-desiredAngle)
			end

			-- Tool Animation handling
			local tool = getTool()
			if tool and tool:FindFirstChild("Handle") then

				local animStringValueObject = getToolAnim(tool)

				if animStringValueObject then
					toolAnim = animStringValueObject.Value
					-- message recieved, delete StringValue
					animStringValueObject.Parent = nil
					toolAnimTime = time + .3
				end

				if time > toolAnimTime then
					toolAnimTime = 0
					toolAnim = "None"
				end

				animateTool()		
			else
				stopToolAnimations()
				toolAnim = "None"
				toolAnimInstance = nil
				toolAnimTime = 0
			end
		end


		local events = {}
		local eventHum = Humanoid

		local function onUnhook()
			for i = 1, #events do
				events[i]:Disconnect()
			end
			events = {}
		end

		local function onHook()
			onUnhook()

			pose = eventHum.Sit and "Seated" or "Standing"

			events = {
				eventHum.Died:connect(onDied),
				eventHum.Running:connect(onRunning),
				eventHum.Jumping:connect(onJumping),
				eventHum.Climbing:connect(onClimbing),
				eventHum.GettingUp:connect(onGettingUp),
				eventHum.FreeFalling:connect(onFreeFall),
				eventHum.FallingDown:connect(onFallingDown),
				eventHum.Seated:connect(onSeated),
				eventHum.PlatformStanding:connect(onPlatformStanding),
				eventHum.Swimming:connect(onSwimming)
			}
		end


		onHook()

		-- setup emote chat hook
		game:GetService("Players").LocalPlayer.Chatted:connect(function(msg)
			local emote = ""
			if msg == "/e dance" then
				emote = dances[math.random(1, #dances)]
			elseif (string.sub(msg, 1, 3) == "/e ") then
				emote = string.sub(msg, 4)
			elseif (string.sub(msg, 1, 7) == "/emote ") then
				emote = string.sub(msg, 8)
			end

			if (pose == "Standing" and emoteNames[emote] ~= nil) then
				playAnimation(emote, 0.1, Humanoid)
			end

		end)


		-- main program

		-- initialize to idle
		playAnimation("idle", 0.1, Humanoid)
		pose = "Standing"

		spawn(function()
			while Figure.Parent ~= nil and not stopped do
				local _, time = wait(0.1)
				move(time)
			end
		end)

		return {
			onRunning = onRunning, 
			onDied = onDied, 
			onJumping = onJumping, 
			onClimbing = onClimbing, 
			onGettingUp = onGettingUp, 
			onFreeFall = onFreeFall, 
			onFallingDown = onFallingDown, 
			onSeated = onSeated, 
			onPlatformStanding = onPlatformStanding,
			onHook = onHook,
			onUnhook = onUnhook,
			Stop = function()
				stopped = true
				onUnhook()
				pcall(stopAllAnimations)
			end
		}

	end
	return r6()
end

function _R15()
	local function r15()
		local script = char:FindFirstChild("Animate") or script
		local stopped = false

		local Character = char
		local Humanoid = Character:WaitForChild("Humanoid")
		local pose = "Standing"

		local userNoUpdateOnLoopSuccess, userNoUpdateOnLoopValue = pcall(function() return UserSettings():IsUserFeatureEnabled("UserNoUpdateOnLoop") end)
		local userNoUpdateOnLoop = userNoUpdateOnLoopSuccess and userNoUpdateOnLoopValue
		local userAnimationSpeedDampeningSuccess, userAnimationSpeedDampeningValue = pcall(function() return UserSettings():IsUserFeatureEnabled("UserAnimationSpeedDampening") end)
		local userAnimationSpeedDampening = userAnimationSpeedDampeningSuccess and userAnimationSpeedDampeningValue

		local animateScriptEmoteHookFlagExists, animateScriptEmoteHookFlagEnabled = pcall(function()
			return UserSettings():IsUserFeatureEnabled("UserAnimateScriptEmoteHook")
		end)
		local FFlagAnimateScriptEmoteHook = true -- always on, so every emote can play

		local AnimationSpeedDampeningObject = script:FindFirstChild("ScaleDampeningPercent")
		local HumanoidHipHeight = 2

		local EMOTE_TRANSITION_TIME = 0.1

		local currentAnim = ""
		local currentAnimInstance = nil
		local currentAnimTrack = nil
		local currentAnimKeyframeHandler = nil
		local currentAnimSpeed = 1.0

		local runAnimTrack = nil
		local runAnimKeyframeHandler = nil

		local animTable = {}
		local animNames = { 
			idle = 	{	
				{ id = "http://www.roblox.com/asset/?id=507766666", weight = 1 },
				{ id = "http://www.roblox.com/asset/?id=507766951", weight = 1 },
				{ id = "http://www.roblox.com/asset/?id=507766388", weight = 9 }
			},
			walk = 	{ 	
				{ id = "http://www.roblox.com/asset/?id=507777826", weight = 10 } 
			}, 
			run = 	{
				{ id = "http://www.roblox.com/asset/?id=507767714", weight = 10 } 
			}, 
			swim = 	{
				{ id = "http://www.roblox.com/asset/?id=507784897", weight = 10 } 
			}, 
			swimidle = 	{
				{ id = "http://www.roblox.com/asset/?id=507785072", weight = 10 } 
			}, 
			jump = 	{
				{ id = "http://www.roblox.com/asset/?id=507765000", weight = 10 } 
			}, 
			fall = 	{
				{ id = "http://www.roblox.com/asset/?id=507767968", weight = 10 } 
			}, 
			climb = {
				{ id = "http://www.roblox.com/asset/?id=507765644", weight = 10 } 
			}, 
			sit = 	{
				{ id = "http://www.roblox.com/asset/?id=2506281703", weight = 10 } 
			},	
			toolnone = {
				{ id = "http://www.roblox.com/asset/?id=507768375", weight = 10 } 
			},
			toolslash = {
				{ id = "http://www.roblox.com/asset/?id=522635514", weight = 10 } 
			},
			toollunge = {
				{ id = "http://www.roblox.com/asset/?id=522638767", weight = 10 } 
			},
			wave = {
				{ id = "http://www.roblox.com/asset/?id=507770239", weight = 10 } 
			},
			point = {
				{ id = "http://www.roblox.com/asset/?id=507770453", weight = 10 } 
			},
			dance = {
				{ id = "http://www.roblox.com/asset/?id=507771019", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=507771955", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=507772104", weight = 10 } 
			},
			dance2 = {
				{ id = "http://www.roblox.com/asset/?id=507776043", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=507776720", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=507776879", weight = 10 } 
			},
			dance3 = {
				{ id = "http://www.roblox.com/asset/?id=507777268", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=507777451", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=507777623", weight = 10 } 
			},
			laugh = {
				{ id = "http://www.roblox.com/asset/?id=507770818", weight = 10 } 
			},
			cheer = {
				{ id = "http://www.roblox.com/asset/?id=507770677", weight = 10 } 
			},
		}

		-- Existance in this list signifies that it is an emote, the value indicates if it is a looping emote
		local emoteNames = { wave = false, point = false, dance = true, dance2 = true, dance3 = true, laugh = false, cheer = false}

		local PreloadAnimsUserFlag = false
		local PreloadedAnims = {}
		local successPreloadAnim, msgPreloadAnim = pcall(function()
			PreloadAnimsUserFlag = UserSettings():IsUserFeatureEnabled("UserPreloadAnimations")
		end)
		if not successPreloadAnim then
			PreloadAnimsUserFlag = false
		end

		math.randomseed(tick())

		function findExistingAnimationInSet(set, anim)
			if set == nil or anim == nil then
				return 0
			end

			for idx = 1, set.count, 1 do 
				if set[idx].anim.AnimationId == anim.AnimationId then
					return idx
				end
			end

			return 0
		end

		function configureAnimationSet(name, fileList)
			if (animTable[name] ~= nil) then
				for _, connection in pairs(animTable[name].connections) do
					connection:disconnect()
				end
			end
			animTable[name] = {}
			animTable[name].count = 0
			animTable[name].totalWeight = 0	
			animTable[name].connections = {}

			local allowCustomAnimations = true

			local success, msg = pcall(function() allowCustomAnimations = game:GetService("StarterPlayer").AllowCustomAnimations end)
			if not success then
				allowCustomAnimations = true
			end

			-- check for config values
			local config = script:FindFirstChild(name)
			if (allowCustomAnimations and config ~= nil) then
				table.insert(animTable[name].connections, config.ChildAdded:connect(function(child) configureAnimationSet(name, fileList) end))
				table.insert(animTable[name].connections, config.ChildRemoved:connect(function(child) configureAnimationSet(name, fileList) end))

				local idx = 0
				for _, childPart in pairs(config:GetChildren()) do
					if (childPart:IsA("Animation")) then
						local newWeight = 1
						local weightObject = childPart:FindFirstChild("Weight")
						if (weightObject ~= nil) then
							newWeight = weightObject.Value
						end
						animTable[name].count = animTable[name].count + 1
						idx = animTable[name].count
						animTable[name][idx] = {}
						animTable[name][idx].anim = childPart
						animTable[name][idx].weight = newWeight
						animTable[name].totalWeight = animTable[name].totalWeight + animTable[name][idx].weight
						table.insert(animTable[name].connections, childPart.Changed:connect(function(property) configureAnimationSet(name, fileList) end))
						table.insert(animTable[name].connections, childPart.ChildAdded:connect(function(property) configureAnimationSet(name, fileList) end))
						table.insert(animTable[name].connections, childPart.ChildRemoved:connect(function(property) configureAnimationSet(name, fileList) end))
					end
				end
			end

			-- fallback to defaults
			if (animTable[name].count <= 0) then
				for idx, anim in pairs(fileList) do
					animTable[name][idx] = {}
					animTable[name][idx].anim = Instance.new("Animation")
					animTable[name][idx].anim.Name = name
					animTable[name][idx].anim.AnimationId = anim.id
					animTable[name][idx].weight = anim.weight
					animTable[name].count = animTable[name].count + 1
					animTable[name].totalWeight = animTable[name].totalWeight + anim.weight
				end
			end

			-- preload anims
			if PreloadAnimsUserFlag then
				for i, animType in pairs(animTable) do
					for idx = 1, animType.count, 1 do
						if PreloadedAnims[animType[idx].anim.AnimationId] == nil then
							Humanoid:LoadAnimation(animType[idx].anim)
							PreloadedAnims[animType[idx].anim.AnimationId] = true
						end				
					end
				end
			end
		end

		------------------------------------------------------------------------------------------------------------

		function configureAnimationSetOld(name, fileList)
			if (animTable[name] ~= nil) then
				for _, connection in pairs(animTable[name].connections) do
					connection:disconnect()
				end
			end
			animTable[name] = {}
			animTable[name].count = 0
			animTable[name].totalWeight = 0	
			animTable[name].connections = {}

			local allowCustomAnimations = true

			local success, msg = pcall(function() allowCustomAnimations = game:GetService("StarterPlayer").AllowCustomAnimations end)
			if not success then
				allowCustomAnimations = true
			end

			-- check for config values
			local config = script:FindFirstChild(name)
			if (allowCustomAnimations and config ~= nil) then
				table.insert(animTable[name].connections, config.ChildAdded:connect(function(child) configureAnimationSet(name, fileList) end))
				table.insert(animTable[name].connections, config.ChildRemoved:connect(function(child) configureAnimationSet(name, fileList) end))
				local idx = 1
				for _, childPart in pairs(config:GetChildren()) do
					if (childPart:IsA("Animation")) then
						table.insert(animTable[name].connections, childPart.Changed:connect(function(property) configureAnimationSet(name, fileList) end))
						animTable[name][idx] = {}
						animTable[name][idx].anim = childPart
						local weightObject = childPart:FindFirstChild("Weight")
						if (weightObject == nil) then
							animTable[name][idx].weight = 1
						else
							animTable[name][idx].weight = weightObject.Value
						end
						animTable[name].count = animTable[name].count + 1
						animTable[name].totalWeight = animTable[name].totalWeight + animTable[name][idx].weight
						idx = idx + 1
					end
				end
			end

			-- fallback to defaults
			if (animTable[name].count <= 0) then
				for idx, anim in pairs(fileList) do
					animTable[name][idx] = {}
					animTable[name][idx].anim = Instance.new("Animation")
					animTable[name][idx].anim.Name = name
					animTable[name][idx].anim.AnimationId = anim.id
					animTable[name][idx].weight = anim.weight
					animTable[name].count = animTable[name].count + 1
					animTable[name].totalWeight = animTable[name].totalWeight + anim.weight
					-- print(name .. " [" .. idx .. "] " .. anim.id .. " (" .. anim.weight .. ")")
				end
			end

			-- preload anims
			if PreloadAnimsUserFlag then
				for i, animType in pairs(animTable) do
					for idx = 1, animType.count, 1 do 
						Humanoid:LoadAnimation(animType[idx].anim)
					end
				end
			end
		end

		-- Setup animation objects
		function scriptChildModified(child)
			local fileList = animNames[child.Name]
			if (fileList ~= nil) then
				configureAnimationSet(child.Name, fileList)
			end	
		end

		script.ChildAdded:connect(scriptChildModified)
		script.ChildRemoved:connect(scriptChildModified)


		for name, fileList in pairs(animNames) do 
			configureAnimationSet(name, fileList)
		end	

		-- ANIMATION

		-- declarations
		local toolAnim = "None"
		local toolAnimTime = 0

		local jumpAnimTime = 0
		local jumpAnimDuration = 0.31

		local toolTransitionTime = 0.1
		local fallTransitionTime = 0.2

		local currentlyPlayingEmote = false

		-- functions

		function stopAllAnimations()
			local oldAnim = currentAnim

			-- return to idle if finishing an emote
			if (emoteNames[oldAnim] ~= nil and emoteNames[oldAnim] == false) then
				oldAnim = "idle"
			end

			if FFlagAnimateScriptEmoteHook and currentlyPlayingEmote then
				oldAnim = "idle"
				currentlyPlayingEmote = false
			end

			currentAnim = ""
			currentAnimInstance = nil
			if (currentAnimKeyframeHandler ~= nil) then
				currentAnimKeyframeHandler:disconnect()
			end

			if (currentAnimTrack ~= nil) then
				currentAnimTrack:Stop()
				currentAnimTrack:Destroy()
				currentAnimTrack = nil
			end

			-- clean up walk if there is one
			if (runAnimKeyframeHandler ~= nil) then
				runAnimKeyframeHandler:disconnect()
			end

			if (runAnimTrack ~= nil) then
				runAnimTrack:Stop()
				runAnimTrack:Destroy()
				runAnimTrack = nil
			end

			return oldAnim
		end

		function getHeightScale()
			if Humanoid then
				if not Humanoid.AutomaticScalingEnabled then
					return 1
				end

				local scale = Humanoid.HipHeight / HumanoidHipHeight
				if userAnimationSpeedDampening then
					if AnimationSpeedDampeningObject == nil then
						AnimationSpeedDampeningObject = script:FindFirstChild("ScaleDampeningPercent")
					end
					if AnimationSpeedDampeningObject ~= nil then
						scale = 1 + (Humanoid.HipHeight - HumanoidHipHeight) * AnimationSpeedDampeningObject.Value / HumanoidHipHeight
					end
				end
				return scale
			end	
			return 1
		end

		local smallButNotZero = 0.0001
		function setRunSpeed(speed)
			local speedScaled = speed * 1.25
			local heightScale = getHeightScale()
			local runSpeed = speedScaled / heightScale

			if runSpeed ~= currentAnimSpeed then
				if runSpeed < 0.33 then
					currentAnimTrack:AdjustWeight(1.0)		
					runAnimTrack:AdjustWeight(smallButNotZero)
				elseif runSpeed < 0.66 then
					local weight = ((runSpeed - 0.33) / 0.33)
					currentAnimTrack:AdjustWeight(1.0 - weight + smallButNotZero)
					runAnimTrack:AdjustWeight(weight + smallButNotZero)
				else
					currentAnimTrack:AdjustWeight(smallButNotZero)
					runAnimTrack:AdjustWeight(1.0)
				end
				currentAnimSpeed = runSpeed
				runAnimTrack:AdjustSpeed(runSpeed)
				currentAnimTrack:AdjustSpeed(runSpeed)
			end	
		end

		function setAnimationSpeed(speed)
			if currentAnim == "walk" then
				setRunSpeed(speed)
			else
				if speed ~= currentAnimSpeed then
					currentAnimSpeed = speed
					currentAnimTrack:AdjustSpeed(currentAnimSpeed)
				end
			end
		end

		function keyFrameReachedFunc(frameName)
			if (frameName == "End") then
				if currentAnim == "walk" then
					if userNoUpdateOnLoop == true then
						if runAnimTrack.Looped ~= true then
							runAnimTrack.TimePosition = 0.0
						end
						if currentAnimTrack.Looped ~= true then
							currentAnimTrack.TimePosition = 0.0
						end
					else
						runAnimTrack.TimePosition = 0.0
						currentAnimTrack.TimePosition = 0.0
					end
				else
					local repeatAnim = currentAnim
					-- return to idle if finishing an emote
					if (emoteNames[repeatAnim] ~= nil and emoteNames[repeatAnim] == false) then
						repeatAnim = "idle"
					end

					if FFlagAnimateScriptEmoteHook and currentlyPlayingEmote then
						if currentAnimTrack.Looped then
							-- Allow the emote to loop
							return
						end

						repeatAnim = "idle"
						currentlyPlayingEmote = false
					end

					local animSpeed = currentAnimSpeed
					playAnimation(repeatAnim, 0.15, Humanoid)
					setAnimationSpeed(animSpeed)
				end
			end
		end

		function rollAnimation(animName)
			local roll = math.random(1, animTable[animName].totalWeight) 
			local origRoll = roll
			local idx = 1
			while (roll > animTable[animName][idx].weight) do
				roll = roll - animTable[animName][idx].weight
				idx = idx + 1
			end
			return idx
		end

		local function switchToAnim(anim, animName, transitionTime, humanoid)
			-- switch animation		
			if (anim ~= currentAnimInstance) then

				if (currentAnimTrack ~= nil) then
					currentAnimTrack:Stop(transitionTime)
					currentAnimTrack:Destroy()
				end

				if (runAnimTrack ~= nil) then
					runAnimTrack:Stop(transitionTime)
					runAnimTrack:Destroy()
					if userNoUpdateOnLoop == true then
						runAnimTrack = nil
					end
				end

				currentAnimSpeed = 1.0

				-- load it to the humanoid; get AnimationTrack
				currentAnimTrack = humanoid:LoadAnimation(anim)
				currentAnimTrack.Priority = Enum.AnimationPriority.Core

				-- play the animation
				currentAnimTrack:Play(transitionTime)
				currentAnim = animName
				currentAnimInstance = anim

				-- set up keyframe name triggers
				if (currentAnimKeyframeHandler ~= nil) then
					currentAnimKeyframeHandler:disconnect()
				end
				currentAnimKeyframeHandler = currentAnimTrack.KeyframeReached:connect(keyFrameReachedFunc)

				-- check to see if we need to blend a walk/run animation
				if animName == "walk" then
					local runAnimName = "run"
					local runIdx = rollAnimation(runAnimName)

					runAnimTrack = humanoid:LoadAnimation(animTable[runAnimName][runIdx].anim)
					runAnimTrack.Priority = Enum.AnimationPriority.Core
					runAnimTrack:Play(transitionTime)		

					if (runAnimKeyframeHandler ~= nil) then
						runAnimKeyframeHandler:disconnect()
					end
					runAnimKeyframeHandler = runAnimTrack.KeyframeReached:connect(keyFrameReachedFunc)	
				end
			end
		end

		function playAnimation(animName, transitionTime, humanoid) 	
			local idx = rollAnimation(animName)
			local anim = animTable[animName][idx].anim

			switchToAnim(anim, animName, transitionTime, humanoid)
			currentlyPlayingEmote = false
			_G.SpiderEmoting = emoteNames[animName] ~= nil -- default emotes (wave, dance...) count as emoting
		end

		function playEmote(emoteAnim, transitionTime, humanoid)
			switchToAnim(emoteAnim, emoteAnim.Name, transitionTime, humanoid)
			currentlyPlayingEmote = true
			_G.SpiderEmoting = true -- emote wheel / owned emotes
		end

		-------------------------------------------------------------------------------------------
		-------------------------------------------------------------------------------------------

		local toolAnimName = ""
		local toolAnimTrack = nil
		local toolAnimInstance = nil
		local currentToolAnimKeyframeHandler = nil

		function toolKeyFrameReachedFunc(frameName)
			if (frameName == "End") then
				playToolAnimation(toolAnimName, 0.0, Humanoid)
			end
		end


		function playToolAnimation(animName, transitionTime, humanoid, priority)	 		
			local idx = rollAnimation(animName)
			local anim = animTable[animName][idx].anim

			if (toolAnimInstance ~= anim) then

				if (toolAnimTrack ~= nil) then
					toolAnimTrack:Stop()
					toolAnimTrack:Destroy()
					transitionTime = 0
				end

				-- load it to the humanoid; get AnimationTrack
				toolAnimTrack = humanoid:LoadAnimation(anim)
				if priority then
					toolAnimTrack.Priority = priority
				end

				-- play the animation
				toolAnimTrack:Play(transitionTime)
				toolAnimName = animName
				toolAnimInstance = anim

				currentToolAnimKeyframeHandler = toolAnimTrack.KeyframeReached:connect(toolKeyFrameReachedFunc)
			end
		end

		function stopToolAnimations()
			local oldAnim = toolAnimName

			if (currentToolAnimKeyframeHandler ~= nil) then
				currentToolAnimKeyframeHandler:disconnect()
			end

			toolAnimName = ""
			toolAnimInstance = nil
			if (toolAnimTrack ~= nil) then
				toolAnimTrack:Stop()
				toolAnimTrack:Destroy()
				toolAnimTrack = nil
			end

			return oldAnim
		end

		-------------------------------------------------------------------------------------------
		-------------------------------------------------------------------------------------------
		-- STATE CHANGE HANDLERS

		function onRunning(speed)
			if _G.SpiderAnimCap then speed = math.min(speed, _G.SpiderAnimCap) end
			if speed > 0.75 then
				local scale = 16.0
				playAnimation("walk", 0.2, Humanoid)
				setAnimationSpeed(speed / scale)
				pose = "Running"
			else
				if emoteNames[currentAnim] == nil and not currentlyPlayingEmote then
					playAnimation("idle", 0.2, Humanoid)
					pose = "Standing"
				end
			end
		end

		function onDied()
			pose = "Dead"
		end

		function onJumping()
			playAnimation("jump", 0.1, Humanoid)
			jumpAnimTime = jumpAnimDuration
			pose = "Jumping"
		end

		function onClimbing(speed)
			local scale = 5.0
			playAnimation("climb", 0.1, Humanoid)
			setAnimationSpeed(speed / scale)
			pose = "Climbing"
		end

		function onGettingUp()
			pose = "GettingUp"
		end

		function onFreeFall()
			if (jumpAnimTime <= 0) then
				playAnimation("fall", fallTransitionTime, Humanoid)
			end
			pose = "FreeFall"
		end

		function onFallingDown()
			pose = "FallingDown"
		end

		function onSeated()
			pose = "Seated"
		end

		function onPlatformStanding()
			pose = "PlatformStanding"
		end

		-------------------------------------------------------------------------------------------
		-------------------------------------------------------------------------------------------

		function onSwimming(speed)
			if speed > 1.00 then
				local scale = 10.0
				playAnimation("swim", 0.4, Humanoid)
				setAnimationSpeed(speed / scale)
				pose = "Swimming"
			else
				playAnimation("swimidle", 0.4, Humanoid)
				pose = "Standing"
			end
		end

		function animateTool()
			if (toolAnim == "None") then
				playToolAnimation("toolnone", toolTransitionTime, Humanoid, Enum.AnimationPriority.Idle)
				return
			end

			if (toolAnim == "Slash") then
				playToolAnimation("toolslash", 0, Humanoid, Enum.AnimationPriority.Action)
				return
			end

			if (toolAnim == "Lunge") then
				playToolAnimation("toollunge", 0, Humanoid, Enum.AnimationPriority.Action)
				return
			end
		end

		function getToolAnim(tool)
			for _, c in ipairs(tool:GetChildren()) do
				if c.Name == "toolanim" and c.className == "StringValue" then
					return c
				end
			end
			return nil
		end

		local lastTick = 0

		function stepAnimate(currentTime)
			local amplitude = 1
			local frequency = 1
			local deltaTime = currentTime - lastTick
			lastTick = currentTime

			local climbFudge = 0
			local setAngles = false

			if (jumpAnimTime > 0) then
				jumpAnimTime = jumpAnimTime - deltaTime
			end

			if (pose == "FreeFall" and jumpAnimTime <= 0) then
				playAnimation("fall", fallTransitionTime, Humanoid)
			elseif (pose == "Seated") then
				playAnimation("sit", 0.5, Humanoid)
				return
			elseif (pose == "Running") then
				playAnimation("walk", 0.2, Humanoid)
			elseif (pose == "Dead" or pose == "GettingUp" or pose == "FallingDown" or pose == "Seated" or pose == "PlatformStanding") then
				stopAllAnimations()
				amplitude = 0.1
				frequency = 1
				setAngles = true
			end

			-- Tool Animation handling
			local tool = Character:FindFirstChildOfClass("Tool")
			if tool and tool:FindFirstChild("Handle") then
				local animStringValueObject = getToolAnim(tool)

				if animStringValueObject then
					toolAnim = animStringValueObject.Value
					-- message recieved, delete StringValue
					animStringValueObject.Parent = nil
					toolAnimTime = currentTime + .3
				end

				if currentTime > toolAnimTime then
					toolAnimTime = 0
					toolAnim = "None"
				end

				animateTool()		
			else
				stopToolAnimations()
				toolAnim = "None"
				toolAnimInstance = nil
				toolAnimTime = 0
			end
		end

		-- connect events

		local events = {}
		local eventHum = Humanoid

		local function onUnhook()
			for i = 1, #events do
				events[i]:Disconnect()
			end
			events = {}
		end

		local function onHook()
			onUnhook()

			pose = eventHum.Sit and "Seated" or "Standing"

			events = {
				eventHum.Died:connect(onDied),
				eventHum.Running:connect(onRunning),
				eventHum.Jumping:connect(onJumping),
				eventHum.Climbing:connect(onClimbing),
				eventHum.GettingUp:connect(onGettingUp),
				eventHum.FreeFalling:connect(onFreeFall),
				eventHum.FallingDown:connect(onFallingDown),
				eventHum.Seated:connect(onSeated),
				eventHum.PlatformStanding:connect(onPlatformStanding),
				eventHum.Swimming:connect(onSwimming)
			}
		end


		onHook()

		-- setup emote chat hook
		game:GetService("Players").LocalPlayer.Chatted:connect(function(msg)
			local emote = ""
			if (string.sub(msg, 1, 3) == "/e ") then
				emote = string.sub(msg, 4)
			elseif (string.sub(msg, 1, 7) == "/emote ") then
				emote = string.sub(msg, 8)
			end

			if (pose == "Standing" and not _G.SpiderBusy and emoteNames[emote] ~= nil) then
				playAnimation(emote, EMOTE_TRANSITION_TIME, Humanoid)
			end
		end)

        -- emote bindable hook: the emote wheel, /e and every owned emote end up here
        task.spawn(function()
            local bind = script:WaitForChild("PlayEmote", 10)
            if not bind then return end
            bind.OnInvoke = function(emote)
                -- only play emotes while standing still (and not charging / leaping)
                if pose ~= "Standing" or _G.SpiderBusy then
                    return false
                end
                if emoteNames[emote] ~= nil then
                    -- default emotes
                    playAnimation(emote, EMOTE_TRANSITION_TIME, Humanoid)
                    return true, currentAnimTrack
                elseif typeof(emote) == "Instance" and emote:IsA("Animation") then
                    -- every other emote
                    playEmote(emote, EMOTE_TRANSITION_TIME, Humanoid)
                    return true, currentAnimTrack
                end
                return false
            end
        end)
		-- initialize to idle
		playAnimation("idle", 0.1, Humanoid)
		pose = "Standing"
		-- loop to handle timed state transitions and tool animations
		spawn(function()
			while Character.Parent ~= nil and not stopped do
				local _, currentGameTime = wait(0.1)
				stepAnimate(currentGameTime)
			end
		end)
		return {
			onRunning = onRunning, 
			onDied = onDied, 
			onJumping = onJumping, 
			onClimbing = onClimbing, 
			onGettingUp = onGettingUp, 
			onFreeFall = onFreeFall, 
			onFallingDown = onFallingDown, 
			onSeated = onSeated, 
			onPlatformStanding = onPlatformStanding,
			onHook = onHook,
			onUnhook = onUnhook,
			Stop = function()
				stopped = true
				onUnhook()
				pcall(stopAllAnimations)
			end
		}
	end
	return r15()
end
while true do
	wait(.1)
	if plr.Character ~= nil then
		char = plr.Character
		break
	end
end
function _Controller()
	local humanoid = char:WaitForChild("Humanoid")
	local animFuncs = {}
	if (humanoid.RigType == Enum.HumanoidRigType.R6) then
		animFuncs = _R6()
	else
		animFuncs = _R15()
	end
	--print("Animation succes")
	return animFuncs
end
function _AnimationHandler()
	local AnimationHandler = {}
	AnimationHandler.__index = AnimationHandler

	function AnimationHandler.new(humanoid, animate)
		local self = setmetatable({}, AnimationHandler)

		self._AnimFuncs = _Controller()
		self.Humanoid = humanoid

		return self
	end

	function AnimationHandler:EnableDefault(bool)
		if (bool) then
			self._AnimFuncs.onHook()
		else
			self._AnimFuncs.onUnhook()
		end
	end

	function AnimationHandler:Stop()
		if self._AnimFuncs and self._AnimFuncs.Stop then
			self._AnimFuncs.Stop()
		end
	end

	function AnimationHandler:Run(name, ...)
		self._AnimFuncs[name](...)
	end

	return AnimationHandler
end

function _GravityController()

	local ZERO = Vector3.new(0, 0, 0)
	local UNIT_X = Vector3.new(1, 0, 0)
	local UNIT_Y = Vector3.new(0, 1, 0)
	local UNIT_Z = Vector3.new(0, 0, 1)
	local VEC_XY = Vector3.new(1, 0, 1)

	local IDENTITYCF = CFrame.new()

	local JUMPMODIFIER = 1.2
	local TRANSITION = 0.15
	local WALKF = 200 / 3
	local STEP_MAX = 2.2 -- highest ledge (studs) you auto-step onto

	local UIS = game:GetService("UserInputService")
	local RUNSERVICE = game:GetService("RunService")

	local InitObjects = _InitObjects()
	local AnimationHandler = _AnimationHandler()
	local StateTracker = _StateTracker()

	-- Class

	local GravityController = {}
	GravityController.__index = GravityController

	-- Private Functions

	local function getRotationBetween(u, v, axis)
		local dot, uxv = u:Dot(v), u:Cross(v)
		if (dot < -0.99999) then return CFrame.fromAxisAngle(axis, math.pi) end
		return CFrame.new(0, 0, 0, uxv.x, uxv.y, uxv.z, 1 + dot)
	end

	local function lookAt(pos, forward, up)
		local r = forward:Cross(up)
		local u = r:Cross(forward)
		return CFrame.fromMatrix(pos, r.Unit, u.Unit)
	end

	local function getMass(array)
		local mass = 0
		for _, part in next, array do
			if (part:IsA("BasePart")) then
				mass = mass + part:GetMass()
			end
		end
		return mass
	end

	-- Public Constructor
	local ExecutedPlayerModule = _PlayerModule()
	local ExecutedSounds = _sounds()
	GravityController.PlayerModule = ExecutedPlayerModule
	function GravityController.new(player)
		local self = setmetatable({}, GravityController)

        --[[ Camera
        local loaded = player.PlayerScripts:WaitForChild("PlayerScriptsLoader"):WaitForChild("Loaded")
        if (not loaded.Value) then
            --loaded.Changed:Wait()
        end
        ]]
		local playerModule = ExecutedPlayerModule
		self.Controls = playerModule:GetControls()
		self.Camera = playerModule:GetCameras()

		-- Player and character
		self.Player = player
		self.Character = player.Character
		self.Humanoid = player.Character:WaitForChild("Humanoid")
		self.HRP = player.Character:WaitForChild("HumanoidRootPart")

		-- Animation
		self.AnimationHandler = AnimationHandler.new(self.Humanoid, self.Character:WaitForChild("Animate"))
		self.AnimationHandler:EnableDefault(false)
		local ssss = game:GetService("Players").LocalPlayer.PlayerScripts:FindFirstChild("SetState") or Instance.new("BindableEvent",game:GetService("Players").LocalPlayer.PlayerScripts)
		local soundState = ExecutedSounds
		ssss.Name = "SetState"

		self.StateTracker = StateTracker.new(self.Humanoid, soundState)
		self.StateTracker.Changed:Connect(function(name, speed)
			self.AnimationHandler:Run(name, speed)
		end)

		-- Collider and forces
		local collider, gyro, vForce, floor = InitObjects(self)

		floor.Touched:Connect(function() end)
		collider.Touched:Connect(function() end)

		self.Collider = collider
		self.VForce = vForce
		self.Gyro = gyro
		self.Floor = floor

		-- Attachment to parts
		self.LastPart = workspace.Terrain
		self.LastPartCFrame = IDENTITYCF

		-- Gravity properties
		self.GravityUp = UNIT_Y
		self.Ignores = {self.Character}

		function self.Camera.GetUpVector(this, oldUpVector)
			return self.GravityUp
		end

		-- Events etc
		self.Humanoid.PlatformStand = true

		self.CharacterMass = getMass(self.Character:GetDescendants())
		self.Character.AncestryChanged:Connect(function() self.CharacterMass = getMass(self.Character:GetDescendants()) end)

		self.JumpCon = RUNSERVICE.RenderStepped:Connect(function(dt) 
			if (self.Controls:IsJumping()) then
				self:OnJumpRequest()
			end
		end)

		self.DeathCon = self.Humanoid.Died:Connect(function() self:Destroy() end)
		self.SeatCon = self.Humanoid.Seated:Connect(function(active) if (active) then self:Destroy() end end)
		self.HeartCon = RUNSERVICE.Heartbeat:Connect(function(dt) self:OnHeartbeatStep(dt) end)
		RUNSERVICE:BindToRenderStep("GravityStep", Enum.RenderPriority.Input.Value + 1, function(dt) self:OnGravityStep(dt) end)


		return self
	end

	-- Public Methods

	function GravityController:Destroy()
		if self.Destroyed then return end
		self.Destroyed = true
		pcall(function() if self.Floor then self.Floor:Destroy() end end)
		self.JumpCon:Disconnect()
		self.DeathCon:Disconnect()
		self.SeatCon:Disconnect()
		self.HeartCon:Disconnect()

		RUNSERVICE:UnbindFromRenderStep("GravityStep")

		self.Collider:Destroy()
		self.VForce:Destroy()
		self.Gyro:Destroy()
		self.StateTracker:Destroy()

		pcall(function() self.Humanoid.PlatformStand = false end)
		self.AnimationHandler:Stop()

		self.GravityUp = UNIT_Y
	end

	function GravityController:GetGravityUp(oldGravity)
		return oldGravity
	end

	function GravityController:IsGrounded(isJumpCheck)
		if (not isJumpCheck) then
			local parts = self.Floor:GetTouchingParts()
			for _, part in next, parts do
				if (not part:IsDescendantOf(self.Character)) then
					return true
				end
			end
		else
			if (self.StateTracker.Jumped) then
				return false
			end

			-- 1. check we are touching something with the collider
			local valid = {}
			local parts = self.Collider:GetTouchingParts()
			for _, part in next, parts do
				if (not part:IsDescendantOf(self.Character)) then
					table.insert(valid, part)
				end
			end

			if (#valid > 0) then
				-- 2. do a decently long downwards raycast
				local max = math.cos(self.Humanoid.MaxSlopeAngle)
				local ray = Ray.new(self.Collider.Position, -10 * self.GravityUp)
				local hit, pos, normal = workspace:FindPartOnRayWithWhitelist(ray, valid, true)

				-- 3. use slope to decide on jump
				if (hit and max <= self.GravityUp:Dot(normal)) then
					return true
				end
			end
		end
		return false
	end

	function GravityController:OnJumpRequest()
		if self.JumpHandler and self.JumpHandler(self) then return end
		if (not self.StateTracker.Jumped and self:IsGrounded(true)) then
			local hrpVel = self.HRP.Velocity
			self.HRP.Velocity = hrpVel + self.GravityUp*self.Humanoid.JumpPower*JUMPMODIFIER
			self.StateTracker:RequestedJump()
		end
	end

	function GravityController:GetMoveVector()
		return self.Controls:GetMoveVector()
	end

	function GravityController:OnHeartbeatStep(dt)
		local ray = Ray.new(self.Collider.Position, -1.1*self.GravityUp)
		local hit, pos, normal = workspace:FindPartOnRayWithIgnoreList(ray, self.Ignores)
		local lastPart = self.LastPart

		if (hit and lastPart and lastPart == hit) then
			local offset = self.LastPartCFrame:ToObjectSpace(self.HRP.CFrame)
			self.HRP.CFrame = hit.CFrame:ToWorldSpace(offset)
		end

		self.LastPart = hit
		self.LastPartCFrame = hit and hit.CFrame
	end

	function GravityController:OnGravityStep(dt)
		-- update gravity up vector
		local oldGravity = self.GravityUp
		local newGravity = self:GetGravityUp(oldGravity)

		local rotation = getRotationBetween(oldGravity, newGravity, workspace.CurrentCamera.CFrame.RightVector)
		rotation = IDENTITYCF:Lerp(rotation, self.Transition or TRANSITION)

		self.GravityUp = rotation * oldGravity

		-- get world move vector
		local camCF = workspace.CurrentCamera.CFrame
		local fDot = camCF.LookVector:Dot(newGravity)
		local cForward = math.abs(fDot) > 0.5 and -math.sign(fDot)*camCF.UpVector or camCF.LookVector

		local left = cForward:Cross(-newGravity).Unit
		local forward = -left:Cross(newGravity).Unit

		local move = self.MoveLock and ZERO or self:GetMoveVector()
		local worldMove = forward*move.z - left*move.x
		worldMove = worldMove:Dot(worldMove) > 1 and worldMove.Unit or worldMove

		local isInputMoving = worldMove:Dot(worldMove) > 0

		-- get the desired character cframe
		local hrpCFLook = self.HRP.CFrame.LookVector
		local charF = hrpCFLook:Dot(forward)*forward + hrpCFLook:Dot(left)*left
		local charR = charF:Cross(newGravity).Unit
		local newCharCF = CFrame.fromMatrix(ZERO, charR, newGravity, -charF)

		local newCharRotation = IDENTITYCF
		if (isInputMoving) then
			newCharRotation = IDENTITYCF:Lerp(getRotationBetween(charF, worldMove, newGravity), 0.7)	
		end

		local g = workspace.Gravity
		-- STEP ASSIST: the collider is a 2 stud ball, so any ledge about 1 stud high stops it dead.
		-- when you push into a low ledge with a flat top, hop up onto it (works on walls too)
		local stepNow = tick()
		if isInputMoving and not _G.SpiderBusy and stepNow - (self.LastStepAssist or 0) > 0.2 and self:IsGrounded() then
			local dir = worldMove.Unit
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { self.Character }
			params.RespectCanCollide = true
			local center = self.Collider.Position
			local feet = center - newGravity * 1 -- ground under the ball
			-- 1) is there a vertical face right in front of the feet?
			local low = workspace:Raycast(feet + newGravity * 0.3, dir * 1.9, params)
			if low and math.abs(low.Normal:Dot(newGravity)) < 0.4 then
				-- 2) is there a flat top within step height, just past the face?
				local probe = low.Position + dir * 0.4 + newGravity * (STEP_MAX + 0.2)
				local top = workspace:Raycast(probe, -newGravity * (STEP_MAX + 0.2), params)
				if top and top.Normal:Dot(newGravity) > 0.7 then
					local stepH = (top.Position - feet):Dot(newGravity)
					if stepH > 0.15 and stepH <= STEP_MAX then
						-- 3) room to stand on top (nothing at body height)?
						local head = top.Position + newGravity * 2.2
						local blockedTop = workspace:Raycast(head - dir * 1.2, dir * 2.4, params)
						if not blockedTop then
							local v = math.sqrt(2 * g * (stepH + 0.3))
							local vel = self.HRP.AssemblyLinearVelocity
							local along = vel:Dot(newGravity)
							self.HRP.AssemblyLinearVelocity = vel + newGravity * math.max(0, v - along)
							self.LastStepAssist = stepNow
						end
					end
				end
			end
		end

		-- calculate forces
		local gForce = g * self.CharacterMass * (UNIT_Y - newGravity)

		local cVelocity = self.HRP.Velocity
		local tVelocity = self.Humanoid.WalkSpeed * worldMove
		local gVelocity = cVelocity:Dot(newGravity)*newGravity
		local hVelocity = cVelocity - gVelocity

		if (hVelocity:Dot(hVelocity) < 1) then
			hVelocity = ZERO
		end

		local dVelocity = tVelocity - hVelocity
		local walkForceM = math.min(10000, WALKF * self.CharacterMass * dVelocity.Magnitude / (dt*60))
		local walkForce = walkForceM > 0 and dVelocity.Unit*walkForceM or ZERO

		-- mouse lock
		local charRotation = newCharRotation * newCharCF

		if (self.Camera:IsCamRelative()) then
			local lv = workspace.CurrentCamera.CFrame.LookVector
			local hlv = lv - charRotation.UpVector:Dot(lv)*charRotation.UpVector
			charRotation = lookAt(ZERO, hlv, charRotation.UpVector)
		end

		-- gliding: turn the whole character (and so the animation) to the flight direction
		if _G.SpiderFace then
			local up = charRotation.UpVector
			local f = _G.SpiderFace - up * up:Dot(_G.SpiderFace)
			if f.Magnitude > 0.01 then charRotation = lookAt(ZERO, f.Unit, up) end
		end

		-- get state
		self.StateTracker:OnStep(self.GravityUp, self:IsGrounded(), isInputMoving)

		-- update values
		if self.NoWalkForce then walkForce = ZERO end
		self.VForce.Force = walkForce + gForce
		self.Gyro.CFrame = charRotation
	end
	return GravityController
end
function _Draw3D()
	local module = {}

	-- Style Guide

	module.StyleGuide = {
		Point = {
			Thickness = 0.5;
			Color = Color3.new(0, 1, 0);
		},

		Line = {
			Thickness = 0.1;
			Color = Color3.new(1, 1, 0);
		},

		Ray = {
			Thickness = 0.1;
			Color = Color3.new(1, 0, 1);
		},

		Triangle = {
			Thickness = 0.05;
		};

		CFrame = {
			Thickness = 0.1;
			RightColor3 = Color3.new(1, 0, 0);
			UpColor3 = Color3.new(0, 1, 0);
			BackColor3 = Color3.new(0, 0, 1);
			PartProperties = {
				Material = Enum.Material.SmoothPlastic;
			};
		}
	}

	-- CONSTANTS

	local WEDGE = Instance.new("WedgePart")
	WEDGE.Material = Enum.Material.SmoothPlastic
	WEDGE.Anchored = true
	WEDGE.CanCollide = false

	local PART = Instance.new("Part")
	PART.Size = Vector3.new(0.1, 0.1, 0.1)
	PART.Anchored = true
	PART.CanCollide = false
	PART.TopSurface = Enum.SurfaceType.Smooth
	PART.BottomSurface = Enum.SurfaceType.Smooth
	PART.Material = Enum.Material.SmoothPlastic

	-- Functions

	local function draw(properties, style)
		local part = PART:Clone()
		for k, v in next, properties do
			part[k] = v
		end
		if (style) then
			for k, v in next, style do
				if (k ~= "Thickness") then
					part[k] = v
				end
			end
		end
		return part
	end

	function module.Draw(parent, properties)
		properties.Parent = parent
		return draw(properties, nil)
	end

	function module.Point(parent, cf_v3)
		local thickness = module.StyleGuide.Point.Thickness
		return draw({
			Size = Vector3.new(thickness, thickness, thickness);
			CFrame = (typeof(cf_v3) == "CFrame" and cf_v3 or CFrame.new(cf_v3));
			Parent = parent;
		}, module.StyleGuide.Point)
	end

	function module.Line(parent, a, b)
		local thickness = module.StyleGuide.Line.Thickness
		return draw({
			CFrame = CFrame.new((a + b)/2, b);
			Size = Vector3.new(thickness, thickness, (b - a).Magnitude);
			Parent = parent;
		}, module.StyleGuide.Line)
	end

	function module.Ray(parent, origin, direction)
		local thickness = module.StyleGuide.Ray.Thickness
		return draw({
			CFrame = CFrame.new(origin + direction/2, origin + direction);
			Size = Vector3.new(thickness, thickness, direction.Magnitude);
			Parent = parent;
		}, module.StyleGuide.Ray)
	end

	function module.Triangle(parent, a, b, c)
		local ab, ac, bc = b - a, c - a, c - b
		local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)

		if (abd > acd and abd > bcd) then
			c, a = a, c
		elseif (acd > bcd and acd > abd) then
			a, b = b, a
		end

		ab, ac, bc = b - a, c - a, c - b

		local right = ac:Cross(ab).Unit
		local up = bc:Cross(right).Unit
		local back = bc.Unit

		local height = math.abs(ab:Dot(up))
		local width1 = math.abs(ab:Dot(back))
		local width2 = math.abs(ac:Dot(back))

		local thickness = module.StyleGuide.Triangle.Thickness

		local w1 = WEDGE:Clone()
		w1.Size = Vector3.new(thickness, height, width1)
		w1.CFrame = CFrame.fromMatrix((a + b)/2, right, up, back)
		w1.Parent = parent

		local w2 = WEDGE:Clone()
		w2.Size = Vector3.new(thickness, height, width2)
		w2.CFrame = CFrame.fromMatrix((a + c)/2, -right, up, -back)
		w2.Parent = parent

		for k, v in next, module.StyleGuide.Triangle do
			if (k ~= "Thickness") then
				w1[k] = v
				w2[k] = v
			end
		end

		return w1, w2
	end

	function module.CFrame(parent, cf)
		local origin = cf.Position
		local r = cf.RightVector
		local u = cf.UpVector
		local b = -cf.LookVector

		local thickness = module.StyleGuide.CFrame.Thickness

		local right = draw({
			CFrame = CFrame.new(origin + r/2, origin + r);
			Size = Vector3.new(thickness, thickness, r.Magnitude);
			Color = module.StyleGuide.CFrame.RightColor3;
			Parent = parent;
		}, module.StyleGuide.CFrame.PartProperties)

		local up = draw({
			CFrame = CFrame.new(origin + u/2, origin + u);
			Size = Vector3.new(thickness, thickness, r.Magnitude);
			Color = module.StyleGuide.CFrame.UpColor3;
			Parent = parent;
		}, module.StyleGuide.CFrame.PartProperties)

		local back = draw({
			CFrame = CFrame.new(origin + b/2, origin + b);
			Size = Vector3.new(thickness, thickness, u.Magnitude);
			Color = module.StyleGuide.CFrame.BackColor3;
			Parent = parent;
		}, module.StyleGuide.CFrame.PartProperties)

		return right, up, back
	end

	-- Return

	return module
end
function _Draw2D()
	local module = {}

	-- Style Guide

	module.StyleGuide = {
		Point = {
			BorderSizePixel = 0;
			Size = UDim2.new(0, 4, 0, 4);
			BorderColor3 = Color3.new(0, 0, 0);
			BackgroundColor3 = Color3.new(0, 1, 0);
		},

		Line = {
			Thickness = 1;
			BorderSizePixel = 0;
			BorderColor3 = Color3.new(0, 0, 0);
			BackgroundColor3 = Color3.new(0, 1, 0);
		},

		Ray = {
			Thickness = 1;
			BorderSizePixel = 0;
			BorderColor3 = Color3.new(0, 0, 0);
			BackgroundColor3 = Color3.new(0, 1, 0);
		},

		Triangle = {
			ImageTransparency = 0;
			ImageColor3 = Color3.new(0, 1, 0);
		}
	}

	-- CONSTANTS

	local HALF = Vector2.new(0.5, 0.5)

	local RIGHT = "rbxassetid://2798177521"
	local LEFT = "rbxassetid://2798177955"

	local IMG = Instance.new("ImageLabel")
	IMG.BackgroundTransparency = 1
	IMG.AnchorPoint = HALF
	IMG.BorderSizePixel = 0

	local FRAME = Instance.new("Frame")
	FRAME.BorderSizePixel = 0
	FRAME.Size = UDim2.new(0, 0, 0, 0)
	FRAME.BackgroundColor3 = Color3.new(1, 1, 1)

	-- Functions

	function draw(properties, style)
		local frame = FRAME:Clone()
		for k, v in next, properties do
			frame[k] = v
		end
		if (style) then
			for k, v in next, style do
				if (k ~= "Thickness") then
					frame[k] = v
				end
			end
		end
		return frame
	end

	function module.Draw(parent, properties)
		properties.Parent = parent
		return draw(properties, nil)
	end

	function module.Point(parent, v2)
		return draw({
			AnchorPoint = HALF;
			Position = UDim2.new(0, v2.x, 0, v2.y);
			Parent = parent;
		}, module.StyleGuide.Point)
	end

	function module.Line(parent, a, b)
		local v = (b - a)
		local m = (a + b)/2

		return draw({
			AnchorPoint = HALF;
			Position = UDim2.new(0, m.x, 0, m.y);
			Size = UDim2.new(0, module.StyleGuide.Line.Thickness, 0, v.magnitude);
			Rotation = math.deg(math.atan2(v.y, v.x)) - 90;
			BackgroundColor3 = Color3.new(1, 1, 0);
			Parent = parent;
		}, module.StyleGuide.Line)
	end

	function module.Ray(parent, origin, direction)
		local a, b = origin, origin + direction
		local v = (b - a)
		local m = (a + b)/2

		return draw({
			AnchorPoint = HALF;
			Position = UDim2.new(0, m.x, 0, m.y);
			Size = UDim2.new(0, module.StyleGuide.Ray.Thickness, 0, v.magnitude);
			Rotation = math.deg(math.atan2(v.y, v.x)) - 90;
			Parent = parent;
		}, module.StyleGuide.Ray)
	end

	function module.Triangle(parent, a, b, c)
		local ab, ac, bc = b - a, c - a, c - b
		local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)

		if (abd > acd and abd > bcd) then
			c, a = a, c
		elseif (acd > bcd and acd > abd) then
			a, b = b, a
		end

		ab, ac, bc = b - a, c - a, c - b

		local unit = bc.unit
		local height = unit:Cross(ab)
		local flip = (height >= 0)
		local theta = math.deg(math.atan2(unit.y, unit.x)) + (flip and 0 or 180)

		local m1 = (a + b)/2
		local m2 = (a + c)/2

		local w1 = IMG:Clone()
		w1.Image = flip and RIGHT or LEFT
		w1.AnchorPoint = HALF
		w1.Size = UDim2.new(0, math.abs(unit:Dot(ab)), 0, height)
		w1.Position = UDim2.new(0, m1.x, 0, m1.y)
		w1.Rotation = theta
		w1.Parent = parent

		local w2 = IMG:Clone()
		w2.Image = flip and LEFT or RIGHT
		w2.AnchorPoint = HALF
		w2.Size = UDim2.new(0, math.abs(unit:Dot(ac)), 0, height)
		w2.Position = UDim2.new(0, m2.x, 0, m2.y)
		w2.Rotation = theta
		w2.Parent = parent

		for k, v in next, module.StyleGuide.Triangle do
			w1[k] = v
			w2[k] = v
		end

		return w1, w2
	end

	-- Return

	return module
end
function _DrawClass()
	local Draw2DModule = _Draw2D()
	local Draw3DModule = _Draw3D()

	--

	local DrawClass = {}
	local DrawClassStorage = setmetatable({}, {__mode = "k"})
	DrawClass.__index = DrawClass

	function DrawClass.new(parent)
		local self = setmetatable({}, DrawClass)

		self.Parent = parent
		DrawClassStorage[self] = {}

		self.Draw3D = {}
		for key, func in next, Draw3DModule do
			self.Draw3D[key] = function(...)
				local returns = {func(self.Parent, ...)}
				for i = 1, #returns do
					table.insert(DrawClassStorage[self], returns[i])
				end
				return unpack(returns)
			end
		end

		self.Draw2D = {}
		for key, func in next, Draw2DModule do
			self.Draw2D[key] = function(...)
				local returns = {func(self.Parent, ...)}
				for i = 1, #returns do
					table.insert(DrawClassStorage[self], returns[i])
				end
				return unpack(returns)
			end
		end

		return self
	end

	--

	function DrawClass:Clear()
		local t = DrawClassStorage[self]
		while (#t > 0) do
			local part = table.remove(t)
			if (part) then
				part:Destroy()
			end
		end
		DrawClassStorage[self] = {}
	end

	--

	return DrawClass
end


--END TEST

local PLAYERS = game:GetService("Players")

local GravityController = _GravityController()
local Controller = nil

local DrawClass = _DrawClass()

local PI2 = math.pi*2
local ZERO = Vector3.new(0, 0, 0)

local LOWER_RADIUS_OFFSET = 3 
local NUM_DOWN_RAYS = 24
local ODD_DOWN_RAY_START_RADIUS = 3	
local EVEN_DOWN_RAY_START_RADIUS = 2
local ODD_DOWN_RAY_END_RADIUS = 1.66666
local EVEN_DOWN_RAY_END_RADIUS = 1

local NUM_FEELER_RAYS = 9
local FEELER_LENGTH = 2
local FEELER_START_OFFSET = 2
local FEELER_RADIUS = 3.5
local FEELER_APEX_OFFSET = 1
local FEELER_WEIGHTING = 8

local CFG = {
	downRays = 24,
	feelerRays = 9,
	rayRange = 25,
	rotate = 0.15,
	walkSpeed = nil,
	jumpPower = nil,
	leapMin = 70,
	leapMax = 175,
	chargeTime = 1.2,
	togglePos = nil,
}

function GetGravityUp(self, oldGravityUp)
	local ignoreList = {}
	for i, player in next, PLAYERS:GetPlayers() do
		ignoreList[i] = player.Character
	end

	-- get the normal

	local hrpCF = self.HRP.CFrame
	local isR15 = (self.Humanoid.RigType == Enum.HumanoidRigType.R15)

	local origin = isR15 and hrpCF.p or hrpCF.p + 0.35*oldGravityUp
	local radialVector = math.abs(hrpCF.LookVector:Dot(oldGravityUp)) < 0.999 and hrpCF.LookVector:Cross(oldGravityUp) or hrpCF.RightVector:Cross(oldGravityUp)

	local centerRayLength = CFG.rayRange
	local centerRay = Ray.new(origin, -centerRayLength * oldGravityUp)
	local centerHit, centerHitPoint, centerHitNormal = workspace:FindPartOnRayWithIgnoreList(centerRay, ignoreList)

        --[[disable
        DrawClass:Clear()
        DrawClass.Draw3D.Ray(centerRay.Origin, centerRay.Direction)
        ]]
	local downHitCount = 0
	local totalHitCount = 0
	local centerRayHitCount = 0
	local evenRayHitCount = 0
	local oddRayHitCount = 0

	local mainDownNormal = ZERO
	if (centerHit) then
		mainDownNormal = centerHitNormal
		centerRayHitCount = 0
	end

	local downRaySum = ZERO
	for i = 1, CFG.downRays do
		local dtheta = PI2 * ((i-1)/CFG.downRays)

		local angleWeight = 0.25 + 0.75 * math.abs(math.cos(dtheta))
		local isEvenRay = (i%2 == 0)
		local startRadius = isEvenRay and EVEN_DOWN_RAY_START_RADIUS or ODD_DOWN_RAY_START_RADIUS	
		local endRadius = isEvenRay and EVEN_DOWN_RAY_END_RADIUS or ODD_DOWN_RAY_END_RADIUS
		local downRayLength = centerRayLength

		local offset = CFrame.fromAxisAngle(oldGravityUp, dtheta) * radialVector
		local dir = (LOWER_RADIUS_OFFSET * -oldGravityUp + (endRadius - startRadius) * offset)
		local ray = Ray.new(origin + startRadius * offset, downRayLength * dir.unit)
		local hit, hitPoint, hitNormal = workspace:FindPartOnRayWithIgnoreList(ray, ignoreList)
            --[[disable
            DrawClass.Draw3D.Ray(ray.Origin, ray.Direction)
            ]]
		if (hit) then
			downRaySum = downRaySum + angleWeight * hitNormal
			downHitCount = downHitCount + 1
			if isEvenRay then
				evenRayHitCount = evenRayHitCount + 1					
			else
				oddRayHitCount = oddRayHitCount + 1
			end
		end
	end

	local feelerHitCount = 0	
	local feelerNormalSum = ZERO

	for i = 1, CFG.feelerRays do
		local dtheta = 2 * math.pi * ((i-1)/CFG.feelerRays)
		local angleWeight =  0.25 + 0.75 * math.abs(math.cos(dtheta))	
		local offset = CFrame.fromAxisAngle(oldGravityUp, dtheta) * radialVector
		local dir = (FEELER_RADIUS * offset + LOWER_RADIUS_OFFSET * -oldGravityUp).unit
		local feelerOrigin = origin - FEELER_APEX_OFFSET * -oldGravityUp + FEELER_START_OFFSET * dir
		local ray = Ray.new(feelerOrigin, FEELER_LENGTH * dir)
		local hit, hitPoint, hitNormal = workspace:FindPartOnRayWithIgnoreList(ray, ignoreList)
            --[[disable
            DrawClass.Draw3D.Ray(ray.Origin, ray.Direction)
            ]]
		if (hit) then
			feelerNormalSum = feelerNormalSum + FEELER_WEIGHTING * angleWeight * hitNormal --* hitDistSqInv
			feelerHitCount = feelerHitCount + 1
		end
	end

	if (centerRayHitCount + downHitCount + feelerHitCount > 0) then
		local normalSum = mainDownNormal + downRaySum + feelerNormalSum
		if (normalSum ~= ZERO) then
			return normalSum.unit
		end
	end

	return oldGravityUp
end


----------------------------------------------------------------------
-- TOGGLE / RESPAWN MANAGER
----------------------------------------------------------------------
local RUN = game:GetService("RunService")
local UIS_ = game:GetService("UserInputService")
local LP = PLAYERS.LocalPlayer

local walkerOn = false
local embedded = GravityController.PlayerModule -- the camera/controls bundled in this script

-- the game's own camera/controls (if they exist), so only ONE set reads input at a time
local gameModule
pcall(function()
	local m = LP:WaitForChild("PlayerScripts"):FindFirstChild("PlayerModule")
	if m then gameModule = require(m) end
end)
if gameModule == embedded then gameModule = nil end

-- put the camera back upright behind the character (the wall-walk camera leaves it tilted)
local function uprightCamera()
	local cam = workspace.CurrentCamera
	if not cam then return end
	pcall(function()
		local c = embedded:GetCameras()
		c.UpVector = Vector3.new(0, 1, 0)
		c.UpCFrame = CFrame.new()
	end)
	local char = LP.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	local cf = cam.CFrame
	local look = cf.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.1 then
		flat = Vector3.new(cf.UpVector.X, 0, cf.UpVector.Z)
	end
	if flat.Magnitude < 0.1 then
		flat = Vector3.new(0, 0, -1)
	end
	flat = flat.Unit
	local focus = head and head.Position or (cf.Position + look * 10)
	local pos = focus - flat * 12 + Vector3.new(0, 4, 0)
	cam.CFrame = CFrame.lookAt(pos, focus, Vector3.new(0, 1, 0))
	cam.Focus = CFrame.new(focus)
	-- make the game's camera forget the tilted state
	pcall(function()
		if gameModule then
			local ctrl = gameModule:GetCameras().activeCameraController
			if ctrl then
				ctrl.lastCameraTransform = nil
				ctrl.lastCameraFocus = nil
			end
		end
	end)
end

local function setCamAndControls(useEmbedded)
	pcall(function()
		RUN:UnbindFromRenderStep("cameraRenderUpdate")
	end)
	if useEmbedded then
		if gameModule then
			pcall(function() gameModule:GetControls():Disable() end)
			pcall(function()
				local c = gameModule:GetCameras().activeCameraController
				if c then c:Enable(false) end
			end)
		end
		pcall(function()
			local cams = embedded:GetCameras()
			if cams.activeCameraController then cams.activeCameraController:Enable(true) end
			embedded:GetControls():Enable(true)
		end)
		pcall(function()
			RUN:BindToRenderStep("cameraRenderUpdate", Enum.RenderPriority.Camera.Value, function(dt)
				embedded:GetCameras():Update(dt)
			end)
		end)
	elseif gameModule then
		uprightCamera()
		pcall(function() embedded:GetControls():Disable() end)
		pcall(function()
			local c = embedded:GetCameras().activeCameraController
			if c then c:Enable(false) end
		end)
		pcall(function()
			local cams = gameModule:GetCameras()
			if cams.activeCameraController then cams.activeCameraController:Enable(true) end
			gameModule:GetControls():Enable(true)
			RUN:BindToRenderStep("cameraRenderUpdate", Enum.RenderPriority.Camera.Value, function(dt)
				cams:Update(dt)
			end)
		end)
	else
		-- no game camera to hand back to: keep the bundled one running as a normal camera
		uprightCamera()
		pcall(function()
			RUN:BindToRenderStep("cameraRenderUpdate", Enum.RenderPriority.Camera.Value, function(dt)
				embedded:GetCameras():Update(dt)
			end)
		end)
	end
end
----------------------------------------------------------------------
-- SPIDER LEAP (always on, no buttons)
----------------------------------------------------------------------
local Spider = {}
do
	local ANIM_IDS = {
		ceilingIdle = 136175726160425, -- Spiderman: idle on the ceiling
		charge      = 137914279665232, -- Leap: while charging (ground, wall, ceiling)
		wallCharge  = 112354510576428, -- SPIDERMAN-POSE: charging on a wall or ceiling
		wallIdle    = 132686105180268, -- custom wall idle
		preLand     = 119536270439692, -- SpiderMan-Stance: right before landing
		air         = 112744595521101, -- in the air while the body is tilted
		glide       = 123439549798563, -- Fly Me: gliding (hold jump in the air)
		jump        = 120525367027965, -- short-range leap jump
	}

	-- tweak here
	local MIN_REACH = 25       -- studs with a tiny charge
	local MAX_REACH = 1000     -- studs with a full charge
	local CHARGE_TIME = 1.2    -- seconds of holding for a full charge
	local LEAP_GRAVITY = 0.35  -- 1 = normal gravity during the leap (lower = floatier)
	local PRELAND_TIME = 0.9   -- LEAPS ONLY: the landing stance starts this long before touchdown (every other fall lands on the ground only)
	local SHORT_LEAP = 25      -- leaps shorter than this (studs): jump animation, no landing stance
	local SHORT_LAND_DIST = 60 -- leaps that cover less than this (studs) cut the landing pose dead on touchdown
	local SHORT_DROP = 35      -- falls (swing / flip / glide-fold) shorter than this (studs) cut it too
	local SHORT_TILT = 0       -- body tilt on short leaps (0 = none, 1 = full tilt like a long leap)
	local HOLD_MIN = 0.35      -- shorter than this = normal hop
	local REACH_EASE = 2       -- how the dot follows the charge bar: 1 = in step with the bar, 2 = slower start, faster end
	local FLIP_TIME = 0.85     -- how long the backflip takes (higher = slower); afterwards the normal fall pose takes over
	local FLIP_LAND_MIN = 40   -- after a wall flip, the landing pose only plays if you fall at least this many studs
	local LOOK_MIN_SCALE = 0.15 -- look sensitivity at full charge (1 = normal, lower = slower)

	-- glide (in the air after a leap: push the stick to steer, hold jump to glide)
	local GLIDE_MIN_HEIGHT = 15       -- studs above the ground you need before a glide can start
	local GLIDE_DELAY = 0.25          -- seconds after the leap starts before you can take over
	local GLIDE_START_MIN = 45        -- studs/s: slowest speed a glide can start with
	local GLIDE_START_MAX = 85        -- studs/s: fastest speed a glide can start with
	local GLIDE_FULL_SPEED = 70       -- at or above this speed you get full lift
	local GLIDE_STALL_SPEED = 22      -- below this speed the lift is gone and you drop
	local GLIDE_CLIMB = 28            -- studs/s upward at full lift
	local GLIDE_SINK = 14             -- studs/s downward right before the stall
	local GLIDE_DECAY = 8             -- studs/s of speed lost per second while holding jump (higher = shorter glide)
	local GLIDE_DRAG = 2.5            -- studs/s of speed lost per second while NOT holding jump
	local GLIDE_TURN = math.rad(110)  -- turn speed in rad/s with the stick fully pushed
	local GLIDE_TILT_MAX = math.rad(65) -- how far the body tilts up / down while gliding
	local GLIDE_TILT_SIGN = 1         -- the glide animation is already flat; flip to -1 if looking up tilts you DOWN
	local GLIDE_TILT_REF = 30         -- vertical speed (studs/s) that gives the full tilt
	local IDLE_DELAY = 3     -- seconds standing still before the ceiling idle
	local idleSince = nil
	local HEAD_LIFT = -3.4      -- how far the flipped body moves toward the ceiling
	local HAZARD_WORDS = { "lava", "kill", "death", "deadly", "damage", "spike", "acid", "hazard", "magma", "laser", "void", "trap" }
	local UP = Vector3.new(0, 1, 0)

	local tracks = {}
	local state = "none" -- none | charging | leaping
	local perchCharge = false -- started charging while perched: stay on the perch, keep the perch pose
	local chargeStart, leapStart = 0, 0
	local preLandPlayed = false
	local slipFall, slipFallStart = false, 0 -- any non-leap fall (swing, flip, trick, glide fold, slip, point launch): the landing pose only plays after touchdown
	local needRelease = false
	local freeFall, freeFallStart = false, 0 -- reached the dot in the air: keep the air pose until something solid is under you
	local hbConn = nil
	local aimTimer = 0
	local lastPlan, leapPlan = nil, nil
	local notifyFn = function() end
	local extraForce, extraAtt = nil, nil
	local flip, flipTarget, flipJoint, flipC0 = 0, false, nil, nil
	local flipProp = "C0"
	local dive, bodyYaw, bodyPitch, bodyDirty = 0, 0, 0, false
	local bodyRoll = 0 -- dive banking
	local crouchV = 0 -- charge crouch (code-driven, no animation)
	local chargeSpeed = 1 -- Leap animation speed; drops every loop while charging
	local glideSpeed, glideDir, glideStart = 0, Vector3.new(0, 0, -1), 0
	local glideFromLeap = false -- the glide came out of a charged leap: it gets the landing stance PRELAND_TIME before touchdown
	local glideLift, glideStalled, glideNormal = false, false, nil
	local leapStick0 = Vector3.new(0, 0, 0) -- stick position when the leap started
	local DIVE_MAX = math.rad(170)
	local atan2 = math.atan2 or function(y, x)
		if x > 0 then return math.atan(y / x)
		elseif x < 0 then return math.atan(y / x) + (y >= 0 and math.pi or -math.pi)
		elseif y > 0 then return math.pi / 2
		elseif y < 0 then return -math.pi / 2 end
		return 0
	end
	Spider.session = 0
	Spider.leapActive = false
	Spider.curUp = UP
	Spider.focusUpdate = function() end

	function Spider.setNotify(f) notifyFn = f end

	-- flight time grows with distance (higher numbers = slower leap)
	local function flightTime(dist)
		if dist > 330 then return 3.2 + (dist - 330) / 400 end
		if dist < SHORT_LEAP then return math.clamp(0.3 + dist / 100, 0.45, 0.7) end -- tiny charge: quick hop, not a 0.7s float
		return math.clamp(0.45 + dist / 120, 0.7, 3.2)
	end

	---------------- animations ----------------
	local function applyId(animator, animId, looped)
		local a = Instance.new("Animation")
		a.AnimationId = animId
		local ok, tr = pcall(function() return animator:LoadAnimation(a) end)
		if not ok or not tr then return nil end
		tr.Priority = Enum.AnimationPriority.Action4
		tr.Looped = looped
		return tr
	end

	local function register(name, tr)
		tracks[name] = tr
		if name == "charge" then
			-- every time the Leap animation loops it gets slower
			tr.DidLoop:Connect(function()
				chargeSpeed = math.max(0.1, chargeSpeed * 0.7)
				tr:AdjustSpeed(chargeSpeed)
			end)
		end
	end

	local function loadInto(animator, name, id, looped, session)
		if not id then return end
		task.spawn(function()
			local tr = applyId(animator, "rbxassetid://" .. tostring(id), looped)
			if tr then
				local waited = 0
				while tr.Length == 0 and waited < 3 and session == Spider.session do
					waited = waited + 0.1
					task.wait(0.1)
				end
				if tr.Length > 0 then
					if session == Spider.session then register(name, tr) end
					return
				end
			end
			-- fallback: a catalog id is not always the animation asset id
			local okG, objs = pcall(function() return game:GetObjects("rbxassetid://" .. tostring(id)) end)
			local obj = okG and objs and objs[1]
			if obj and not (obj:IsA("Animation") or obj:IsA("KeyframeSequence")) then
				obj = obj:FindFirstChildWhichIsA("Animation", true) or obj:FindFirstChildWhichIsA("KeyframeSequence", true)
			end
			local newId = nil
			if obj then
				if obj:IsA("Animation") then
					newId = obj.AnimationId
				elseif obj:IsA("KeyframeSequence") then
					local okR, hash = pcall(function()
						return game:GetService("KeyframeSequenceProvider"):RegisterKeyframeSequence(obj)
					end)
					if okR then newId = hash end
				end
			end
			if newId and session == Spider.session then
				local tr2 = applyId(animator, newId, looped)
				if tr2 then register(name, tr2) return end
			end
			notifyFn(name .. " animation did not load")
		end)
	end

	Spider.wanted = {}
	-- plays the landing pose once; if something interrupts it, it resumes instead of restarting
	function Spider.landOnce(t)
		if t.IsPlaying then return end
		Spider.landStart = Spider.landStart or tick()
		local done = tick() - Spider.landStart
		if done > 0.05 and done >= t.Length - 0.1 then return end
		t:Play(0.2)
		t.TimePosition = done
	end

	local function play(name, speed)
		Spider.wanted[name] = speed or 1
	end

	local function stop(name)
		Spider.wanted[name] = nil
	end

	-- kills the landing pose with NO fade: the default animation takes over on the same frame
	function Spider.cutLand()
		Spider.wanted.preLand = nil
		Spider.linger = 0
		Spider.landStart = nil
		local t = tracks.preLand
		if t and t.IsPlaying then t:Stop(0) end
	end

	-- highest first: only ONE of these is ever playing
	local POSE_ORDER = { "wallFlip", "swing", "preLand", "landIdle", "glide", "air", "jump",
		"wallCharge", "charge", "perch", "wallIdle", "ceilingIdle" }
	function Spider.resolvePose()
		local pick
		for _, name in ipairs(POSE_ORDER) do
			if Spider.wanted[name] and tracks[name] then pick = name break end
		end
		if not pick and tracks.preLand and tick() < (Spider.linger or 0) then pick = "preLand" end
		local fade = tick() < (Spider.fadeUntil or 0) and 0.07 or 0.2 -- quick handoff right after a dive -> swing
		for name, t in pairs(tracks) do
			if name ~= pick and t.IsPlaying and table.find(POSE_ORDER, name) then t:Stop(fade) end
		end
		if pick ~= "preLand" then Spider.landStart = nil end
		local t = pick and tracks[pick]
		if not t then return end
		if pick == "preLand" then
			Spider.landOnce(t)
			-- still in the air when it ends: hold the last frame instead of dropping the pose
			if t.IsPlaying and (state ~= "none" or slipFall) and t.TimePosition >= t.Length - 0.08 then t:AdjustSpeed(0) end
		elseif not t.IsPlaying then
			t:Play(fade, 1, Spider.wanted[pick] or 1)
		elseif t.WeightTarget < 1 then
			t:AdjustWeight(1, 0.1)
		end
	end

	---------------- body pose: head-stand on the ceiling + dive tilt in the air ----------------
	local function updateBody(dt, c)
		if not flipJoint or not flipJoint.Parent then
			flipJoint = nil
			for _, m in ipairs(c.Character:GetDescendants()) do
				if m:IsA("Motor6D") and m.Part0 == c.HRP then
					flipJoint, flipProp, flipC0 = m, "C0", m.C0
					break
				elseif m:IsA("AnimationConstraint") and m.Attachment0 and m.Attachment0.Parent == c.HRP then
					flipJoint, flipProp, flipC0 = m.Attachment0, "CFrame", m.Attachment0.CFrame
					break
				end
			end
		end
		if not flipJoint then return end
		local k = math.min(1, dt * 10)

		flip = flip + ((flipTarget and 1 or 0) - flip) * k
		if flip < 0.01 then flip = 0 elseif flip > 0.99 then flip = 1 end

		-- in the air: head leads along the flight path (like flying), relaxes when the landing stance starts
		local diveGoal = 0
		if state == "leaping" and leapPlan then
			local left = leapPlan.T - (tick() - leapStart)
			if leapPlan.close then
				diveGoal = SHORT_TILT
			else
				-- Keep the full flight tilt through the landing stance; relax only after touchdown.
				diveGoal = 1
			end
			local lv = c.HRP.CFrame:VectorToObjectSpace(c.HRP.AssemblyLinearVelocity)
			local horiz = math.sqrt(lv.X * lv.X + lv.Z * lv.Z)
			if horiz > 1 then
				local d = (atan2(-lv.X, -lv.Z) - bodyYaw + math.pi) % (2 * math.pi) - math.pi
				bodyYaw = bodyYaw + d * k
			end
			local pitchGoal = math.clamp(atan2(horiz, lv.Y), 0, DIVE_MAX)
			bodyPitch = bodyPitch + (pitchGoal - bodyPitch) * k
		elseif state == "swinging" then
			diveGoal = 1
			local lv = c.HRP.CFrame:VectorToObjectSpace(c.HRP.AssemblyLinearVelocity)
			local horiz = math.sqrt(lv.X * lv.X + lv.Z * lv.Z)
			if horiz > 1 then
				local d = (atan2(-lv.X, -lv.Z) - bodyYaw + math.pi) % (2 * math.pi) - math.pi
				bodyYaw = bodyYaw + d * k
			end
			local kk = tick() < (Spider.swingBlendT or 0) and math.min(1, dt * 16) or k
			bodyPitch = bodyPitch - bodyPitch * kk -- the swing emote has its own lean
		elseif state == "none" and Spider.trickStart then
			diveGoal = 1
			local lv = c.HRP.CFrame:VectorToObjectSpace(c.HRP.AssemblyLinearVelocity)
			if math.sqrt(lv.X * lv.X + lv.Z * lv.Z) > 1 then
				local d = (atan2(-lv.X, -lv.Z) - bodyYaw + math.pi) % (2 * math.pi) - math.pi
				bodyYaw = bodyYaw + d * k
			end
			bodyPitch = bodyPitch + (math.rad(115) - bodyPitch) * k -- past flat = tilted downwards
		elseif state == "diving" then
			-- dive: head first along the fall path
			diveGoal = 1
			local lv = c.HRP.CFrame:VectorToObjectSpace(c.HRP.AssemblyLinearVelocity)
			local horiz = math.sqrt(lv.X * lv.X + lv.Z * lv.Z)
			if horiz > 1 then
				local d = (atan2(-lv.X, -lv.Z) - bodyYaw + math.pi) % (2 * math.pi) - math.pi
				bodyYaw = bodyYaw + d * k
			end
			-- the dive uses the flat flying pose, so the pitch is simply how steeply you fall (nose down);
			-- it flares out close to the ground
			local steep = math.clamp(atan2(-lv.Y, math.max(horiz, 1)), 0, math.rad(88))
			local pitchGoal = tracks.glide and steep * (1 - (Spider.diveFlare or 0)) or math.clamp(atan2(horiz, lv.Y), 0, DIVE_MAX)
			bodyPitch = bodyPitch + (pitchGoal - bodyPitch) * k
		elseif state == "gliding" then
			-- glide: face the way you fly, lean back going up, nose down going down
			diveGoal = 1
			local v = c.HRP.AssemblyLinearVelocity
			local lv = c.HRP.CFrame:VectorToObjectSpace(v)
			local horiz = math.sqrt(lv.X * lv.X + lv.Z * lv.Z)
			if horiz > 1 then
				local d = (atan2(-lv.X, -lv.Z) - bodyYaw + math.pi) % (2 * math.pi) - math.pi
				bodyYaw = bodyYaw + d * k
			end
			local tilt, pitchGoal
			if glideLift then
				-- gliding: the body tilts the way your camera looks (look up = lean back, look down = dive)
				local camLook = workspace.CurrentCamera.CFrame.LookVector
				tilt = math.clamp(math.asin(math.clamp(camLook.Y, -1, 1)), -GLIDE_TILT_MAX, GLIDE_TILT_MAX)
				-- the glide animation is already lying flat, so looking straight ahead adds NO extra tilt
				pitchGoal = -tilt * GLIDE_TILT_SIGN
			else
				-- dropping: tilt follows how fast you fall
				tilt = math.clamp(v.Y / GLIDE_TILT_REF, -1, 1) * GLIDE_TILT_MAX
				-- the air animation is upright, so it still needs the full 90 degrees to lie flat
				pitchGoal = math.clamp(math.pi / 2 - tilt, 0, DIVE_MAX)
			end
			bodyPitch = bodyPitch + (pitchGoal - bodyPitch) * k
		end
		dive = dive + (diveGoal - dive) * k
		if dive < 0.01 then dive = 0 end
		local rollGoal = state == "diving" and (Spider.diveRoll or 0) or state == "swinging" and (Spider.swingRoll or 0)
			or state == "gliding" and (Spider.glideTurn or 0) * (Spider.GLIDE_BANK or 0.45) * (Spider.GLIDE_BANK_SIGN or 1) or 0
		bodyRoll = bodyRoll + (rollGoal - bodyRoll) * math.min(1, dt * 8)
		if math.abs(bodyRoll) < 0.002 then bodyRoll = 0 end

		local spin = 0
		if Spider.flipStart then
			local p = (tick() - Spider.flipStart) / FLIP_TIME
			if p >= 1 then Spider.flipStart = nil
			elseif not (tracks.wallFlip and tracks.wallFlip.Length > 0) then spin = math.pi * 2 * p end
		end
		local twist = 0
		if Spider.trickStart then
			local p = (tick() - Spider.trickStart) / Spider.TRICK_SPIN
			if p < 1 then
				local e = p * p * (3 - 2 * p)
				spin, twist = -math.pi * 2 * e, math.pi * 2 * e
			end
		end
		local side = 0
		local rt = Spider.relTrick
		if rt then
			local p = (tick() - rt.t) / 0.65
			local inLeap = rt.leap and state == "leaping" -- a trick thrown off a charged leap spins while you fly
				if p >= 1 or (state ~= "none" and not inLeap) or (p > 0.3 and not inLeap and c.StateTracker.State == "onRunning") then
				Spider.relTrick = nil
			else
				local a = math.pi * 2 * p * p * (3 - 2 * p)
				if rt.kind == 1 then spin = -a      -- front flip
				elseif rt.kind == 2 then spin = a   -- back flip
				elseif rt.kind == 3 then twist = a * (rt.dir or 1)  -- corkscrew twist
				else side = a * (rt.dir or 1) * (Spider.SIDE_SIGN or 1) end                   -- side flip
			end
		end
		local hv = c.HRP.AssemblyLinearVelocity
		local leaning = Spider.sprintApplied and state == "none" and c.StateTracker.State == "onRunning"
			and Vector3.new(hv.X, 0, hv.Z).Magnitude > 20
		Spider.lean = (Spider.lean or 0) + ((leaning and math.rad(14) or 0) - (Spider.lean or 0)) * math.min(1, dt * 6)
		if Spider.lean < 0.005 then Spider.lean = 0 end
		local crouchGoal = (state == "charging" and not perchCharge and _G.SpiderCfg.vfx ~= false) and Spider.getCharge() or 0
		crouchGoal = crouchGoal * crouchGoal * (3 - 2 * crouchGoal)
		crouchV = crouchV + (crouchGoal - crouchV) * k
		if crouchV < 0.01 then crouchV = 0 end
		if flip == 0 and dive == 0 and spin == 0 and twist == 0 and side == 0 and Spider.lean == 0 and crouchV == 0 and bodyRoll == 0 then
			if bodyDirty then
				flipJoint[flipProp] = flipC0
				bodyDirty = false
			end
			return
		end
		bodyDirty = true
		local crouch = CFrame.new((math.random() - 0.5) * 0.06 * crouchV * crouchV, -0.75 * crouchV + math.sin(tick() * 7) * 0.03 * crouchV, 0) * CFrame.Angles(-0.22 * crouchV, 0, 0)
		flipJoint[flipProp] = crouch * CFrame.new(0, -HEAD_LIFT * flip, 0) * CFrame.Angles(0, 0, math.pi * flip)
			* CFrame.Angles(0, bodyYaw * dive, 0) * CFrame.Angles(-bodyPitch * dive, 0, 0) * CFrame.Angles(0, 0, bodyRoll * dive) * CFrame.Angles(spin, 0, 0) * CFrame.Angles(0, twist, 0) * CFrame.Angles(0, 0, side)
			* CFrame.Angles(-Spider.lean, 0, 0) * flipC0
	end

	---------------- leap planning ----------------
	local function isHazard(part)
		if not part then return false end
		local n = string.lower(part.Name)
		local pn = part.Parent and string.lower(part.Parent.Name) or ""
		for _, w in ipairs(HAZARD_WORDS) do
			if string.find(n, w, 1, true) or string.find(pn, w, 1, true) then return true end
		end
		local lavaMat = false
		pcall(function() lavaMat = part.Material == Enum.Material.CrackedLava end)
		return lavaMat
	end

	local function rayParams(c)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { c.Character }
		params.RespectCanCollide = true
		return params
	end

	---------------- aim helpers ----------------
	local AIM = {}

	-- hats / accessories have CanCollide = false, so a normal ray flies straight through them.
	-- this is what counts as "something you can land or perch on":
	function AIM.isSolid(part)
		if part.CanCollide then return true end
		if part.Transparency >= 1 then return false end
		if part:FindFirstAncestorOfClass("Accessory") then return true end
		local m = part.Parent
		return m ~= nil and m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") ~= nil
	end

	-- raycast that also sees accessories / other players' limbs (skips invisible trigger parts)
	function AIM.cast(c, origin, dir)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.RespectCanCollide = false
		local skip = { c.Character }
		for _ = 1, 12 do
			params.FilterDescendantsInstances = skip
			local res = workspace:Raycast(origin, dir, params)
			if not res then return nil end
			if AIM.isSolid(res.Instance) then return res end
			skip[#skip + 1] = res.Instance
		end
		return nil
	end

	-- the dot travels with the charge bar: tiny charge = close, full charge = far
	function AIM.reach(amount)
		local maxReach = math.clamp(tonumber(_G.SpiderCfg.reach) or MAX_REACH, MIN_REACH + 1, 5000) -- menu slider
		return MIN_REACH + (maxReach - MIN_REACH) * (math.clamp(amount or 0, 0, 1) ^ REACH_EASE)
	end

	-- the dot / landing spot sticks to the thing it was placed on (a hat on a walking player)
	function AIM.track(plan)
		local part = plan.part
		if not part then return end
		if not part.Parent then plan.part = nil return end
		local cf = part.CFrame
		plan.target = cf:PointToWorldSpace(plan.rel)
		plan.normal = cf:VectorToWorldSpace(plan.relN).Unit
	end

	-- seconds until the ground (straight down), for the landing stance
	local function timeToGround(c)
		local hrp = c.HRP
		local res = workspace:Raycast(hrp.Position, Vector3.new(0, -500, 0), rayParams(c))
		if not res then return math.huge end
		local feet = c.Humanoid.HipHeight + hrp.Size.Y / 2
		local d = math.max(0, hrp.Position.Y - res.Position.Y - feet)
		local v = math.max(0, -hrp.AssemblyLinearVelocity.Y)
		local g = workspace.Gravity
		return (-v + math.sqrt(v * v + 2 * g * d)) / g
	end

	-- studs between your feet and whatever is below you (huge if nothing is)
	local function heightAboveGround(c)
		local hrp = c.HRP
		local res = workspace:Raycast(hrp.Position, Vector3.new(0, -500, 0), rayParams(c))
		if not res then return math.huge end
		return hrp.Position.Y - res.Position.Y - (c.Humanoid.HipHeight + hrp.Size.Y / 2)
	end

	-- is something in the way of the arc (other than the landing spot itself)?
	local function blocked(c, p0, v0, gEff, T, target)
		local params = rayParams(c)
		local prev = p0
		local steps = math.max(4, math.floor(T * 15))
		for i = 1, steps do
			local t = T * i / steps
			if t > T - 0.12 then break end
			local pos = p0 + v0 * t + Vector3.new(0, -0.5 * gEff * t * t, 0)
			local seg = pos - prev
			if i > 1 and seg.Magnitude > 0 then
				local res = workspace:Raycast(prev, seg, params)
				if res and (res.Position - target).Magnitude > 8 then return res end
			end
			prev = pos
		end
		return nil
	end

	local function aimTarget(c)
		local cam = workspace.CurrentCamera
		local vp = cam.ViewportSize
		local ray = cam:ViewportPointToRay(vp.X / 2, vp.Y / 2)
		return workspace:Raycast(ray.Origin, ray.Direction * 600, rayParams(c))
	end

	-- exact launch velocity: fixed flight time, so you land ON the circle
	local function solve(c, plan)
		local p0 = c.HRP.Position
		AIM.track(plan)
		local goal = plan.target + plan.normal * 3 -- where the HRP ends up
		local dvec = goal - p0
		local T = flightTime(dvec.Magnitude)
		local gEff = workspace.Gravity * LEAP_GRAVITY
		plan.goal, plan.T, plan.gEff = goal, T, gEff
		plan.close = dvec.Magnitude < SHORT_LEAP
		plan.vel = dvec / T + Vector3.new(0, 0.5 * gEff * T, 0)
		if blocked(c, p0, plan.vel, gEff, T, plan.target) then
			plan.ok, plan.reason = false, "path blocked"
		elseif isHazard(plan.inst) then
			plan.ok, plan.reason = false, "hazard"
		else
			plan.ok = true
			plan.reason = plan.short and "charge more" or "safe"
		end
	end

	-- the circle sits on your sight line, as far out as the charge bar allows.
	-- a surface closer than that: the circle snaps onto it. a surface further out: the circle floats
	-- on the sight line (yellow, "charge more") and slides toward it while you keep charging.
	local function makePlan(c, amount)
		local cam = workspace.CurrentCamera
		local vp = cam.ViewportSize
		local ray = cam:ViewportPointToRay(vp.X / 2, vp.Y / 2)
		local p0 = c.HRP.Position
		local reach = AIM.reach(amount)
		local res = AIM.cast(c, ray.Origin, ray.Direction * 5000)
		local plan = { ok = false, reason = "" }
		if res and (res.Position - p0).Magnitude <= reach then
			plan.target, plan.normal, plan.inst = res.Position, res.Normal, res.Instance
			if plan.inst ~= workspace.Terrain and not plan.inst.Anchored then
				plan.part = plan.inst
				plan.rel = plan.inst.CFrame:PointToObjectSpace(plan.target)
				plan.relN = plan.inst.CFrame:VectorToObjectSpace(plan.normal)
			end
		else
			-- the point on the sight line that is exactly `reach` studs from you
			local oc = ray.Origin - p0
			local b = ray.Direction:Dot(oc)
			local disc = b * b - (oc:Dot(oc) - reach * reach)
			local t = disc > 0 and (-b + math.sqrt(disc)) or reach
			plan.target, plan.normal, plan.air = ray.Origin + ray.Direction * t, UP, true
			plan.short = res ~= nil -- a surface IS under the crosshair, this charge just doesn't reach it yet
		end
		solve(c, plan)
		return plan
	end

	---------------- lifecycle ----------------
	-- focus zoom: slides into first person with the charge, glides back after
	local zoomBack = nil -- camera distance from before the charge
	function Spider.updateZoom(dt, reset)
		pcall(function()
			local cam = embedded:GetCameras().activeCameraController
			if not cam then return end
			local focusOn = _G.SpiderCfg.zoom and (not _G.SpiderCfg.fx or _G.SpiderCfg.fx.zoom ~= false)
			if state == "charging" and tick() - chargeStart > HOLD_MIN and focusOn and not reset then
				local cur = cam:GetCameraToSubjectDistance()
				local ch = Spider.visCharge()
				ch = ch * ch * (3 - 2 * ch) -- eased: the camera leans in softly instead of at a constant crawl
				if not zoomBack then
					zoomBack, Spider.zoomSet = cur, nil
				elseif Spider.zoomSet and math.abs(cur - Spider.zoomSet) > 0.3 then
					-- you zoomed in / out while charging: that becomes the new base distance
					zoomBack = ch < 0.98 and math.max(0.5, (cur - 0.5 * ch) / (1 - ch)) or cur
				end
				cam:SetCameraToSubjectDistance(zoomBack + (0.5 - zoomBack) * ch)
				Spider.zoomSet = cam:GetCameraToSubjectDistance()
			elseif zoomBack then
				local now = cam:GetCameraToSubjectDistance()
				if Spider.zoomSet and math.abs(now - Spider.zoomSet) > 0.5 then
					zoomBack, Spider.zoomSet = nil, nil -- you pinched: your zoom wins
					return
				end
				local nextDist = now + (zoomBack - now) * math.min(1, dt * 4)
				if reset or math.abs(zoomBack - nextDist) < 0.2 then
					cam:SetCameraToSubjectDistance(zoomBack)
					zoomBack = nil
				else
					-- below 1 stud the camera snaps back to first person, so start at 1
					cam:SetCameraToSubjectDistance(math.max(nextDist, 1))
					Spider.zoomSet = cam:GetCameraToSubjectDistance()
				end
			end
		end)
	end

	---------------- FIRST PERSON: camera in your face, arms (or the whole body) stay visible ----------------
	do
		local fpShow, fpChar, fpFull, fpT = {}, nil, nil, 0
		local fpPrev, fpWasOn, fpApplied = nil, false, false
		local fpFade = {} -- per part: how much it is faded out because it is in front of your eyes
		local ARMS = { LeftUpperArm = true, LeftLowerArm = true, LeftHand = true, RightUpperArm = true, RightLowerArm = true,
			RightHand = true, ["Left Arm"] = true, ["Right Arm"] = true }
		local BODY = { UpperTorso = true, LowerTorso = true, LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
			RightUpperLeg = true, RightLowerLeg = true, RightFoot = true, Torso = true, ["Left Leg"] = true, ["Right Leg"] = true }
		local HEAD_ATT = { HatAttachment = true, HairAttachment = true, FaceFrontAttachment = true, FaceCenterAttachment = true }

		local function setLTM(o, v) o.LocalTransparencyModifier = v end

		local function rebuild(char, full)
			local old = fpShow
			fpShow = {}
			local keep = {}
			local function add(o) fpShow[#fpShow + 1] = o keep[o] = true end
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BasePart") then
					if ARMS[d.Name] or (full and BODY[d.Name]) then
						add(d)
					elseif full and d.Parent and d.Parent:IsA("Accessory") then
						local att = d:FindFirstChildOfClass("Attachment")
						if not (att and HEAD_ATT[att.Name]) then add(d) end
					end
				elseif d:IsA("Decal") or d:IsA("Texture") then
					local par = d.Parent
					if par and par:IsA("BasePart") and (ARMS[par.Name] or (full and BODY[par.Name])) then add(d) end
				end
			end
			for _, o in ipairs(old) do -- e.g. switched from full body back to arms only
				if not keep[o] and o.Parent then pcall(setLTM, o, 1) end
			end
		end

		function Spider.firstPerson(dt)
			local cfg = _G.SpiderCfg
			local c = Controller
			local cam = workspace.CurrentCamera
			local ctrl = embedded:GetCameras().activeCameraController
			if not (c and not c.Destroyed and c.Character and cam and ctrl) then return end

			local cur = ctrl:GetCameraToSubjectDistance()
			if cfg.fp then
				if not fpWasOn then
					fpWasOn, fpPrev = true, (cur > 1.5 and cur or 12.5)
					ctrl:SetCameraToSubjectDistance(0.5) -- zoom into your face
				elseif state ~= "charging" and cur > 1.2 then
					cfg.fp = false -- you pinched / scrolled out: leave first person, keep your zoom
					fpWasOn = false
					if Spider.onFpChanged then Spider.onFpChanged() end
				elseif cur > 0.55 then
					ctrl:SetCameraToSubjectDistance(0.5)
				end
			end
			if not cfg.fp and fpWasOn then
				fpWasOn = false
				if cur < 1.5 then ctrl:SetCameraToSubjectDistance(fpPrev or 12.5) end
			end

			local inFP = ctrl:GetCameraToSubjectDistance() < 1.0
			if not inFP then
				fpApplied = false
				fpFade = {}
				return
			end
			-- eyes: a little forward, so you look out of your face instead of into the back of your head
			cam.CFrame = cam.CFrame * CFrame.new(0, 0, -0.35)

			local mode = cfg.fpBody or "arms"
			local char = c.Character
			if mode ~= "off" then
				local full = mode == "full"
				fpT = fpT - (dt or 0.016)
				if char ~= fpChar or fpFull ~= full or fpT <= 0 then
					fpChar, fpFull, fpT = char, full, 0.5
					rebuild(char, full)
				end
				-- arms / body parts that swing right in front of your eyes (charge, glide, swing poses) fade out
				-- so they never block the view; they come back as soon as they move out of the way
				local camCF = cam.CFrame
				local look, eye = camCF.LookVector, camCF.Position
				local function blockFade(part)
					local rel = part.Position - eye
					local d = rel.Magnitude
					if d > 5 or d < 0.001 then return 0 end
					local cosA = rel:Dot(look) / d -- 1 = dead centre of the screen
					if cosA < 0.7 then return 0 end
					return math.clamp((5 - d) / 3, 0, 1) * math.clamp((cosA - 0.7) / 0.2, 0, 1)
				end
				local k = math.min(1, (dt or 0.016) * 14)
				for _, o in ipairs(fpShow) do
					if o.Parent then
						local part = o:IsA("BasePart") and o or o.Parent
						local goal = (part and part:IsA("BasePart")) and blockFade(part) or 0
						local cur = fpFade[o] or 0
						cur = cur + (goal - cur) * k
						fpFade[o] = cur
						if math.abs(o.LocalTransparencyModifier - cur) > 0.01 then pcall(setLTM, o, cur) end
					end
				end
				fpApplied = true
			elseif fpApplied then
				for _, o in ipairs(fpShow) do
					if o.Parent then pcall(setLTM, o, 1) end
				end
				fpApplied = false
			end
		end
	end

	---------------- VFX: charge aura, focus look, speed lines, trails, impacts ----------------
	-- all client-side, no custom animations needed. SM menu: "vfx" toggles everything off.
	local VFX = { failed = false }
	Spider.vfx = VFX
	do
		local TweenService = game:GetService("TweenService")
		local RED = Color3.fromRGB(235, 40, 45)
		local WHITE = Color3.fromRGB(255, 255, 255)
		local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
		local SMOKE_TEX = "rbxasset://textures/particles/smoke_main.dds"
		local kp = NumberSequenceKeypoint.new
		local BLUE = Color3.fromRGB(70, 130, 255)
		local Debris = game:GetService("Debris")
		-- per-effect switch from the "vfx options" window (missing = on)
		local function fx(name)
			local f = _G.SpiderCfg.fx
			return not f or f[name] ~= false
		end

		local folder, aura, feetPart, rings, sparks, burst, dust, hl, cc, sgui, vigGrad, linesFrame, light, landSparks, dof
		local trails, trailAtts, lineInfo = {}, {}, {}
		local fovApplied, fovPunch, shake = 0, 0, 0
		local baseFov, lastFov = 70, 70
		local focusV, lineI = 0, 0
		local stagePrev, beatT, dofDist, chargeMem, fullT = 0, 0, 80, 0, 0 -- charge stage ticks, heartbeat, focus distance
		local camTurn, camRoll, camPitch, camPitchApplied, dip, diveV = 0, 0, 0, 0, 0, 0 -- camera work
		local dTrails, dAtts = {}, {} -- dive streaks off hands and feet
		local flash, ghostT, ghostBlue = 0, 0, false
		local prevState, airTime, lastSpeed = "none", 0, 0
		local LINES = 18

		local function approach(v, goal, rate, dt)
			return v + (goal - v) * math.min(1, dt * rate)
		end

		local function newPart(name, size, shape)
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Transparency = 1
			p.Size = size
			if shape then p.Shape = shape end
			return p
		end

		local function newEmitter(parent, tex)
			local e = Instance.new("ParticleEmitter")
			e.Texture = tex
			e.LightEmission = 1
			e.Rate = 0
			e.Parent = parent
			return e
		end

		local function destroyAll()
			pcall(function()
				local cam = workspace.CurrentCamera
				if cam and fovApplied ~= 0 then cam.FieldOfView = cam.FieldOfView - fovApplied end
			end)
			fovApplied, fovPunch, shake, focusV, lineI = 0, 0, 0, 0, 0
			flash, ghostT = 0, 0
			for _, o in ipairs({ folder, sgui, cc, dof }) do
				if o then pcall(function() o:Destroy() end) end
			end
			for _, o in ipairs(trails) do pcall(function() o:Destroy() end) end
			for _, o in ipairs(trailAtts) do pcall(function() o:Destroy() end) end
			for _, o in ipairs(dTrails) do pcall(function() o:Destroy() end) end
			for _, o in ipairs(dAtts) do pcall(function() o:Destroy() end) end
			dTrails, dAtts = {}, {}
			folder, sgui, cc, aura, feetPart, sparks, burst, dust, hl, vigGrad, linesFrame, light, landSparks = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
			trails, trailAtts, lineInfo = {}, {}, {}
			dof, stagePrev, beatT, dofDist, chargeMem, fullT = nil, 0, 0, 80, 0, 0
			VFX.hrp = nil
		end
		VFX.destroy = destroyAll

		local function build(c)
			local cam = workspace.CurrentCamera
			folder = Instance.new("Folder")
			folder.Name = "SpidermanVFX"
			folder.Parent = cam

			-- sparks gathering into you while you charge, burst when you launch
			aura = newPart("Aura", Vector3.new(7, 7, 7))
			aura.Parent = folder
			sparks = newEmitter(aura, SPARK_TEX)
			sparks.Shape = Enum.ParticleEmitterShape.Sphere
			sparks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
			sparks.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
			sparks.Speed = NumberRange.new(9, 14)
			sparks.Lifetime = NumberRange.new(0.3, 0.5)
			sparks.Size = NumberSequence.new({ kp(0, 0.55), kp(1, 0) })
			sparks.Transparency = NumberSequence.new({ kp(0, 0), kp(1, 1) })
			sparks.Color = ColorSequence.new(WHITE, RED)
			sparks.Rotation = NumberRange.new(0, 360)

			burst = newEmitter(aura, SPARK_TEX)
			burst.Shape = Enum.ParticleEmitterShape.Sphere
			burst.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
			burst.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
			burst.Speed = NumberRange.new(26, 52)
			burst.Lifetime = NumberRange.new(0.25, 0.5)
			burst.Size = NumberSequence.new({ kp(0, 0.9), kp(1, 0) })
			burst.Transparency = NumberSequence.new({ kp(0, 0), kp(1, 1) })
			burst.Color = ColorSequence.new(WHITE, RED)
			burst.Rotation = NumberRange.new(0, 360)

			-- real light on the character: pulses with the charge, flashes on launch
			light = Instance.new("PointLight")
			light.Name = "SpidermanLight"
			light.Color = RED
			light.Range = 12
			light.Brightness = 0
			light.Shadows = false
			light.Parent = aura

			-- dust puff at your feet (launch / landing)
			feetPart = newPart("Feet", Vector3.new(5, 0.2, 5))
			feetPart.Parent = folder
			dust = newEmitter(feetPart, SMOKE_TEX)
			dust.LightEmission = 0
			dust.EmissionDirection = Enum.NormalId.Top
			dust.SpreadAngle = Vector2.new(85, 85)
			dust.Speed = NumberRange.new(10, 22)
			dust.Lifetime = NumberRange.new(0.5, 0.9)
			dust.Size = NumberSequence.new({ kp(0, 2), kp(1, 7) })
			dust.Transparency = NumberSequence.new({ kp(0, 0.55), kp(1, 1) })
			dust.Color = ColorSequence.new(Color3.fromRGB(225, 225, 230))
			dust.Rotation = NumberRange.new(0, 360)

			-- sparks that spray off the surface on landing
			landSparks = newEmitter(feetPart, SPARK_TEX)
			landSparks.EmissionDirection = Enum.NormalId.Top
			landSparks.SpreadAngle = Vector2.new(70, 70)
			landSparks.Speed = NumberRange.new(24, 48)
			landSparks.Lifetime = NumberRange.new(0.25, 0.55)
			landSparks.Acceleration = Vector3.new(0, -70, 0)
			landSparks.Size = NumberSequence.new({ kp(0, 0.7), kp(1, 0) })
			landSparks.Transparency = NumberSequence.new({ kp(0, 0), kp(1, 1) })
			landSparks.Color = ColorSequence.new(WHITE, RED)
			landSparks.Rotation = NumberRange.new(0, 360)

			-- rings that close in on your feet while charging
			rings = {}
			for i = 1, 2 do
				local r = newPart("Ring" .. i, Vector3.new(0.12, 8, 8), Enum.PartType.Cylinder)
				r.Material = Enum.Material.Neon
				r.Color = RED
				r.Parent = folder
				rings[i] = r
			end

			-- body glow
			hl = Instance.new("Highlight")
			hl.Name = "SpidermanGlow"
			hl.FillColor = RED
			hl.OutlineColor = WHITE
			hl.FillTransparency = 1
			hl.OutlineTransparency = 1
			hl.Adornee = c.Character
			hl.Parent = folder

			-- "focus" colour grade
			cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "SpidermanFocus"
			cc.Enabled = false
			cc.Parent = cam

			-- "focus" depth of field: everything away from the point you are aiming at goes soft
			dof = Instance.new("DepthOfFieldEffect")
			dof.Name = "SpidermanFocusDof"
			dof.Enabled = false
			dof.FarIntensity, dof.NearIntensity, dof.InFocusRadius, dof.FocusDistance = 0, 0, 60, 80
			dof.Parent = cam

			-- wing trails for leaps and glides
			local hrp = c.HRP
			for side = -1, 1, 2 do
				local a0 = Instance.new("Attachment")
				a0.Position = Vector3.new(1.3 * side, 0.7, 0.2)
				a0.Parent = hrp
				local a1 = Instance.new("Attachment")
				a1.Position = Vector3.new(1.3 * side, -0.7, 0.2)
				a1.Parent = hrp
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = a0, a1
				tr.Lifetime = 0.45
				tr.MinLength = 0.05
				tr.FaceCamera = true
				tr.LightEmission = 0.9
				tr.Color = ColorSequence.new(WHITE, RED)
				tr.Transparency = NumberSequence.new({ kp(0, 0.35), kp(1, 1) })
				tr.WidthScale = NumberSequence.new({ kp(0, 1), kp(1, 0) })
				tr.Enabled = false
				tr.Parent = hrp
				trails[#trails + 1] = tr
				trailAtts[#trailAtts + 1] = a0
				trailAtts[#trailAtts + 1] = a1
			end

			-- dive streaks: thin white lines off hands and feet, only visible at real diving speed
			dTrails, dAtts = {}, {}
			local ch = c.Character
			for _, nm in ipairs({ "RightHand", "LeftHand", "RightFoot", "LeftFoot", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }) do
				local part = ch and ch:FindFirstChild(nm)
				if part and part:IsA("BasePart") then
					local y = nm:find(" ") and -0.9 or 0 -- R6 limbs: from the end of the limb
					local a0 = Instance.new("Attachment")
					a0.Position = Vector3.new(0.18, y, 0)
					a0.Parent = part
					local a1 = Instance.new("Attachment")
					a1.Position = Vector3.new(-0.18, y, 0)
					a1.Parent = part
					local tr = Instance.new("Trail")
					tr.Attachment0, tr.Attachment1 = a0, a1
					tr.Lifetime = 0.25
					tr.MinLength = 0.05
					tr.FaceCamera = true
					tr.LightEmission = 0.8
					tr.Color = ColorSequence.new(WHITE, Color3.fromRGB(190, 215, 255))
					tr.Transparency = NumberSequence.new({ kp(0, 0.3), kp(1, 1) })
					tr.WidthScale = NumberSequence.new({ kp(0, 1), kp(1, 0) })
					tr.Enabled = false
					tr.Parent = part
					dTrails[#dTrails + 1], dAtts[#dAtts + 1], dAtts[#dAtts + 2] = tr, a0, a1
				end
			end

			-- screen layer: dark edges while focusing + speed lines while flying
			sgui = Instance.new("ScreenGui")
			sgui.Name = "SpidermanVFXGui"
			sgui.ResetOnSpawn = false
			sgui.IgnoreGuiInset = true
			sgui.DisplayOrder = 40
			pcall(function() sgui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
			if not sgui.Parent then sgui.Parent = LP:FindFirstChild("PlayerGui") end

			vigGrad = {}
			local edges = {
				{ UDim2.new(1, 0, 0.3, 0), UDim2.new(0, 0, 0, 0), 90 },
				{ UDim2.new(1, 0, 0.3, 0), UDim2.new(0, 0, 0.7, 0), 270 },
				{ UDim2.new(0.24, 0, 1, 0), UDim2.new(0, 0, 0, 0), 0 },
				{ UDim2.new(0.24, 0, 1, 0), UDim2.new(0.76, 0, 0, 0), 180 },
			}
			for _, e in ipairs(edges) do
				local f = Instance.new("Frame")
				f.Size, f.Position = e[1], e[2]
				f.BackgroundColor3 = Color3.new(0, 0, 0)
				f.BorderSizePixel = 0
				f.Active = false
				f.Visible = false
				f.Parent = sgui
				local g = Instance.new("UIGradient")
				g.Rotation = e[3]
				g.Transparency = NumberSequence.new({ kp(0, 1), kp(1, 1) })
				g.Parent = f
				vigGrad[#vigGrad + 1] = { frame = f, grad = g }
			end

			linesFrame = Instance.new("Frame")
			linesFrame.Size = UDim2.new(1, 0, 1, 0)
			linesFrame.BackgroundTransparency = 1
			linesFrame.ClipsDescendants = true
			linesFrame.Active = false
			linesFrame.Visible = false
			linesFrame.Parent = sgui
			for i = 1, LINES do
				local f = Instance.new("Frame")
				f.AnchorPoint = Vector2.new(0.5, 0.5)
				f.BackgroundColor3 = WHITE
				f.BorderSizePixel = 0
				f.BackgroundTransparency = 1
				f.Active = false
				f.Parent = linesFrame
				lineInfo[i] = { f = f, a = (i / LINES) * math.pi * 2 + (math.random() - 0.5) * 0.12, p = math.random(), s = 0.7 + math.random() * 0.6 }
			end

			baseFov = cam.FieldOfView
			lastFov = baseFov
			VFX.hrp = c.HRP
		end

		-- ground point + normal under your feet
		local function ground(c)
			local hrp, up = c.HRP, c.GravityUp
			local reach = c.Humanoid.HipHeight + hrp.Size.Y / 2 + 6
			local res = workspace:Raycast(hrp.Position, -up * reach, rayParams(c))
			if res then return res.Position + res.Normal * 0.12, res.Normal end
			return hrp.Position - up * (reach - 6), up
		end

		local function shockRing(pos, n, from, to, dur, color)
			local r = newPart("Shock", Vector3.new(0.2, from, from), Enum.PartType.Cylinder)
			r.Material = Enum.Material.Neon
			r.Color = color
			r.Transparency = 0.25
			r.CFrame = CFrame.lookAt(pos, pos + n) * CFrame.Angles(0, math.pi / 2, 0)
			r.Parent = folder
			TweenService:Create(r, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = Vector3.new(0.2, to, to), Transparency = 1 }):Play()
			task.delay(dur + 0.05, function() r:Destroy() end)
		end

		-- afterimage: a neon copy of every visible body part that fades out (red / blue, spider-verse style)
		local function spawnGhost(c)
			local char = c.Character
			if not char or not folder then return end
			ghostBlue = not ghostBlue
			local col = ghostBlue and BLUE or RED
			for _, part in ipairs(char:GetChildren()) do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 0.95 then
					local ok, g = pcall(function() return part:Clone() end)
					if ok and g then
						for _, ch in ipairs(g:GetChildren()) do
							if not ch:IsA("DataModelMesh") then pcall(function() ch:Destroy() end) end
						end
						pcall(function() if g:IsA("MeshPart") then g.TextureID = "" end end)
						g.Anchored = true
						g.CanCollide = false
						g.CanQuery = false
						g.CanTouch = false
						g.CastShadow = false
						g.Material = Enum.Material.Neon
						g.Color = col
						g.Transparency = 0.45
						g.CFrame = part.CFrame
						g.Parent = folder
						TweenService:Create(g, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
							{ Transparency = 1 }):Play()
						Debris:AddItem(g, 0.45)
					end
				end
			end
		end

		-- web thread: a white strand from where you launched to you, thinning out
		function VFX.web(c)
			if not folder then return end
			local anchor = newPart("WebAnchor", Vector3.new(0.2, 0.2, 0.2))
			anchor.CFrame = CFrame.new(c.HRP.Position)
			anchor.Parent = folder
			local a0 = Instance.new("Attachment")
			a0.Parent = anchor
			local a1 = Instance.new("Attachment")
			a1.Parent = aura
			local bm = Instance.new("Beam")
			bm.Attachment0, bm.Attachment1 = a0, a1
			bm.Color = ColorSequence.new(WHITE)
			bm.LightEmission = 1
			bm.LightInfluence = 0
			bm.FaceCamera = true
			bm.Segments = 10
			bm.Width0, bm.Width1 = 0.22, 0.06
			bm.Parent = anchor
			TweenService:Create(bm, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Width0 = 0, Width1 = 0 }):Play()
			Debris:AddItem(anchor, 0.5)
			Debris:AddItem(a1, 0.5)
		end

		function VFX.launch(c)
			if not folder then return end
			local pos, n = ground(c)
			if fx("shock") then
				local cmr = (leapPlan and leapPlan.zip) and 0.7 or chargeMem
				shockRing(pos, n, 4, 14 + 14 * cmr, 0.4, WHITE)
				shockRing(pos, n, 3, 10 + 10 * cmr, 0.3, RED)
			end
			feetPart.CFrame = CFrame.lookAt(pos, pos + n) * CFrame.Angles(-math.pi / 2, 0, 0)
			if fx("dust") then dust:Emit(18) end
			aura.CFrame = CFrame.new(c.HRP.Position)
			-- the harder you charged, the harder it kicks (a zip counts as a good charge)
			local cm = (leapPlan and leapPlan.zip) and 0.7 or chargeMem
			chargeMem = 0
			if fx("sparks") then burst:Emit(math.floor(16 + 30 * cm)) end
			if fx("web") then VFX.web(c) end
			if fx("light") then flash = 2 + 2.5 * cm end
			if fx("fov") then fovPunch = 9 + 9 * cm end
			if fx("shake") then shake = math.max(shake, 0.12 + 0.24 * cm) end
		end

		function VFX.impact(c, k)
			if not folder then return end
			local pos, n = ground(c)
			if fx("shock") then shockRing(pos, n, 3, 12 + 22 * k, 0.35, WHITE) end
			feetPart.CFrame = CFrame.lookAt(pos, pos + n) * CFrame.Angles(-math.pi / 2, 0, 0)
			if fx("dust") then dust:Emit(math.floor(8 + 30 * k)) end
			if fx("landsparks") then landSparks:Emit(math.floor(10 + 34 * k)) end
			if fx("light") then flash = 1 + 2 * k end
			if fx("fov") then fovPunch = -8 * k end
			if fx("shake") then shake = math.max(shake, 0.12 + 0.35 * k) end
			if fx("shake") then dip = math.max(dip, 0.25 + 0.9 * k) end -- the camera sinks with the landing
		end

		-- pulling out of a dive: the fall turns into forward speed. near the ground: ring + dust; always: a g-force squeeze
		function VFX.pullout(c, k, nearGround)
			if not folder then return end
			k = math.clamp(k or 0.6, 0.1, 1)
			if nearGround then
				local pos, n = ground(c)
				if fx("shock") then shockRing(pos, n, 3, 10 + 16 * k, 0.4, WHITE) end
				feetPart.CFrame = CFrame.lookAt(pos, pos + n) * CFrame.Angles(-math.pi / 2, 0, 0)
				if fx("dust") then dust:Emit(math.floor(8 + 22 * k)) end
			end
			if fx("light") then flash = math.max(flash, 0.8 + 1.4 * k) end
			if fx("fov") then fovPunch = -6 * k end
			if fx("shake") then shake = math.max(shake, 0.1 + 0.3 * k) end
		end

		function VFX.update(dt)
			local c = Controller
			local cam = workspace.CurrentCamera
			if _G.SpiderCfg.vfx == false or not (c and not c.Destroyed and c.HRP and c.HRP.Parent and c.Humanoid and cam) then
				if folder or cc then destroyAll() end
				return
			end
			if VFX.failed then return end
			if not folder or folder.Parent ~= cam or VFX.hrp ~= c.HRP then
				destroyAll()
				local ok = pcall(build, c)
				if not ok then
					destroyAll()
					VFX.failed = true
					return
				end
			end

			local hrp = c.HRP
			local speed = hrp.AssemblyLinearVelocity.Magnitude
			local charging = state == "charging" and tick() - chargeStart > HOLD_MIN
			local charge = charging and Spider.visCharge() or 0
			local ce = charge * charge * (3 - 2 * charge) -- smoothstep: leans in gently, then builds
			if charging then chargeMem = charge end

			-- charge stages: soft ticks at 1/3 and 2/3, a clear pop when the charge is full
			local stage = charging and (charge >= 0.999 and 3 or math.floor(charge * 3)) or 0
			if charging and stage > stagePrev then
				if stage < 3 then
					if fx("light") then flash = math.max(flash, 0.45 + 0.35 * stage) end
					if fx("fov") then fovPunch = math.max(fovPunch, 1.5 * stage) end
					if fx("shake") then shake = math.max(shake, 0.015 * stage) end
				elseif fx("ready") then
					fullT = tick()
					if fx("light") then flash = math.max(flash, 2.4) end
					if fx("fov") then fovPunch = math.max(fovPunch, 5) end
					if fx("shake") then shake = math.max(shake, 0.07) end
					if fx("sparks") then sparks:Emit(26) end
					if fx("shock") then
						local gp, gn = ground(c)
						shockRing(gp, gn, 2, 11, 0.32, WHITE)
					end
				end
			end
			stagePrev = stage
			local flying = state == "leaping" or state == "gliding" or state == "diving" or state == "swinging" or Spider.momentum

			-- launch + landing impacts
			if state == "leaping" and prevState ~= "leaping" then VFX.launch(c) end
			if state == "swinging" and prevState ~= "swinging" then
				if fx("fov") then fovPunch = math.max(fovPunch, 7) end
				if fx("shake") then shake = math.max(shake, 0.08) end
			end
			if prevState == "swinging" and state == "none" and fx("fov") then fovPunch = math.max(fovPunch, 6) end -- the fling
			if state == "diving" and prevState ~= "diving" then -- the tuck: quick fov kick + a little rumble
				if fx("fov") then fovPunch = 12 end
				if fx("shake") then shake = math.max(shake, 0.15) end
				if fx("light") then flash = math.max(flash, 1.2) end
				if fx("sparks") then burst:Emit(14) end
			end
			prevState = state
			if c.StateTracker.State == "onRunning" then
				if airTime > 0.3 and lastSpeed > 45 then
					VFX.impact(c, math.clamp((lastSpeed - 45) / 100, 0.15, 1))
				end
				airTime = 0
			else
				airTime = airTime + dt
				lastSpeed = speed
			end

			-- charge aura + converging rings + body glow
			aura.CFrame = CFrame.new(hrp.Position)
			sparks.Rate = (charging and fx("sparks")) and (20 + 140 * charge) or 0
			local pulse = 0.5 + 0.5 * math.sin(tick() * (8 + 14 * charge))
			if charging and fx("rings") then
				local pos, n = ground(c)
				for i, r in ipairs(rings) do
					local p = (tick() * (1.1 + charge) + (i - 1) * 0.5) % 1
					local d = 3 + 11 * (1 - p)
					r.Size = Vector3.new(0.12, d, d)
					r.CFrame = CFrame.lookAt(pos, pos + n) * CFrame.Angles(0, math.pi / 2, 0)
					r.Transparency = 1 - (0.15 + 0.7 * charge) * math.sin(p * math.pi)
					r.Color = RED:Lerp(WHITE, charge)
				end
			else
				for _, r in ipairs(rings) do r.Transparency = 1 end
			end
			if charging and fx("glow") then
				hl.FillColor = (charge >= 0.999) and WHITE:Lerp(RED, pulse) or RED
				hl.FillTransparency = 1 - (0.12 + 0.3 * pulse) * charge
				hl.OutlineTransparency = 1 - (0.3 + 0.7 * charge)
			else
				hl.FillTransparency = approach(hl.FillTransparency, 1, 10, dt)
				hl.OutlineTransparency = approach(hl.OutlineTransparency, 1, 10, dt)
			end
			flash = approach(flash, 0, 7, dt)
			if fx("light") then
				light.Brightness = (charging and (0.6 + 2.6 * charge + ((charge >= 0.999) and 0.8 * pulse or 0)) or 0) + flash
				light.Color = RED:Lerp(WHITE, charge)
				light.Range = 10 + 10 * charge
			else
				light.Brightness = 0
			end

			-- focus look: the world drains of colour and goes soft around the point you aim at, the edges close in
			-- and a heartbeat that speeds up with the charge pulses the vignette
			focusV = approach(focusV, fx("focus") and ce or 0, 7, dt)
			beatT = beatT + dt * (1.2 + 2.4 * focusV) * math.pi * 2
			local thump = (fx("pulse") and focusV > 0.05) and math.max(0, math.sin(beatT)) ^ 7 or 0
			local pop = math.max(0, 1 - (tick() - fullT) / 0.35) * (stagePrev == 3 and 1 or 0) -- ready pop (colour comes back for a blink)
			if focusV > 0.01 then
				cc.Enabled = true
				cc.Saturation = -0.38 * focusV * (1 - 0.8 * pop)
				cc.Contrast = 0.16 * focusV + 0.05 * thump * focusV + 0.1 * pop
				cc.Brightness = -0.05 * focusV + 0.035 * thump * focusV + 0.06 * pop
				cc.TintColor = WHITE:Lerp(Color3.fromRGB(255, 226, 228), focusV):Lerp(WHITE, pop * 0.7)
				local a = 1 - (0.62 + 0.18 * thump) * focusV
				for _, v in ipairs(vigGrad) do
					v.frame.Visible = true
					v.grad.Transparency = NumberSequence.new({ kp(0, a), kp(1, 1) })
				end
			else
				cc.Enabled = false
				for _, v in ipairs(vigGrad) do v.frame.Visible = false end
			end
			-- depth of field: sharp at the aim point, soft everywhere else
			if dof then
				if fx("dof") and focusV > 0.02 then
					local want = 70
					if lastPlan and lastPlan.target then want = (lastPlan.target - cam.CFrame.Position).Magnitude end
					dofDist = approach(dofDist, math.clamp(want, 8, 600), 8, dt)
					dof.Enabled = true
					dof.FocusDistance = dofDist
					dof.InFocusRadius = math.max(14, 45 - 28 * focusV + dofDist * 0.06)
					dof.FarIntensity = 0.5 * focusV
					dof.NearIntensity = 0.22 * focusV
				else
					dof.Enabled = false
					dof.FarIntensity, dof.NearIntensity = 0, 0
				end
			end

			-- speed lines + trails
			lineI = approach(lineI, flying and math.clamp((speed - 55) / 90, 0, 1) or 0, 6, dt)
			local trailOn = fx("trails") and flying and speed > 40
			for _, tr in ipairs(trails) do
				tr.Enabled = trailOn
				tr.Lifetime = 0.3 + 0.3 * lineI
			end
			if fx("lines") and lineI > 0.02 then
				linesFrame.Visible = true
				local diag = cam.ViewportSize.Magnitude / 2
				for _, L in ipairs(lineInfo) do
					L.p = (L.p + dt * (0.9 + 1.6 * lineI) * L.s) % 1
					local r = diag * (0.3 + 0.75 * L.p)
					local len = diag * (0.05 + 0.22 * lineI) * (0.4 + L.p)
					L.f.Position = UDim2.new(0.5, math.cos(L.a) * r, 0.5, math.sin(L.a) * r)
					L.f.Size = UDim2.fromOffset(len, 2)
					L.f.Rotation = math.deg(L.a)
					L.f.BackgroundTransparency = 1 - lineI * 0.55 * math.sin(L.p * math.pi)
				end
			else
				linesFrame.Visible = false
			end

			-- afterimages while flying fast
			ghostT = ghostT - dt
			if fx("ghosts") and flying and speed > 50 and ghostT <= 0 then
				ghostT = 0.07
				spawnGhost(c)
			end

			-- dive: speed streaks off hands + feet, and how deep into the dive we are
			diveV = approach(diveV, state == "diving" and math.clamp((speed - 70) / 140, 0, 1) or 0, 4, dt)
			local dOn = fx("dtrails") and state == "diving" and speed > 105
			local dLife = 0.2 + 0.25 * math.clamp((speed - 105) / 120, 0, 1)
			for _, tr in ipairs(dTrails) do
				tr.Enabled = dOn
				tr.Lifetime = dLife
			end

			-- field of view: tighter while charging, wider with speed, punch on launch / landing
			if math.abs(cam.FieldOfView - lastFov) > 0.05 then baseFov = cam.FieldOfView end -- someone else changed it
			fovPunch = approach(fovPunch, 0, 7, dt)
			local goal = fx("fov") and ((charging and (-11 * ce + 0.8 * thump * focusV) or 0) + 26 * lineI + 9 * diveV - 2.5 * (Spider.diveTell or 0) ^ 2 + fovPunch) or 0
			fovApplied = approach(fovApplied, goal, 9, dt)
			lastFov = math.clamp(baseFov + fovApplied, 20, 120)
			cam.FieldOfView = lastFov

			-- camera shake (position only, so the camera script never drifts)
			local sh = fx("shake") and (shake + (charging and 0.04 * charge * charge or 0) + 0.05 * diveV * diveV) or 0
			if sh > 0.003 then
				cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * sh, (math.random() - 0.5) * sh, 0)
			end
			shake = approach(shake, 0, 6, dt)

			-- camera work: the camera sells the speed. looks down into a dive, leans into turns, sinks on landings
			local isDive, isGlide = state == "diving", state == "gliding"
			camTurn = approach(camTurn, isDive and (Spider.diveTurn or 0) or (isGlide and (Spider.glideTurn or 0) or 0), 6, dt)
			camRoll = approach(camRoll, fx("roll") and camTurn * (isDive and 0.26 or 0.16) or 0, 8, dt)
			if math.abs(camRoll) > 0.002 then cam.CFrame = cam.CFrame * CFrame.Angles(0, 0, camRoll) end
			dip = approach(dip, 0, 9, dt)
			if dip > 0.01 then cam.CFrame = cam.CFrame * CFrame.new(0, -dip * 0.55, 0) end
			local lookGoal = (isDive and fx("camdive")) and -0.3 * math.clamp((speed - 70) / 120, 0, 1) or 0
			camPitch = approach(camPitch, lookGoal, 3, dt)
			local dP = camPitch - camPitchApplied -- applied as a change, so you can still look around freely
			if math.abs(dP) > 1e-4 then
				camPitchApplied = camPitch
				cam.CFrame = cam.CFrame * CFrame.Angles(dP, 0, 0)
			end
		end
	end


	function Spider.attach(hum)
		Spider.session = Spider.session + 1
		local session = Spider.session
		tracks = {}
		state = "none"
		needRelease = false
		freeFall = false
		slipFall = false
		Spider.pressT, Spider.wallT, Spider.landStart = nil, nil, nil
		Spider.perchLock = nil
		Spider.flipStart, Spider.wallTap, Spider.perchT, Spider.airPose = nil, nil, nil, false
		Spider.momentum, Spider.wallFlipFall = false, false
		pcall(function() -- full pinch range: first person up to far out
			LP.CameraMaxZoomDistance = math.max(LP.CameraMaxZoomDistance, 400)
			LP.CameraMinZoomDistance = 0.5
		end)
		pcall(function() -- no tripping or ragdoll while the script is active
			hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
			hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
		end)
		lastPlan, leapPlan = nil, nil
		flip, flipTarget, flipJoint, flipC0 = 0, false, nil, nil
		dive, bodyYaw, bodyPitch, bodyDirty, chargeSpeed, crouchV = 0, 0, 0, false, 1, 0
		bodyRoll = 0
		glideLift, glideStalled, glideNormal = false, false, nil
		Spider.leapActive = false
		local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 3)
		if animator then
			loadInto(animator, "ceilingIdle", ANIM_IDS.ceilingIdle, true, session)
			loadInto(animator, "charge", ANIM_IDS.charge, true, session)
			loadInto(animator, "wallCharge", ANIM_IDS.wallCharge, true, session)
			loadInto(animator, "wallIdle", ANIM_IDS.wallIdle, true, session)
			loadInto(animator, "preLand", ANIM_IDS.preLand, false, session)
			loadInto(animator, "landIdle", ANIM_IDS.wallIdle, true, session)
			loadInto(animator, "air", ANIM_IDS.air, true, session)
			loadInto(animator, "glide", ANIM_IDS.glide, true, session)
			loadInto(animator, "jump", ANIM_IDS.jump, true, session)
			loadInto(animator, "perch", 83900510950349, true, session) -- Spider-Perch
			loadInto(animator, "swing", 85435476707090, true, session) -- new spiderman swing, looped
			loadInto(animator, "wallFlip", 91583499354581, false, session) -- Backflip
		end
		local hrp = Controller and Controller.HRP
		if hrp then
			extraAtt = Instance.new("Attachment")
			extraAtt.Name = "LeapLiftAtt"
			extraAtt.Parent = hrp
			extraForce = Instance.new("VectorForce")
			extraForce.Name = "LeapLift"
			extraForce.RelativeTo = Enum.ActuatorRelativeTo.World
			extraForce.ApplyAtCenterOfMass = true
			extraForce.Force = Vector3.new(0, 0, 0)
			extraForce.Attachment0 = extraAtt
			extraForce.Parent = hrp
		end
		-- other scripts cancel poses when the Humanoid "walks": report standing still mid-leap
		RUN:UnbindFromRenderStep("SpidermanStill")
		RUN:BindToRenderStep("SpidermanStill", Enum.RenderPriority.Input.Value + 2, function()
			if state ~= "none" then hum:Move(Vector3.zero) end
		end)
		-- last thing each frame: bring back any charge / flight pose something else stopped
		Spider.wanted = {}
		RUN:UnbindFromRenderStep("SpidermanKeepPose")
		RUN:BindToRenderStep("SpidermanKeepPose", Enum.RenderPriority.Last.Value, function() Spider.resolvePose() end)
		if hbConn then hbConn:Disconnect() end
		hbConn = RUN.Heartbeat:Connect(function(dt) Spider.step(dt) end)
		VFX.failed = false
		pcall(function() RUN:UnbindFromRenderStep("SpidermanVFX") end)
		RUN:BindToRenderStep("SpidermanVFX", Enum.RenderPriority.Camera.Value + 1, function(dt) pcall(VFX.update, dt) end)
		pcall(function() RUN:UnbindFromRenderStep("SpidermanFP") end)
		RUN:BindToRenderStep("SpidermanFP", Enum.RenderPriority.Camera.Value + 2, function(dt) pcall(Spider.firstPerson, dt) end)
	end

	function Spider.detach()
		Spider.session = Spider.session + 1
		if hbConn then hbConn:Disconnect() hbConn = nil end
		pcall(function() RUN:UnbindFromRenderStep("SpidermanVFX") end)
		pcall(function() RUN:UnbindFromRenderStep("SpidermanFP") end)
		pcall(function() RUN:UnbindFromRenderStep("SpidermanKeepPose") end)
		pcall(VFX.destroy)
		_G.SpiderFace, _G.SpiderLookScale, _G.SpiderBusy = nil, 1, false -- never stay stuck after dying
		Spider.updateZoom(0, true)
		for _, t in pairs(tracks) do pcall(function() t:Stop(0.1) end) end
		tracks = {}
		if flipJoint and flipC0 then pcall(function() flipJoint[flipProp] = flipC0 end) end
		flip, flipTarget, flipJoint, flipC0 = 0, false, nil, nil
		dive, bodyYaw, bodyPitch, bodyDirty, chargeSpeed, crouchV = 0, 0, 0, false, 1, 0
		if extraForce then pcall(function() extraForce:Destroy() end) extraForce = nil end
		if extraAtt then pcall(function() extraAtt:Destroy() end) extraAtt = nil end
		state = "none"
		needRelease = false
		freeFall = false
		slipFall = false
		glideLift, glideStalled, glideNormal = false, false, nil
		Spider.perchLock = nil
		_G.SpiderLookScale = 1
		_G.SpiderBusy = false
		_G.SpiderEmoting = false
		Spider.leapActive = false
		Spider.focusUpdate(false)
		if Controller then
			Controller.MoveLock = false
			Controller.NoWalkForce = false
		end
	end

	function Spider.endLeap()
		local wasShortLeap = leapPlan and leapPlan.close
		do -- also short if the real flight was short (swing, flip, early cancel...)
			local hrpNow = Controller and Controller.HRP
			if Spider.leapOrigin and hrpNow and (hrpNow.Position - Spider.leapOrigin).Magnitude < SHORT_LAND_DIST then
				wasShortLeap = true
			end
		end
		state = "none"
		freeFall = false
		Spider.leapActive = false
		leapPlan = nil
		glideLift, glideStalled, glideNormal = false, false, nil
		stop("air")
		stop("glide")
		stop("jump")
		Spider.wanted.preLand = nil
		if wasShortLeap then Spider.cutLand() end
		local c = Controller
		if c then
			c.NoWalkForce = false
			c.MoveLock = false
		end
		local t = tracks.preLand
		if t and t.IsPlaying then
			if wasShortLeap then
				-- Short leap: remove the landing stance immediately on touchdown.
				Spider.cutLand()
			else
				-- Long leap: allow the landing stance a brief finish.
				Spider.linger = tick() + 0.35
				task.delay(0.35, function() -- don't cut the pose of a newer leap
					-- the resolver ends it once the linger time is over
				end)
			end
		end
	end

	-- called by the controller whenever jump is held; true = swallow the normal jump
	function Spider.jumpHandler(c)
		if Spider.launchT and tick() - Spider.launchT < 0.3 and (state == "none" or state == "leaping") then
			Spider.pointLaunch(c)
			return true
		end
		if needRelease or state ~= "none" then return true end
		-- sprinted off an edge a moment ago and tap jump in the air: small hop, then head-first dive
		if Spider.ledgeT and tick() - Spider.ledgeT < 0.8 and c.StateTracker.State ~= "onRunning" and Spider.edgeTrick(c) then
			return true
		end
		if c.StateTracker.State == "onRunning" then -- ground, wall or ceiling
			state = "charging"
			perchCharge = Spider.perchLock ~= nil and Spider.perchT ~= nil -- perched when the press came
			idleSince = nil -- the 3 seconds start over after a charge
			chargeStart = tick()
			aimTimer = 0
			lastPlan = nil
			flipTarget = false
			chargeSpeed = 1
			stop("ceilingIdle")
			stop("wallIdle")
			return true
		end
		return false
	end

	function Spider.getCharge()
		if state ~= "charging" then return 0 end
		return math.clamp((tick() - chargeStart - HOLD_MIN) / math.max(CHARGE_TIME, 0.1), 0, 1)
	end

	local function hop(c)
		state = "none"
		c.MoveLock = false
		c.StateTracker:RequestedJump()
		c.HRP.Velocity = c.HRP.Velocity + c.GravityUp * c.Humanoid.JumpPower * 1.2
		-- sprinting + a short jump at an edge: go over it and into a dive
		if (Spider.sprintOn or Spider.sprintHeld) and c.GravityUp.Y > 0.9 and Spider.edgeAhead(c) then
			Spider.pendingDive, Spider.pendingEnd = tick() + 0.16, tick() + 0.9
		end
	end

	function Spider.releaseLeap()
		local c = Controller
		if state ~= "charging" or not c then return end
		local held = tick() - chargeStart
		local amount = Spider.getCharge()
		local fromZip = Spider.zipCharged -- the leap comes off a web-zip perch
		Spider.zipCharged = false
		_G.SpiderLookScale = 1 -- release = normal look speed again
		if perchCharge then -- let go of the perch right before the hop / leap
			perchCharge = false
			Spider.perchLock = nil
			stop("perch")
		end
		stop("charge")
		stop("wallCharge")
		Spider.focusUpdate(false)
		needRelease = true
		if held < HOLD_MIN then
			if math.abs(c.GravityUp.Y) < 0.5 then -- tapped on a wall: a second tap flips off
				Spider.wallTap = { t = tick(), normal = c.GravityUp }
			end
			hop(c)
			return
		end

		-- use the plan you were looking at, so you land exactly on the circle
		local plan = lastPlan
		if plan and plan.target then
			solve(c, plan)
		else
			plan = makePlan(c, amount)
		end
		if not plan.vel then hop(c) return end

		leapPlan = plan
		freeFall = false
		slipFall = false
		Spider.wallFlipFall = false
		bodyYaw, bodyPitch = 0, 0
		state = "leaping"
		leapStart = tick()
		Spider.touchT, Spider.leapAirborne = nil, false
		Spider.leapOrigin = c.HRP.Position
		preLandPlayed = false
		Spider.leapActive = true
		leapStick0 = c.Controls:GetMoveVector()
		c.NoWalkForce = true
		c.MoveLock = true
		c.StateTracker:RequestedJump()
		c.HRP.AssemblyLinearVelocity = plan.vel
		if not Spider.zipping then _G.SpiderSfx("leap") end
		if fromZip then pcall(Spider.launchTrick, c, true, math.max(40, heightAboveGround(c))) end
	end

	---------------- web pull (double tap a spot) ----------------
	do
		local ZIP_SPEED = 220 -- studs per second
		local web, conn

		-- ===== LIMB POSE: bend arms / legs over ANY animation (no new animations needed) =====
		-- Each frame something can ask for a limb to point somewhere (LIMB.req): the web arm points at the anchor,
		-- the dive pulls arms back and legs together. The joint's C0 is turned so that, after the animation's own pose is
		-- applied, the limb ends up pointing the asked way; the forearm / shin straightens out. It eases in and out.
		local LIMB = {}
		Spider.limb = LIMB
		do
			local DEFS = {
				rarm = { "RightUpperArm", "RightShoulder", "RightLowerArm", "RightElbow", "Right Shoulder" },
				larm = { "LeftUpperArm", "LeftShoulder", "LeftLowerArm", "LeftElbow", "Left Shoulder" },
				rleg = { "RightUpperLeg", "RightHip", "RightLowerLeg", "RightKnee", "Right Hip" },
				lleg = { "LeftUpperLeg", "LeftHip", "LeftLowerLeg", "LeftKnee", "Left Hip" },
			}
			local L = {}
			for name in pairs(DEFS) do L[name] = { cur = 0, dirty = false } end
			local jChar
			local function rebuild(char)
				jChar = char
				for name, d in pairs(DEFS) do
					local l = L[name]
					l.sh, l.el, l.c0, l.elC0, l.dirty = nil, nil, nil, nil, false
					local upper = char:FindFirstChild(d[1])
					if upper then -- R15
						l.sh = upper:FindFirstChild(d[2])
						local lower = char:FindFirstChild(d[3])
						l.el = lower and lower:FindFirstChild(d[4])
					else -- R6
						local t = char:FindFirstChild("Torso")
						l.sh = t and t:FindFirstChild(d[5])
					end
					if l.sh then l.c0 = l.sh.C0 end
					if l.el then l.elC0 = l.el.C0 end
				end
			end
			local function restore(l)
				if not l.dirty then return end
				l.dirty = false
				pcall(function()
					if l.sh and l.c0 then l.sh.C0 = l.c0 end
					if l.el and l.elC0 then l.el.C0 = l.elC0 end
				end)
			end
			-- shortest rotation that takes unit vector a onto unit vector b
			local function arc(a, b)
				local d = a:Dot(b)
				if d > 0.9999 then return CFrame.identity end
				local axis = a:Cross(b)
				if d < -0.9999 or axis.Magnitude < 1e-4 then
					axis = a:Cross(Vector3.xAxis)
					if axis.Magnitude < 0.1 then axis = a:Cross(Vector3.zAxis) end
				end
				return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(d, -1, 1)))
			end
			-- name: rarm / larm / rleg / lleg. w: 0..1 strength. spec: { target = world point } or { dir = direction in the
			-- parent part's space (x = the character's right, -y = towards the feet, +z = backwards) }.
			-- prio: the higher one wins when two things ask for the same limb. rate: how fast it eases in.
			function LIMB.req(name, w, spec, prio, rate)
				local l = L[name]
				if not l then return end
				local now = tick()
				if l.reqW and now - l.reqT < 0.12 and (l.prio or 0) > (prio or 0) then return end
				l.reqW, l.reqT, l.prio, l.rate, l.spec = w, now, prio or 0, rate or 16, spec
			end
			RUN.RenderStepped:Connect(function(dt)
				local char = LP.Character
				if not char then return end
				local stale = jChar ~= char
				if not stale then
					for _, l in pairs(L) do
						if not l.sh or not l.sh.Parent then stale = true end
					end
				end
				if stale then rebuild(char) end
				local now = tick()
				for _, l in pairs(L) do
					local active = l.reqW ~= nil and now - l.reqT < 0.12
					local goal = active and l.reqW or 0
					l.cur = l.cur + (goal - l.cur) * math.min(1, dt * (goal > l.cur and (l.rate or 16) or 9))
					local sh = l.sh
					if sh and sh.Part0 and l.c0 then
						if l.cur < 0.004 then
							restore(l)
							if not active then l.spec, l.reqW = nil, nil end
						elseif l.spec then
							local ok = pcall(function()
								local w = l.cur
								w = w * w * (3 - 2 * w)
								local S = sh.Part0.CFrame * l.c0 -- the joint in the world
								local dj
								if l.spec.target then
									local d = l.spec.target - S.Position
									if d.Magnitude < 0.5 then return end
									dj = S:VectorToObjectSpace(d.Unit)
								else
									dj = l.c0:VectorToObjectSpace(l.spec.dir.Unit)
								end
								local axis = sh.C1:Inverse():VectorToWorldSpace(Vector3.new(0, -1, 0)) -- a limb hangs along its own -Y
								local curDir = sh.Transform:VectorToWorldSpace(axis) -- where the animation points it right now
								sh.C0 = l.c0 * CFrame.identity:Lerp(arc(curDir, dj), w)
								if l.el and l.elC0 then -- straighten the forearm / shin (cancels the animation's bend)
									local te = l.el.Transform
									te = te - te.Position
									l.el.C0 = l.elC0 * CFrame.identity:Lerp(te:Inverse(), w * 0.92)
								end
								l.dirty = true
							end)
							if not ok then restore(l) end
						end
					end
				end
			end)
		end

		local function cut()
			if conn then conn:Disconnect() conn = nil end
			if web then web:Destroy() web = nil end
		end

		-- thin white web line: loose for a moment after the shot, then taut. A web splat sticks where it
		-- lands and the line snaps back into the hand when you let go
		local function drawWeb(c, target, alive, normal)
			cut()
			web = Instance.new("Part")
			web.Name, web.Anchored, web.Transparency = "SpiderWeb", true, 1
			web.CanCollide, web.CanQuery, web.CanTouch = false, false, false
			web.Size = Vector3.new(0.1, 0.1, 0.1)
			web.CFrame = CFrame.new(target)
			web.Parent = workspace.CurrentCamera
			local myWeb = web
			local N, SP = 20, 8
			local function point()
				local a = Instance.new("Attachment")
				a.Parent = myWeb
				return a
			end
			local beams = {}
			local function beam(a0, a1, width, trans)
				local b = Instance.new("Beam")
				b.Attachment0, b.Attachment1 = a0, a1
				b.Width0, b.Width1 = width, width
				b.Color = ColorSequence.new(Color3.new(1, 1, 1))
				b.Transparency = NumberSequence.new(trans)
				b.LightEmission, b.LightInfluence, b.FaceCamera = 0.8, 0, true
				b.Parent = myWeb
				beams[#beams + 1] = { b = b, t = trans }
			end
			local main, side = {}, {}
			for i = 0, N do main[i], side[i] = point(), point() end
			for i = 1, N do
				beam(main[i - 1], main[i], 0.15, 0)
				beam(side[i - 1], side[i], 0.06, 0.5)
			end
			-- splat on the surface (spokes + an inner ring)
			local hasSplat = normal ~= nil and normal.Magnitude > 0.1
			local n = hasSplat and normal.Unit or UP
			local t1 = n:Cross(Vector3.new(0, 1, 0))
			if t1.Magnitude < 0.1 then t1 = n:Cross(Vector3.new(1, 0, 0)) end
			t1 = t1.Unit
			local t2 = n:Cross(t1)
			local hub, spoke, ring = point(), {}, {}
			for i = 1, SP do spoke[i], ring[i] = point(), point() end
			for i = 1, SP do
				beam(hub, spoke[i], 0.06, 0.15)
				beam(ring[i], ring[i % SP + 1], 0.05, 0.3)
			end
			local born, dyingT = tick(), nil
			conn = RUN.RenderStepped:Connect(function()
				local char = c.Character
				local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm") or c.HRP)
				local on = alive and alive() or not alive and state == "leaping" and leapPlan
					and leapPlan.zip and tick() - born <= leapPlan.T + 0.15
				if not hand then return cut() end
				if not on and not dyingT then dyingT = tick() end
				local now = tick()
				local age = now - born
				local k = dyingT and math.min(1, (now - dyingT) / 0.22) or 0
				if not dyingT and _G.SpiderCfg.webArm ~= false then -- the arm points at the anchor while the web is out, drops when it lets go
					Spider.limb.req("rarm", 1, { target = target }, 10, 18)
				end
				if k >= 1 then return cut() end
				local from = hand.Position
				local tip = from:Lerp(target, math.min(1, age / 0.08)) -- shoots out
				local to = tip:Lerp(from, k) -- snaps back when let go
				local line = to - from
				local len = line.Magnitude
				if len < 0.5 then return end
				local frame = CFrame.lookAt(from, to)
				local amp = 2.4 * math.exp(-age * 7) * (1 - k) -- loose right after the shot, taut a moment later
				local turns = math.clamp(len / 16, 1, 4)
				for i = 0, N do
					local p = i / N
					local env = math.sin(p * math.pi)
					local ph = p * turns * math.pi * 2 - age * 28
					local base = from + line * p
					local off = (frame.RightVector * math.sin(ph) + frame.UpVector * math.cos(ph)) * (amp * env)
					main[i].WorldPosition = base + off
					side[i].WorldPosition = base + off + frame.UpVector * (math.sin(p * math.pi * 3 + age * 14) * 0.1 * env)
				end
				local sp = hasSplat and math.clamp((age - 0.07) / 0.1, 0, 1) * (1 - k) or 0
				local R = 1.7 * sp
				local hubPos = target + n * 0.06
				hub.WorldPosition = hubPos
				for i = 1, SP do
					local ang = (i / SP) * math.pi * 2
					local dir = t1 * math.cos(ang) + t2 * math.sin(ang)
					spoke[i].WorldPosition = hubPos + dir * R
					ring[i].WorldPosition = hubPos + dir * (R * 0.55)
				end
				if k > 0 then
					for _, bt in ipairs(beams) do
						bt.b.Transparency = NumberSequence.new(bt.t + (1 - bt.t) * k)
					end
				end
			end)
		end

		-- what the middle of the screen is pointing at
		local function aimCenter(c)
			local cam = workspace.CurrentCamera
			local ray = cam:ViewportPointToRay(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
			return AIM.cast(c, ray.Origin, ray.Direction * (_G.SpiderCfg.reach or 1000))
		end

		-- small white dot: faint with nothing in range, solid when you can pull there
		do
			local sg = Instance.new("ScreenGui")
			sg.Name, sg.ResetOnSpawn, sg.IgnoreGuiInset = "SpidermanDot", false, true
			pcall(function() sg.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
			if not sg.Parent then sg.Parent = LP:WaitForChild("PlayerGui") end
			local dot = Instance.new("Frame")
			dot.AnchorPoint, dot.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
			dot.Size, dot.BorderSizePixel = UDim2.fromOffset(6, 6), 0
			dot.BackgroundColor3, dot.BackgroundTransparency = Color3.new(1, 1, 1), 0.7
			dot.Parent = sg
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(1, 0)
			round.Parent = dot
			local wait = 0
			RUN.RenderStepped:Connect(function(dt)
				wait = wait + dt
				if wait < 0.1 then return end
				wait = 0
				local c = Controller
				local alive = c and not c.Destroyed and c.HRP and c.HRP.Parent
				dot.Visible = _G.SpiderCfg.doubleTapZip and alive and true or false
				if alive then
					local valid = aimCenter(c) and true or false
					if valid ~= Spider.dotValid then -- the dot pops a little when there is something to zip to
						Spider.dotValid = valid
						game:GetService("TweenService"):Create(dot, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
							{ Size = UDim2.fromOffset(valid and 10 or 6, valid and 10 or 6), BackgroundTransparency = valid and 0 or 0.7 }):Play()
					end
				end
			end)
		end

		function Spider.webZip()
			local c = Controller
			if not c or c.Destroyed or state == "charging" and tick() - chargeStart > HOLD_MIN then return end
			local res = aimCenter(c)
			if not res then return end
			if state == "swinging" then Spider.swingStop() end
			if state == "leaping" or state == "gliding" or state == "diving" then Spider.endLeap() end
			Spider.wallTap, Spider.perchLock, Spider.flipStart, Spider.momentum = nil, nil, nil, false
			-- reuse the normal leap, then pull it straight and fast
			lastPlan = { target = res.Position, normal = res.Normal, inst = res.Instance, reason = "" }
			state, chargeStart = "charging", tick() - 10
			Spider.zipping = true -- zip has its own sound, not the leap one
			Spider.releaseLeap()
			Spider.zipping = false
			local plan = leapPlan
			if state ~= "leaping" or not plan then return end
			local away = plan.goal - c.HRP.Position
			plan.zip, plan.close, plan.gEff = true, false, 0
			Spider.zipPlan, Spider.launchT, Spider.launchQueued = plan, nil, false
			plan.T = math.clamp(away.Magnitude / ZIP_SPEED, 0.25, 3)
			plan.start = c.HRP.Position
			-- speed profile: eases up to speed (no instant yank), peaks mid-pull, arrives still moving (~60%)
			plan.zipPoly, plan.zipArc = true, math.clamp(away.Magnitude * 0.05, 0, 8)
			c.HRP.AssemblyLinearVelocity = away / plan.T * 0.3 + UP * (plan.zipArc * math.pi / plan.T)
			drawWeb(c, res.Position, nil, res.Normal)
			_G.SpiderSfx("zip")
		end

		-- swing tuning (physics = pendulum on a tether, then a few "spider-man cheats" on top)
		local SW = {
			STEER = 95,            -- studs/s^2 of push toward the stick
			TURN = 2.2,            -- how fast your speed bends toward the stick
			STALL_MIN = 60,        -- below this flat speed you get nudged forward so you never hang still
			DOWNSWING = 45,        -- extra speed gained while falling on the rope
			REEL = 5,              -- studs/s the web slowly reels in (more speed on the way up)
			KEEP = 0.7,            -- speed that survives the web catching you: 1 = arcade, 0 = real pendulum
			CLEAR = 9,             -- studs of clearance above the ground the rope tries to keep
			IDEAL = 85,            -- anchor distance the picker likes best
			MAX = 250,
			ROLL = math.rad(22), ROLL_SIGN = 1, -- lean into turns (flip ROLL_SIGN if it leans out)
		}

		---------------- web swing (hold the WEB button or Q) ----------------
		function Spider.swingStart()
			local c = Controller
			if not c or c.Destroyed or state == "swinging" or state == "charging" then return end
			local hrp = c.HRP
			local res, best = nil, math.huge
			local look = workspace.CurrentCamera.CFrame.LookVector
			local ahead = Vector3.new(look.X, 0, look.Z)
			ahead = ahead.Magnitude > 0.01 and ahead.Unit or hrp.CFrame.LookVector
			-- lead the anchor along where you are already going, not only where the camera looks
			local vNow = hrp.AssemblyLinearVelocity
			local vFlat = Vector3.new(vNow.X, 0, vNow.Z)
			if vFlat.Magnitude > 25 then
				local mix = ahead * 0.5 + vFlat.Unit * 0.5
				if mix.Magnitude > 0.1 then ahead = mix.Unit end
			end
			local function try(dir, off)
				local hit = AIM.cast(c, hrp.Position, dir.Unit * 300)
				if not hit or hit.Position.Y < hrp.Position.Y + 10 then return end
				local delta = hit.Position - hrp.Position
				local dist = delta.Magnitude
				local horiz = math.max(1, Vector3.new(delta.X, 0, delta.Z).Magnitude)
				local ang = atan2(delta.Y, horiz) -- a good swing anchors up and ahead (about 35-60 degrees)
				local score = math.abs(dist - SW.IDEAL) * 0.5 + off * 2 + (dist < 30 and (30 - dist) * 3 or 0)
					+ math.abs(ang - math.rad(48)) * 22
				if score < best then res, best = hit, score end
			end
			for _, yaw in ipairs({ 0, -20, 20, -45, 45, -70, 70 }) do
				local flat = CFrame.Angles(0, math.rad(yaw), 0):VectorToWorldSpace(ahead)
				for _, up in ipairs({ 0.5, 1, 1.8 }) do try(flat + UP * up, math.abs(yaw)) end
			end
			if not res then try(UP, 0) end
			if not res and _G.SpiderCfg.airswing then
				res = { Position = hrp.Position + (ahead + UP * 1.2).Unit * 70 }
			end
			if not res then return end
			local fromDive = state == "diving"
			if state == "leaping" or state == "gliding" or state == "diving" then Spider.endLeap() end
			local anchor = res.Position
			local grounded = c.StateTracker.State == "onRunning" and math.abs(vNow.Y) < 12
			-- out of a dive the web starts at full length; from the ground a shorter rope gives a tighter, faster arc
			local len = (anchor - hrp.Position).Magnitude * (fromDive and 1 or (grounded and 0.82 or 0.9))
			local floor = AIM.cast(c, hrp.Position, Vector3.new(0, -500, 0))
			if floor then len = math.min(len, math.max(15, anchor.Y - floor.Position.Y - SW.CLEAR)) end
			local v0 = hrp.AssemblyLinearVelocity
			local toAnc = Vector3.new(anchor.X - hrp.Position.X, 0, anchor.Z - hrp.Position.Z)
			local dirF = toAnc.Magnitude > 1 and toAnc.Unit or ahead
			if grounded then
				-- really on the ground: spring off first, and keep the speed you already have
				c.StateTracker:RequestedJump()
				hrp.AssemblyLinearVelocity = Vector3.new(v0.X, 0, v0.Z) + UP * 52 + dirF * 38
			else
				-- already in the air (small leap, hop...): a web yank, so the swing never starts slow
				local sp = Vector3.new(v0.X, 0, v0.Z).Magnitude
				if sp < 55 then hrp.AssemblyLinearVelocity = v0 + dirF * (55 - sp) end
			end
			Spider.swing = { anchor = anchor, len = len, baseLen = len, born = tick(), blend = fromDive and tick() + 0.5 or nil }
			Spider.swingRoll = 0
			if Spider.diveHeld then Spider.diveBlock = true end -- the web you just fired beats a dive button still held down
			if fromDive then
				Spider.fadeUntil, Spider.swingBlendT = tick() + 0.3, tick() + 0.5
				play("swing"); stop("air"); stop("glide"); stop("jump") -- swing pose requested this frame, no empty gap
				Spider.diveRoll = 0
			end
			state, slipFall, Spider.momentum, Spider.perchLock, Spider.wallTap = "swinging", false, false, nil, nil
			_G.SpiderSfx("swing")
			stop("preLand")
			c.MoveLock, c.NoWalkForce, c.GravityUp = true, true, UP
			needRelease = c.Controls:IsJumping()
			drawWeb(c, anchor, function() return state == "swinging" end, res.Normal)
		end

		function Spider.swingStop()
			local c = Controller
			if state ~= "swinging" or not c then return end
			stop("swing")
			state, needRelease = "none", true
			c.MoveLock, c.NoWalkForce = false, true -- keep the momentum until you land
			Spider.momentum, Spider.momentumT = true, tick()
			slipFall, slipFallStart = true, tick()
			Spider.airPose, Spider.wallFlipFall, Spider.landStart = true, false, nil
			-- let go on the way up and you get flung (speed + height); on the way down only a small push
			local v = c.HRP.AssemblyLinearVelocity
			local rising = v.Y > 0
			c.HRP.AssemblyLinearVelocity = v * (rising and 1.12 or 1.05) + UP * (rising and 24 or 12)
			-- any release high enough gets a trick, rising or falling
			local relH = heightAboveGround(c)
			if relH >= Spider.TRICK_MIN_HEIGHT then
				if _G.SpiderCfg.autoTricks == false then
					Spider.trickWin = { t0 = tick(), dur = 2.2 } -- no automatic trick: flick / circle the stick
				else
				local kind = math.random(1, 4)
				Spider.relTrick = { t = tick(), kind = kind }
				pcall(Spider.showTrick, kind, relH)
				end
			end
		end

		function Spider.swingStep(c, dt, want)
			local hrp, sw = c.HRP, Spider.swing
			local v = hrp.AssemblyLinearVelocity
			local v0 = v
			local off = hrp.Position - sw.anchor
			local d = off.Magnitude
			local out = off.Unit
			local rollGoal = 0

			-- steering: bend the speed you have toward the stick (no free energy), plus a gentle push
			if want and want.Magnitude > 0.05 then
				local str = math.min(1, want.Magnitude)
				want = want.Unit
				local flat = Vector3.new(v.X, 0, v.Z)
				if flat.Magnitude > 1 then
					flat = flat:Lerp(want * flat.Magnitude, math.min(1, dt * SW.TURN * str))
					v = Vector3.new(flat.X, v.Y, flat.Z)
					local right = flat.Unit:Cross(UP)
					rollGoal = math.clamp(want:Dot(right) * str, -1, 1) * SW.ROLL * SW.ROLL_SIGN
				end
				v = v + want * (SW.STEER * str * dt)
			end
			Spider.swingRoll = (Spider.swingRoll or 0) + (rollGoal - (Spider.swingRoll or 0)) * math.min(1, dt * 5)
			if v.Y < 0 and v.Magnitude > 1 then v = v + v.Unit * (SW.DOWNSWING * dt) end -- the downswing builds speed
			local run = Vector3.new(v.X, 0, v.Z)
			if want and run.Magnitude < SW.STALL_MIN then v = v + want * (130 * dt) end -- never stall

			-- rope length eases toward its goal (ground clearance, slow reel-in) instead of snapping
			sw.clearT = (sw.clearT or 0) - dt
			if sw.clearT <= 0 then
				sw.clearT = 0.06
				local fl = AIM.cast(c, hrp.Position, Vector3.new(0, -300, 0))
				sw.maxLen = fl and math.max(14, sw.anchor.Y - fl.Position.Y - SW.CLEAR) or math.huge
			end
			sw.baseLen = math.max(15, sw.baseLen - SW.REEL * dt)
			local goalLen = math.min(sw.baseLen, sw.maxLen or math.huge)
			sw.len = sw.len + (goalLen - sw.len) * math.min(1, dt * (goalLen < sw.len and 5 or 2))

			if d > sw.len then -- the web is tight: it redirects you, it doesn't stop you
				local radial = v:Dot(out)
				if radial > 0 then
					local speed = v.Magnitude
					local along = v - out * radial
					local am = along.Magnitude
					v = am > 1 and along.Unit * (am + (speed - am) * SW.KEEP) or along
				end
				v = v - out * math.min(24, (d - sw.len) * 4)
			end

			-- walls: slide along them and get nudged off instead of dead-stopping
			local flatNow = Vector3.new(v.X, 0, v.Z)
			if flatNow.Magnitude > 30 then
				local hit = workspace:Raycast(hrp.Position, flatNow.Unit * 8, rayParams(c))
				if hit and math.abs(hit.Normal.Y) < 0.6 then
					local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
					if n.Magnitude > 0.01 then
						n = n.Unit
						local into = v:Dot(n)
						if into < 0 then v = v - n * into * 0.9 + n * math.min(10, -into * 0.2) end
					end
				end
			end
			if v.Magnitude > SW.MAX then v = v.Unit * SW.MAX end
			if sw.blend and tick() < sw.blend then v = v0:Lerp(v, math.min(1, dt * 9)) end -- ease the dive speed onto the rope
			hrp.AssemblyLinearVelocity = v

			local flatV, toAnchor = Vector3.new(v.X, 0, v.Z), Vector3.new(-off.X, 0, -off.Z)
			if _G.SpiderCfg.swingChain == true and tick() - sw.born > 0.35 and flatV:Dot(toAnchor) < 0 and -out.Y < 0.8
				and tick() - (sw.retry or 0) > 0.2 then
				sw.retry = tick()
				state = "none"
				Spider.swingStart()
				if state ~= "swinging" then
					state = "swinging" -- nothing new in reach
					if _G.SpiderCfg.swingRelease == true then
						Spider.swingStop() -- let go past the anchor and keep the speed instead of being yanked back
						return
					end
				end
			end
			local feet = c.Humanoid.HipHeight + hrp.Size.Y / 2 + _G.SpidermanLift + 3
			if AIM.cast(c, hrp.Position, Vector3.new(0, -feet, 0)) then -- last-ditch: skim over the floor instead of landing
				local vy = v.Y + (math.max(v.Y, 35) - v.Y) * math.min(1, dt * 12)
				hrp.AssemblyLinearVelocity = Vector3.new(v.X, vy, v.Z)
			end
		end

		do
			local UIS = game:GetService("UserInputService")
			local sg = Instance.new("ScreenGui")
			sg.Name, sg.ResetOnSpawn = "SpidermanSwing", false
			pcall(function() sg.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
			if not sg.Parent then sg.Parent = LP:WaitForChild("PlayerGui") end
			local b = Instance.new("TextButton")
			b.Visible = _G.SpiderCfg.webSwing ~= false
			b.Size, b.Position = UDim2.fromOffset(60, 60), UDim2.new(1, -190, 1, -110)
			b.BackgroundColor3, b.BackgroundTransparency = Color3.fromRGB(15, 15, 17), 0.35
			b.Text, b.Font, b.TextSize, b.TextColor3 = "web", Enum.Font.Code, 15, Color3.new(1, 1, 1)
			b.Parent = sg
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(1, 0)
			round.Parent = b
			local held
			b.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
					held = input
					if _G.SpiderCfg.webSwing ~= false then Spider.swingStart() end
				end
			end)
			UIS.InputBegan:Connect(function(input, processed)
				if _G.SpiderCfg.webSwing ~= false and not processed and input.KeyCode == Enum.KeyCode.Q then held = input Spider.swingStart() end
			end)
			UIS.InputEnded:Connect(function(input)
				if held and (input == held or input.KeyCode == Enum.KeyCode.Q) then
					held = nil
					Spider.swingStop()
				end
			end)
			-- sit right above the phone's jump button, whatever the screen size
			task.spawn(function()
				while sg.Parent do
					local pg = LP:FindFirstChild("PlayerGui")
					local jump = pg and pg:FindFirstChild("JumpButton", true)
					if jump and jump.AbsoluteSize.X > 0 then
						b.AnchorPoint = Vector2.new(0.5, 1)
						b.Position = UDim2.fromOffset(jump.AbsolutePosition.X + jump.AbsoluteSize.X / 2, jump.AbsolutePosition.Y - 14)
					end
					if held and _G.SpiderCfg.webSwing ~= false and state ~= "swinging" then Spider.swingStart() end
					if _G.SpiderCfg.webSwing == false then b.Visible = false; if held then held = nil; Spider.swingStop() end else b.Visible = true end
					task.wait(0.15)
				end
			end)
		end

		-- dive + sprint buttons: Roblox's own round touch-button image (the jump button sprite), turned to point
		-- down / forward. HOLD dive = dive, let go = pull out (F on PC). Sprint = toggle (hold left shift on PC)
		do
			local UIS = game:GetService("UserInputService")
			local sg = Instance.new("ScreenGui")
			sg.Name, sg.ResetOnSpawn = "SpidermanActions", false
			pcall(function() sg.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
			if not sg.Parent then sg.Parent = LP:WaitForChild("PlayerGui") end
			local SHEET = "rbxasset://textures/ui/Input/TouchControlsSheetV2.png"
			local NORMAL, PRESSED = Vector2.new(1, 146), Vector2.new(146, 146)
			local function mk(rot, label)
				local b = Instance.new("ImageButton")
				b.Size, b.AnchorPoint, b.Rotation = UDim2.fromOffset(60, 60), Vector2.new(0.5, 1), rot
				b.BackgroundTransparency, b.AutoButtonColor = 1, false
				b.Image, b.ImageRectOffset, b.ImageRectSize = SHEET, NORMAL, Vector2.new(144, 144)
				b.Parent = sg
				local t = Instance.new("TextLabel")
				t.AnchorPoint, t.Size, t.BackgroundTransparency = Vector2.new(0.5, 0), UDim2.fromOffset(60, 12), 1
				t.Text, t.Font, t.TextSize = label, Enum.Font.GothamBold, 10
				t.TextColor3, t.TextStrokeColor3, t.TextStrokeTransparency = Color3.new(1, 1, 1), Color3.new(0, 0, 0), 0.4
				t.Parent = sg
				return b, t
			end
			local diveB, diveL = mk(180, "DIVE")
			local sprintB, sprintL = mk(90, "SPRINT")
			local diveInput
			diveB.InputBegan:Connect(function(input)
				if diveInput or (input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1) then return end
				diveInput = input
				Spider.diveHold(true)
			end)
			sprintB.Activated:Connect(function() Spider.sprintOn = not Spider.sprintOn end)
			UIS.InputBegan:Connect(function(input, processed)
				if processed then return end
				if input.KeyCode == Enum.KeyCode.LeftShift then Spider.sprintHeld = true end
				if input.KeyCode == Enum.KeyCode.F then Spider.diveHold(true) end
			end)
			UIS.InputEnded:Connect(function(input)
				if input.KeyCode == Enum.KeyCode.LeftShift then Spider.sprintHeld = false end
				if input.KeyCode == Enum.KeyCode.F then Spider.diveHold(false) end
				if diveInput and input == diveInput then
					diveInput = nil
					Spider.diveHold(false)
				end
			end)
			task.spawn(function()
				while sg.Parent do
					local cfg = _G.SpiderCfg
					local pg = LP:FindFirstChild("PlayerGui")
					local jump = pg and pg:FindFirstChild("JumpButton", true)
					local x1, y1, x2, y2
					if jump and jump.AbsoluteSize.X > 0 then
						-- left of the phone's jump button
						x1, y1 = jump.AbsolutePosition.X - 46, jump.AbsolutePosition.Y + jump.AbsoluteSize.Y
						x2, y2 = x1, y1 - 70
						diveB.Position, sprintB.Position = UDim2.fromOffset(x1, y1), UDim2.fromOffset(x2, y2)
						diveL.Position, sprintL.Position = UDim2.fromOffset(x1, y1 - 24), UDim2.fromOffset(x2, y2 - 24)
					else
						diveB.Position, sprintB.Position = UDim2.new(1, -270, 1, -40), UDim2.new(1, -270, 1, -110)
						diveL.Position, sprintL.Position = UDim2.new(1, -270, 1, -64), UDim2.new(1, -270, 1, -134)
					end
					local showDive, showSprint = cfg.diveBtn ~= false, cfg.sprintBtn ~= false
					diveB.Visible, diveL.Visible, sprintB.Visible, sprintL.Visible = showDive, showDive, showSprint, showSprint
					local sOn = Spider.sprintOn or Spider.sprintHeld
					sprintB.ImageRectOffset = sOn and PRESSED or NORMAL
					sprintB.ImageColor3 = sOn and Color3.fromRGB(255, 190, 110) or Color3.new(1, 1, 1)
					diveB.ImageRectOffset = (Spider.diveHeld or state == "diving") and PRESSED or NORMAL
					diveB.ImageTransparency = 0
					task.wait(0.1)
				end
			end)
		end

		local lastTime, lastPos = 0, nil
		local function tap(pos, processed)
			if processed or _G.SpiderCfg.doubleTapZip == false then lastTime, lastPos = 0, nil; return end
			local p = Vector2.new(pos.X, pos.Y)
			if tick() - lastTime < 0.35 and lastPos and (p - lastPos).Magnitude < 60 then
				lastTime = 0
				Spider.webZip() -- always goes to the dot, wherever you tapped
			else
				lastTime, lastPos = tick(), p
			end
		end
		local UIS = game:GetService("UserInputService")
		UIS.TouchTapInWorld:Connect(tap)
		UIS.InputBegan:Connect(function(input, processed)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then tap(input.Position, processed) end
		end)
	end

	---------------- glide ----------------
	-- stick -> world direction (same mapping the controller uses, with gravity straight down)
	local function stickWorldDir(mv)
		local cam = workspace.CurrentCamera.CFrame
		local look = cam.LookVector
		local f = (math.abs(look.Y) > 0.5) and (-math.sign(look.Y) * cam.UpVector) or look
		f = Vector3.new(f.X, 0, f.Z)
		if f.Magnitude < 0.01 then return nil end
		f = f.Unit
		return f * (-mv.Z) + f:Cross(UP) * mv.X
	end

	local function startGlide(c, fromLeap)
		glideFromLeap = fromLeap == true
		local hrp = c.HRP
		local vel = hrp.AssemblyLinearVelocity
		local h = Vector3.new(vel.X, 0, vel.Z)
		if h.Magnitude > 1 then
			glideDir = h.Unit
		else
			local lv = hrp.CFrame.LookVector
			local flat = Vector3.new(lv.X, 0, lv.Z)
			glideDir = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
		end
		glideSpeed = math.clamp(h.Magnitude, GLIDE_START_MIN, GLIDE_START_MAX)
		glideStart = tick()
		glideLift, glideStalled, glideNormal = false, false, nil
		state = "gliding"
		needRelease = true -- the hold that started it must be let go before a tap can cancel
		Spider.wallT = nil
		freeFall = false
		Spider.leapActive = false
		leapPlan = nil
		stop("air")
		stop("preLand")
		c.NoWalkForce = true
		c.MoveLock = true
	end

	local function glideStep(c, dt, jumping)
		local cfg, hrp = _G.SpiderCfg, c.HRP
		local vel = hrp.AssemblyLinearVelocity
		local age = tick() - glideStart
		local feet = c.Humanoid.HipHeight + hrp.Size.Y / 2 + _G.SpidermanLift
		local params = rayParams(c)

		-- tap jump again = fold the wings and drop
		if jumping and not needRelease and age > 0.5 then
			needRelease = true
			Spider.endLeap()
			slipFall, slipFallStart = true, tick()
			-- fold the wings but keep flying forward: no walk force eating the speed, air pose while falling
			Spider.momentum, Spider.momentumT = true, tick()
			Spider.wallFlipFall = false
			Spider.airPose, Spider.landStart = true, nil
			c.NoWalkForce = true
			return
		end
		-- only a real floor under your feet ends the glide
		local floor = workspace:Raycast(hrp.Position, Vector3.new(0, -(feet + 1 + math.max(0, -vel.Y) * dt), 0), params)
		if age > 0.3 and vel.Y <= 2 and floor and floor.Normal.Y > 0.6 then
			if vel.Y < -5 then Spider.idleHold = tick() + 0.35 end -- came down onto it: landing pose plays now, on the ground
			Spider.endLeap()
			return
		end

		-- bank towards the stick, smoothly
		Spider.glideTurn = 0
		local mv = c.Controls:GetMoveVector()
		-- no stick: follow the camera. stick: steer relative to it
		local want = stickWorldDir(mv.Magnitude > 0.1 and mv or Vector3.new(0, 0, -1))
		if want and want.Magnitude > 0.05 then
			local strength = math.min(1, want.Magnitude)
			want = want.Unit
			local a = atan2(-(glideDir.X * want.Z - glideDir.Z * want.X), glideDir:Dot(want))
			local maxStep = math.rad(cfg.turn) * strength * dt
			local stepA = math.clamp(a, -maxStep, maxStep)
			glideDir = CFrame.Angles(0, stepA, 0):VectorToWorldSpace(glideDir).Unit
			Spider.glideTurn = dt > 0 and math.clamp(stepA / dt / math.max(0.01, math.rad(cfg.turn)), -1, 1) or 0
		end

		-- walls: head-on and wide = land on it, anything else = slide past
		local ahead = glideDir * math.clamp(glideSpeed * 0.12, 4, 14)
		local hit = workspace:Raycast(hrp.Position, ahead, params)
		if hit and math.abs(hit.Normal.Y) < 0.6 then
			local side = glideDir:Cross(UP) * 3
			if glideDir:Dot(-hit.Normal) > 0.8 and workspace:Raycast(hrp.Position + side, ahead * 1.3, params)
				and workspace:Raycast(hrp.Position - side, ahead * 1.3, params) then
				glideNormal = hit.Normal
				Spider.wallT = Spider.wallT or tick()
				play("landIdle")
				stop("glide")
				if c.StateTracker.State == "onRunning" or tick() - Spider.wallT > 0.4 then
					Spider.endLeap()
				end
				return
			end
			local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z).Unit
			local slide = glideDir - n * math.min(0, glideDir:Dot(n))
			glideDir = (slide + n * 0.35).Unit
		end
		glideNormal, Spider.wallT = nil, nil

		-- flight model: nose down gains speed, nose up trades speed for height
		local look = workspace.CurrentCamera.CFrame.LookVector.Y
		local pitch = math.clamp(math.asin(math.clamp(look, -1, 1)) + math.rad(12), math.rad(-60), math.rad(40))
		if glideSpeed < 28 then glideStalled = true elseif glideSpeed > 45 then glideStalled = false end
		if glideStalled then pitch = math.rad(-35) end -- stall: nose drops until you have speed again
		glideSpeed = glideSpeed - (60 * math.sin(pitch) + 1 + glideSpeed * 0.025) * dt
		glideSpeed = math.clamp(glideSpeed, 20, cfg.speed)
		local sink = cfg.sink
		if cfg.endless then -- no speed loss, no sink, no stall: you only go down if you look down
			glideStalled, sink = false, 0
			pitch = math.clamp(math.asin(math.clamp(look, -1, 1)) + math.rad(12), math.rad(-60), math.rad(40))
			if math.abs(pitch) < math.rad(7) then pitch = 0 end
			glideSpeed = math.max(glideSpeed, 75)
		end
		local goal = glideDir * (glideSpeed * math.cos(pitch)) + Vector3.new(0, glideSpeed * math.sin(pitch) - sink, 0)
		hrp.AssemblyLinearVelocity = vel:Lerp(goal, math.min(1, dt * 5))
		glideLift = true

		-- a glide that came out of a leap starts the landing stance PRELAND_TIME before touchdown;
		-- any other glide (dive pull-out etc.) only gets it on the ground, see the floor check above
		if glideFromLeap and vel.Y < -5 and workspace:Raycast(hrp.Position, Vector3.new(0, vel.Y * PRELAND_TIME - feet, 0), params) then
			play("preLand")
			stop("glide")
		else
			play("glide")
			stop("preLand")
		end
		stop("air")
	end

	---------------- DIVE: fall for a moment and you tuck into a head-first dive ----------------
	-- cancelled by: web swing, web zip, jump (pulls out into a glide), landing, or turning it off in the panel
	Spider.GLIDE_BANK, Spider.GLIDE_BANK_SIGN = math.rad(26), 1 -- the glide leans into turns (flip the sign if it leans out)
	local DIVE = { DELAY = 0.9, MIN_H = 80, MAX_SPEED = 230, ACCEL = 170, TUCK = 0.3, BANK = math.rad(38), BANK_SIGN = 1,
		dir = Vector3.new(0, 0, -1), speed = 0, h = 0, h0 = 0, t0 = 0, fallT = 0 }
	-- BANK_SIGN: flip to -1 if the body leans OUT of the turn instead of into it

	function DIVE.start(c)
		local hrp = c.HRP
		local vel = hrp.AssemblyLinearVelocity
		local h = Vector3.new(vel.X, 0, vel.Z)
		if h.Magnitude > 1 then
			DIVE.dir = h.Unit
		else
			local lv = hrp.CFrame.LookVector
			local flat = Vector3.new(lv.X, 0, lv.Z)
			DIVE.dir = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
		end
		-- keep the speed you came in with: a dive out of a swing / leap is a swoop, not a drop
		DIVE.h0 = math.min(h.Magnitude, 80)
		DIVE.h, DIVE.speed, DIVE.t0, DIVE.fallT = DIVE.h0, math.max(-vel.Y, 40), tick(), 0
		state = "diving"
		needRelease = c.Controls:IsJumping() -- a jump held from before must be let go first
		slipFall, Spider.momentum, Spider.airPose = false, false, false
		Spider.wallT, Spider.wallFlipFall, Spider.flipStart, Spider.flipDone = nil, false, nil, nil
		freeFall = false
		Spider.leapActive, leapPlan = false, nil
		stop("wallFlip")
		stop("preLand")
		Spider.diveFlare, Spider.diveRoll, Spider.diveTurn, Spider.diveTell = 0, 0, 0, 0
		DIVE.swooped = false
		c.NoWalkForce, c.MoveLock, c.GravityUp = true, true, UP
	end

	function DIVE.step(c, dt, jumping)
		local cfg, hrp = _G.SpiderCfg, c.HRP
		local vel = hrp.AssemblyLinearVelocity
		local params = rayParams(c)
		local age = tick() - DIVE.t0
		local feet = c.Humanoid.HipHeight + hrp.Size.Y / 2 + _G.SpidermanLift

		-- jump = pull out of the dive into a glide
		if jumping and not needRelease and age > 0.25 then
			startGlide(c)
			return
		end
		

		local floor = workspace:Raycast(hrp.Position, Vector3.new(0, -600, 0), params)
		local dist = floor and (hrp.Position.Y - floor.Position.Y - feet) or math.huge
		if age > 0.25 and (c.StateTracker.State == "onRunning" or dist < 1) then
			Spider.endLeap()
			return
		end

		-- steer with the stick (and bank into the turn); no stick = keep most of the speed you came in with
		local mv = c.Controls:GetMoveVector()
		local want = mv.Magnitude > 0.1 and stickWorldDir(mv) or nil
		local turnRate = 0
		if want and want.Magnitude > 0.05 then
			local strength = math.min(1, want.Magnitude)
			want = want.Unit
			local a = atan2(-(DIVE.dir.X * want.Z - DIVE.dir.Z * want.X), DIVE.dir:Dot(want))
			local maxStep = math.rad(cfg.turn) * strength * dt
			local stepA = math.clamp(a, -maxStep, maxStep)
			DIVE.dir = CFrame.Angles(0, stepA, 0):VectorToWorldSpace(DIVE.dir).Unit
			turnRate = dt > 0 and stepA / dt or 0
			DIVE.h = DIVE.h + (math.max(DIVE.h0 * 0.85, 46) - DIVE.h) * math.min(1, dt * 3)
		else
			DIVE.h = DIVE.h + (math.max(DIVE.h0 * 0.6, 14) - DIVE.h) * math.min(1, dt * 1.2)
		end
		if DIVE.h > 1 and workspace:Raycast(hrp.Position, DIVE.dir * 5, params) then DIVE.h = 0 end -- don't grind along a wall
		local rollGoal = math.clamp(turnRate / math.max(0.01, math.rad(cfg.turn)), -1, 1) * DIVE.BANK * DIVE.BANK_SIGN
		Spider.diveRoll = (Spider.diveRoll or 0) + (rollGoal - (Spider.diveRoll or 0)) * math.min(1, dt * 6)
		Spider.diveTurn = math.clamp(turnRate / math.max(0.01, math.rad(cfg.turn)), -1, 1) -- -1..1, + = turning left (the camera leans with it)

		-- gravity-like pull: a short hang in the tuck, then it drops harder and harder, easing off near top speed
		local tuck = math.clamp(age / DIVE.TUCK, 0, 1)
		local safe = math.clamp(dist * 2.2, 28, DIVE.MAX_SPEED)
		if DIVE.speed < safe then
			local ease = 1 - (DIVE.speed / DIVE.MAX_SPEED) ^ 2
			DIVE.speed = math.min(safe, DIVE.speed + DIVE.ACCEL * (0.3 + 0.7 * tuck) * (0.4 + ease) * dt)
		else
			-- pulling out near the ground: the fall turns into forward speed (a swoop) instead of just braking
			local cut = math.min(DIVE.speed - safe, 650 * dt)
			if not DIVE.swooped and cut > 0 and dist < 26 then -- the pull-out: dust, ring and a g-force squeeze
				DIVE.swooped = true
				pcall(function() Spider.vfx.pullout(c, math.clamp(DIVE.speed / DIVE.MAX_SPEED, 0.25, 1), true) end)
			end
			DIVE.speed = DIVE.speed - cut
			DIVE.h = math.min(DIVE.h + cut * 0.65, 120)
		end
		hrp.AssemblyLinearVelocity = vel:Lerp(DIVE.dir * DIVE.h + Vector3.new(0, -DIVE.speed, 0), math.min(1, dt * (age < DIVE.TUCK and 9 or 7)))

		-- dive pose: the flat "Fly Me" pose, pitched nose-down along the fall; flares out close to the ground
		Spider.diveFlare = dist < 45 and math.clamp(1 - dist / 45, 0, 1) * 0.8 or 0
		-- streamlined body: arms swept back along the sides, legs straight and together. This is what makes a dive look
		-- different from a glide (spread wings). Near the ground the pose lets go and the wings open to catch the air.
		if (cfg.fx == nil or cfg.fx.dpose ~= false) and Spider.limb then
			local pw = math.clamp(age / 0.2, 0, 1) * (1 - Spider.diveFlare / 0.8)
			if pw > 0.02 then
				Spider.limb.req("rarm", pw, { dir = Vector3.new(0.14, -1, 0.1) }, 1, 14)
				Spider.limb.req("larm", pw, { dir = Vector3.new(-0.14, -1, 0.1) }, 1, 14)
				Spider.limb.req("rleg", pw, { dir = Vector3.new(-0.03, -1, 0.04) }, 1, 12)
				Spider.limb.req("lleg", pw, { dir = Vector3.new(0.03, -1, 0.04) }, 1, 12)
			end
		end
		if tracks.glide then play("glide") stop("air") else play("air") end
		stop("preLand")
	end

	---------------- LEDGE DIVE + DIVE BUTTON ----------------
	-- nothing to stand on a few studs ahead of you = you are at an edge
	function Spider.edgeAhead(c)
		local hrp = c.HRP
		local v = hrp.AssemblyLinearVelocity
		local flat = Vector3.new(v.X, 0, v.Z)
		if flat.Magnitude < 12 then return false end
		local feet = c.Humanoid.HipHeight + hrp.Size.Y / 2 + _G.SpidermanLift
		return workspace:Raycast(hrp.Position + flat.Unit * 9, Vector3.new(0, -(feet + 22), 0), rayParams(c)) == nil
	end

	-- a small hop up and out, then head-first down
	function Spider.ledgeDive(c, minHeight)
		if Spider.perchLock or Spider.flipStart then return false end
		if state ~= "none" or c.StateTracker.State == "onRunning" then return false end
		if heightAboveGround(c) < (minHeight or 14) then return false end
		local hrp = c.HRP
		local vel = hrp.AssemblyLinearVelocity
		DIVE.start(c)
		DIVE.speed = 12 -- eases into the fall instead of snapping straight down
		hrp.AssemblyLinearVelocity = Vector3.new(vel.X, math.max(vel.Y, 0) + 22, vel.Z)
		Spider.ledgeT, Spider.pendingDive = nil, nil
		return true
	end

	-- leaving a dive: glide if there is room, otherwise keep flying on your momentum
	function Spider.pullOut(c)
		pcall(function() Spider.vfx.pullout(c, 0.6, heightAboveGround(c) < 26) end)
		if heightAboveGround(c) >= 14 then
			startGlide(c)
			return
		end
		local v = c.HRP.AssemblyLinearVelocity
		Spider.endLeap()
		c.HRP.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y * 0.3, -20) + 18, v.Z)
		c.NoWalkForce = true -- the walk force would eat the forward speed
		Spider.momentum, Spider.momentumT = true, tick()
		slipFall, slipFallStart = true, tick()
		Spider.airPose, Spider.wallFlipFall, Spider.landStart = true, false, nil
	end

	-- edge jump: corkscrew flip, hang tilted nose-down for a second, then dive
	Spider.TRICK_SPIN, Spider.TRICK_HANG = 0.7, 1.0 -- seconds
	Spider.TRICK_MIN_HEIGHT = 10 -- studs above the ground you need when you let go of a swing to get a trick (rising or falling)
	Spider.TRICK_NAMES = { "FRONT FLIP", "BACK FLIP", "CORKSCREW", "SIDE FLIP" } -- index = relTrick.kind

	-- trick popup: a praise word (bigger praise the higher you are) over the trick name.
	-- pops in with a little overshoot, holds, then fades up and away. A newer trick replaces the old popup.
	function Spider.showTrick(kind, height)
		local tiers = {
			{ max = 30, color = Color3.fromRGB(120, 205, 255), words = { "NICE!", "COOL!", "SWEET!" } },
			{ max = 80, color = Color3.fromRGB(255, 214, 80), words = { "SUPER!", "GREAT!", "AWESOME!" } },
			{ max = math.huge, color = Color3.fromRGB(255, 80, 80), words = { "AMAZING!", "INCREDIBLE!", "SPECTACULAR!" } },
		}
		local tier = tiers[#tiers]
		for _, t in ipairs(tiers) do
			if height < t.max then tier = t break end
		end

		local g = Spider.trickGui
		if not g or not g.sg.Parent then
			local sg = Instance.new("ScreenGui")
			sg.Name, sg.ResetOnSpawn, sg.IgnoreGuiInset, sg.DisplayOrder = "SpidermanTrick", false, true, 40
			pcall(function() sg.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
			if not sg.Parent then
				local pg = LP:FindFirstChild("PlayerGui")
				if not pg then return end
				sg.Parent = pg
			end
			local box = Instance.new("Frame")
			box.Name, box.AnchorPoint, box.BackgroundTransparency = "Box", Vector2.new(0.5, 0.5), 1
			box.Size, box.Position = UDim2.fromOffset(260, 40), UDim2.fromScale(0.5, 0.24)
			box.Parent = sg
			local scale = Instance.new("UIScale")
			scale.Parent = box
			local function mk(y, h, size)
				local l = Instance.new("TextLabel")
				l.BackgroundTransparency = 1
				l.Position, l.Size = UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, h)
				l.Font, l.TextSize, l.Text = Enum.Font.Code, size, "" -- same font as the menu
				l.TextColor3 = Color3.new(1, 1, 1)
				l.Parent = box
				local st = Instance.new("UIStroke")
				st.Thickness, st.Color = 1, Color3.fromRGB(12, 12, 18)
				st.Parent = l
				return l, st
			end
			local praise, praiseStroke = mk(0, 15, 11)
			local title, titleStroke = mk(15, 24, 15)
			g = { sg = sg, box = box, scale = scale, praise = praise, praiseStroke = praiseStroke,
				title = title, titleStroke = titleStroke, token = 0, tweens = {} }
			Spider.trickGui = g
		end

		-- stop whatever the previous popup was still doing
		for _, tw in ipairs(g.tweens) do tw:Cancel() end
		g.tweens = {}
		g.token = g.token + 1
		local my = g.token

		g.praise.Text = tier.words[math.random(1, #tier.words)]
		g.title.Text = Spider.TRICK_NAMES[kind] or "TRICK"
		g.praise.TextColor3 = tier.color
		g.box.Position = UDim2.fromScale(0.5, 0.24)
		g.box.Rotation = (math.random() - 0.5) * 8 -- a little tilt so it feels thrown on
		g.scale.Scale = 0.4
		for _, o in ipairs({ g.praise, g.title }) do o.TextTransparency = 1 end
		for _, o in ipairs({ g.praiseStroke, g.titleStroke }) do o.Transparency = 1 end

		local TS = game:GetService("TweenService")
		local function tween(obj, t, props, style, dir)
			local tw = TS:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
			g.tweens[#g.tweens + 1] = tw
			tw:Play()
		end
		tween(g.scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(g.box, 0.22, { Rotation = 0 }, Enum.EasingStyle.Back)
		for _, o in ipairs({ g.praise, g.title }) do tween(o, 0.12, { TextTransparency = 0 }) end
		for _, o in ipairs({ g.praiseStroke, g.titleStroke }) do tween(o, 0.12, { Transparency = 0 }) end

		task.delay(1.15, function()
			if g.token ~= my or not g.sg.Parent then return end -- a newer trick took over
			local In = Enum.EasingDirection.In
			tween(g.box, 0.45, { Position = UDim2.fromScale(0.5, 0.19) }, Enum.EasingStyle.Quad, In)
			tween(g.scale, 0.45, { Scale = 1.1 }, Enum.EasingStyle.Quad, In)
			for _, o in ipairs({ g.praise, g.title }) do tween(o, 0.45, { TextTransparency = 1 }, Enum.EasingStyle.Quad, In) end
			for _, o in ipairs({ g.praiseStroke, g.titleStroke }) do tween(o, 0.45, { Transparency = 1 }, Enum.EasingStyle.Quad, In) end
		end)
	end
	function Spider.edgeTrick(c)
		if Spider.trickStart or Spider.perchLock or Spider.flipStart then return false end
		if state ~= "none" or c.StateTracker.State == "onRunning" then return false end
		if heightAboveGround(c) < 14 then return false end
		local v = c.HRP.AssemblyLinearVelocity
		local flat = Vector3.new(v.X, 0, v.Z)
		if flat.Magnitude > 1 then flat = flat.Unit * math.max(flat.Magnitude, 40) end
		c.HRP.AssemblyLinearVelocity = flat + UP * math.max(v.Y, 45)
		Spider.trickStart = tick()
		c.NoWalkForce = true
		Spider.momentum, Spider.momentumT = true, tick()
		slipFall, slipFallStart = true, tick()
		Spider.airPose, Spider.wallFlipFall, Spider.landStart, Spider.flipDone = true, false, nil, nil
		Spider.ledgeT, Spider.pendingDive = nil, nil
		Spider.noAutoDiveUntil = tick() + Spider.TRICK_SPIN + Spider.TRICK_HANG
		pcall(Spider.showTrick, 3, heightAboveGround(c)) -- the edge flip is the corkscrew
		return true
	end

	function Spider.trickStep(c)
		if not Spider.trickStart then return end
		local age = tick() - Spider.trickStart
		if state ~= "none" or (age > 0.25 and c.StateTracker.State == "onRunning") then
			Spider.trickStart = nil -- a web, a dive or the ground took over
		elseif age >= Spider.TRICK_SPIN + Spider.TRICK_HANG then
			Spider.trickStart = nil
			if _G.SpiderCfg.dive ~= false and heightAboveGround(c) >= 14 then DIVE.start(c) end
		end
	end

	-- point launch: tap jump as a web zip arrives and you get catapulted off the spot
	function Spider.pointLaunch(c)
		local plan = Spider.zipPlan
		Spider.zipPlan, Spider.launchT, Spider.launchQueued = nil, nil, false
		if not plan then return end
		if state == "leaping" then
			Spider.endLeap()
		elseif state == "charging" then
			stop("charge")
			stop("wallCharge")
			Spider.focusUpdate(false)
			_G.SpiderLookScale = 1
			state = "none"
		end
		local look = workspace.CurrentCamera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		flat = flat.Magnitude > 0.05 and flat.Unit or c.HRP.CFrame.LookVector
		local vel
		if plan.normal.Y < 0.5 then -- off a wall: up and slightly away from it
			vel = UP * 115 + plan.normal * 30
		else
			vel = flat * 115 + UP * 70
		end
		Spider.perchLock, Spider.wallTap = nil, nil
		c.GravityUp, c.MoveLock, c.NoWalkForce = UP, false, true
		c.StateTracker:RequestedJump()
		c.HRP.AssemblyLinearVelocity = vel
		Spider.momentum, Spider.momentumT = true, tick()
		slipFall, slipFallStart = true, tick()
		Spider.airPose, Spider.wallFlipFall, Spider.landStart, Spider.flipDone = true, false, nil, nil
		Spider.noAutoDiveUntil = tick() + 1.2
		pcall(Spider.launchTrick, c, false, math.max(40, heightAboveGround(c)))
		needRelease = true
		_G.SpiderSfx("leap")
	end

	-- ===== web zip + HOLD jump: the zip ends on a perch with the leap already fully charged =====
	-- (a quick tap of jump at the end of the zip is still the point launch)
	Spider.ZIP_HOLD = 0.2        -- seconds jump has to be held when the zip arrives to count as a hold
	Spider.ZIP_PERCH_LOOK = 0.5  -- look speed while you sit on the charged perch (1 = normal, a normal charge ends at LOOK_MIN_SCALE)
	Spider.SIDE_SIGN = 1         -- flip to -1 if the left / right side flips roll the wrong way
	function Spider.zipHold(c)
		return c.Controls:IsJumping() and Spider.jumpDownT ~= nil and tick() - Spider.jumpDownT >= Spider.ZIP_HOLD
	end

	function Spider.zipPerch(c, plan)
		local hrp = c.HRP
		Spider.zipPlan, Spider.launchT, Spider.launchQueued = nil, nil, false
		Spider.wallTap, Spider.flipStart, Spider.momentum = nil, nil, false
		slipFall, Spider.airPose, Spider.wallFlipFall, Spider.landStart = false, false, false, nil
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		local up = plan.normal
		perchCharge = false
		Spider.perchLock = nil
		if up.Y > 0.75 then -- floor, ledge or pole tip: sit on it like a perch and ride it if it moves
			local lock = { pos = hrp.Position, up = up }
			local reach = c.Humanoid.HipHeight + hrp.Size.Y / 2 + _G.SpidermanLift + 4
			local hit = AIM.cast(c, hrp.Position, -up * reach)
			if hit and hit.Instance and hit.Instance ~= workspace.Terrain then
				lock.part = hit.Instance
				lock.relPos = hit.Instance.CFrame:PointToObjectSpace(hrp.Position)
				lock.relUp = hit.Instance.CFrame:VectorToObjectSpace(up)
			end
			Spider.perchLock, perchCharge = lock, true
		end -- wall / ceiling: the normal wall charge pose takes over
		state = "charging"
		chargeStart = tick() - HOLD_MIN - CHARGE_TIME - 1 -- fully charged straight away
		aimTimer, lastPlan, flipTarget, chargeSpeed, idleSince = 0, nil, false, 1, nil
		Spider.zipCharged, Spider.zipChargeT = true, tick()
		Spider.cutLand()
		stop("landIdle")
		stop("air")
		stop("jump")
		c.MoveLock = true
	end

	-- charge as the camera / glow effects see it: a zip perch is full at once, so the zoom eases in instead of snapping
	function Spider.visCharge()
		local ch = Spider.getCharge()
		if Spider.zipCharged and Spider.zipChargeT then ch = math.min(ch, (tick() - Spider.zipChargeT) / 0.45) end
		return ch
	end

	-- ===== tricks =====
	-- automatic tricks ON : a launch / swing release throws a random trick with the popup
	-- automatic tricks OFF: the stick decides. flick up = front flip, down = back flip, left / right = side flip,
	--                       a circle = corkscrew (it turns the way you circled)
	function Spider.launchTrick(c, leap, height)
		if _G.SpiderCfg.autoTricks ~= false then
			local kind = math.random(1, 4)
			Spider.relTrick = { t = tick(), kind = kind, leap = leap }
			pcall(Spider.showTrick, kind, height or 40)
		else
			Spider.trickWin = { t0 = tick(), leap = leap, dur = leap and 4 or 2.2 }
		end
	end

	function Spider.padTrick(c, kind, dir)
		local win = Spider.trickWin
		Spider.relTrick = { t = tick(), kind = kind, dir = dir, leap = win and win.leap }
		Spider.stickHist = nil
		if win then win.pend, win.hold = nil, tick() + 0.5 end
		pcall(Spider.showTrick, kind, heightAboveGround(c))
	end

	function Spider.trickPad(c)
		if _G.SpiderCfg.autoTricks ~= false then
			Spider.trickWin, Spider.stickHist = nil, nil
			return
		end
		local now = tick()
		local mv = c.Controls:GetMoveVector()
		local H = Spider.stickHist
		if not H then
			H = {}
			Spider.stickHist = H
		end
		H[#H + 1] = { t = now, x = mv.X, y = -mv.Z } -- x right, y forward
		while H[1] and now - H[1].t > 1.8 do table.remove(H, 1) end

		local win = Spider.trickWin
		if not win then return end
		local airborne = state == "none" or (win.leap and state == "leaping")
		if not airborne or now - win.t0 > (win.dur or 2.2)
			or (state == "none" and now - win.t0 > 0.3 and c.StateTracker.State == "onRunning") then
			Spider.trickWin = nil
			return
		end
		if Spider.relTrick then return end -- one trick at a time
		if heightAboveGround(c) < 8 then return end

		-- circle: the stick keeps turning one way (about 290 degrees)
		local from = win.t0 - 0.25
		local sum, prev = 0, nil
		for i = 1, #H do
			local s = H[i]
			if s.t >= from then
				if s.x * s.x + s.y * s.y >= 0.25 then
					local a = atan2(s.y, s.x)
					if prev then sum = sum + ((a - prev + math.pi) % (2 * math.pi) - math.pi) end
					prev = a
				else
					prev, sum = nil, 0
				end
			end
		end
		if math.abs(sum) >= 5 then
			Spider.padTrick(c, 3, sum > 0 and 1 or -1)
			return
		end

		-- flick: the stick goes from the middle out to the rim. wait a moment so the start of a circle is not taken for a flick
		local cur = H[#H]
		local pend = win.pend
		if not pend then
			if now >= (win.hold or 0) and cur and cur.x * cur.x + cur.y * cur.y >= 0.64 then
				for i = #H, 1, -1 do
					local s = H[i]
					if now - s.t > 0.3 or s.t < from then break end
					if s.x * s.x + s.y * s.y <= 0.1225 then
						win.pend = { t = now, x = cur.x, y = cur.y }
						break
					end
				end
			end
		else
			-- is the stick still turning (last 0.1s)? then it is the start of a circle, not a flick
			local sweeping, da = false, 0
			if cur and cur.x * cur.x + cur.y * cur.y >= 0.25 then
				da = math.abs((atan2(cur.y, cur.x) - atan2(pend.y, pend.x) + math.pi) % (2 * math.pi) - math.pi)
				for i = #H - 1, 1, -1 do
					local s = H[i]
					if now - s.t >= 0.1 then
						if s.x * s.x + s.y * s.y >= 0.25 then
							local d2 = math.abs((atan2(cur.y, cur.x) - atan2(s.y, s.x) + math.pi) % (2 * math.pi) - math.pi)
							sweeping = d2 > 0.25
						end
						break
					end
				end
			end
			if da > 1 or (now - pend.t > 0.6 and sweeping) then
				win.pend, win.hold = nil, now + 0.4 -- sweeping round the rim: that is a circle, not a flick
			elseif now - pend.t >= 0.15 and not sweeping then
				win.pend = nil
				if math.abs(pend.x) > math.abs(pend.y) then
					Spider.padTrick(c, 4, pend.x < 0 and 1 or -1)
				else
					Spider.padTrick(c, pend.y > 0 and 1 or 2)
				end
			end
		end
	end

	-- the automatic edge trick (hop over a drop while sprinting): with automatic tricks off it only opens the stick window
	function Spider.autoEdgeTrick(c)
		if _G.SpiderCfg.autoTricks ~= false then return Spider.edgeTrick(c) end
		if state == "none" and c.StateTracker.State ~= "onRunning" and heightAboveGround(c) >= 14 then
			Spider.trickWin = { t0 = tick(), dur = 2.2 }
			return true
		end
		return false
	end

	-- dive button / F key: HOLD = dive (from the air, a swing, a leap or a glide), let go = pull out
	function Spider.diveHold(down)
		Spider.diveHeld = down and true or false
		if down then Spider.diveBlock = false end -- a new press is a new decision
		if down then
			-- manual dive always works; the panel toggle only controls the automatic one
		elseif Controller and not Controller.Destroyed and state == "diving" then
			Spider.pullOut(Controller)
			Spider.noAutoDiveUntil = tick() + 2 -- you pulled out on purpose: no automatic dive right away
		end
	end

	-- pins you to the perch (and rides it if it moves)
	local function holdPerchLock(c)
		local L = Spider.perchLock
		if not L then return end
		local ph = c.HRP
		ph.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
		if L.part and L.part.Parent then
			L.pos = L.part.CFrame:PointToWorldSpace(L.relPos)
			L.up = L.part.CFrame:VectorToWorldSpace(L.relUp)
			ph.AssemblyLinearVelocity = L.part.AssemblyLinearVelocity
		else
			L.part = nil -- object gone (or nothing under us): plain fixed lock
			ph.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
		end
		local delta = L.pos - ph.Position
		if delta.Magnitude > 0.05 then ph.CFrame = ph.CFrame + delta end
	end

	function Spider.step(dt)
		local c = Controller
		if not c or c.Destroyed then return end
		dt = dt or 0.016
		-- landIdle is re-requested every frame it is needed (plus a short hold after touchdown)
		Spider.wanted.landIdle = (state == "none" and tick() < (Spider.idleHold or 0)) and 1 or nil
		HOLD_MIN, CHARGE_TIME, IDLE_DELAY = _G.SpiderCfg.hold, _G.SpiderCfg.charge, _G.SpiderCfg.idle
		Spider.updateZoom(dt)
		_G.SpiderFace = state == "gliding" and glideDir or nil
		if Spider.flipStart then _G.SpiderFace = -Spider.flipNormal end -- face the wall while flipping away
		_G.SpiderBusy = state ~= "none" -- no emotes while charging / leaping
		-- the longer you charge, the slower you can look around (resets on release)
		if state == "charging" and tick() - chargeStart > HOLD_MIN then
			local lc = Spider.visCharge()
			lc = lc * lc * (3 - 2 * lc)
			_G.SpiderLookScale = math.max(1 - (1 - LOOK_MIN_SCALE) * lc, Spider.zipCharged and Spider.ZIP_PERCH_LOOK or 0)
		else
			_G.SpiderLookScale = 1
		end
		local jumping = c.Controls:IsJumping()
		if state ~= "none" and not (state == "charging" and perchCharge) then Spider.perchLock = nil end
		if needRelease and not jumping then needRelease = false end

		-- wall flip off: second tap within 0.45s of a tap on a wall
		local pressed = jumping and not Spider.prevJump
		if pressed then Spider.jumpDownT = tick() elseif not jumping then Spider.jumpDownT = nil end
		if state ~= "charging" then Spider.zipCharged = false end
		Spider.prevJump = jumping

		-- point launch window around the end of a web zip
		local zp = Spider.zipPlan
		if zp then
			local live = state == "leaping" and leapPlan == zp
			local near = (zp.goal - c.HRP.Position).Magnitude < 6
			local left = live and zp.T - (tick() - leapStart) or 0
			if Spider.launchT then
				if tick() - Spider.launchT > 0.3 or (state ~= "none" and state ~= "leaping") then
					Spider.zipPlan, Spider.launchT = nil, nil
				elseif pressed then
					Spider.pointLaunch(c)
				end
			elseif live and left > -0.25 then
				if pressed and left <= 0.35 then Spider.launchQueued = true end -- a bit early counts too
				if Spider.launchQueued and (near or left <= 0.03) and not Spider.zipHold(c) then Spider.pointLaunch(c) end -- holding jump = perch instead
			elseif near and state == "none" then
				if Spider.launchQueued then Spider.pointLaunch(c) else Spider.launchT = tick() end
			else
				Spider.zipPlan, Spider.launchQueued = nil, false -- zip was cancelled
			end
		end

		local tap = Spider.wallTap
		if pressed and tap and tick() - tap.t > 0.03 and tick() - tap.t < 0.45 then
			Spider.wallTap = nil
			stop("charge")
			stop("wallCharge")
			stop("wallIdle")
			Spider.focusUpdate(false)
			state, needRelease = "none", true
			c.MoveLock, c.NoWalkForce = false, true -- walk force would eat the push-off
			Spider.flipStart, Spider.flipNormal, Spider.airPose = tick(), tap.normal, true
			Spider.flipDone = tick() + FLIP_TIME
			Spider.wallFlipFall, Spider.flipFallH = true, nil
			c.GravityUp = UP
			slipFall, slipFallStart = true, tick()
			c.HRP.AssemblyLinearVelocity = tap.normal * 55 + UP * 50
		end

		if Spider.flipDone and tick() >= Spider.flipDone then
			Spider.flipDone = nil
			local fh = workspace:Raycast(c.HRP.Position, Vector3.new(0, -500, 0), rayParams(c))
			Spider.flipFallH = fh and (c.HRP.Position.Y - fh.Position.Y - c.Humanoid.HipHeight - c.HRP.Size.Y / 2) or math.huge
			if state == "none" and not Spider.momentum then c.NoWalkForce = false end
		end

		-- after a cancelled glide: carry the speed until something solid is under you
		if Spider.momentum then
			if state ~= "none" then
				Spider.momentum = false
			elseif c.StateTracker.State == "onRunning" and tick() - (Spider.momentumT or 0) > 0.15 then
				Spider.momentum = false
				c.NoWalkForce = false
			else
				c.NoWalkForce = true
			end
		end

		-- lower gravity while leaping (works along whatever "down" the controller is using)
		if extraForce then
			if state == "swinging" then -- lighter on the web: longer, smoother arcs
				extraForce.Force = Vector3.new(0, 0.4 * workspace.Gravity * c.CharacterMass, 0)
			elseif state == "gliding" then
				-- holding jump = lift: cancel gravity, the glide code sets the climb / sink speed
				extraForce.Force = glideLift and Vector3.new(0, workspace.Gravity * c.CharacterMass, 0) or Vector3.new(0, 0, 0)
			elseif Spider.leapActive and leapPlan and leapPlan.zip and not freeFall then
				extraForce.Force = Spider.curUp * workspace.Gravity * c.CharacterMass -- pulled by the web: no sagging
			elseif Spider.leapActive and (not freeFall or (leapPlan and leapPlan.air)) then
				extraForce.Force = Spider.curUp * (1 - LEAP_GRAVITY) * workspace.Gravity * c.CharacterMass
			else
				extraForce.Force = Vector3.new(0, 0, 0)
			end
		end

		-- sprint: faster on the ground (toggle button, or hold left shift)
		do
			local hum, cfg = c.Humanoid, _G.SpiderCfg
			if (Spider.sprintOn or Spider.sprintHeld) and state == "none" then
				if not Spider.sprintApplied then Spider.baseWalk = hum.WalkSpeed end
				local target = cfg.sprintSpeed or 34
				_G.SpiderAnimCap = Spider.baseWalk or 16 -- set before the speed changes
				Spider.sprintApplied = true
				if math.abs(hum.WalkSpeed - target) > 0.1 then
					local from = math.max(hum.WalkSpeed, Spider.baseWalk or 16)
					hum.WalkSpeed = from + (target - from) * math.min(1, dt * 4)
				end
			elseif Spider.sprintApplied then
				hum.WalkSpeed = Spider.baseWalk or 16
				Spider.sprintApplied = false
				_G.SpiderAnimCap = nil
			end
		end

		-- sprint over an edge: for a moment a jump tap turns into a dive (Spider.jumpHandler)
		do
			local st = c.StateTracker.State
			if state == "none" and Spider.wasGround and st == "onFreeFall" and (Spider.sprintOn or Spider.sprintHeld) then
				local hv = c.HRP.AssemblyLinearVelocity
				if Vector3.new(hv.X, 0, hv.Z).Magnitude > 20 and hv.Y < 8 then Spider.ledgeT = tick() end
			end
			Spider.wasGround = st == "onRunning" and c.GravityUp.Y > 0.9
			if Spider.ledgeT and (tick() - Spider.ledgeT > 0.8 or state ~= "none") then Spider.ledgeT = nil end
			if Spider.pendingDive then -- short hop taken at an edge: dive as soon as you are over the drop
				if state ~= "none" or tick() > (Spider.pendingEnd or 0) then
					Spider.pendingDive = nil
				elseif tick() >= Spider.pendingDive and Spider.autoEdgeTrick(c) then
					Spider.pendingDive = nil
				end
			end
		end

		-- dive button held: dive as soon as you are in the air (also out of a swing / leap / glide)
		if Spider.diveHeld and not Spider.diveBlock and state ~= "diving" and state ~= "charging" then
			if state == "swinging" then Spider.swingStop()
			elseif (state == "leaping" or state == "gliding") and c.StateTracker.State ~= "onRunning"
				and heightAboveGround(c) >= 8 then Spider.endLeap() end
			if state == "none" and Spider.ledgeDive(c, 8) then Spider.noAutoDiveUntil = nil end
		end

		Spider.trickStep(c)

		Spider.trickPad(c) -- stick flick / circle tricks (only when automatic tricks are off)

		-- falling for a while with nothing else going on: tuck into a dive
		do
			local hv = c.HRP.AssemblyLinearVelocity
			if state == "none" and _G.SpiderCfg.dive ~= false and not Spider.perchLock and not Spider.flipStart
				and tick() > (Spider.noAutoDiveUntil or 0)
				and c.StateTracker.State == "onFreeFall" and hv.Y < -35 then
				DIVE.fallT = DIVE.fallT + dt
				local h, g = heightAboveGround(c), workspace.Gravity
				local tLeft = (hv.Y + math.sqrt(hv.Y * hv.Y + 2 * g * math.max(h, 0))) / g -- seconds to the ground
				local landing = tLeft <= PRELAND_TIME + 0.15 or (tracks.preLand and tracks.preLand.IsPlaying) or Spider.wanted.landIdle
				local delay = math.clamp(DIVE.DELAY - (-hv.Y - 35) / 160 * 0.5, 0.4, DIVE.DELAY) -- a hard fall tucks sooner
				Spider.diveTell = (h >= DIVE.MIN_H and not landing) and math.clamp(DIVE.fallT / delay, 0, 1) or 0
				if DIVE.fallT > delay and h >= DIVE.MIN_H and not landing then
					DIVE.fallT = 0
					DIVE.start(c)
				end
			else
				DIVE.fallT = 0
				Spider.diveTell = 0
			end
		end

		if state == "none" then
			local st = c.StateTracker
			local onCeiling = c.GravityUp.Y < -0.5
			local onWall = not onCeiling and c.GravityUp.Y < 0.75

			local idle = (onCeiling or onWall) and not jumping and not _G.SpiderEmoting and c.Controls:GetMoveVector().Magnitude < 0.1
			if idle then idleSince = idleSince or tick() else idleSince = nil end
			local afk = idle and tick() - idleSince >= IDLE_DELAY
			if afk and onCeiling then play("ceilingIdle") else stop("ceilingIdle") end
			if afk and onWall then play("wallIdle") else stop("wallIdle") end
			flipTarget = afk and onCeiling and _G.SpiderCfg.flip

			-- perch: standing still on a pole tip, railing or ledge
			local perch = false
			if c.GravityUp.Y > 0.9 and st.State == "onRunning" and not jumping and not _G.SpiderEmoting
				and c.Controls:GetMoveVector().Magnitude < 0.1 then
				local hrp = c.HRP
				local depth = Vector3.new(0, -(c.Humanoid.HipHeight + hrp.Size.Y / 2 + _G.SpidermanLift + 2.5), 0)
				local params = rayParams(c)
				for _, off in ipairs({ Vector3.new(1.4, 0, 0), Vector3.new(-1.4, 0, 0), Vector3.new(0, 0, 1.4), Vector3.new(0, 0, -1.4) }) do
					if not workspace:Raycast(hrp.Position + off, depth, params) then perch = true break end
				end
			end
			if perch then Spider.perchT = Spider.perchT or tick() else Spider.perchT = nil end
			if Spider.perchT and tick() - Spider.perchT > 0.4 then play("perch") else stop("perch") end

			-- stick to the perch (or wall / ceiling spot) until the stick is moved
			local stickMoved = c.Controls:GetMoveVector().Magnitude >= 0.1
			local sitting = st.State == "onRunning" and not slipFall
				and (perch or (idle and idleSince and tick() - idleSince > 0.25))
			if sitting and not Spider.perchLock and not stickMoved and not jumping then
				local lock = { pos = c.HRP.Position, up = c.GravityUp }
				-- remember what we are perched on so we ride it when it moves
				local reach = c.Humanoid.HipHeight + c.HRP.Size.Y / 2 + _G.SpidermanLift + 4
				local hit = AIM.cast(c, c.HRP.Position, -c.GravityUp * reach)
				if not (hit and hit.Instance and hit.Instance ~= workspace.Terrain) then
					-- the controller counts non-collidable parts (hats) as floor too: use what it is touching
					hit = nil
					local okT, touching = pcall(function() return c.Floor:GetTouchingParts() end)
					if okT and touching then
						for _, p in ipairs(touching) do
							if not p:IsDescendantOf(c.Character) and p ~= workspace.Terrain then hit = { Instance = p } break end
						end
					end
				end
				if hit and hit.Instance and hit.Instance ~= workspace.Terrain then
					lock.part = hit.Instance
					lock.relPos = hit.Instance.CFrame:PointToObjectSpace(c.HRP.Position)
					lock.relUp = hit.Instance.CFrame:VectorToObjectSpace(c.GravityUp)
				end
				Spider.perchLock = lock
			elseif Spider.perchLock and (stickMoved or jumping) then
				Spider.perchLock = nil
			end
			holdPerchLock(c)

			-- any non-leap fall (swing, flip, trick, slip off a wall / ceiling...): the landing pose starts when you touch the ground
			if slipFall then
				stop("ceilingIdle")
				stop("wallIdle")
				-- a normal wall flip (short drop) gets no landing pose
				local skipLand = Spider.wallFlipFall and (Spider.flipFallH or math.huge) < FLIP_LAND_MIN
				if not Spider.flipDone and tick() - slipFallStart > 0.15 and st.State == "onRunning"
					and workspace:Raycast(c.HRP.Position, Vector3.new(0, -(c.Humanoid.HipHeight + c.HRP.Size.Y / 2 + _G.SpidermanLift + 2), 0), rayParams(c)) then
					slipFall = false
					Spider.wallFlipFall = false
					local fell = (Spider.slipTop or c.HRP.Position.Y) - c.HRP.Position.Y
					Spider.slipTop = nil
					if fell < SHORT_DROP then skipLand = true end
					if skipLand then Spider.cutLand() end
					if not skipLand then
						Spider.idleHold = tick() + 0.35 -- keep it for a moment after touchdown
						play("landIdle")
					end
				else
					local hrp = c.HRP
					if not Spider.slipTop or tick() - slipFallStart < 0.2 then Spider.slipTop = hrp.Position.Y end
					Spider.slipTop = math.max(Spider.slipTop, hrp.Position.Y)
					-- no landing pose in the air: only leaps start it before touchdown. Swing / flip / trick / slip
					-- falls get it only once you are on the ground (the touchdown check above)
					stop("preLand")
				end
			end

		elseif state == "charging" then
			local held = tick() - chargeStart
			if not jumping then
				Spider.releaseLeap()
				updateBody(dt, c)
				return
			end
			if perchCharge then holdPerchLock(c) end -- stay exactly where you are
			-- a short tap stays a normal jump: nothing locks or animates before HOLD_MIN
			if held > HOLD_MIN then
				c.MoveLock = true
				if perchCharge then -- perched: keep the perch pose instead of the charge crouch
					stop("charge")
					stop("wallCharge")
					play("perch")
				elseif c.GravityUp.Y > 0.75 then -- ground
					stop("wallCharge")
					play("charge", chargeSpeed)
				else -- wall or ceiling
					stop("charge")
					play("wallCharge")
				end
			else
				stop("charge")
				stop("wallCharge")
			end
			if held > HOLD_MIN then
				aimTimer = aimTimer - dt
				if aimTimer <= 0 or not lastPlan then
					aimTimer = 0 -- re-aim every frame so the dot never lags behind the crosshair
					lastPlan = makePlan(c, Spider.getCharge())
				end
				Spider.focusUpdate(true, lastPlan, Spider.visCharge())
			end

		elseif state == "swinging" then
			stop("perch")
			play("swing")
			stop("air")
			local mv = c.Controls:GetMoveVector() -- no stick: swing where the camera looks
			Spider.swingStep(c, dt, stickWorldDir(mv.Magnitude > 0.1 and mv or Vector3.new(0, 0, -1)))
			if jumping and not needRelease then Spider.swingStop() end -- jump also lets go
		elseif state == "leaping" then
			stop("perch")
			local hrp = c.HRP
			local plan = leapPlan
			local age = tick() - leapStart
			local left = plan.T - age
			-- something solid under you? (the controller reports "onRunning" on any surface)
			local touching = c.StateTracker.State == "onRunning"
			-- landed early (short leaps often touch down before the planned flight time is over): end it now
			if not touching then Spider.leapAirborne = true end
			local vup = hrp.AssemblyLinearVelocity:Dot(Spider.curUp or UP) -- positive = still rising
			if not plan.zip and touching and Spider.leapAirborne and age > 0.25 and vup < 3 then
				Spider.touchT = Spider.touchT or tick()
			else
				Spider.touchT = nil
			end
			if Spider.touchT and tick() - Spider.touchT > 0.2 then
				Spider.touchT = nil
				Spider.endLeap()
				updateBody(dt, c)
				return
			end

			-- take over in the air: push the stick (a new direction) or hold jump
			if age > GLIDE_DELAY and heightAboveGround(c) >= GLIDE_MIN_HEIGHT and not (plan.zip and not freeFall) then -- holding jump in a zip = perch, not glide
				if jumping and not needRelease then Spider.pressT = Spider.pressT or tick() else Spider.pressT = nil end
				if Spider.pressT and tick() - Spider.pressT > 0.15 then
					Spider.pressT = nil
					startGlide(c, true)
					updateBody(dt, c)
					return
				end
			end

			if plan.part then -- landing on something that moves: follow it
				AIM.track(plan)
				plan.goal = plan.target + plan.normal * 3
			end
			if not freeFall then
				-- keep the flight on the exact arc to the circle
				-- walls / ceilings switch gravity in the last 0.2s, so only floor and air dots are steered to the end
				local steerUntil = plan.normal.Y > 0.75 and 0.05 or 0.2
				if plan.zip and plan.start then
					-- web pull: yanked off fast, eases a little on arrival, always arrives exactly at T
					local u = math.clamp(age / plan.T, 0, 1)
					local pos = 0.3 * u + 1.8 * u * u - 1.1 * u * u * u -- distance covered (0..1)
					local spd = 0.3 + 3.6 * u - 3.3 * u * u              -- its speed relative to the average
					local arc = plan.zipArc or 0                          -- slight bow upward so it is not a ruler line
					local want = plan.start + (plan.goal - plan.start) * pos + UP * (arc * math.sin(math.pi * u))
					local vReq = (plan.goal - plan.start) / plan.T * spd + UP * (arc * math.pi / plan.T * math.cos(math.pi * u))
						+ (want - hrp.Position) * 8
					hrp.AssemblyLinearVelocity = hrp.AssemblyLinearVelocity:Lerp(vReq, math.clamp(dt * (age < 0.12 and 14 or 25), 0, 1))
				elseif left > steerUntil then
					local vel = hrp.AssemblyLinearVelocity
					local vReq = (plan.goal - hrp.Position) / left + Vector3.new(0, 0.5 * plan.gEff * left, 0)
					hrp.AssemblyLinearVelocity = vel:Lerp(vReq, math.clamp(dt * 12, 0, 1))
				end -- after the planned arc time, preserve momentum instead of homing/braking at the marker
			end

			if plan.zip then -- web pull: only the tilted in-air pose
				play("air")
				stop("jump")
				stop("preLand")
			elseif plan.close then
				-- short leap: use the jump animation; never play the landing stance
				play("jump")
				stop("air")
				stop("preLand")
			elseif plan.air then -- open-sky dot: estimate touchdown and start the stance 0.9s early
				local h = heightAboveGround(c)
				local vy = hrp.AssemblyLinearVelocity.Y
				local g = math.max(1, workspace.Gravity * LEAP_GRAVITY)
				local tGround = h < math.huge and math.max(0, (-vy + math.sqrt(vy * vy + 2 * g * math.max(0, h))) / g) or math.huge
				if freeFall and tGround <= PRELAND_TIME then
					play(plan.zip and "landIdle" or "preLand")
					stop("air")
				else
					play("air")
					stop("preLand")
				end
				stop("jump")
			elseif left > PRELAND_TIME then
				play("air") -- tilted flight pose
				stop("jump")
			else
				play(plan.zip and "landIdle" or "preLand") -- restarts it if something stopped it
				stop("air")
				stop("jump")
			end

			local atGoal = (plan.goal - hrp.Position).Magnitude < 4
			if age > 0.3 and (atGoal or left < 0) then
				if touching then
					-- landed on something solid: the leap is over
						if plan.zip and Spider.zipHold(c) then -- jump held through the zip: sit on the perch, leap already charged
							Spider.endLeap()
							Spider.zipPerch(c, plan)
							updateBody(dt, c)
							return
						end
					if atGoal and not freeFall then
						if plan.zip and plan.normal.Y > 0.75 then
							-- web pull onto a floor / ledge: carry on running with the pull's momentum
							local v = hrp.AssemblyLinearVelocity
							hrp.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z) * 0.55 + UP * 6 -- flow into a run, small pop over the lip
						else
							hrp.AssemblyLinearVelocity = Vector3.zero
						end
					end
					Spider.endLeap()
					updateBody(dt, c)
					return
				elseif not freeFall then
					-- optional (airglide = true in SpiderCfg): auto-glide at an air dot. Default: plain jump arc, hold jump to glide
					if plan.air and _G.SpiderCfg.airglide == true and heightAboveGround(c) >= GLIDE_MIN_HEIGHT then
						startGlide(c, true)
						updateBody(dt, c)
						return
					end
					-- reached the dot but nothing solid is under you: let go, keep the air pose
					freeFall, freeFallStart = true, tick() -- keep current velocity; gravity carries the leap naturally
					-- Do not zero velocity at the green target: that would brake the jump mid-air.
				end
			end
			if freeFall and tick() - freeFallStart > 20 then
				Spider.endLeap() -- safety net
			end

		elseif state == "gliding" then
			glideStep(c, dt, jumping)
		elseif state == "diving" then
			DIVE.step(c, dt, jumping)
		end

		if state ~= "none" and not (state == "charging" and perchCharge) then stop("perch") end
		if Spider.airPose then -- flight pose after a flip, until the landing pose takes over
			local flipTrack = tracks.wallFlip
			local flipping = flipTrack and Spider.flipDone and state == "none" and slipFall
			if flipping then
				stop("air")
				-- starts right away (short fade) and plays the whole flip in FLIP_TIME seconds
				local sp = math.clamp(flipTrack.Length / FLIP_TIME, 0.3, 3)
				Spider.wanted.wallFlip, Spider.landStart = sp, nil
				if not flipTrack.IsPlaying then flipTrack:Play(0.05, 1, sp) else flipTrack:AdjustSpeed(sp) end
			else
				stop("wallFlip")
				if state == "none" and slipFall and not Spider.landStart and not Spider.wanted.landIdle then play("air") else stop("air") end
			end
			if not slipFall or state ~= "none" then Spider.airPose = false end
		end

		-- safety net: standing on something with no flight state running = no flight pose
		if state == "none" then
			if c.StateTracker.State == "onRunning" then
				Spider.groundT = Spider.groundT or tick()
			else
				Spider.groundT = nil
			end
			if Spider.groundT and tick() - Spider.groundT > 0.3 then
				if slipFall or Spider.airPose then
					slipFall, Spider.airPose, Spider.wallFlipFall, Spider.slipTop = false, false, false, nil
					Spider.cutLand()
				end
				stop("air")
				stop("jump")
				stop("swing")
				stop("glide")
			end
		else
			Spider.groundT = nil
		end

		updateBody(dt, c)
	end

	-- gravity while leaping: straight down (so the arc stays exact), landing surface only for the last 0.2s
	function Spider.gravityUp(self, old)
		local up
		if Spider.perchLock and (state == "none" or (state == "charging" and perchCharge)) then
			up = Spider.perchLock.up -- perched: stay on this surface until the stick moves
			Spider.lastGround = tick()
		elseif state == "swinging" then
			up = UP
			Spider.lastGround = tick()
		elseif state == "diving" then
			up = UP
			Spider.lastGround = tick()
		elseif state == "gliding" then
			up = glideNormal or UP -- straight down while flying, the surface you are about to land on at the end
			Spider.lastGround = tick()
		elseif Spider.flipStart and tick() - Spider.flipStart < FLIP_TIME then
			up = UP -- don't snap back to the wall mid-flip
			Spider.lastGround = tick()
		elseif Spider.leapActive and leapPlan then
			local left = leapPlan.T - (tick() - leapStart)
			up = (freeFall or left <= 0.2) and leapPlan.normal or UP
			-- missed the surface: if nothing is there to land on, use world gravity again
			if freeFall and up.Y < 0.9 and not workspace:Raycast(self.HRP.Position, -up * 8, rayParams(self)) then
				up = UP
			end
		else
			up = GetGravityUp(self, old)
			-- sprinting off a ledge: do not wrap round the edge onto the wall below, just go over it
			if (Spider.sprintOn or Spider.sprintHeld) and old.Y > 0.9 and up.Y < 0.9 then
				local hv = self.HRP.AssemblyLinearVelocity
				local flat = Vector3.new(hv.X, 0, hv.Z)
				if flat.Magnitude > 8 and up:Dot(flat.Unit) > 0.25 then up = old end
			end
			local now = tick()
			if self.StateTracker.State == "onRunning" then
				Spider.lastGround = now
			elseif up.Y < 0.9 and (now - (Spider.lastGround or now) > 1.0
				or (now - (Spider.lastGround or now) > 0.4
					and not workspace:Raycast(self.HRP.Position, -up * 25, rayParams(self)))) then
				-- No nearby surface in the direction we're attached to (wall or ceiling):
				-- release the custom gravity and fall with normal world gravity.
				up = UP
				if not slipFall and state == "none" then -- slipped off: start the Fall animation
					slipFall, slipFallStart = true, now
					Spider.wallFlipFall = false
					Spider.landStart = nil
				end
			end
		end
		if Spider.leapActive then Spider.lastGround = tick() end
		Spider.curUp = up
		return up
	end
end

-- one automatic tap on W after the walker starts, so walking works right away (also after respawn)
local function nudgeWalk()
	task.spawn(function()
		task.wait(0.6)
		pcall(function()
			local vim = game:GetService("VirtualInputManager")
			vim:SendKeyEvent(true, Enum.KeyCode.W, false, game)
			task.wait(0.1)
			vim:SendKeyEvent(false, Enum.KeyCode.W, false, game)
		end)
	end)
end

local function startWalker()
	if Controller or Spider.starting or not walkerOn then return end
	local char = LP.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end

	-- let the walker's animation set take over from the character's own Animate script
	local animate = char:FindFirstChild("Animate")
	if animate and animate:IsA("LocalScript") then animate.Disabled = true end
	local animator = hum:FindFirstChildOfClass("Animator")
	if animator then
		for _, t in ipairs(animator:GetPlayingAnimationTracks()) do t:Stop(0.1) end
	end

	Spider.starting = true
	setCamAndControls(true)
	local ok, result = pcall(function() return GravityController.new(LP) end)
	Spider.starting = false
	if ok and result then
		Controller = result
		Controller.GetGravityUp = Spider.gravityUp
		Controller.Transition = CFG.rotate
		Controller.JumpHandler = Spider.jumpHandler
		pcall(function() embedded:GetCameras().TransitionRate = CFG.rotate end)
		Spider.attach(hum)
		nudgeWalk()
		-- if the character dies the controller destroys itself; hand everything back
		hum.Died:Connect(function()
			if Controller == result then
				Spider.detach()
				Controller = nil
				setCamAndControls(false)
			end
		end)
	else
		warn("[Spiderman] could not start:", result)
		if animate and animate:IsA("LocalScript") then animate.Disabled = false end
		setCamAndControls(false)
	end
end

-- restart automatically after every respawn
LP.CharacterAdded:Connect(function(c)
	Spider.detach()
	if Controller then
		pcall(function() Controller:Destroy() end)
		Controller = nil
	end
	setCamAndControls(false)
	c:WaitForChild("Humanoid")
	c:WaitForChild("HumanoidRootPart")
	c:WaitForChild("Animate", 5)
	task.wait(0.5)
	startWalker()
end)

----------------------------------------------------------------------
-- UI: crosshair + landing circle + charge bar under the jump button
----------------------------------------------------------------------
local GuiService = game:GetService("GuiService")

local gui = Instance.new("ScreenGui")
gui.Name = "SpidermanUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 50
pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 8)
	c.Parent = o
end

-- small toast for "animation did not load"
local toast = Instance.new("TextLabel")
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 12)
toast.Size = UDim2.fromOffset(280, 28)
toast.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
toast.BackgroundTransparency = 0.2
toast.TextColor3 = Color3.new(1, 1, 1)
toast.Font = Enum.Font.Gotham
toast.TextSize = 13
toast.Visible = false
toast.Parent = gui
corner(toast, 8)
local toastId = 0
Spider.setNotify(function(msg)
	toastId = toastId + 1
	local id = toastId
	toast.Text = msg
	toast.Visible = true
	task.delay(3, function()
		if toastId == id then toast.Visible = false end
	end)
end)

-- crosshair ring + reason text (only while charging)
local focusRoot = Instance.new("Frame")
focusRoot.Size = UDim2.fromScale(1, 1)
focusRoot.BackgroundTransparency = 1
focusRoot.Visible = false
focusRoot.Parent = gui

local ring = Instance.new("Frame")
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.Position = UDim2.fromScale(0.5, 0.5)
ring.Size = UDim2.fromOffset(64, 64)
ring.BackgroundTransparency = 1
ring.Parent = focusRoot
corner(ring, 32)
local ringStroke = Instance.new("UIStroke")
ringStroke.Thickness = 3
ringStroke.Color = Color3.fromRGB(70, 230, 110)
ringStroke.Parent = ring
local dot = Instance.new("Frame")
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(6, 6)
dot.BackgroundColor3 = Color3.new(1, 1, 1)
dot.BorderSizePixel = 0
dot.Parent = ring
corner(dot, 3)

local reasonLabel = Instance.new("TextLabel")
reasonLabel.AnchorPoint = Vector2.new(0.5, 0)
reasonLabel.Position = UDim2.new(0.5, 0, 0.5, 42)
reasonLabel.Size = UDim2.fromOffset(200, 20)
reasonLabel.BackgroundTransparency = 1
reasonLabel.Font = Enum.Font.GothamBold
reasonLabel.TextSize = 14
reasonLabel.Text = ""
reasonLabel.Parent = focusRoot

-- charge bar under the jump button
local chargeBg = Instance.new("Frame")
chargeBg.AnchorPoint = Vector2.new(0.5, 0)
chargeBg.Size = UDim2.fromOffset(90, 8)
chargeBg.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
chargeBg.BackgroundTransparency = 0.25
chargeBg.BorderSizePixel = 0
chargeBg.Visible = false
chargeBg.Parent = gui
corner(chargeBg, 4)
local chargeFill = Instance.new("Frame")
chargeFill.Size = UDim2.new(0, 0, 1, 0)
chargeFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
chargeFill.BorderSizePixel = 0
chargeFill.Parent = chargeBg
corner(chargeFill, 4)

local jumpBtn, lastSearch = nil, 0
local function findJumpButton()
	if jumpBtn and jumpBtn.Parent and jumpBtn.AbsoluteSize.X > 0 then return jumpBtn end
	jumpBtn = nil
	if tick() - lastSearch < 1 then return nil end
	lastSearch = tick()
	local pg = LP:FindFirstChild("PlayerGui")
	if pg then
		for _, d in ipairs(pg:GetDescendants()) do
			if d.Name == "JumpButton" and d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X > 0 then
				jumpBtn = d
				break
			end
		end
	end
	return jumpBtn
end

local function placeBar()
	local b = findJumpButton()
	if b then
		local sg = b:FindFirstAncestorOfClass("ScreenGui")
		local inset = Vector2.new(0, 0)
		if sg and not sg.IgnoreGuiInset then inset = GuiService:GetGuiInset() end
		local p, s = b.AbsolutePosition + inset, b.AbsoluteSize
		chargeBg.Size = UDim2.fromOffset(math.max(s.X, 70), 8)
		chargeBg.Position = UDim2.fromOffset(p.X + s.X / 2, p.Y + s.Y + 8)
	else
		chargeBg.Size = UDim2.fromOffset(160, 8)
		chargeBg.Position = UDim2.new(0.5, 0, 0.88, 0)
	end
end

-- landing circle in the world (only you see it)
local marker = Instance.new("Part")
marker.Name = "SpidermanMarker"
marker.Anchored = true
marker.CanCollide = false
marker.CanQuery = false
marker.CanTouch = false
marker.Shape = Enum.PartType.Cylinder
marker.Size = Vector3.new(0.2, 5, 5)
marker.Material = Enum.Material.Neon
marker.Transparency = 0.35

-- jump arc preview: a curved line from you to the dot (only you see it)
local ARC_SEGS = 28
local arcFolder = Instance.new("Folder")
arcFolder.Name = "SpidermanArc"
local arcParts = {}
for i = 1, ARC_SEGS do
	local seg = Instance.new("Part")
	seg.Name = "ArcSeg"
	seg.Anchored = true
	seg.CanCollide = false
	seg.CanQuery = false
	seg.CanTouch = false
	seg.CastShadow = false
	seg.Material = Enum.Material.Neon
	seg.Transparency = 0.3
	seg.Size = Vector3.new(0.2, 0.2, 1)
	seg.Parent = arcFolder
	arcParts[i] = seg
end

local function hideArc()
	arcFolder.Parent = nil
end

local function drawArc(plan, col)
	local c = Controller
	if not _G.SpiderCfg.jumpLine or not (c and c.HRP and plan and plan.goal and plan.T and plan.gEff) or plan.T <= 0 then
		hideArc()
		return
	end
	local p0 = c.HRP.Position
	local T, g = plan.T, plan.gEff
	local v0 = (plan.goal - p0) / T + Vector3.new(0, 0.5 * g * T, 0) -- same arc the leap flies
	local width = math.clamp((plan.goal - p0).Magnitude / 150, 0.12, 0.6)
	local prev = p0
	for i = 1, ARC_SEGS do
		local t = T * i / ARC_SEGS
		local pos = p0 + v0 * t + Vector3.new(0, -0.5 * g * t * t, 0)
		local seg = arcParts[i]
		local len = (pos - prev).Magnitude
		if len > 0.01 then
			seg.Size = Vector3.new(width, width, len)
			seg.CFrame = CFrame.lookAt((prev + pos) / 2, pos)
		end
		seg.Color = col
		prev = pos
	end
	arcFolder.Parent = workspace.CurrentCamera
end

Spider.focusUpdate = function(active, plan, amount)
	focusRoot.Visible = false -- no screen-center circle, only the world marker
	chargeBg.Visible = active and true or false
	if not active then
		marker.Parent = nil
		hideArc()
		return
	end
	placeBar()
	local col = (plan and plan.ok) and Color3.fromRGB(70, 230, 110) or Color3.fromRGB(240, 70, 70)
	if plan and plan.ok and plan.short then col = Color3.fromRGB(255, 200, 60) end
	ringStroke.Color = col
	reasonLabel.Text = plan and plan.reason or ""
	reasonLabel.TextColor3 = col
	chargeFill.Size = UDim2.new(amount or 0, 0, 1, 0)
	chargeFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255):Lerp(Color3.fromRGB(70, 230, 110), amount or 0)
	if (amount or 0) >= 0.999 then -- full: the bar breathes white
		chargeFill.BackgroundColor3 = chargeFill.BackgroundColor3:Lerp(Color3.new(1, 1, 1), (0.5 + 0.5 * math.sin(tick() * 14)) * 0.6)
	end
	if plan and plan.target then
		local n = plan.normal
		local pos = plan.target + n * 0.1
		local goalCF = CFrame.lookAt(pos, pos + n) * CFrame.Angles(0, math.pi / 2, 0)
		if plan.air then -- face the camera so it stays visible
			goalCF = CFrame.lookAt(pos, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, math.pi / 2, 0)
		end
		marker.CFrame = marker.Parent and marker.CFrame:Lerp(goalCF, 0.6) or goalCF
		local size = math.clamp((pos - workspace.CurrentCamera.CFrame.Position).Magnitude / 20, 3, 60)
		marker.Size = Vector3.new(0.2, size, size) -- grows with distance
		marker.Color = col
		marker.Parent = workspace.CurrentCamera
		drawArc(plan, col)
	else
		marker.Parent = nil
		hideArc()
	end
end

----------------------------------------------------------------------
-- start right away (no on/off button)
----------------------------------------------------------------------
walkerOn = true
if LP.Character then
	task.spawn(function()
		local char = LP.Character
		char:WaitForChild("Humanoid")
		char:WaitForChild("HumanoidRootPart")
		char:WaitForChild("Animate", 5)
		task.wait(0.5)
		startWalker()
	end)
end

----------------------------------------------------------------------
-- WATCHDOG: keep the joystick alive and retry if the walker ever stops
----------------------------------------------------------------------
local function say(msg)
	toastId = toastId + 1
	local id = toastId
	toast.Text = msg
	toast.Visible = true
	task.delay(4, function()
		if toastId == id then toast.Visible = false end
	end)
end

local function repairTouch()
	if not UIS_.TouchEnabled then return end
	local okC, cm = pcall(function() return embedded:GetControls() end)
	if not okC or not cm then return end
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local missing = (not cm.touchGui) or (not cm.touchGui.Parent) or (not cm.touchGui.Enabled)
		or (cm.touchControlFrame ~= nil and #cm.touchControlFrame:GetChildren() == 0)
	if not missing then return end
	if not cm.touchGui or not cm.touchGui.Parent then
		pcall(function() cm:CreateTouchGuiContainer() end)
	end
	if cm.touchGui then
		cm.touchGui.Enabled = true
		if cm.touchGui.Parent ~= pg then cm.touchGui.Parent = pg end
	end
	pcall(function() cm:OnLastInputTypeChanged(Enum.UserInputType.Touch) end)
	pcall(function() cm:Enable(true) end)
end

task.spawn(function()
	local fails = 0
	while true do
		task.wait(1.5)
		local char = LP.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if Controller then
			fails = 0
			repairTouch()
		elseif walkerOn and hum and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") and fails < 5 then
			fails = fails + 1
			startWalker()
			if not Controller and fails >= 5 then
				say("Spiderman could not start")
			end
		end
	end
end)

-- ===== MENU =====
do
	local cfg = _G.SpiderCfg
	local UIS = game:GetService("UserInputService")
	local grey = Color3.fromRGB(200, 200, 200)
	local function new(class, parent, props)
		local o = Instance.new(class)
		o.BorderSizePixel = 0
		for k, v in pairs(props) do o[k] = v end
		o.Parent = parent
		return o
	end
	local function text(class, parent, str, size, pos)
		return new(class, parent, { Text = str, Size = size, Position = pos, BackgroundTransparency = 1,
			Font = Enum.Font.Code, TextSize = 14, TextColor3 = grey })
	end

	local panel = new("Frame", gui, { Size = UDim2.fromOffset(190, 320), Position = UDim2.fromOffset(12, 68),
		BackgroundColor3 = Color3.fromRGB(15, 15, 17), BorderSizePixel = 1,
		BorderColor3 = Color3.fromRGB(55, 55, 60), Active = true })
	local bar = new("Frame", panel, { Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = Color3.fromRGB(28, 28, 32), Active = true })
	local title = text("TextLabel", bar, "spiderman", UDim2.new(1, -45, 1, 0), UDim2.fromOffset(8, 0))
	title.TextXAlignment = Enum.TextXAlignment.Left
	local close = text("TextButton", bar, "X", UDim2.fromOffset(20, 22), UDim2.new(1, -20, 0, 0))
	-- ===== tabs: move / look / sense =====
	local TABS = { "move", "look", "sense" }
	local TAB_H = { move = 274, look = 144, sense = 80 } -- content height of each tab (below the tab row)
	local ON_COL, TAB_OFF, TAB_ON = Color3.fromRGB(120, 230, 130), Color3.fromRGB(22, 22, 26), Color3.fromRGB(40, 40, 46)
	local tabRow = new("Frame", panel, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 22), BackgroundTransparency = 1 })
	local tabFrames, tabBtns = {}, {}
	for i, name in ipairs(TABS) do
		tabFrames[name] = new("Frame", panel, { Size = UDim2.new(1, 0, 0, TAB_H[name]), Position = UDim2.fromOffset(0, 50),
			BackgroundTransparency = 1, Visible = false })
		tabBtns[name] = new("TextButton", tabRow, { Size = UDim2.new(1 / 3, -3, 1, -4), Position = UDim2.new((i - 1) / 3, 2, 0, 2),
			Text = name, Font = Enum.Font.Code, TextSize = 14, TextColor3 = grey, BackgroundColor3 = TAB_OFF, AutoButtonColor = false })
	end
	local function row(parent, y, h)
		local b = text("TextButton", parent, "", UDim2.new(1, -16, 0, h or 26), UDim2.fromOffset(8, y))
		b.TextXAlignment = Enum.TextXAlignment.Left
		return b
	end

	-- tab: move
	local mv = tabFrames.move
	local glide = row(mv, 0)
	local airBtn = row(mv, 28)
	local zipBtn = row(mv, 56)
	local swingBtn = row(mv, 84)
	local diveBtnRow = row(mv, 112)
	local sprintBtnRow = row(mv, 140)
	Spider.trickBtn = row(mv, 168) -- auto tricks toggle
	local label = text("TextLabel", mv, "", UDim2.new(1, -80, 0, 26), UDim2.fromOffset(8, 196))
	label.TextXAlignment = Enum.TextXAlignment.Left
	local minus = text("TextButton", mv, "[-]", UDim2.fromOffset(32, 26), UDim2.new(1, -72, 0, 196))
	local plus = text("TextButton", mv, "[+]", UDim2.fromOffset(32, 26), UDim2.new(1, -38, 0, 196))

	-- reach slider: how far a full charge can throw you
	local REACH_MIN, REACH_MAX, REACH_STEP = 50, 2000, 25
	cfg.reach = math.clamp(tonumber(cfg.reach) or 1000, REACH_MIN, REACH_MAX)
	local reachLabel = text("TextLabel", mv, "", UDim2.new(1, -16, 0, 16), UDim2.fromOffset(8, 226))
	reachLabel.TextXAlignment = Enum.TextXAlignment.Left
	local hit = new("Frame", mv, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 242),
		BackgroundTransparency = 1, Active = true }) -- tall touch area around the thin track
	local track = new("Frame", hit, { Size = UDim2.new(1, 0, 0, 6), AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = Color3.fromRGB(45, 45, 52) })
	local fill = new("Frame", track, { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(120, 230, 130) })
	local knob = new("Frame", track, { Size = UDim2.fromOffset(12, 18), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = Color3.fromRGB(235, 235, 235) })
	local function drawReach()
		local a = (cfg.reach - REACH_MIN) / (REACH_MAX - REACH_MIN)
		fill.Size = UDim2.new(a, 0, 1, 0)
		knob.Position = UDim2.new(a, 0, 0.5, 0)
		reachLabel.Text = "reach: " .. cfg.reach .. " studs"
	end

	-- tab: look
	local lk = tabFrames.look
	local jumpLine = row(lk, 0)
	local vfxBtn = row(lk, 28)
	local fxBtn = text("TextButton", lk, "vfx options >", UDim2.new(1, -16, 0, 24), UDim2.fromOffset(8, 56))
	fxBtn.TextXAlignment = Enum.TextXAlignment.Left
	local fxPanel
	local fpBtn = row(lk, 84, 24)
	local themeBtn = row(lk, 112, 26)

	-- tab: sense (spidersense ESP)
	local sn = tabFrames.sense
	local espBtn = row(sn, 0)
	local hint1 = text("TextLabel", sn, "chat: /spideresp", UDim2.new(1, -16, 0, 16), UDim2.fromOffset(8, 32))
	hint1.TextXAlignment = Enum.TextXAlignment.Left
	hint1.TextColor3 = Color3.fromRGB(130, 130, 138)
	local hint2 = text("TextLabel", sn, "green = friend, red = other", UDim2.new(1, -16, 0, 16), UDim2.fromOffset(8, 50))
	hint2.TextXAlignment = Enum.TextXAlignment.Left
	hint2.TextColor3 = Color3.fromRGB(130, 130, 138)

	local mini = text("TextButton", bar, "-", UDim2.fromOffset(20, 22), UDim2.new(1, -40, 0, 0))
	local small = false
	local currentTab = "move"
	local function showTab(name)
		currentTab = name
		tabRow.Visible = not small
		for _, t in ipairs(TABS) do
			tabFrames[t].Visible = not small and t == name
			tabBtns[t].TextColor3 = t == name and ON_COL or grey
			tabBtns[t].BackgroundColor3 = t == name and TAB_ON or TAB_OFF
		end
		panel.Size = UDim2.fromOffset(190, small and 22 or 50 + TAB_H[name])
	end
	for _, t in ipairs(TABS) do
		tabBtns[t].Activated:Connect(function() showTab(t) end)
	end
	mini.Activated:Connect(function()
		small = not small
		mini.Text = small and "+" or "-"
		showTab(currentTab)
	end)

	local function draw()
		glide.Text = "endless glide: " .. (cfg.endless and "on" or "off")
		glide.TextColor3 = cfg.endless and Color3.fromRGB(120, 230, 130) or grey
		jumpLine.Text = "jump line: " .. (cfg.jumpLine and "on" or "off")
		jumpLine.TextColor3 = cfg.jumpLine and Color3.fromRGB(120, 230, 130) or grey
		vfxBtn.Text = "vfx: " .. (cfg.vfx and "on" or "off")
		vfxBtn.TextColor3 = cfg.vfx and Color3.fromRGB(120, 230, 130) or grey
		label.Text = "height: " .. cfg.height
		drawReach()
		airBtn.Text = "air swing: " .. (cfg.airswing and "on" or "off")
		airBtn.TextColor3 = cfg.airswing and Color3.fromRGB(120, 230, 130) or grey
		zipBtn.Text = "double-tap to zip: " .. (cfg.doubleTapZip and "on" or "off")
		zipBtn.TextColor3 = cfg.doubleTapZip and Color3.fromRGB(120, 230, 130) or grey
		swingBtn.Text = "web swing button: " .. (cfg.webSwing and "on" or "off")
		swingBtn.TextColor3 = cfg.webSwing and Color3.fromRGB(120, 230, 130) or grey
		diveBtnRow.Text = "dive button: " .. (cfg.diveBtn ~= false and "on" or "off")
		diveBtnRow.TextColor3 = cfg.diveBtn ~= false and Color3.fromRGB(120, 230, 130) or grey
		sprintBtnRow.Text = "sprint button: " .. (cfg.sprintBtn ~= false and "on" or "off")
		sprintBtnRow.TextColor3 = cfg.sprintBtn ~= false and Color3.fromRGB(120, 230, 130) or grey
		Spider.trickBtn.Text = "auto tricks: " .. (cfg.autoTricks ~= false and "on" or "off")
		Spider.trickBtn.TextColor3 = cfg.autoTricks ~= false and Color3.fromRGB(120, 230, 130) or grey
		espBtn.Text = "spidersense esp: " .. (cfg.sense and "on" or "off")
		espBtn.TextColor3 = cfg.sense and Color3.fromRGB(120, 230, 130) or grey
		fpBtn.Text = "first person: " .. (cfg.fp and "on" or "off")
		fpBtn.TextColor3 = cfg.fp and Color3.fromRGB(120, 230, 130) or grey
		themeBtn.Text = "spiderman theme: " .. (cfg.theme and "on" or "off")
		themeBtn.TextColor3 = cfg.theme and Color3.fromRGB(120, 230, 130) or grey
		pcall(function() writefile("spiderman_cfg.json", game:GetService("HttpService"):JSONEncode(cfg)) end)
	end
	local function lift(step)
		local old = cfg.height
		cfg.height = math.floor(math.clamp(old + step, -2, 5) * 10 + 0.5) / 10
		_G.SpidermanLift = cfg.height
		if Controller then
			for _, part in ipairs({ Controller.Collider, Controller.Floor }) do
				local w = part and part:FindFirstChild("LiftWeld")
				if w then w.C0 = w.C0 - Vector3.new(0, cfg.height - old, 0) end
			end
		end
		draw()
	end

	-- drag by the title bar (finger or mouse)
	local drag, from, start
	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			drag, from, start = input, input.Position, panel.Position
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if drag and (input == drag or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = input.Position - from
			panel.Position = UDim2.new(start.X.Scale, start.X.Offset + d.X, start.Y.Scale, start.Y.Offset + d.Y)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input == drag or input.UserInputType == Enum.UserInputType.MouseButton1 then drag = nil end
	end)

	close.Activated:Connect(function() panel:Destroy() if fxPanel then fxPanel:Destroy() end end)
	glide.Activated:Connect(function() cfg.endless = not cfg.endless draw() end)
	jumpLine.Activated:Connect(function() cfg.jumpLine = not cfg.jumpLine; if not cfg.jumpLine then hideArc() end; draw() end)
	vfxBtn.Activated:Connect(function() cfg.vfx = not cfg.vfx; draw() end)
	minus.Activated:Connect(function() lift(-0.1) end)
	plus.Activated:Connect(function() lift(0.1) end)

	-- slider input (finger or mouse); saves once when you let go
	local sdrag
	local function setReach(x)
		local a = math.clamp((x - hit.AbsolutePosition.X) / math.max(hit.AbsoluteSize.X, 1), 0, 1)
		cfg.reach = math.floor((REACH_MIN + a * (REACH_MAX - REACH_MIN)) / REACH_STEP + 0.5) * REACH_STEP
		drawReach()
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sdrag = input
			setReach(input.Position.X)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if sdrag and (input == sdrag or input.UserInputType == Enum.UserInputType.MouseMovement) then
			setReach(input.Position.X)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if sdrag and (input == sdrag or input.UserInputType == Enum.UserInputType.MouseButton1) then
			sdrag = nil
			draw()
		end
	end)

	-- vfx options window: one switch per effect (the "vfx" button above stays the master switch)
	local FX_LIST = {
		{ "sparks", "charge sparks" }, { "rings", "charge rings" }, { "glow", "body glow" }, { "light", "glow light" },
		{ "focus", "focus tint" }, { "lines", "speed lines" }, { "trails", "wing trails" }, { "ghosts", "afterimages" },
		{ "web", "web thread" }, { "shock", "shock rings" }, { "dust", "dust puffs" }, { "landsparks", "land sparks" },
		{ "fov", "fov punch" }, { "shake", "cam shake" }, { "zoom", "focus zoom" },
		{ "dof", "focus blur" }, { "pulse", "heartbeat" }, { "ready", "ready pop" },
		{ "dpose", "dive pose" }, { "dtrails", "dive streaks" }, { "camdive", "dive camera" }, { "roll", "camera lean" },
	}
	cfg.fx = cfg.fx or {}
	local fdrag, ffrom, fstart
	UIS.InputChanged:Connect(function(input)
		if fdrag and fxPanel and (input == fdrag or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = input.Position - ffrom
			fxPanel.Position = UDim2.new(fstart.X.Scale, fstart.X.Offset + d.X, fstart.Y.Scale, fstart.Y.Offset + d.Y)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input == fdrag or input.UserInputType == Enum.UserInputType.MouseButton1 then fdrag = nil end
	end)
	local function openFx()
		if fxPanel and fxPanel.Parent then fxPanel:Destroy() fxPanel = nil return end
		fxPanel = new("Frame", gui, { Size = UDim2.fromOffset(190, 262),
			Position = UDim2.new(panel.Position.X.Scale, panel.Position.X.Offset + 200, panel.Position.Y.Scale, panel.Position.Y.Offset),
			BackgroundColor3 = Color3.fromRGB(15, 15, 17), BorderSizePixel = 1, BorderColor3 = Color3.fromRGB(55, 55, 60), Active = true })
		local fbar = new("Frame", fxPanel, { Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = Color3.fromRGB(28, 28, 32), Active = true })
		local ftitle = text("TextLabel", fbar, "vfx options", UDim2.new(1, -30, 1, 0), UDim2.fromOffset(8, 0))
		ftitle.TextXAlignment = Enum.TextXAlignment.Left
		local fclose = text("TextButton", fbar, "X", UDim2.fromOffset(20, 22), UDim2.new(1, -20, 0, 0))
		fclose.Activated:Connect(function() if fxPanel then fxPanel:Destroy() fxPanel = nil end end)
		fbar.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				fdrag, ffrom, fstart = input, input.Position, fxPanel.Position
			end
		end)
		local allOn = text("TextButton", fxPanel, "[all on]", UDim2.new(0.5, -10, 0, 22), UDim2.fromOffset(8, 26))
		local allOff = text("TextButton", fxPanel, "[all off]", UDim2.new(0.5, -10, 0, 22), UDim2.new(0.5, 2, 0, 26))
		local list = new("ScrollingFrame", fxPanel, { Size = UDim2.new(1, -8, 1, -54), Position = UDim2.fromOffset(4, 52),
			BackgroundTransparency = 1, ScrollBarThickness = 4, CanvasSize = UDim2.new(0, 0, 0, (#FX_LIST + 1) * 26), Active = true })
		local FP_MODES = { "arms", "full", "off" }
		local fpBodyBtn = text("TextButton", list, "", UDim2.new(1, -8, 0, 24), UDim2.fromOffset(0, 0))
		fpBodyBtn.TextXAlignment = Enum.TextXAlignment.Left
		local function refreshFp()
			cfg.fpBody = cfg.fpBody or "arms"
			fpBodyBtn.Text = "fp body: " .. cfg.fpBody
			fpBodyBtn.TextColor3 = cfg.fpBody == "off" and grey or Color3.fromRGB(120, 230, 130)
		end
		fpBodyBtn.Activated:Connect(function()
			local i = table.find(FP_MODES, cfg.fpBody) or 1
			cfg.fpBody = FP_MODES[i % #FP_MODES + 1]
			refreshFp()
			draw()
		end)
		local rows = {}
		local function refresh()
			refreshFp()
			for _, r in ipairs(rows) do
				local on = cfg.fx[r.key] ~= false
				r.btn.Text = r.label .. ": " .. (on and "on" or "off")
				r.btn.TextColor3 = on and Color3.fromRGB(120, 230, 130) or grey
			end
		end
		for i, e in ipairs(FX_LIST) do
			local btn = text("TextButton", list, "", UDim2.new(1, -8, 0, 24), UDim2.fromOffset(0, i * 26))
			btn.TextXAlignment = Enum.TextXAlignment.Left
			rows[i] = { key = e[1], label = e[2], btn = btn }
			btn.Activated:Connect(function()
				cfg.fx[e[1]] = not (cfg.fx[e[1]] ~= false)
				refresh()
				draw()
			end)
		end
		allOn.Activated:Connect(function() for _, e in ipairs(FX_LIST) do cfg.fx[e[1]] = true end refresh() draw() end)
		allOff.Activated:Connect(function() for _, e in ipairs(FX_LIST) do cfg.fx[e[1]] = false end refresh() draw() end)
		refresh()
	end
	fxBtn.Activated:Connect(openFx)
	fpBtn.Activated:Connect(function() cfg.fp = not cfg.fp draw() end)
	themeBtn.Activated:Connect(function() cfg.theme = not cfg.theme; _G.SpiderTheme(cfg.theme); draw() end)
	airBtn.Activated:Connect(function() cfg.airswing = not cfg.airswing draw() end)
	zipBtn.Activated:Connect(function() cfg.doubleTapZip = not cfg.doubleTapZip draw() end)
	swingBtn.Activated:Connect(function() cfg.webSwing = not cfg.webSwing draw() end)
	diveBtnRow.Activated:Connect(function() cfg.diveBtn = not (cfg.diveBtn ~= false) draw() end)
	sprintBtnRow.Activated:Connect(function() cfg.sprintBtn = not (cfg.sprintBtn ~= false) draw() end)
		Spider.trickBtn.Activated:Connect(function() cfg.autoTricks = not (cfg.autoTricks ~= false) draw() end)
	espBtn.Activated:Connect(function()
		if _G.SpiderSenseSet then _G.SpiderSenseSet(not cfg.sense) end
		draw()
	end)
	_G.SpiderSenseRedraw = draw -- chat command keeps the button in sync
	Spider.onFpChanged = draw -- the camera script switches it off when you zoom out
	showTab("move")
	draw()
end

-- ===== ANTI-FLING + ANTI-FALL =====
task.spawn(function()
	local env = (getgenv and getgenv()) or _G
	if env.ProtectionLoaded then return end
	env.ProtectionLoaded = true

	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local Player = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait() or Players.LocalPlayer

	local saved, savedHrp = nil, nil

	-- give the velocity back before the wallwalk reads it (it runs later, at Input + 1)
	RunService:BindToRenderStep("AntiFallRestore", Enum.RenderPriority.First.Value, function()
		if saved and savedHrp.Parent then
			savedHrp.AssemblyLinearVelocity = saved
		end
		saved = nil
	end)

	RunService.Heartbeat:Connect(function()
		-- anti-fling: stop other players' parts on your client
		for _, other in ipairs(_G.SpiderCfg.antifling and Players:GetPlayers() or {}) do
			if other ~= Player and other.Character then
				for _, part in ipairs(other.Character:GetChildren()) do
					if part:IsA("BasePart") then
						part.AssemblyLinearVelocity = Vector3.zero
						part.AssemblyAngularVelocity = Vector3.zero
					end
				end
			end
		end

		-- anti-fall: zero velocity only after every other Heartbeat script has run
		task.defer(function()
			local char = Player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp and not saved and _G.SpiderCfg.antifall then
				saved, savedHrp = hrp.AssemblyLinearVelocity, hrp
				hrp.AssemblyLinearVelocity = Vector3.zero
			end
		end)
	end)
end)

-- ===== SPIDERSENSE ESP (chat: /spideresp) =====
-- outline only (no fill), through walls. friends = green, everyone else = red. change the two colours below.
task.spawn(function()
	local env = (getgenv and getgenv()) or _G
	if env.SpiderSenseLoaded then return end
	env.SpiderSenseLoaded = true

	local FRIEND_COLOR = Color3.fromRGB(90, 255, 130)
	local OTHER_COLOR = Color3.fromRGB(255, 80, 80)

	local Players = game:GetService("Players")
	local LP = Players.LocalPlayer
	local cfg = _G.SpiderCfg

	local host = Instance.new("Folder")
	host.Name = "SpiderSense"
	pcall(function() host.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
	if not host.Parent then host.Parent = LP:WaitForChild("PlayerGui") end

	local marks, friends = {}, {}

	local function colorFor(p) return friends[p] and FRIEND_COLOR or OTHER_COLOR end

	local function checkFriend(p)
		if friends[p] ~= nil then return end
		friends[p] = false
		task.spawn(function() -- IsFriendsWith is a web call: never block on it
			local ok, res = pcall(function() return LP:IsFriendsWith(p.UserId) end)
			if ok and res then
				friends[p] = true
				if marks[p] then marks[p].OutlineColor = FRIEND_COLOR end
			end
		end)
	end

	local function clear(p)
		if marks[p] then marks[p]:Destroy() marks[p] = nil end
	end

	local function attach(p)
		if p == LP or not cfg.sense then return end
		local char = p.Character
		if not char then return end
		checkFriend(p)
		local hl = marks[p]
		if not hl then
			hl = Instance.new("Highlight")
			hl.Name = "Sense_" .. p.UserId
			hl.FillTransparency = 1 -- no fill, outline only
			hl.OutlineTransparency = 0
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.Parent = host
			marks[p] = hl
		end
		hl.Adornee = char
		hl.OutlineColor = colorFor(p)
	end

	local function watch(p)
		if p == LP then return end
		p.CharacterAdded:Connect(function() task.wait() attach(p) end)
		p.CharacterRemoving:Connect(function() if marks[p] then marks[p].Adornee = nil end end)
		attach(p)
	end

	local function setOn(on)
		cfg.sense = on
		if on then
			for _, p in ipairs(Players:GetPlayers()) do attach(p) end
		else
			for p in pairs(marks) do clear(p) end
		end
		pcall(function() writefile("spiderman_cfg.json", game:GetService("HttpService"):JSONEncode(cfg)) end)
		pcall(say, "spidersense: " .. (on and "on" or "off"))
		if _G.SpiderSenseRedraw then pcall(_G.SpiderSenseRedraw) end
	end

	for _, p in ipairs(Players:GetPlayers()) do watch(p) end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p) clear(p) friends[p] = nil end)

	-- friend list changes while you play
	pcall(function()
		LP.FriendStatusChanged:Connect(function(p, status)
			if status == Enum.FriendStatus.Friend then
				friends[p] = true
				if marks[p] then marks[p].OutlineColor = FRIEND_COLOR end
			elseif status == Enum.FriendStatus.NotFriend then
				friends[p] = false
				if marks[p] then marks[p].OutlineColor = OTHER_COLOR end
			end
		end)
	end)

	-- /spideresp (or /spidersense): works with legacy chat and the new TextChatService
	local last = 0
	local function toggle()
		if tick() - last < 0.4 then return end -- both chat systems can fire for one message
		last = tick()
		setOn(not cfg.sense)
	end
	LP.Chatted:Connect(function(msg)
		msg = (tostring(msg):lower():gsub("^%s+", ""):gsub("%s+$", ""))
		if msg == "/spideresp" or msg == "/spidersense" then toggle() end
	end)
	pcall(function()
		local cmd = Instance.new("TextChatCommand")
		cmd.Name = "SpiderEspCommand"
		cmd.PrimaryAlias = "/spideresp"
		cmd.SecondaryAlias = "/spidersense"
		cmd.Triggered:Connect(toggle)
		cmd.Parent = game:GetService("TextChatService")
	end)

	_G.SpiderSenseSet = setOn
	if cfg.sense then setOn(true) end -- was on last session
end)

-- ===== SPIDER SENSE PLUS v3: launcher + esp / sense / focus, ledge-only perch marks =====
task.spawn(function()
	local env = (getgenv and getgenv()) or _G
	if env.SpiderPlusLoaded then return end
	env.SpiderPlusLoaded = true

	local Players = game:GetService("Players")
	local RS = game:GetService("RunService")
	local TS = game:GetService("TweenService")
	local UIS = game:GetService("UserInputService")
	local Haptic = game:GetService("HapticService")
	local LP = Players.LocalPlayer
	local cfg = _G.SpiderCfg

	local RED, BLUE = Color3.fromRGB(235, 55, 65), Color3.fromRGB(70, 170, 255)
	local PERCH_TIME, PLAYER_TIME, SENSE_RANGE, MAX_MARKS, AUTO_HIDE = 10, 3, 70, 10, 5
	local BG, OFF_BG, OFF_TXT, OFF_LINE = Color3.fromRGB(12, 12, 16), Color3.fromRGB(24, 24, 30), Color3.fromRGB(150, 150, 162), Color3.fromRGB(52, 52, 62)

	local sense, focus = false, false

	local gui = Instance.new("ScreenGui")
	gui.Name = "SpiderPlus"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 50
	pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
	if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
	local world = Instance.new("Folder"); world.Name = "SpiderPlusWorld"; world.Parent = workspace

	local function corner(o, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r); c.Parent = o; return c end
	local function stroke(o, col, th, tr)
		local s = Instance.new("UIStroke"); s.Color = col; s.Thickness = th; s.Transparency = tr or 0
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = o; return s
	end

	-- ===== launcher (drag it anywhere, tap to open/close the panel, /spiderui hides it) =====
	local launcher = Instance.new("TextButton")
	launcher.Size = UDim2.fromOffset(38, 38); launcher.Position = UDim2.new(1, -52, 0.42, 0)
	launcher.AutoButtonColor = false; launcher.Text = "S"; launcher.Font = Enum.Font.Code; launcher.TextSize = 15
	launcher.TextColor3 = Color3.fromRGB(215, 215, 225); launcher.BackgroundColor3 = BG; launcher.BackgroundTransparency = 0.08
	launcher.BorderSizePixel = 0; launcher.Parent = gui
	stroke(launcher, Color3.fromRGB(55, 55, 60), 1, 0)
	local ind = Instance.new("Frame")
	ind.Size = UDim2.fromOffset(9, 9); ind.AnchorPoint = Vector2.new(1, 0); ind.Position = UDim2.new(1, 1, 0, -1)
	ind.BackgroundColor3 = RED; ind.BorderSizePixel = 0; ind.Visible = false; ind.Parent = launcher
	corner(ind, 5); stroke(ind, BG, 1.5, 0)

	-- ===== panel =====
	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromOffset(190, 0); panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = Color3.fromRGB(15, 15, 17)
	panel.BorderSizePixel = 1; panel.BorderColor3 = Color3.fromRGB(55, 55, 60)
	panel.Active = true; panel.Visible = false; panel.Parent = gui
	local pscale = Instance.new("UIScale"); pscale.Parent = panel
	local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0, 2); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Parent = panel
	local head = Instance.new("TextLabel")
	head.Size = UDim2.new(1, 0, 0, 22); head.LayoutOrder = 0; head.BorderSizePixel = 0
	head.BackgroundColor3 = Color3.fromRGB(28, 28, 32); head.Text = "  spiderman"
	head.Font = Enum.Font.Code; head.TextSize = 14; head.TextColor3 = Color3.fromRGB(200, 200, 200)
	head.TextXAlignment = Enum.TextXAlignment.Left; head.Parent = panel

	local lastTouch, panelOpen = tick(), false
	local function touched() lastTouch = tick() end

	local function toggle(label, accent, order)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, 0, 0, 28); b.LayoutOrder = order; b.BackgroundTransparency = 1
		b.BorderSizePixel = 0; b.Font = Enum.Font.Code; b.TextSize = 14
		b.TextXAlignment = Enum.TextXAlignment.Left; b.Parent = panel
		local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 8); pad.Parent = b
		local api = { button = b }
		function api.set(on)
			b.Text = label .. ": " .. (on and "on" or "off")
			b.TextColor3 = on and Color3.fromRGB(120, 230, 130) or Color3.fromRGB(200, 200, 200)
		end
		api.set(false)
		return api
	end
	local espT, senseT, focusT = toggle("esp", RED, 1), toggle("sense", RED, 2), toggle("focus", BLUE, 3)
	local diveT = toggle("auto dive", Color3.fromRGB(255, 176, 64), 4)
	diveT.set(cfg.dive ~= false)
	_G.SpiderDiveSync = function() diveT.set(cfg.dive ~= false) end -- the dive button on screen keeps this toggle in sync

	local function layout(x, y)
		local vs = workspace.CurrentCamera.ViewportSize
		local ap = launcher.AbsolutePosition
		x, y = x or ap.X, y or ap.Y
		local right = x < vs.X / 2
		panel.AnchorPoint = Vector2.new(right and 0 or 1, 0)
		panel.Position = UDim2.fromOffset(right and x + 46 or x - 8, math.clamp(y, 4, vs.Y - 145))
	end
	local function setPanel(open)
		if open == panelOpen then return end
		panelOpen = open; touched()
		if open then
			layout(); pscale.Scale = 0.85; panel.Visible = true
			TS:Create(pscale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		else
			TS:Create(pscale, TweenInfo.new(0.1), { Scale = 0.85 }):Play()
			task.delay(0.1, function() if not panelOpen then panel.Visible = false end end)
		end
	end

	local dragging, moved, dragStart, startPos, dragInput = false, false, nil, nil, nil
	launcher.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging, moved, dragInput = true, false, i
			dragStart, startPos = i.Position, launcher.AbsolutePosition
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - dragStart
			if d.Magnitude > 8 then moved = true end
			if moved then
				local vs = workspace.CurrentCamera.ViewportSize
				local x, y = math.clamp(startPos.X + d.X, 4, vs.X - 42), math.clamp(startPos.Y + d.Y, 4, vs.Y - 42)
				launcher.Position = UDim2.fromOffset(x, y)
				if panelOpen then layout(x, y) end
				touched()
			end
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if dragging and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseButton1) then
			dragging = false
			if not moved then setPanel(not panelOpen) end
		end
	end)

	-- ===== spidey sense alert: small pill at the top (shows your picture if spidey_sense.png is in the workspace) =====
	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(0.5, 0); pill.Position = UDim2.new(0.5, 0, 0, 52); pill.Size = UDim2.fromOffset(200, 40)
	pill.BackgroundColor3 = BG; pill.BackgroundTransparency = 1; pill.BorderSizePixel = 0; pill.Visible = false; pill.Parent = gui
	corner(pill, 20)
	local pillStroke = stroke(pill, Color3.fromRGB(95, 95, 110), 1, 1)
	local pillImg = Instance.new("ImageLabel")
	pillImg.Size = UDim2.fromOffset(56, 32); pillImg.Position = UDim2.fromOffset(6, 4); pillImg.BackgroundTransparency = 1
	pillImg.ImageTransparency = 1; pillImg.ScaleType = Enum.ScaleType.Crop; pillImg.Parent = pill
	corner(pillImg, 8)
	local hasImg = false
	pcall(function()
		if isfile and getcustomasset and isfile("spidey_sense.png") then pillImg.Image = getcustomasset("spidey_sense.png"); hasImg = true end
	end)
	local pillTxt = Instance.new("TextLabel")
	pillTxt.BackgroundTransparency = 1; pillTxt.Font = Enum.Font.GothamBold; pillTxt.TextSize = 12
	pillTxt.TextColor3 = Color3.new(1, 1, 1); pillTxt.TextTransparency = 1; pillTxt.TextXAlignment = Enum.TextXAlignment.Left
	pillTxt.Size = hasImg and UDim2.new(1, -74, 1, 0) or UDim2.new(1, -28, 1, 0)
	pillTxt.Position = hasImg and UDim2.fromOffset(68, 0) or UDim2.fromOffset(14, 0); pillTxt.Parent = pill

	local toastId = 0
	local function toast(msg)
		toastId = toastId + 1
		local id = toastId
		pillTxt.Text = msg; pill.Visible = true
		pill.BackgroundTransparency = 0.1; pillStroke.Transparency = 0.2; pillTxt.TextTransparency = 0
		if hasImg then pillImg.ImageTransparency = 0 end
		pill.Position = UDim2.new(0.5, 0, 0, 42)
		TS:Create(pill, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 52) }):Play()
		task.delay(1.7, function()
			if id ~= toastId then return end
			local ti = TweenInfo.new(0.35)
			TS:Create(pill, ti, { BackgroundTransparency = 1 }):Play()
			TS:Create(pillStroke, ti, { Transparency = 1 }):Play()
			TS:Create(pillTxt, ti, { TextTransparency = 1 }):Play()
			if hasImg then TS:Create(pillImg, ti, { ImageTransparency = 1 }):Play() end
			task.delay(0.4, function() if id == toastId then pill.Visible = false end end)
		end)
	end

	local lastBuzz = 0
	local function buzz(power, msg)
		if tick() - lastBuzz < 2.5 then return end
		lastBuzz = tick()
		pcall(function() -- roblox only exposes controller rumble; a phone may ignore this
			local d = Enum.UserInputType.Gamepad1
			if Haptic:IsVibrationSupported(d) and Haptic:IsMotorSupported(d, Enum.VibrationMotor.Small) then
				Haptic:SetMotor(d, Enum.VibrationMotor.Small, math.clamp(power, 0.2, 1))
				task.delay(0.25, function() pcall(function() Haptic:SetMotor(d, Enum.VibrationMotor.Small, 0) end) end)
			end
		end)
		if msg then toast(msg) end
	end

	-- ===== reticle =====
	local ret = Instance.new("Frame")
	ret.Size = UDim2.fromOffset(26, 26); ret.AnchorPoint = Vector2.new(0.5, 0.5); ret.Position = UDim2.fromScale(0.5, 0.5)
	ret.BackgroundTransparency = 1; ret.Visible = false; ret.Parent = gui
	corner(ret, 13)
	local retStroke = stroke(ret, Color3.new(1, 1, 1), 1.5, 0.15)
	local function retColor(c) retStroke.Color = c end -- the script already draws its own centre dot inside this ring

	-- ===== buttons =====
	espT.button.Activated:Connect(function()
		touched()
		if _G.SpiderSenseSet then _G.SpiderSenseSet(not cfg.sense) end
	end)
	senseT.button.Activated:Connect(function()
		touched(); sense = not sense; senseT.set(sense)
		toast(sense and "SPIDEY SENSE  ·  on" or "SPIDEY SENSE  ·  off")
	end)
	focusT.button.Activated:Connect(function()
		touched(); focus = not focus; focusT.set(focus); ret.Visible = focus
		retColor(Color3.new(1, 1, 1))
		if focus then task.delay(0.6, function() setPanel(false) end) end -- get the panel out of the way
	end)

	diveT.button.Activated:Connect(function()
		touched(); cfg.dive = not (cfg.dive ~= false); diveT.set(cfg.dive)
		pcall(function() writefile("spiderman_cfg.json", game:GetService("HttpService"):JSONEncode(cfg)) end)
	end)

	-- danger ping when someone enters range
	local near = {}
	task.spawn(function()
		while task.wait(0.2) do
			if sense then
				local me = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
				if me then
					local count, closest, fresh = 0, SENSE_RANGE, false
					for _, p in ipairs(Players:GetPlayers()) do
						local r = p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
						if r then
							local d = (r.Position - me.Position).Magnitude
							if d < SENSE_RANGE then
								count = count + 1; closest = math.min(closest, d)
								if not near[p] then near[p] = true; fresh = true end
							elseif d > SENSE_RANGE + 30 then near[p] = nil end
						end
					end
					if fresh then buzz(1.2 - closest / SENSE_RANGE, "SPIDEY SENSE  ·  " .. count .. " near") end
				end
			end
		end
	end)

	local function playerOf(part)
		local m = part:FindFirstAncestorOfClass("Model")
		while m do
			local p = Players:GetPlayerFromCharacter(m)
			if p then return p end
			m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
		end
	end

	-- ===== player tag: outline + fading line + name/distance =====
	local tagged = {}
	local function tagPlayer(p)
		local ch = p.Character
		if not ch then return end
		local t = tagged[p]
		if t then t.untilT = tick() + PLAYER_TIME; return end
		local hl = Instance.new("Highlight")
		hl.FillTransparency = 1; hl.OutlineColor = RED; hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Adornee = ch; hl.Parent = world
		local ln = Instance.new("Frame")
		ln.AnchorPoint = Vector2.new(0.5, 0.5); ln.BackgroundColor3 = RED; ln.BorderSizePixel = 0; ln.Parent = gui
		local lbl = Instance.new("TextLabel")
		lbl.AnchorPoint = Vector2.new(0.5, 1); lbl.Size = UDim2.fromOffset(140, 16); lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 12; lbl.TextColor3 = Color3.new(1, 1, 1)
		lbl.TextStrokeTransparency = 0.5; lbl.Parent = gui
		tagged[p] = { hl = hl, ln = ln, lbl = lbl, untilT = tick() + PLAYER_TIME }
	end

	-- ===== perch marks: only real, free ledges / edges / thin tops =====
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude

	local function perchPoint(hit)
		local part = hit.Instance
		if not part:IsA("BasePart") or part:IsA("Terrain") or not part.CanCollide then return end
		local cf, size = part.CFrame, part.Size
		if cf.UpVector.Y < 0.95 or size.X > 400 or size.Z > 400 then return end
		local half = size / 2
		local l = cf:PointToObjectSpace(hit.Position)
		if hit.Normal.Y > 0.9 then -- top face: must be near an edge, or a thin beam / pole
			local dx, dz = half.X - math.abs(l.X), half.Z - math.abs(l.Z)
			if math.min(size.X, size.Z) < 5 then
				l = Vector3.new(l.X, half.Y, l.Z)
			elseif math.min(dx, dz) <= 3 then
				if dx < dz then l = Vector3.new(math.sign(l.X) * half.X, half.Y, l.Z)
				else l = Vector3.new(l.X, half.Y, math.sign(l.Z) * half.Z) end
			else return end
		elseif math.abs(hit.Normal.Y) < 0.25 then -- wall: only close to its top edge
			if half.Y - l.Y > 6 then return end
			l = Vector3.new(l.X, half.Y, l.Z)
		else return end
		local pos = cf:PointToWorldSpace(l)
		local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		if hrp and pos.Y < hrp.Position.Y - 6 then return end -- not way below you
		-- blocked? need free space for a body on the spot (a bit inward from the edge)
		local inward = Vector3.new(part.Position.X - pos.X, 0, part.Position.Z - pos.Z)
		inward = inward.Magnitude > 0.1 and inward.Unit * 1.2 or Vector3.zero
		local op = OverlapParams.new()
		op.FilterType = Enum.RaycastFilterType.Exclude
		op.FilterDescendantsInstances = { LP.Character, world }
		for _, o in ipairs(workspace:GetPartBoundsInBox(CFrame.new(pos + inward + Vector3.new(0, 3, 0)), Vector3.new(2.2, 5.4, 2.2), op)) do
			if o ~= part and o.CanCollide then return end
		end
		-- and you must actually see the spot (nothing in front of it)
		local cp = workspace.CurrentCamera.CFrame.Position
		local tgt = pos + Vector3.new(0, 0.6, 0)
		local los = workspace:Raycast(cp, tgt - cp, rp)
		if los and (los.Position - tgt).Magnitude > 2.5 then return end
		return pos
	end

	local marks, markList = {}, {}
	local function killMark(m)
		if m.dying then return end
		m.dying = true; marks[m.key] = nil
		for i, v in ipairs(markList) do if v == m then table.remove(markList, i) break end end
		TS:Create(m.bb, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.fromOffset(0, 0) }):Play()
		task.delay(0.3, function() m.pt:Destroy() end)
	end
	local function markPerch(pos)
		local key = math.floor(pos.X / 4) .. "," .. math.floor(pos.Y / 4) .. "," .. math.floor(pos.Z / 4)
		local m = marks[key]
		if m then m.untilT = tick() + PERCH_TIME; return end
		if #markList >= MAX_MARKS then killMark(markList[1]) end
		local pt = Instance.new("Part")
		pt.Anchored = true; pt.CanCollide = false; pt.CanQuery = false; pt.CanTouch = false
		pt.Transparency = 1; pt.Size = Vector3.one * 0.2; pt.Position = pos + Vector3.new(0, 0.6, 0); pt.Parent = world
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(0, 0); bb.AlwaysOnTop = true; bb.Adornee = pt; bb.Parent = pt
		local ring = Instance.new("Frame")
		ring.AnchorPoint = Vector2.new(0.5, 0.5); ring.Position = UDim2.fromScale(0.5, 0.5); ring.Size = UDim2.fromScale(0.62, 0.62)
		ring.BackgroundTransparency = 1; ring.Parent = bb
		corner(ring, 20); stroke(ring, BLUE, 2, 0)
		local core = Instance.new("Frame")
		core.AnchorPoint = Vector2.new(0.5, 0.5); core.Position = UDim2.fromScale(0.5, 0.5); core.Size = UDim2.fromOffset(5, 5)
		core.BackgroundColor3 = BLUE; core.BorderSizePixel = 0; core.Parent = bb
		corner(core, 3)
		local pulse = Instance.new("Frame")
		pulse.AnchorPoint = Vector2.new(0.5, 0.5); pulse.Position = UDim2.fromScale(0.5, 0.5); pulse.Size = UDim2.fromScale(0.62, 0.62)
		pulse.BackgroundTransparency = 1; pulse.Parent = bb
		corner(pulse, 20)
		local ps = stroke(pulse, BLUE, 1.5, 0.2)
		local info = TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1)
		TS:Create(pulse, info, { Size = UDim2.fromScale(1, 1) }):Play()
		TS:Create(ps, info, { Transparency = 1 }):Play()
		TS:Create(bb, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(32, 32) }):Play()
		m = { pt = pt, bb = bb, untilT = tick() + PERCH_TIME, key = key }
		marks[key] = m; table.insert(markList, m)
	end

	-- ===== chat command: /spiderui hides or shows the launcher =====
	local lastCmd = 0
	local function toggleUi()
		if tick() - lastCmd < 0.4 then return end
		lastCmd = tick()
		launcher.Visible = not launcher.Visible
		if not launcher.Visible then setPanel(false) end
	end
	LP.Chatted:Connect(function(msg)
		if (tostring(msg):lower():gsub("^%s+", ""):gsub("%s+$", "")) == "/spiderui" then toggleUi() end
	end)
	pcall(function()
		local cmd = Instance.new("TextChatCommand")
		cmd.Name = "SpiderUiCommand"; cmd.PrimaryAlias = "/spiderui"
		cmd.Triggered:Connect(toggleUi)
		cmd.Parent = game:GetService("TextChatService")
	end)

	-- ===== main loop =====
	local acc = 0
	RS.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		local vs = cam.ViewportSize
		local now = tick()

		if espT.last ~= cfg.sense then espT.last = cfg.sense; espT.set(cfg.sense) end
		ind.Visible = (cfg.sense or sense or focus) and true or false
		ind.BackgroundColor3 = focus and BLUE or RED
		if panelOpen and now - lastTouch > AUTO_HIDE then setPanel(false) end

		if focus then
			acc = acc + dt
			if acc > 0.1 then
				acc = 0
				rp.FilterDescendantsInstances = { LP.Character, world }
				local ray = cam:ViewportPointToRay(vs.X / 2, vs.Y / 2)
				local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, rp)
				local col = Color3.new(1, 1, 1)
				if hit then
					local p = playerOf(hit.Instance)
					if p and p ~= LP then
						tagPlayer(p); col = RED
					else
						local pos = perchPoint(hit)
						if pos then markPerch(pos); col = BLUE end
					end
				end
				retColor(col)
			end
		end

		for i = #markList, 1, -1 do
			if markList[i].untilT <= now then killMark(markList[i]) end
		end

		for p, t in pairs(tagged) do
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local a = math.clamp(t.untilT - now, 0, 1)
			if not root or a <= 0 then
				t.hl:Destroy(); t.ln:Destroy(); t.lbl:Destroy(); tagged[p] = nil
			else
				t.hl.OutlineTransparency = 1 - a
				local v, on = cam:WorldToViewportPoint(root.Position)
				if on then
					local from, to = Vector2.new(vs.X / 2, vs.Y), Vector2.new(v.X, v.Y)
					local mid = (from + to) / 2
					t.ln.Visible = true
					t.ln.Size = UDim2.fromOffset((to - from).Magnitude, 1.5)
					t.ln.Position = UDim2.fromOffset(mid.X, mid.Y)
					t.ln.Rotation = math.deg(math.atan2(to.Y - from.Y, to.X - from.X))
					t.ln.BackgroundTransparency = 1 - a * 0.85
					t.lbl.Visible = true
					t.lbl.Position = UDim2.fromOffset(v.X, v.Y - 44)
					t.lbl.Text = string.format("%s  %dm", p.DisplayName, (root.Position - cam.CFrame.Position).Magnitude)
					t.lbl.TextTransparency = 1 - a
					t.lbl.TextStrokeTransparency = 1 - a * 0.5
				else
					t.ln.Visible = false; t.lbl.Visible = false
				end
			end
		end
	end)
end)
