-- anomaly_red.lua
-- เริ่มปิด. แตะ 3 นิ้ว 2 ครั้ง (ภายใน 0.5 วิ) เพื่อเปิด/ปิด. ไม่มี UI
-- client-only: Highlight ทั้งหมดสร้างในเครื่องเรา ไม่ replicate

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local RED = Color3.fromRGB(255, 0, 0)
local SCAN_INTERVAL = 0.5     -- วินาที ต่อการสแกนหนึ่งรอบ
local TAP_MAX = 0.3           -- การแตะ 3 นิ้วต้องปล่อยภายในเวลานี้ถึงจะนับเป็นแตะ
local DOUBLE_WINDOW = 0.5     -- ระยะเวลาระหว่างแตะสองครั้ง

local Enabled = false
local Highlights = {}         -- [Model] = Highlight

-- ยังไม่ได้ยืนยัน: ต้องแทนด้วยวิธีที่เกมใช้ระบุ anomaly จริง
-- ตอนนี้คืน false ตลอด จึงยังไม่มีอะไรถูกแดง
local function isAnomaly(model)
	return false
end

local function clearHighlights()
	for model, h in pairs(Highlights) do
		h:Destroy()
		Highlights[model] = nil
	end
end

local function scan()
	local seen = {}
	for _, inst in ipairs(workspace:GetDescendants()) do
		if inst:IsA("Model")
			and not Players:GetPlayerFromCharacter(inst)
			and isAnomaly(inst) then
			seen[inst] = true
			if not Highlights[inst] then
				local h = Instance.new("Highlight")
				h.Name = "AnomalyRedESP"
				h.FillColor = RED
				h.OutlineColor = RED
				h.FillTransparency = 0.5
				h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				h.Adornee = inst
				h.Parent = inst
				Highlights[inst] = h
			end
		end
	end
	-- ลบที่หายไปหรือไม่ใช่ anomaly แล้ว
	for model, h in pairs(Highlights) do
		if not seen[model] or not model.Parent then
			h:Destroy()
			Highlights[model] = nil
		end
	end
end

local function toggle()
	Enabled = not Enabled
	if not Enabled then
		clearHighlights()
	end
end

-- ตรวจการแตะ 3 นิ้ว
local touches = {}
local function touchCount()
	local n = 0
	for _ in pairs(touches) do n += 1 end
	return n
end

local gestureStart = nil
local lastTapTime = nil

UIS.TouchStarted:Connect(function(input)
	touches[input] = true
	local n = touchCount()
	if n == 3 then
		gestureStart = os.clock()
	else
		gestureStart = nil
	end
end)

UIS.TouchEnded:Connect(function(input)
	if not touches[input] then return end
	local before = touchCount()
	touches[input] = nil
	if before == 3 and gestureStart then
		local now = os.clock()
		if now - gestureStart <= TAP_MAX then
			if lastTapTime and now - lastTapTime <= DOUBLE_WINDOW then
				lastTapTime = nil
				toggle()
			else
				lastTapTime = now
			end
		end
		gestureStart = nil
	end
end)

-- สแกนเฉพาะตอนเปิด
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	if not Enabled then return end
	acc += dt
	if acc < SCAN_INTERVAL then return end
	acc = 0
	scan()
end)
