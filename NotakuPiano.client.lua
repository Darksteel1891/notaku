--[[ Notaku Piano untuk Roblox Studio
Pemasangan:
1. Upload satu sampel suara piano (nada C4) ke Roblox lewat Creator Hub, lalu salin Asset ID-nya.
   Gunakan audio milik Anda sendiri atau yang berlisensi bebas.
2. Tempel script ini sebagai LocalScript di StarterPlayer > StarterPlayerScripts.
3. Ganti SAMPLE_ID di bawah, lalu tekan Play.
Cara pakai: tekan tuts keyboard (1-0, q-p, a-m), tahan Shift untuk nada kres,
atau tempel sheet gaya Virtual Piano di kotak teks lalu tekan "Mainkan".
]]

local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

local SAMPLE_ID = "rbxassetid://0" -- GANTI dengan Asset ID sampel piano C4 Anda
local SAMPLE_PITCH = 60            -- nomor MIDI nada pada sampel (60 = C4)

local KEYS = "1234567890qwertyuiopasdfghjklzxcvbnm"
local WS = {0, 2, 4, 5, 7, 9, 11}
local SH = "!@#$%^&*()"
local DIGITS = {Zero="0",One="1",Two="2",Three="3",Four="4",Five="5",Six="6",Seven="7",Eight="8",Nine="9"}

local function pitch(c)
	local s = 0
	local i = SH:find(c, 1, true)
	if i then
		c = ("1234567890"):sub(i, i)
		s = 1
	elseif c:match("%u") then
		c = c:lower()
		s = 1
	end
	local idx = KEYS:find(c, 1, true)
	if not idx then return nil end
	idx -= 1
	return 36 + 12 * (idx // 7) + WS[idx % 7 + 1] + s
end

local function play(p, v, d)
	d = d or 0.6
	local s = Instance.new("Sound")
	s.SoundId = SAMPLE_ID
	s.PlaybackSpeed = 2 ^ ((p - SAMPLE_PITCH) / 12)
	s.Volume = v or 0.7
	s.Parent = SoundService
	s:Play()
	task.delay(math.max(d, 0.2), function()
		TweenService:Create(s, TweenInfo.new(0.4), {Volume = 0}):Play()
	end)
	Debris:AddItem(s, math.max(d, 0.2) + 1)
end

-- Sheet teks -> daftar not {t, d, p, v}
local function parseSheet(txt, bpm)
	local E = 30 / bpm
	local t, prev, out = 0, {}, {}
	for line in txt:gmatch("[^\n]+") do
		for gr in line:gmatch("%S+") do
			local tk, i = {}, 1
			while i <= #gr do
				local c = gr:sub(i, i)
				if c == "[" then
					local j = gr:find("]", i, true)
					if j then
						tk[#tk + 1] = gr:sub(i + 1, j - 1)
						i = j + 1
					else
						i += 1
					end
				elseif c == "-" then
					tk[#tk + 1] = false
					i += 1
				else
					tk[#tk + 1] = c
					i += 1
				end
			end
			local hd = table.find(tk, false) ~= nil
			local n = #tk
			local sl = hd and n or math.ceil(n / 2)
			local d = hd and E or sl * E / n
			for _, k in ipairs(tk) do
				if k == false then
					for _, o in ipairs(prev) do o.d = t + d - o.t end
				else
					local ps, seen = {}, {}
					for ch in k:gmatch(".") do
						local p = pitch(ch)
						if p and not seen[p] then
							seen[p] = true
							ps[#ps + 1] = p
						end
					end
					if #ps > 0 then
						prev = {}
						for _, p in ipairs(ps) do
							local o = {t = t, d = d, p = p, v = 0.6 + math.random() * 0.2}
							out[#out + 1] = o
							prev[#prev + 1] = o
						end
					end
				end
				t += d
			end
		end
	end
	table.sort(out, function(a, b) return a.t < b.t end)
	return out
end

-- Pemutar
local token = 0
local function playNotes(notes)
	token += 1
	local my = token
	task.spawn(function()
		local start = os.clock()
		for _, o in ipairs(notes) do
			while os.clock() - start < o.t do
				if token ~= my then return end
				task.wait()
			end
			if token ~= my then return end
			play(o.p, o.v, o.d)
		end
	end)
end

-- Input keyboard
UIS.InputBegan:Connect(function(input, processed)
	if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local name = input.KeyCode.Name
	local ch = DIGITS[name] or (#name == 1 and name:lower()) or nil
	if not ch then return end
	local p = pitch(ch)
	if not p then return end
	if UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift) then p += 1 end
	play(p, 0.8, 0.8)
end)

-- Antarmuka
local gui = Instance.new("ScreenGui")
gui.Name = "NotakuPiano"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 360, 0, 250)
frame.Position = UDim2.new(0, 16, 1, -266)
frame.BackgroundColor3 = Color3.fromRGB(23, 59, 70)
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local function make(class, props)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = frame
	return o
end

make("TextLabel", {Size = UDim2.new(1, -16, 0, 24), Position = UDim2.new(0, 8, 0, 6), BackgroundTransparency = 1,
	Text = "Notaku Piano", TextColor3 = Color3.fromRGB(234, 244, 242), Font = Enum.Font.GothamBold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left})

local box = make("TextBox", {Size = UDim2.new(1, -16, 0, 140), Position = UDim2.new(0, 8, 0, 34), MultiLine = true, ClearTextOnFocus = false,
	TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Font = Enum.Font.Code, TextSize = 14,
	PlaceholderText = "Tempel sheet, contoh:\n5 9 r w 9 r w 9", Text = "", TextColor3 = Color3.fromRGB(234, 244, 242),
	BackgroundColor3 = Color3.fromRGB(15, 42, 51)})

local bpmBox = make("TextBox", {Size = UDim2.new(0, 70, 0, 30), Position = UDim2.new(0, 8, 0, 184), Text = "92", Font = Enum.Font.Gotham, TextSize = 14,
	TextColor3 = Color3.fromRGB(234, 244, 242), BackgroundColor3 = Color3.fromRGB(15, 42, 51), PlaceholderText = "BPM"})

local playBtn = make("TextButton", {Size = UDim2.new(0, 120, 0, 30), Position = UDim2.new(0, 88, 0, 184), Text = "Mainkan", Font = Enum.Font.GothamBold,
	TextSize = 14, TextColor3 = Color3.fromRGB(27, 27, 27), BackgroundColor3 = Color3.fromRGB(242, 184, 75)})

local stopBtn = make("TextButton", {Size = UDim2.new(0, 120, 0, 30), Position = UDim2.new(0, 218, 0, 184), Text = "Berhenti", Font = Enum.Font.GothamBold,
	TextSize = 14, TextColor3 = Color3.fromRGB(234, 244, 242), BackgroundColor3 = Color3.fromRGB(43, 85, 97)})

local info = make("TextLabel", {Size = UDim2.new(1, -16, 0, 24), Position = UDim2.new(0, 8, 0, 220), BackgroundTransparency = 1,
	Text = "Keyboard: 1-0, q-p, a-m. Shift = kres.", TextColor3 = Color3.fromRGB(155, 184, 184), Font = Enum.Font.Gotham, TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left})

playBtn.Activated:Connect(function()
	local bpm = math.clamp(tonumber(bpmBox.Text) or 92, 40, 220)
	local notes = parseSheet(box.Text, bpm)
	if #notes == 0 then
		info.Text = "Sheet kosong atau tidak dikenali."
		return
	end
	info.Text = #notes .. " not dimainkan."
	playNotes(notes)
end)

stopBtn.Activated:Connect(function()
	token += 1
	info.Text = "Dihentikan."
end)
