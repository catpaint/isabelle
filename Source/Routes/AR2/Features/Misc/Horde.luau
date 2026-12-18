local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Base = require("@core/Base")
local Tracker = require("@core/Tracker")
local Game = require("@routes/AR2/Game")
local States = Base.Flags

local LocalPlayer = Players.LocalPlayer

local RefreshEvery = 0.3 -- seconds between looking through workspace.Zombies again
local ClaimEvery = 0.5 -- seconds between raising the simulation radius again
local Huge = 1e9

-- How far a zombie can be moved is decided by who owns it. Zombies are plain models (no Humanoid) that the server moves
-- and replicates; a part only follows what a client writes if that client is its network owner. The server gives a
-- vehicle's owner to its driver on purpose ("Take Vehicle Ownership"), and for zombies nothing in the client says it does
-- the same, so the answer is found out at run time: isnetworkowner says which parts this client owns. A client owns the
-- free parts nearest to it inside its simulation radius, which Claim Zombies raises, but a server that sets a part's
-- owner to itself ignores that and then every move here is only seen on this screen.
-- That is why Only Owned is on by default: it leaves the zombies that would only move on your screen alone.

--@ the zombie model's root part, unless it is buried or gone
local function RootOf(Model)
	local Root = Model:FindFirstChild("HumanoidRootPart")
	if not Root or not Root:IsA("BasePart") then
		return nil
	end

	-- the animator states are replicated as values in the model's Animator folder, Buried among them
	local Folder = Model:FindFirstChild("Animator")
	local Buried = Folder and Folder:FindFirstChild("Buried")
	if Buried and Buried:IsA("ValueBase") and (Buried :: any).Value == true then
		return nil
	end

	return Root
end

--@ true or false when this executor can tell if the part is owned by this client, nil when it cannot
local function Owned(Part)
	if type(isnetworkowner) ~= "function" then
		return nil
	end

	local Ok, Result = pcall(isnetworkowner, Part)
	if not Ok then
		return nil
	end

	return Result == true
end

local function Settle(Root)
	Root.AssemblyLinearVelocity = Vector3.zero
	Root.AssemblyAngularVelocity = Vector3.zero
end

return function(self)
	local Near = {} -- { Model, Root, Owned } of the zombies in range, nearest first
	local LastRefresh, LastClaim = 0, 0
	local Phase = 0
	local Held = nil -- { Until, Target, Entries = { { Root, Offset } } } while sent zombies are kept on someone
	local Warned = false

	-- Freeze anchors the zombie's root part, which holds the whole model and makes the game play its idle animation.
	-- Anchoring is not sent to the server: a zombie this client owns stops for everyone, one the server owns only stops
	-- on this screen.
	local Frozen = {} -- [Root] = { Anchored, Owned } as it was before
	local Released = {} -- [Root] = until when Freeze leaves a zombie alone, so that a send can move it
	local Everyone = {} -- every zombie in range, whoever owns it, for Freeze

	local function Thaw(Root)
		local Was = Frozen[Root]
		if Was then
			Frozen[Root] = nil
			pcall(function()
				Root.Anchored = Was.Anchored
			end)
		end
	end

	local function ThawAll()
		for Root in Frozen do
			Thaw(Root)
		end
		table.clear(Released)
		table.clear(Everyone)
	end

	local function MyRoot()
		local Character = LocalPlayer.Character
		return Character and Character:FindFirstChild("HumanoidRootPart")
	end

	local function Claim()
		-- the hidden properties are the way to raise it, the plain ones are tried too
		if type(sethiddenproperty) == "function" then
			pcall(sethiddenproperty, LocalPlayer, "SimulationRadius", Huge)
			pcall(sethiddenproperty, LocalPlayer, "MaximumSimulationRadius", Huge)
		else
			pcall(function()
				LocalPlayer.MaximumSimulationRadius = Huge
			end)
		end
	end

	--@ the zombies within Range of a point, nearest first. With Only Owned the ones this client does not own are left out.
	local function Gather(Origin, OnlyOwned)
		local Folder = workspace:FindFirstChild("Zombies")
		local Range = States["Misc/Horde/Range"].Value
		local Found = {}

		if Folder then
			for _, Model in Folder:GetChildren() do
				local Root = Model:IsA("Model") and RootOf(Model)

				if Root then
					local Distance = (Root.Position - Origin).Magnitude

					if Distance <= Range then
						-- an anchored part has no owner to ask about, so a frozen one keeps the answer from before
						local Mine
						if Frozen[Root] then
							Mine = Frozen[Root].Owned
						else
							Mine = Owned(Root)
						end

						if not (OnlyOwned and Mine == false) then
							table.insert(Found, { Model = Model, Root = Root, Owned = Mine, Distance = Distance })
						end
					end
				end
			end
		end

		table.sort(Found, function(A, B)
			return A.Distance < B.Distance
		end)

		return Found
	end

	--@ the people have to know when nothing they do here will be seen by anyone else
	local function Warn(Entries)
		if Warned or #Entries == 0 then
			return
		end

		local Unknown = false
		for _, Entry in Entries do
			if Entry.Owned then
				return
			end
			Unknown = Unknown or Entry.Owned == nil
		end

		Warned = true

		local Text = "The server owns every zombie near you, they only move on your screen"
		if Unknown then
			Text = "Cannot tell who owns the zombies near you, so they move on your screen at least"
		elseif States["Misc/Horde/OnlyOwned"].Value then
			Text = "The server owns every zombie near you, so Only Owned leaves them where they are"
		end

		Base.Notify({ Text = Text, Icon = "info" })
	end

	--// Send zombies to a player
	local function Send(Target)
		local Mine = MyRoot()
		local Theirs = Target and Target.Character and Target.Character:FindFirstChild("HumanoidRootPart")

		if not Mine or not Theirs then
			Base.Notify({ Text = "That player has no character to send zombies to", Icon = "info" })
			return
		end

		local OnlyOwned = States["Misc/Horde/OnlyOwned"].Value
		local List = Gather(Mine.Position, OnlyOwned)
		local Count = math.min(States["Misc/Horde/SendCount"].Value, #List)

		if Count == 0 then
			Base.Notify({
				Text = if OnlyOwned then "No zombies in range that you control" else "No zombies in range",
				Icon = "info",
			})
			return
		end

		local Spread = States["Misc/Horde/Spread"].Value
		local Hold = States["Misc/Horde/Hold"].Value
		local Entries, Controlled = {}, 0

		for Index = 1, Count do
			local Entry = List[Index]
			local Angle = Index / Count * math.pi * 2
			local Offset = Vector3.new(math.cos(Angle) * Spread, 0, math.sin(Angle) * Spread)

			Thaw(Entry.Root)
			Released[Entry.Root] = os.clock() + 0.5
			Entry.Root.CFrame = Entry.Root.CFrame.Rotation + Theirs.Position + Offset
			Settle(Entry.Root)

			if Entry.Owned then
				Controlled += 1
			end

			table.insert(Entries, { Root = Entry.Root, Offset = Offset })
		end

		Held = if Hold > 0 then { Until = os.clock() + Hold, Target = Target, Entries = Entries } else nil

		Base.Notify({
			Text = string.format("Sent %d zombie%s to %s  |  %d of them yours to move", Count, if Count == 1 then "" else "s", Target.Name, Controlled),
			Icon = "target",
		})
		Warn(List)
	end

	Game.HordeSend = Send

	--// Check how many are controlled
	Game.HordeCheck = function()
		local Mine = MyRoot()
		if not Mine then
			return
		end

		local List = Gather(Mine.Position, false)
		local Yes, No, Unknown = 0, 0, 0

		for _, Entry in List do
			if Entry.Owned == true then
				Yes += 1
			elseif Entry.Owned == false then
				No += 1
			else
				Unknown += 1
			end
		end

		Base.Notify({
			Text = string.format(
				"%d zombie%s in range  |  %d yours  |  %d the server owns%s",
				#List,
				if #List == 1 then "" else "s",
				Yes,
				No,
				if Unknown > 0 then `  |  {Unknown} unknown` else ""
			),
			Icon = "info",
		})
	end

	Tracker.Connection(RunService.Heartbeat:Connect(function(Delta)
		local Now = os.clock()

		if States["Misc/Horde/Claim"].Value and Now - LastClaim >= ClaimEvery then
			LastClaim = Now
			Claim()
		end

		if Held and Now >= Held.Until then
			Held = nil
		end

		local Orbit = States["Misc/Horde/Orbit"].Value
		local Freeze = States["Misc/Horde/Freeze"].Value

		if not Freeze and next(Frozen) then
			ThawAll()
		end

		if not (Held or Orbit or Freeze) then
			Warned = false
			return
		end

		local Mine = MyRoot()
		if not Mine then
			return
		end

		if Now - LastRefresh >= RefreshEvery then
			LastRefresh = Now
			-- the warning is given from every zombie in range, the ones Only Owned leaves out included
			local All = Gather(Mine.Position, false)
			Warn(All)

			Near = All
			if States["Misc/Horde/OnlyOwned"].Value then
				Near = {}
				for _, Entry in All do
					if Entry.Owned ~= false then
						table.insert(Near, Entry)
					end
				end
			end

			if Freeze then
				Everyone = All

				-- the ones that left the range, got buried or are gone are let go
				local Listed = {}
				for _, Entry in Everyone do
					Listed[Entry.Root] = true
				end
				for Root in Frozen do
					if not Listed[Root] then
						Thaw(Root)
					end
				end
			end
		end

		-- the ones sent to a player stay on them, nothing below touches those
		local Busy = {}

		if Held then
			local Theirs = Held.Target.Character and Held.Target.Character:FindFirstChild("HumanoidRootPart")

			for _, Entry in Held.Entries do
				Busy[Entry.Root] = true

				if Theirs and Entry.Root.Parent then
					Entry.Root.CFrame = Entry.Root.CFrame.Rotation + Theirs.Position + Entry.Offset
					Settle(Entry.Root)
				end
			end
		end

		if Orbit then
			Phase += Delta * States["Misc/Horde/OrbitSpeed"].Value

			local Center = Mine.Position
			if States["Misc/Horde/Around"].Value == "Target Player" and Game.HordeFocus then
				local Theirs = Game.HordeFocus.Character and Game.HordeFocus.Character:FindFirstChild("HumanoidRootPart")
				if Theirs then
					Center = Theirs.Position
				end
			end

			Center += Vector3.new(0, States["Misc/Horde/OrbitHeight"].Value, 0)
			local Radius = States["Misc/Horde/OrbitRadius"].Value
			local Total = #Near

			for Index, Entry in Near do
				local Root = Entry.Root

				if Root.Parent and not Busy[Root] then
					local Angle = Phase + (Index - 1) / Total * math.pi * 2
					local Position = Center + Vector3.new(math.cos(Angle) * Radius, 0, math.sin(Angle) * Radius)

					Root.CFrame = CFrame.lookAt(Position, Vector3.new(Center.X, Position.Y, Center.Z))
					Settle(Root)
					Busy[Root] = true
				end
			end
		end

		-- the ones being moved have to be loose, or the move is not sent to the server
		for Root in Busy do
			Thaw(Root)
		end

		if Freeze then
			for _, Entry in Everyone do
				local Root = Entry.Root

				if Root.Parent and not Busy[Root] and (Released[Root] or 0) <= Now then
					if not Frozen[Root] then
						Released[Root] = nil
						Frozen[Root] = { Anchored = Root.Anchored, Owned = Entry.Owned }
						Settle(Root)
					end

					Root.Anchored = true
				end
			end
		end
	end))

	Base.OnCleanup(function()
		Game.HordeSend = nil
		Game.HordeCheck = nil
		Game.HordeFocus = nil
		Held = nil
		ThawAll()
		table.clear(Near)
	end)
end
