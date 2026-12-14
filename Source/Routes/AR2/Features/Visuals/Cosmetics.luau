local RunService = game:GetService("RunService")
local Base = require("@core/Base")
local Game = require("@routes/AR2/Game")
local States = Base.Flags

local StepName = "Citadelle Cosmetics"
local ListEvery = 0.5 -- seconds between looks at what the clothes, hair and weapon are made of

-- the limbs, as the game names them (Libraries/Wardrobe.lua). The character object has no list of them: the animator
-- keeps one, but the model itself is all that is needed.
local LimbNames = {
	"Head", "LowerTorso", "UpperTorso", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm",
	"LeftHand", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
}

local Black = Color3.fromRGB(20, 20, 20)
local White = Color3.fromRGB(250, 250, 250)

-- All of this is drawn on this client only.
-- The character (Classes/Characters.lua) is a model of R15 limbs, found by name in Character.Instance, with the hair in
-- a "Hair" folder, the clothes and gear in "Equipment" and the weapon in hand in "Equipped" (Abstracts/Animators/
-- Character.lua). The game recolors the skin with a plain Color on the limbs (Libraries/Wardrobe.lua SetSkinColor), so
-- the same is done here, and the game's own writes to a limb's Transparency (hiding a limb under a 3D clothing item)
-- are kept: anything it hides stays hidden.
-- The costume is parts welded to the limbs, drawn over a body that is hidden. Its parts cannot collide, be hit by a ray
-- or be touched, and carry no mass, so nothing about how you move or what is hit changes. They live in the camera,
-- not in the character, so nothing in the character's own model is added to. First person fades them the way the game
-- fades the limb each is welded to.
return function(self)
	-- Part -> what it was before this touched it, for each thing being changed
	local Groups = {
		Body = setmetatable({}, { __mode = "k" }),
		Gun = setmetatable({}, { __mode = "k" }),
		Hidden = setmetatable({}, { __mode = "k" }),
	}

	local function Entered(Group, Part)
		local Entry = Group[Part]

		if not Entry then
			Entry = { Transparency = Part.Transparency }

			if Part:IsA("BasePart") then
				Entry.Color, Entry.Material = Part.Color, Part.Material
			end

			Group[Part] = Entry
		elseif Entry.Wrote == nil or Part.Transparency ~= Entry.Wrote then
			-- not what was written last: the game changed it (hiding a limb, a magazine). That is the value to give back
			Entry.Transparency = Part.Transparency
		end

		return Entry
	end

	local function Restore(Group)
		for Part, Entry in Group do
			if Part.Parent then
				pcall(function()
					Part.Transparency = Entry.Transparency

					if Entry.Color then
						Part.Color, Part.Material = Entry.Color, Entry.Material
					end

					if Entry.TextureID then
						Part.TextureID = Entry.TextureID
					end

					if Entry.Removed then
						for _, Appearance in Entry.Removed do
							Appearance.Parent = Part
						end
					end
				end)
			end
		end

		table.clear(Group)
	end

	local function Paint(Group, Part, Color, Material, Transparency, Plain)
		local Entry = Entered(Group, Part)

		-- hidden by the game, and so left hidden
		if Entry.Transparency >= 0.99 then
			Entry.Wrote = nil
			return
		end

		if Part.Color ~= Color then
			Part.Color = Color
		end

		if Part.Material ~= Material then
			Part.Material = Material
		end

		local Wanted = math.max(Entry.Transparency, Transparency)
		if Part.Transparency ~= Wanted then
			Part.Transparency = Wanted
		end
		Entry.Wrote = Wanted

		-- textures come back when Plain is turned off while the paint stays on
		if not Plain and Entry.Plain then
			Entry.Plain = nil
			pcall(function()
				if Entry.TextureID then
					Part.TextureID = Entry.TextureID
				end

				for _, Appearance in Entry.Removed or {} do
					Appearance.Parent = Part
				end
			end)
			Entry.TextureID, Entry.Removed = nil, nil
		end

		if Plain and not Entry.Plain and Part:IsA("MeshPart") then
			Entry.Plain, Entry.Removed = true, {}

			if Part.TextureID ~= "" then
				Entry.TextureID = Part.TextureID
				pcall(function()
					Part.TextureID = ""
				end)
			end

			for _, Child in Part:GetChildren() do
				if Child:IsA("SurfaceAppearance") then
					table.insert(Entry.Removed, Child)
					Child.Parent = nil
				end
			end
		end
	end

	local function Hide(Part)
		local Entry = Entered(Groups.Hidden, Part)

		if Part.Transparency < 1 then
			Part.Transparency = 1
		end
		Entry.Wrote = 1
	end

	-- the parts and decals under a folder of the character, looked for twice a second
	local Lists = {}

	-- A list is also made again the moment something is added under its folder, so a gun that was just taken out is
	-- painted on the frame it appears, not up to ListEvery seconds later.
	local function Listed(Name, Folder, Now)
		local List = Lists[Name]

		if not List or List.Folder ~= Folder or List.Dirty or Now - List.At > ListEvery then
			if List and List.Connection then
				List.Connection:Disconnect()
			end

			List = { Folder = Folder, At = Now, Items = {}, Dirty = false }
			Lists[Name] = List

			if Folder then
				for _, Item in Folder:GetDescendants() do
					if Item:IsA("BasePart") or Item:IsA("Decal") or Item:IsA("Texture") then
						table.insert(List.Items, Item)
					end
				end

				List.Connection = Folder.DescendantAdded:Connect(function()
					List.Dirty = true
				end)
			end
		end

		return List.Items
	end

	--// Costume
	local Costume = nil -- { For, Folder, Parts = { { Part, Mirror } } }
	local Failed, FailedSign = nil, nil -- the model and settings a costume could not be built for, so it is not tried again every frame

	local function DestroyCostume()
		if Costume then
			Costume.Folder:Destroy()
			Costume = nil
		end
	end

	local Yellow = Color3.fromRGB(252, 214, 56)
	local DarkYellow = Color3.fromRGB(214, 176, 36)
	local Brown = Color3.fromRGB(139, 90, 43)

	local function BuildSponge(Model, Body)
		local Needed = {
			"UpperTorso", "LowerTorso", "Head",
			"LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
			"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
		}

		for _, Name in Needed do
			if not Body[Name] then
				return nil, "the character has no " .. Name
			end
		end

		local Torso, Lower, Head = Body.UpperTorso, Body.LowerTorso, Body.Head
		local Folder = Instance.new("Folder")
		Folder.Name = "Citadelle Costume"
		local Made = { For = Model, Folder = Folder, Parts = {} }

		-- one part welded to a limb, placed by Offset in the limb's own space. Mirror is the limb whose first person fade it follows.
		local function Add(Host, Offset, Size, Color, Shape, Material, Mirror)
			local Part = Instance.new("Part")
			Part.Size = Size
			Part.Color = Color
			Part.Shape = Shape or Enum.PartType.Block
			Part.Material = Material or Enum.Material.SmoothPlastic
			Part.Anchored, Part.CanCollide, Part.CanQuery, Part.CanTouch = false, false, false, false
			Part.Massless, Part.CastShadow = true, false
			Part.CFrame = Host.CFrame * Offset
			Part.Parent = Folder

			local Weld = Instance.new("WeldConstraint")
			Weld.Part0, Weld.Part1 = Host, Part
			Weld.Parent = Part

			table.insert(Made.Parts, { Part = Part, Mirror = Mirror or Host })
			return Part
		end

		-- the body, measured in the torso's space: from the bottom of the lower torso to the top of the head
		local function Local(Point)
			return Torso.CFrame:PointToObjectSpace(Point)
		end

		local Bottom = Local(Lower.Position - Lower.CFrame.UpVector * (Lower.Size.Y / 2))
		local Top = Local(Head.Position + Head.CFrame.UpVector * (Head.Size.Y / 2))
		local Width = math.max(Torso.Size.X * 1.7, 2.6)
		local Depth = math.max(Torso.Size.Z * 1.8, 1.4)
		local Height = math.max(Top.Y - Bottom.Y + 0.2, Width * 1.05)
		local Floor = Bottom.Y
		local MiddleX, MiddleZ = (Bottom.X + Top.X) / 2, (Bottom.Z + Top.Z) / 2
		local Front = MiddleZ - Depth / 2

		local function At(Fraction)
			return Floor + Height * Fraction
		end

		-- body, pants, belt, shirt and tie
		Add(Torso, CFrame.new(MiddleX, At(0.5), MiddleZ), Vector3.new(Width, Height, Depth), Yellow, nil, nil, Head)
		Add(Torso, CFrame.new(MiddleX, At(0.13), MiddleZ), Vector3.new(Width * 1.03, Height * 0.26, Depth * 1.04), Brown, nil, nil, Head)
		Add(Torso, CFrame.new(MiddleX, At(0.275), MiddleZ), Vector3.new(Width * 1.04, Height * 0.03, Depth * 1.05), Black, nil, nil, Head)
		Add(Torso, CFrame.new(MiddleX, At(0.345), MiddleZ), Vector3.new(Width * 1.03, Height * 0.11, Depth * 1.04), White, nil, nil, Head)
		Add(Torso, CFrame.new(MiddleX, At(0.34), Front - 0.02), Vector3.new(Width * 0.08, Height * 0.1, 0.06), Color3.fromRGB(200, 30, 30), nil, nil, Head)

		-- the face
		local EyeY, EyeX, EyeSize = At(0.7), Width * 0.17, Width * 0.3

		for _, Side in { -1, 1 } do
			local X = MiddleX + Side * EyeX
			Add(Torso, CFrame.new(X, EyeY, Front + 0.02), Vector3.one * EyeSize, White, Enum.PartType.Ball, nil, Head)
			Add(Torso, CFrame.new(X, EyeY - EyeSize * 0.02, Front - EyeSize * 0.36), Vector3.one * (EyeSize * 0.48), Color3.fromRGB(70, 150, 230), Enum.PartType.Ball, nil, Head)
			Add(Torso, CFrame.new(X, EyeY - EyeSize * 0.02, Front - EyeSize * 0.52), Vector3.one * (EyeSize * 0.24), Black, Enum.PartType.Ball, nil, Head)

			-- three lashes over each eye
			for Lash = -1, 1 do
				Add(Torso, CFrame.new(X + Lash * EyeSize * 0.22, EyeY + EyeSize * 0.56, Front + 0.02) * CFrame.Angles(0, 0, -Lash * 0.4),
					Vector3.new(EyeSize * 0.035, EyeSize * 0.2, EyeSize * 0.035), Black, nil, nil, Head)
			end
		end

		-- nose, mouth and teeth
		Add(Torso, CFrame.new(MiddleX, At(0.55), Front - Width * 0.06) * CFrame.Angles(0, math.pi / 2, 0),
			Vector3.new(Width * 0.16, Width * 0.09, Width * 0.09), Yellow, Enum.PartType.Cylinder, nil, Head)

		for Step = -3, 3 do
			local T = Step / 3
			Add(Torso, CFrame.new(MiddleX + T * Width * 0.23, At(0.4) + T * T * Height * 0.05, Front - 0.005),
				Vector3.new(Width * 0.075, Width * 0.03, 0.02), Black, nil, nil, Head)
		end

		for _, Side in { -1, 1 } do
			Add(Torso, CFrame.new(MiddleX + Side * Width * 0.035, At(0.4) - Height * 0.03, Front - 0.012),
				Vector3.new(Width * 0.06, Width * 0.08, 0.02), White, nil, nil, Head)
		end

		-- the holes
		for _, Hole in { { -0.36, 0.62, 0.11 }, { 0.37, 0.58, 0.14 }, { -0.3, 0.86, 0.09 }, { 0.32, 0.88, 0.1 } } do
			Add(Torso, CFrame.new(MiddleX + Hole[1] * Width, At(Hole[2]), Front - 0.005) * CFrame.Angles(0, math.pi / 2, 0),
				Vector3.new(0.02, Width * Hole[3], Width * Hole[3]), DarkYellow, Enum.PartType.Cylinder, nil, Head)
		end

		-- thin limbs: each segment of an arm or a leg gets a thin tube the length of the limb under it
		local Reach = Width / 2 + 0.1

		for _, Side in { "Left", "Right" } do
			-- the arms come out of the sides of the body, which is wider than the torso they sit on
			local ArmX = Local(Body[Side .. "UpperArm"].Position).X
			local Shift = math.sign(ArmX) * Reach - ArmX

			for _, Name in { "UpperArm", "LowerArm" } do
				local Host = Body[Side .. Name]
				Add(Host, CFrame.new(Shift, 0, 0) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(Host.Size.Y, 0.34, 0.34), Yellow, Enum.PartType.Cylinder)
			end

			local Hand = Body[Side .. "Hand"]
			Add(Hand, CFrame.new(Shift, 0, 0), Vector3.one * math.max(Hand.Size.Y * 1.4, 0.6), Yellow, Enum.PartType.Ball)

			-- legs: yellow above, a white sock with a red ring below, a black shoe
			local Upper, LowerLeg, Foot = Body[Side .. "UpperLeg"], Body[Side .. "LowerLeg"], Body[Side .. "Foot"]
			Add(Upper, CFrame.Angles(0, 0, math.pi / 2), Vector3.new(Upper.Size.Y, 0.34, 0.34), Yellow, Enum.PartType.Cylinder)
			Add(LowerLeg, CFrame.new(0, LowerLeg.Size.Y * 0.2, 0) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(LowerLeg.Size.Y * 0.6, 0.34, 0.34), Yellow, Enum.PartType.Cylinder)
			Add(LowerLeg, CFrame.new(0, -LowerLeg.Size.Y * 0.2, 0) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(LowerLeg.Size.Y * 0.4, 0.42, 0.42), White, Enum.PartType.Cylinder)
			Add(LowerLeg, CFrame.new(0, -LowerLeg.Size.Y * 0.02, 0) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.12, 0.46, 0.46), Color3.fromRGB(200, 30, 30), Enum.PartType.Cylinder)
			Add(Foot, CFrame.new(0, 0, -Foot.Size.Z * 0.1), Vector3.new(Foot.Size.X * 1.1, math.max(Foot.Size.Y, 0.35), Foot.Size.Z * 1.25), Black)
		end

		return Made
	end

	--// A real model
	-- Models other people uploaded to Roblox, loaded by the client the way it loads any asset (GetObjects). Only the
	-- visible parts and what draws them (their meshes, textures, decals) are kept: every script, constraint and joint in
	-- what comes back is thrown away, and nothing of it is ever parented anywhere until it is a copy made here.
	-- An asset can be gone, private or moderated, and a model of someone else's can face any way or be any size, so it
	-- is fitted to your height, and Mesh Turn, Mesh Size and Mesh Height are for what that gets wrong.
	-- The parts are not welded to one place. A model that is a character (a head, a body, arms and legs as separate
	-- parts, as blocky ones are) has to move when you do, and a mesh has no bones to follow your own: so each part follows
	-- the limb of yours it is closest to, in the pose it is standing in. A model standing with its arms out keeps them
	-- out. One single mesh is one part and so follows one limb, and does not bend.
	local MeshSets = {
		["SpongeBob (Mesh)"] = { 5730254764, 5328492698, 5343759993, 5340360701, 5443512160, 5340830293 },
		["Steve (Mesh)"] = { 10596556692, 8319814169, 9239547733, 10067071564, 4535615895, 12446233174, 108686216085032, 17134910307 },
		["Custom Mesh"] = {},
	}
	-- models whose head faces the wrong way and that have no face decal to tell it by: the turn, in degrees, that fixes it
	local HeadTurns = { [10596556692] = 180 }
	local Picks = {} -- costume -> the place in its list that is being used
	local Templates = {} -- asset id -> { Model, Frame, Size, Count }, or false when it would not load
	local Loading = {}
	local MaxParts = 400

	local function Fetch(Id)
		if Loading[Id] then
			return
		end

		Loading[Id] = true

		task.spawn(function()
			local Ok, Objects = pcall(function()
				return game:GetObjects("rbxassetid://" .. Id)
			end)

			if not Ok or type(Objects) ~= "table" then
				Ok, Objects = pcall(function()
					return { game:GetService("InsertService"):LoadAsset(Id) }
				end)
			end

			local Template = Instance.new("Model")
			local Count = 0

			if Ok and type(Objects) == "table" then
				for _, Object in Objects do
					for _, Item in Object:GetDescendants() do
						if Item:IsA("LuaSourceContainer") then
							Item:Destroy()
						end
					end

					local Items = Object:GetDescendants()
					table.insert(Items, Object)

					for _, Item in Items do
						-- what is seen: not a root part or anything made invisible, and not too many of them
						if Item:IsA("BasePart") and Item.Name ~= "HumanoidRootPart" and Item.Transparency < 0.99 and Count < MaxParts then
							local Clone = Item:Clone()
							Clone:ClearAllChildren()

							for _, Child in Item:GetChildren() do
								if Child:IsA("SpecialMesh") or Child:IsA("SurfaceAppearance") or Child:IsA("Texture") or Child:IsA("Decal") then
									Child:Clone().Parent = Clone
								end
							end

							Clone.Parent = Template
							Count += 1
						end
					end

					pcall(function() Object:Destroy() end)
				end
			end

			if Count == 0 then
				Templates[Id] = false
				warn(`[Citadelle] costume: asset {Id} gave no parts`)
				Template:Destroy()
			else
				local Frame, Size = Template:GetBoundingBox()

				-- which way the head looks: the way its face decal points, found in the frame it will be placed in. Only the
				-- head is turned to face the same way as the body (the body is left as the model has it). One that has no
				-- face decal (a face painted into a texture) cannot be told: Mesh Turn is for that.
				local Facing = nil
				local FacePart = nil
				local Best = 0

				for _, Part in Template:GetChildren() do
					for _, Child in Part:GetChildren() do
						if Child:IsA("Decal") then
							local Name = string.lower(Child.Name)
							local Weight = if Name == "face" then 3 elseif string.lower(Part.Name) == "head" and Child.Face == Enum.NormalId.Front then 2 else 0

							if Weight > Best then
								local Direction = Frame:VectorToObjectSpace(Part.CFrame:VectorToWorldSpace(Vector3.FromNormalId(Child.Face)))
								Direction = Vector3.new(Direction.X, 0, Direction.Z)

								if Direction.Magnitude > 0.5 then
									Best, Facing, FacePart = Weight, Direction.Unit, Part
								end
							end
						end
					end
				end

				-- with no face decal the head is the highest part, and Head Turn (and the turn known for this asset) is all there is
				if not FacePart then
					local Highest = -math.huge

					for _, Part in Template:GetChildren() do
						local Y = Frame:ToObjectSpace(Part.CFrame).Position.Y

						if Part:IsA("BasePart") and Y > Highest then
							Highest, FacePart = Y, Part
						end
					end
				end

				if FacePart then
					FacePart:SetAttribute("CitadelleFace", true)
				end

				Templates[Id] = { Model = Template, Frame = Frame, Size = Size, Count = Count, Id = Id, Facing = Facing }
			end
		end)
	end

	-- the limbs of yours that follow a part: arms and legs follow themselves in first person, the rest follows the head
	local Following = {
		LeftUpperArm = true, LeftLowerArm = true, LeftHand = true, RightUpperArm = true, RightLowerArm = true, RightHand = true,
		LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true, RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
	}

	local function Chosen(Name)
		local Typed = tonumber(States["Cosmetics/Mesh/Id"].Value)

		if Typed then
			return { Typed }, nil
		end

		local List = MeshSets[Name]
		return List, if List and #List > 0 then Picks[Name] or 1 else nil
	end

	local function MeshBuilder(Name)
		return function(Model, Body)
			local List, Start = Chosen(Name)

			if not List or #List == 0 then
				return nil, "type the id of a model in Mesh Asset"
			end

			-- the one being used, or the next that loads
			local Template, Pending, Tried = nil, false, 0

			for Offset = 0, #List - 1 do
				local Place = ((Start or 1) - 1 + Offset) % #List + 1
				local Id = List[Place]
				local Entry = Templates[Id]

				if Entry == nil then
					Fetch(Id)
					Pending = true
					break
				elseif Entry then
					Template = Entry
					if Start then
						Picks[Name] = Place
					end
					break
				end

				Tried += 1
			end

			if not Template then
				if Pending then
					return nil, "loading", true
				end

				return nil, `none of the {Tried} asset(s) would load. Type the id of another in Mesh Asset.`
			end

			for _, Limb in { "UpperTorso", "LowerTorso", "Head", "LeftFoot", "RightFoot" } do
				if not Body[Limb] then
					return nil, "the character has no " .. Limb
				end
			end

			local Torso, Lower, Head = Body.UpperTorso, Body.LowerTorso, Body.Head
			local Folder = Instance.new("Folder")
			Folder.Name = "Citadelle Costume"
			local Made = { For = Model, Folder = Folder, Parts = {}, Info = `{Name}: asset {Template.Id}, {Template.Count} part(s), {if Template.Facing then "face found" else "no face decal, use Head Turn if the head looks the wrong way"}` }

			local function Local(Point)
				return Torso.CFrame:PointToObjectSpace(Point)
			end

			-- fitted from the soles to the top of the head
			local Soles = math.huge
			for _, Foot in { Body.LeftFoot, Body.RightFoot } do
				Soles = math.min(Soles, Local(Foot.Position - Foot.CFrame.UpVector * (Foot.Size.Y / 2)).Y)
			end

			local Top = Local(Head.Position + Head.CFrame.UpVector * (Head.Size.Y / 2)).Y
			local Fit = (Top - Soles) * States["Cosmetics/Mesh/Size"].Value / math.max(Template.Size.Y, 0.01)
			local Centre = CFrame.new(Local(Lower.Position).X, (Top + Soles) / 2 + States["Cosmetics/Mesh/Height"].Value, Local(Lower.Position).Z)
				* CFrame.Angles(0, math.rad(States["Cosmetics/Mesh/Turn"].Value), 0)

			local Copy = Template.Model:Clone()

			-- the head turned about itself so the face looks forward (-Z). The parts inside it (a hat layer) turn with it.
			local Turn, Pivot, Pivoted, PivotHalf = CFrame.identity, nil, nil, nil
			if Template.Facing then
				Turn = CFrame.lookAt(Vector3.zero, Template.Facing):Inverse().Rotation
			end

			Turn *= CFrame.Angles(0, math.rad(States["Cosmetics/Mesh/Head"].Value + (if Template.Facing then 0 else HeadTurns[Template.Id] or 0)), 0)

			for _, Part in Copy:GetChildren() do
				if Part:IsA("BasePart") and Part:GetAttribute("CitadelleFace") then
					Pivoted, Pivot, PivotHalf = Part, Template.Frame:ToObjectSpace(Part.CFrame), Part.Size / 2 * 1.2
				end
			end

			local function InHead(Part)
				if not Pivoted then
					return false
				end

				if Part == Pivoted then
					return true
				end

				local At = Pivot:PointToObjectSpace(Template.Frame:ToObjectSpace(Part.CFrame).Position)
				return math.abs(At.X) <= PivotHalf.X and math.abs(At.Y) <= PivotHalf.Y and math.abs(At.Z) <= PivotHalf.Z
			end

			local Hosts = {}
			for Limb, Part in Body do
				table.insert(Hosts, { Name = Limb, Part = Part, Half = Part.Size / 2 })
			end

			for _, Part in Copy:GetChildren() do
				if Part:IsA("BasePart") then
					local Relative = Template.Frame:ToObjectSpace(Part.CFrame)

					Part.Anchored, Part.CanCollide, Part.CanQuery, Part.CanTouch = false, false, false, false
					Part.Massless, Part.CastShadow = true, false

					if InHead(Part) then
						local Spun = Turn * (Relative.Position - Pivot.Position)
						Relative = CFrame.new(Pivot.Position + Spun) * (Turn * Relative.Rotation)
					end

					Part.Size = Part.Size * Fit
					Part.CFrame = Torso.CFrame * Centre * (CFrame.new(Relative.Position * Fit) * Relative.Rotation)

					-- a mesh drawn by a SpecialMesh is sized by its own scale, not by the part's
					for _, Child in Part:GetChildren() do
						if Child:IsA("SpecialMesh") and Child.MeshType == Enum.MeshType.FileMesh then
							Child.Scale *= Fit
							Child.Offset *= Fit
						end
					end

					-- the limb of yours closest to it: inside a limb is nearest, or else the shortest way to its box
					local Host, Best = Torso, math.huge
					local HostName = "UpperTorso"

					for _, Candidate in Hosts do
						local At = Candidate.Part.CFrame:PointToObjectSpace(Part.Position)
						local Out = Vector3.new(math.max(math.abs(At.X) - Candidate.Half.X, 0), math.max(math.abs(At.Y) - Candidate.Half.Y, 0), math.max(math.abs(At.Z) - Candidate.Half.Z, 0))
						local Distance = Out.Magnitude * 1000 + At.Magnitude

						if Distance < Best then
							Host, Best, HostName = Candidate.Part, Distance, Candidate.Name
						end
					end

					Part.Parent = Folder

					local Weld = Instance.new("WeldConstraint")
					Weld.Part0, Weld.Part1 = Host, Part
					Weld.Parent = Part

					table.insert(Made.Parts, { Part = Part, Mirror = if Following[HostName] then Host else Head })
				end
			end

			Copy:Destroy()
			return Made
		end
	end

	local Builders = {
		SpongeBob = BuildSponge,
		["SpongeBob (Mesh)"] = MeshBuilder("SpongeBob (Mesh)"),
		["Steve (Mesh)"] = MeshBuilder("Steve (Mesh)"),
		["Custom Mesh"] = MeshBuilder("Custom Mesh"),
	}

	-- what a costume is built from, so that it is built again when the menu changes it
	local function Signature(Wanted)
		if not MeshSets[Wanted] then
			return Wanted
		end

		return string.format(
			"%s|%s|%s|%.2f|%.0f|%.2f|%.0f", Wanted, tostring(States["Cosmetics/Mesh/Id"].Value), tostring(Picks[Wanted]),
			States["Cosmetics/Mesh/Size"].Value, States["Cosmetics/Mesh/Turn"].Value, States["Cosmetics/Mesh/Height"].Value,
			States["Cosmetics/Mesh/Head"].Value
		)
	end

	-- the Next Mesh button: the next model in this costume's list
	Game.CosmeticsNext = function()
		local Name = States["Cosmetics/Costume"].Value
		local List = MeshSets[Name]

		if not List or #List == 0 then
			Base.Notify("This costume has no list. Type an id in Mesh Asset.", "info")
			return
		end

		Picks[Name] = (Picks[Name] or 1) % #List + 1
		Failed = nil
	end

	-- everything the costume replaces is hidden (limbs, face, hair, clothes, gear), and what is put back is put back
	local function HideReal(Model, Limbs, Now)
		for Name, Part in Limbs do
			if Part:IsA("BasePart") then
				Hide(Part)

				local Face = Name == "Head" and Part:FindFirstChild("Face")
				if Face then
					Hide(Face)
				end
			end
		end

		for _, Item in Listed("Hair", Model:FindFirstChild("Hair"), Now) do
			Hide(Item)
		end

		for _, Item in Listed("Equipment", Model:FindFirstChild("Equipment"), Now) do
			Hide(Item)
		end
	end

	local Limbs, Found, FoundAt, Missing = {}, nil, 0, false
	local Told = false -- the notice that a mesh is loading, said once

	--// Every frame, after the game has written the character for it
	local function Step()
		local Current = Game.Classes.Players.get()
		local Character = Current and Current.Character
		local Model = Character and not Character.Destroyed and Character.Instance
		local Now = os.clock()

		if not Model or not Model.Parent then
			DestroyCostume()
			return
		end

		-- the limbs of this model, found again when the model changes or one is still missing
		if Found ~= Model or (Now - FoundAt > 1 and Missing) then
			Found, FoundAt, Missing = Model, Now, false
			table.clear(Limbs)

			for _, Name in LimbNames do
				local Limb = Model:FindFirstChild(Name)

				if Limb then
					Limbs[Name] = Limb
				else
					Missing = true
				end
			end
		end

		--// Costume
		local Wanted = States["Cosmetics/Costume"].Value
		local Builder = Builders[Wanted]

		local Signed = Signature(Wanted)

		if Builder and not (Failed == Model and FailedSign == Signed) then
			if Costume and (Costume.For ~= Model or Costume.Sign ~= Signed) then
				DestroyCostume()
			end

			if not Costume then
				local Ok, Made, Reason, Pending = pcall(Builder, Model, Limbs)

				if Ok and Made then
					Made.Folder.Parent = workspace.CurrentCamera
					Made.Sign = Signed
					Costume = Made
					Told = false

					if Made.Info then
						Base.Notify(Made.Info, "info")
					end
				elseif Ok and Pending then
					-- the mesh is still on its way
					if not Told then
						Told = true
						Base.Notify("Loading the SpongeBob mesh...", "info")
					end
				else
					Failed, FailedSign = Model, Signed
					warn("[Citadelle] costume:", if Ok then Reason else Made)
					Base.Notify("The costume could not be built: " .. tostring(if Ok then Reason else Made), "info")
				end
			end
		else
			if not Builder then
				Failed = nil
			end
			DestroyCostume()
		end

		if Costume then
			-- what the body paint changed is put back first, so it is not taken for how the limbs were
			if next(Groups.Body) then
				Restore(Groups.Body)
			end

			if Costume.Folder.Parent ~= workspace.CurrentCamera then
				Costume.Folder.Parent = workspace.CurrentCamera
			end

			HideReal(Model, Limbs, Now)

			-- fades like the limb it is welded to: first person hides the head and the body, not the arms. The body is
			-- also hidden whenever the camera is inside it, so it can never close the view in.
			local Head = Limbs.Head
			local Inside = (workspace.CurrentCamera.CFrame.Position - Head.Position).Magnitude < 3

			for _, Entry in Costume.Parts do
				local Fade = if Inside and Entry.Mirror == Head then 1 else Entry.Mirror.LocalTransparencyModifier

				if Entry.Part.LocalTransparencyModifier ~= Fade then
					Entry.Part.LocalTransparencyModifier = Fade
				end
			end
		elseif next(Groups.Hidden) then
			Restore(Groups.Hidden)
		end

		--// Body
		local Body = States["Cosmetics/Body/Enabled"]

		if Body.Value and not Costume then
			local Color = Body.Color.Value

			if States["Cosmetics/Body/Rainbow"].Value then
				Color = Color3.fromHSV((Now * 0.25) % 1, 0.8, 1)
			end

			local Material = Enum.Material[States["Cosmetics/Body/Material"].Value] or Enum.Material.SmoothPlastic
			local Transparency = States["Cosmetics/Body/Transparency"].Value

			for _, Part in Limbs do
				if Part:IsA("BasePart") then
					Paint(Groups.Body, Part, Color, Material, Transparency, false)
				end
			end

			if States["Cosmetics/Body/Clothes"].Value then
				for _, Folder in { "Hair", "Equipment" } do
					for _, Item in Listed(Folder, Model:FindFirstChild(Folder), Now) do
						if Item:IsA("BasePart") then
							Paint(Groups.Body, Item, Color, Material, Transparency, false)
						end
					end
				end
			end
		elseif next(Groups.Body) then
			Restore(Groups.Body)
		end

		--// Weapon
		local Gun = States["Cosmetics/Gun/Enabled"]

		if Gun.Value then
			local Color = Gun.Color.Value

			if States["Cosmetics/Gun/Rainbow"].Value then
				Color = Color3.fromHSV((Now * 0.25 + 0.5) % 1, 0.8, 1)
			end

			local Material = Enum.Material[States["Cosmetics/Gun/Material"].Value] or Enum.Material.Neon
			local Transparency = States["Cosmetics/Gun/Transparency"].Value
			local Plain = States["Cosmetics/Gun/Plain"].Value

			for _, Item in Listed("Equipped", Model:FindFirstChild("Equipped"), Now) do
				if Item:IsA("BasePart") then
					Paint(Groups.Gun, Item, Color, Material, Transparency, Plain)
				end
			end
		elseif next(Groups.Gun) then
			Restore(Groups.Gun)
		end
	end

	-- after the game's last write of the frame, so what it wrote is what is changed
	-- an error is told once, with where it happened, not left to repeat every frame
	local ToldError = nil

	RunService:BindToRenderStep(StepName, Enum.RenderPriority.Last.Value + 2, function()
		local Ok, Error = xpcall(Step, debug.traceback)

		if not Ok and Error ~= ToldError then
			ToldError = Error
			warn("[Citadelle] cosmetics:", Error)
		end
	end)

	Base.OnCleanup(function()
		Game.CosmeticsNext = nil
		pcall(RunService.UnbindFromRenderStep, RunService, StepName)

		for _, List in Lists do
			if List.Connection then
				List.Connection:Disconnect()
			end
		end
		DestroyCostume()

		for _, Group in Groups do
			Restore(Group)
		end
	end)
end
