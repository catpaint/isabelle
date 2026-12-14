local Base = require("@core/Base")
local Targeting = require("@core/Targeting")
local Motion = require("@core/Motion")

local States = Base.Flags
local Framework = require(game:GetService("ReplicatedFirst").Framework)

local Bins = { "Abstracts", "Classes", "Configs", "Entities", "Interface", "Libraries" }

local function NewBin(Bin)
	return setmetatable({}, {
		__index = function(self, Name)
			local Value = Framework.require(Bin, Name)
			rawset(self, Name, Value)
			return Value
		end,
	})
end

-- SpectateTarget: the player the Spectate list picked. SpectatePosition: where the map should be loaded while
-- spectating. RealView: the game camera's own values while the spectate view is drawn over it. All set by the spectate feature
local Game = { Framework = Framework, SpectateTarget = nil, SpectatePosition = nil, RealView = nil }

for _, Bin in Bins do
	Game[Bin] = NewBin(Bin)
end

Game.Checks = {
	["Visible Only"] = function(Player, Character, Part)
		return Targeting.IsVisible(Player, Character, Part)
	end,

	-- there are no teams in AR2, so this skips the people in your squad
	["Team Check"] = function(Player, Character)
		return not Game.Interface.PlayerList:IsSquadCharacter(Character)
	end,
}

-- How far the target will have moved after T seconds, for Ballistics.Solve: the one lead silent aim, the ragebot and
-- camera aim all use. Running is a straight line at the measured speed. Up and down is not: a jumping target is pulled
-- back by gravity and stops when it lands, and one standing on the ground is not moving up or down at all (stairs and
-- slopes only make the measured speed jitter), so extending the measured vertical speed in a straight line is what
-- overshoots people who run and jump. Own is your character's model, left out of the ground check. The result is scaled
-- by Prediction Strength.
function Game.GetLead(Target, Own)
	local Strength = (if States["Combat/Silent/Strength"] then States["Combat/Silent/Strength"].Value else 100) / 100
	local Velocity = Motion.GetVelocity(Target)
	local Root = Target:FindFirstChild("HumanoidRootPart")
	local Flat = Vector3.new(Velocity.X, 0, Velocity.Z)

	if not Root then
		return function(Time)
			return Velocity * Time * Strength
		end
	end

	local Params = RaycastParams.new()
	Params.FilterType = Enum.RaycastFilterType.Exclude
	Params.FilterDescendantsInstances = {
		Target,
		Own,
		workspace:FindFirstChild("Effects"),
		workspace:FindFirstChild("Characters"),
		workspace:FindFirstChild("Zombies"),
	}

	local Ground = workspace:Raycast(Root.Position, Vector3.new(0, -300, 0), Params)
	local Height = if Ground then Root.Position.Y - Ground.Position.Y else math.huge

	-- a standing root part is about 3 studs above the floor
	if Height < 4.5 and Velocity.Y < 20 then
		return function(Time)
			return Flat * Time * Strength
		end
	end

	local Pull = workspace.Gravity
	local Floor = if Ground then -(Height - 3) else -math.huge

	return function(Time)
		local Rise = Velocity.Y * Time - 0.5 * Pull * Time ^ 2
		return (Flat * Time + Vector3.new(0, math.max(Rise, Floor), 0)) * Strength
	end
end

-- Hit sounds: name = asset id. The names are listed in the menu in this order.
local HitSoundIds = {
	["Among-Us"] = 7227567562,
	["ar2 body"] = 2062015952,
	["ar2 head"] = 2062016772,
	["ar2 limb"] = 6659353525,
	["bag"] = 364942410,
	["bambi"] = 8437203821,
	["bamboo"] = 3769434519,
	["bameware"] = 7898991882,
	["bb hit"] = 4645745735,
	["bb kill"] = 2636743632,
	["bell"] = 6534947240,
	["bitchbot"] = 5709456554,
	["bitchbot body"] = 3744371342,
	["Blackout"] = 3748776946,
	["body"] = 3213738472,
	["bonk"] = 3765689841,
	["bop"] = 8829676038,
	["bruh"] = 4275842574,
	["Bubble"] = 85730811347567,
	["button"] = 12221967,
	["carrier kill"] = 7139067012,
	["Chomp"] = 81906463817396,
	["click"] = 8053704437,
	["clink"] = 711751971,
	["clutch kill"] = 7379106527,
	["cod"] = 160432334,
	["crit"] = 296102734,
	["CSGO Headshot"] = 18315629371,
	["Die"] = 98450680047632,
	["Ding"] = 2868331684,
	["double kill"] = 6818527307,
	["doublekill 1"] = 1950547222,
	["doublekill 2"] = 130819307,
	["elevator"] = 8322227967,
	["emptygun"] = 203691822,
	["Exp"] = 80611228518495,
	["explosion"] = 2101148,
	["fart"] = 131314452,
	["fart2"] = 6367774932,
	["fatality"] = 7347423703,
	["fatality mkx"] = 6721975770,
	["fatality original"] = 158012252,
	["fortniteguns"] = 3008769599,
	["Gamesense"] = 4817809188,
	["Gnome"] = 115441166024380,
	["grenade hit"] = 5684745272,
	["HEADSHOT"] = 18362692980,
	["headshot"] = 8418469749,
	["Hitmarker"] = 705502934,
	["hitmarker 2"] = 8543972310,
	["hl crowbar"] = 546410481,
	["hl door"] = 4996094887,
	["hl elevator"] = 237877850,
	["hl med kit"] = 4720445506,
	["hl revolver"] = 1678424590,
	["Mega kill!"] = 92723765069002,
	["Minecraft"] = 6361963422,
	["MW2019 Killsound"] = 7644722553,
	["Neverlose"] = 8726881116,
	["nn dog"] = 5902468562,
	["OOF"] = 79348298352567,
	["Osu!"] = 7151989073,
	["Plush toy"] = 136601315351295,
	["Quake"] = 1455817260,
	["Rust"] = 1255040462,
	["Sans"] = 132322331764933,
	["Snap"] = 93172144688075,
	["TF2"] = 8255306220,
	["Windows XP"] = 9066167010,
}

local HitSoundNames = {}
for Name in HitSoundIds do
	table.insert(HitSoundNames, Name)
end
table.sort(HitSoundNames, function(A, B)
	return A:lower() < B:lower()
end)

Game.HitSounds = { Ids = HitSoundIds, Names = HitSoundNames }

-- extra (non-player) targets, switched on with the "Include Zombies" chip
local function GetZombies()
	local Folder = workspace:FindFirstChild("Zombies")
	return Folder and Folder:GetChildren() or {}
end

-- the body parts each "Hit Part" option can aim at (R15 rig, zombies included)
local Body = {
	"Head", "UpperTorso", "LowerTorso",
	"LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
}

local HitParts = {
	Head = { Parts = { "Head", "HumanoidRootPart" } },
	Torso = { Parts = { "UpperTorso", "HumanoidRootPart" } },
	Closest = { Parts = Body, ClosestPart = true },
}

-- The target silent aim would pick right now and the part of it to aim at, shared by the hook and the target line.
-- Looking is a pass over every player with the selection checks (a ray each, for Visible Only), so the answer is kept
-- for a few frames for the things that ask every frame. A shot asks with Fresh and always gets a new one.
local Kept, KeptAt = nil, -math.huge
local KeepFor = 0.04

function Game.GetTarget(Fresh)
	local Now = os.clock()
	if not Fresh and Kept and Now - KeptAt < KeepFor then
		return Kept[1], Kept[2]
	end

	local Field = States["Combat/Silent/FOV/Enabled"].Value and States["Combat/Silent/FOV/Radius"].Value or nil
	local Enabled = States["Combat/Selection/Checks"].Value
	local Filters = Targeting.BuildFilters(Game.Checks, Enabled)
	local Extra = Enabled["Include Zombies"] and GetZombies() or nil

	-- Priority picks how the winner is chosen: Near Crosshair = closest to the mouse, Nearest = closest to you,
	-- Hit Chance (and anything unknown) = a mix of both
	local Priority = States["Combat/Selection/Target"].Value
	local Mode = if Priority == "Near Crosshair" then "Mouse" elseif Priority == "Nearest" then "Player" else "Both"

	local HitPart = HitParts[States["Combat/Silent/Part"].Value] or HitParts.Head

	local Target, Part = Targeting.GetClosest({
		Radius = States["Combat/Selection/Distance"].Value,
		Filters = Filters,
		FOV = Field,
		Extra = Extra,
		Mode = Mode,
		Parts = HitPart.Parts,
		ClosestPart = HitPart.ClosestPart,
	})

	Kept, KeptAt = { Target, Part }, Now
	return Target, Part
end

return (Game :: any) :: Game
