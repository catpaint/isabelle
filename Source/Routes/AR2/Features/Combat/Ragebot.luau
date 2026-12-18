local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Base = require("@core/Base")
local Tracker = require("@core/Tracker")
local Targeting = require("@core/Targeting")
local Game = require("@routes/AR2/Game")
local States = Base.Flags

local LocalPlayer = Players.LocalPlayer

-- the parts to try, in order, for each Hit Part option. Auto takes the first one that can be seen (or the first one if
-- walls do not matter), so a target behind cover with only a leg showing is still shot.
local PartLists = {
	Head = { "Head", "UpperTorso", "HumanoidRootPart" },
	Torso = { "UpperTorso", "LowerTorso", "HumanoidRootPart" },
	Auto = {
		"Head", "UpperTorso", "LowerTorso", "HumanoidRootPart", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg",
		"LeftLowerLeg", "RightLowerLeg",
	},
}

local Keep = 0.03 -- seconds an answer is kept: the fire loop asks every frame and a shot asks again for itself

-- The ragebot: picks its own target from everyone in range, on screen or not, aims every shot at it and fires by itself.
-- The shot itself is changed in Hooks.luau (the silent aim hook, which asks Game.Rage for the target while this is on),
-- and the auto reload in Features/Combat/Guns.luau reads the same switch. Range, the team check and zombies come from
-- the Selection section; seeing the target is this feature's own setting, since a ragebot is meant to shoot what the
-- camera cannot see (with Wallbang on, through the wall).
-- Whether the server accepts a hit on someone who is not where your camera looks is its call: the shot is sent the way
-- the game sends any shot, only aimed elsewhere.
return function(self)
	local function GetCharacter()
		local Current = Game.Classes.Players.get()
		return Current and Current.Character
	end

	local function Alive(Model)
		local Humanoid = Model:FindFirstChildOfClass("Humanoid")
		return Model.Parent ~= nil and (not Humanoid or Humanoid.Health > 0)
	end

	local Params = RaycastParams.new()
	Params.FilterType = Enum.RaycastFilterType.Exclude

	-- can the shot's start see this part. The start is the camera in first person and the head otherwise, near enough the
	-- camera for a check that is made every few frames
	local function Seen(Model, Part, Ignore)
		Params.FilterDescendantsInstances = Ignore
		local Origin = workspace.CurrentCamera.CFrame.Position
		local Result = workspace:Raycast(Origin, Part.Position - Origin, Params)
		return Result == nil or Result.Instance:IsDescendantOf(Model)
	end

	local Answer = { At = -math.huge }

	local function Search()
		local Character = GetCharacter()
		local Root = Character and Character.Instance and Character.Instance:FindFirstChild("HumanoidRootPart")
		if not Root then
			return nil, nil
		end

		local Camera = workspace.CurrentCamera
		local Range = States["Combat/Selection/Distance"].Value
		local Checks = States["Combat/Selection/Checks"].Value
		local Wanted = States["Combat/Rage/Visible"].Value
		local Names = PartLists[States["Combat/Rage/Part"].Value] or PartLists.Head
		local Closest = States["Combat/Rage/Priority"].Value == "Crosshair"
		local Look = Camera.CFrame.LookVector

		-- the selection's own checks, except line of sight, which is this feature's setting
		local Filters = { Targeting.Allowed }
		for Name, Check in Game.Checks do
			if Checks[Name] and Name ~= "Visible Only" then
				table.insert(Filters, Check)
			end
		end

		local Ignore = { Character.Instance, workspace:FindFirstChild("Effects"), Targeting.Vehicle }

		local Candidates = {}

		local function Consider(Player, Model)
			if not Model or Model == Character.Instance or not Alive(Model) then
				return
			end

			local Body = Model:FindFirstChild("HumanoidRootPart")
			if not Body then
				return
			end

			local Away = (Body.Position - Root.Position).Magnitude
			if Away > Range then
				return
			end

			-- how bad this candidate is: studs from you, or the angle between your view and it
			local Score = Away
			if Closest then
				Score = math.acos(math.clamp(Look:Dot((Body.Position - Camera.CFrame.Position).Unit), -1, 1))
			end

			table.insert(Candidates, { Player = Player, Model = Model, Score = Score, Marked = Targeting.IsPreferred(Player, Model) })
		end

		for _, Player in Players:GetPlayers() do
			if Player ~= LocalPlayer then
				Consider(Player, Player.Character)
			end
		end

		if Checks["Include Zombies"] then
			local Folder = workspace:FindFirstChild("Zombies")

			if Folder then
				for _, Model in Folder:GetChildren() do
					Consider(nil, Model)
				end
			end
		end

		table.sort(Candidates, function(A, B)
			if A.Marked ~= B.Marked then
				return A.Marked
			end
			return A.Score < B.Score
		end)

		-- the best candidate that passes the checks and has a part that can be shot
		for Index, Candidate in Candidates do
			-- a pass costs a ray for every part tried, so it does not go down a long list
			if Index > 12 then
				break
			end

			local Passed = true

			for _, Filter in Filters do
				if not Filter(Candidate.Player, Candidate.Model, Candidate.Model:FindFirstChild("HumanoidRootPart")) then
					Passed = false
					break
				end
			end

			if Passed then
				for _, Name in Names do
					local Part = Candidate.Model:FindFirstChild(Name)

					-- Manipulation can reach what cannot be seen. Asked for the best few only, as each one is a search
					if Part and Part:IsA("BasePart") and (not Wanted or Seen(Candidate.Model, Part, Ignore)
						or (Index <= 4 and Name == Names[1] and Game.Reachable(Part)))
					then
						return Candidate.Model, Part
					end
				end
			end
		end

		return nil, nil
	end

	-- what the silent aim hook asks for: the target and the part to send the shot to
	Game.Rage = {
		Select = function(Fresh)
			local Now = os.clock()

			if Fresh or Now - Answer.At > Keep then
				Answer.Target, Answer.Part = Search()
				Answer.At = Now
			end

			if Answer.Target and (not Answer.Part or Answer.Part.Parent ~= Answer.Target or not Alive(Answer.Target)) then
				Answer.Target, Answer.Part = Search()
				Answer.At = Now
			end

			return Answer.Target, Answer.Part
		end,
	}

	Base.OnCleanup(function()
		Game.Rage = nil
	end)

	--// Auto fire: the fire button, pressed by the game's own input action (the same call the keybind makes)
	local Pressed, PressedItem = false, nil

	local function Release(Character)
		if Pressed then
			Pressed = false

			if Character and Character.Actions then
				task.spawn(pcall, Character.Actions.UseItem, Character, "End")
			end
		end
	end

	local function IsEmpty(Item)
		local Magazine = Item.Attachments and Item.Attachments.Ammo

		if Magazine then
			return (Magazine.WorkingAmount or 0) <= 0
		end

		if Item.FireConfig and Item.FireConfig.InternalMag then
			return (Item.WorkingAmount or 0) <= 0
		end

		return false
	end

	Tracker.Connection(RunService.Heartbeat:Connect(function()
		if not States["Combat/Rage/Enabled"].Value then
			if Pressed then
				Release(GetCharacter())
			end
			return
		end

		local Character = GetCharacter()
		local Item = Character and Character.EquippedItem

		if not Character or not Character.Actions or not Item or Item.Type ~= "Firearm" or Item.Reloading
			or Game.SpectateTarget or GuiService.MenuIsOpen or not States["Combat/Rage/Fire"].Value
		then
			Release(Character)
			return
		end

		if PressedItem ~= Item then
			Release(Character)
			PressedItem = Item
		end

		local Target = Game.Rage.Select()

		if not Target or IsEmpty(Item) then
			Release(Character)
			return
		end

		if Pressed then
			-- an automatic gun keeps firing while held, any other mode fires once per press
			if Item.FireMode ~= "Automatic" then
				Release(Character)
			end
			return
		end

		-- the player is already firing, or the gun is not ready for the next shot
		if Character.UseItemInput or workspace:GetServerTimeNow() < (Item.NextShotValid or 0) then
			return
		end

		-- the automatic fire loop waits inside this call until the input ends, so it runs on its own thread
		Pressed = true
		task.spawn(pcall, Character.Actions.UseItem, Character, "Begin")
	end))

	Base.OnCleanup(function()
		Release(GetCharacter())
	end)
end
