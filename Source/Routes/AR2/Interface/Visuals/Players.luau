local Base = require("@core/Base")

-- Read by Features/Visuals/Players.luau. The Style section is also used by the zombie, loot and vehicle ESP (Core/Esp).
-- No armor bar: the client is never sent other players' armor.
return function(self)
	local Tab = Base.Window:Tab({
		Name = "Players",
		Icon = "user",
	})

	--@ esp
	do
		local Section = Tab:Section({ Name = "Player ESP", Icon = "user", Side = 1 })

		local Enabled = Section:Toggle({
			Name = "Enabled",
			Default = false,
			KeybindName = "Player ESP",
			Description = "Draws information over other players.",
			Flag = "Visuals/Players/Enabled",
		})

		local Boxes = Section:Toggle({
			Name = "Boxes",
			Default = false,
			Color = Color3.fromRGB(255, 255, 255),
			Tooltip = "A box fitted to the body from every angle.",
			Flag = "Visuals/Players/Boxes",
			DependsOn = Enabled,
		})
		Boxes:Settings():Segmented({
			Name = "Box Style",
			Options = { "Full", "Corners" },
			Default = "Full",
			Tooltip = "The whole box or its corners.",
			Flag = "Visuals/Players/BoxStyle",
		})
		Boxes:Settings():Toggle({ Name = "Fill", Default = true, Tooltip = "A see-through wash of the box color inside it.", Flag = "Visuals/Players/BoxFill" })

		local Names = Section:Toggle({
			Name = "Names",
			Default = false,
			Color = Color3.fromRGB(255, 255, 255),
			Tooltip = "The player's name above the box.",
			Flag = "Visuals/Players/Names",
			DependsOn = Enabled,
		})
		Names:Settings():Segmented({
			Name = "Name Source",
			Options = { "Username", "Display Name" },
			Default = "Username",
			Tooltip = "Which name is shown.",
			Flag = "Visuals/Players/NameSource",
		})

		Section:Toggle({
			Name = "Skeleton",
			Default = false,
			Color = Color3.fromRGB(255, 255, 255),
			Tooltip = "Lines through the joints, following every animation.",
			Flag = "Visuals/Players/Skeleton",
			DependsOn = Enabled,
		})
		Section:Toggle({
			Name = "Visible Color",
			Default = false,
			Color = Color3.fromRGB(90, 220, 120),
			Tooltip = "Boxes and skeletons of enemies you have line of sight to use this color.",
			Flag = "Visuals/Players/Visible",
			DependsOn = Enabled,
		})

		Section:Divider({ Text = "Info", DependsOn = Enabled })
		Section:Chips({
			Name = "Info Lines",
			Options = { "Distance", "Held Item", "Attachments", "Health Bar" },
			Default = {},
			Multi = true,
			Flag = "Visuals/Players/Info",
			DependsOn = Enabled,
			Tooltip = "Attachments names the sight, barrel and underbarrel parts on their gun. Health Bar is exact for your squad. Others are estimated from the damage you dealt, as the server sends only squad health.",
		})

		Section:Divider({ Text = "Markers", DependsOn = Enabled })
		Section:Toggle({
			Name = "Head Dot",
			Default = false,
			Color = Color3.fromRGB(255, 255, 255),
			Tooltip = "A circle on each head.",
			Flag = "Visuals/Players/HeadDot",
			DependsOn = Enabled,
		})
		Section:Toggle({
			Name = "View Direction",
			Default = false,
			Color = Color3.fromRGB(255, 255, 255),
			Description = "A line where each player is looking.",
			Flag = "Visuals/Players/Look",
			DependsOn = Enabled,
		})
		Section:Toggle({
			Name = "Off-screen Arrows",
			Default = false,
			Color = Color3.fromRGB(255, 255, 255),
			Description = "Arrows around the screen centre pointing at players you can't see.",
			Flag = "Visuals/Players/Arrows",
			DependsOn = Enabled,
		})
		Section:Toggle({
			Name = "Flags",
			Default = false,
			Description = "Words beside the box: aiming, crouching, running, swimming, climbing, sitting, flashlight and binoculars.",
			Flag = "Visuals/Players/Flags",
			DependsOn = Enabled,
		})
		Section:Toggle({
			Name = "Aim Warning",
			Default = false,
			Color = Color3.fromRGB(255, 40, 40),
			Description = "Marks an enemy who is zoomed in and looking at you, on their box, skeleton and arrow.",
			Flag = "Visuals/Players/AimWarning",
			DependsOn = Enabled,
		})
		Section:Toggle({
			Name = "Snaplines",
			Default = false,
			Color = Color3.fromRGB(255, 255, 255),
			Tooltip = "A line from the bottom of the screen to each player on it.",
			Flag = "Visuals/Players/Snaplines",
			DependsOn = Enabled,
		})
	end

	--@ the look of every ESP
	do
		local Section = Tab:Section({ Name = "Style", Icon = "file", Side = 1, Collapsible = true, Description = "Also used by zombie, loot and vehicle ESP" })

		Section:Segmented({
			Name = "Font",
			Options = { "UI", "System", "Plex", "Mono" },
			Default = "Plex",
			Tooltip = "The font of every ESP label.",
			Flag = "Visuals/Players/Font",
		})

		Section:Segmented({
			Name = "Font Size",
			Options = { "Small", "Medium", "Large" },
			Default = "Medium",
			Tooltip = "Size of every ESP label.",
			Flag = "Visuals/Players/TextSize",
		})
		Section:Toggle({ Name = "Outline", Default = true, Tooltip = "A dark edge so text reads on any background.", Flag = "Visuals/Players/TextOutline" })
		Section:Toggle({ Name = "Distance Fade", Default = true, Tooltip = "Things far away are drawn fainter.", Flag = "Visuals/Players/Fade" })
	end

	--@ preview and editor
	do
		local Section = Tab:Section({ Name = "Preview", Icon = "user", Side = 2, Collapsible = true, Description = "Drag text and the health bar around the box. Click a line to recolor it" })

		local function Part(Name)
			return Base.Flags["Visuals/Players/" .. Name]
		end

		local Preview = Section:EspPreview({
			Flag = "Visuals/Players/Layout",
			Parts = {
				Enabled = Part("Enabled"), Box = Part("Boxes"), BoxStyle = Part("BoxStyle"), BoxFill = Part("BoxFill"),
				Name = Part("Names"), Info = Part("Info"), Skeleton = Part("Skeleton"), HeadDot = Part("HeadDot"),
				Look = Part("Look"), Snapline = Part("Snaplines"), Arrow = Part("Arrows"), Flags = Part("Flags"),
				Warning = Part("AimWarning"), Visible = Part("Visible"), SquadColor = Part("SquadColor"),
				Font = Part("Font"), TextSize = Part("TextSize"), Outline = Part("TextOutline"),
			},
		})

		Section:Chips({
			Name = "Preview As",
			Options = { "Enemy", "Visible", "Aiming", "Squad" },
			Default = "Enemy",
			Multi = false,
			NoSave = true,
			Callback = function(Value)
				Preview:SetAs(Value)
			end,
		})

		-- quick switches for the same settings as the Player ESP section, in the order they are listed here
		local Names = { "Box", "Name", "Skeleton", "Health", "Distance", "Item", "Attachments", "Head Dot", "View", "Snapline", "Arrow", "Flags" }
		local Toggles = { Box = "Boxes", Name = "Names", Skeleton = "Skeleton", ["Head Dot"] = "HeadDot", View = "Look", Snapline = "Snaplines", Arrow = "Arrows", Flags = "Flags" }
		local Lines = { Health = "Health Bar", Distance = "Distance", Item = "Held Item", Attachments = "Attachments" }

		local Elements = Section:Chips({
			Name = "Elements",
			Options = Names,
			Default = {},
			Multi = true,
			NoSave = true,
			Callback = function(Value)
				local Info = {}
				for _, Name in Names do
					if Toggles[Name] then
						Part(Toggles[Name]):Set(Value[Name] == true)
					elseif Value[Name] then
						table.insert(Info, Lines[Name])
					end
				end
				Part("Info"):Set(Info)
			end,
		})

		Preview.OnDraw = function()
			local Info = Part("Info").Value or {}
			local On, Same = {}, true

			for _, Name in Names do
				local Value = if Toggles[Name] then Part(Toggles[Name]).Value == true else Info[Lines[Name]] == true
				if Value then
					table.insert(On, Name)
				end
				Same = Same and (Elements.Value[Name] == true) == Value
			end

			if not Same then
				Elements:Set(On, true)
			end
		end

		Section:Button({
			Name = "Reset Layout",
			Callback = function()
				Preview:Set(nil)
			end,
		})
	end

	--@ filters
	do
		local Section = Tab:Section({ Name = "Filters", Icon = "search", Side = 2, Description = "Who the ESP and chams show" })

		Section:Chips({
			Name = "Show",
			Options = { "Squad Members", "Enemies", "Dead Players" },
			Default = { "Enemies" },
			Multi = true,
			Flag = "Visuals/Players/Show",
			Tooltip = "Dead Players marks every corpse.",
		})
		Section:Slider({
			Name = "Max Distance",
			Min = 100,
			Max = 10000,
			Default = 1000,
			Suffix = "st",
			Tooltip = "Players further away are not drawn.",
			Flag = "Visuals/Players/MaxDistance",
		})
		Section:Colorpicker({
			Name = "Squad Color",
			Default = Color3.fromRGB(96, 200, 120),
			Description = "Replaces every color for squad members.",
			Flag = "Visuals/Players/SquadColor",
		})
	end

	--@ map
	do
		local Section = Tab:Section({ Name = "Map", Icon = "globe", Side = 2 })

		Section:Toggle({ Name = "Players On Map", Default = false, Description = "Every player your game has loaded gets a marker with their name on the map. The markers are the game's own.", Flag = "Visuals/Players/Map" })
	end

	--@ chams
	do
		local Section = Tab:Section({ Name = "Chams", Icon = "smile", Side = 2 })

		local Enabled = Section:Toggle({
			Name = "Enabled",
			Default = false,
			KeybindName = "Player Chams",
			Color = Color3.fromRGB(255, 80, 80),
			Description = "Colors every limb, with no limit on how many players.",
			Flag = "Visuals/Chams/Enabled",
		})
		Section:Toggle({
			Name = "Through Walls",
			Default = true,
			Tooltip = "Drawn on top of everything.",
			Flag = "Visuals/Chams/Walls",
			DependsOn = Enabled,
		})
		Section:Slider({
			Name = "Fill",
			Min = 0,
			Max = 1,
			Default = 0.5,
			Decimals = 2,
			Tooltip = "How solid the color is.",
			Flag = "Visuals/Chams/Fill",
			DependsOn = Enabled,
		})
		Section:Toggle({
			Name = "Visible Color",
			Default = false,
			Color = Color3.fromRGB(90, 220, 120),
			Description = "Players you have line of sight to use this color.",
			Flag = "Visuals/Chams/Visible",
			DependsOn = Enabled,
		})
		Section:Segmented({
			Name = "Effect",
			Options = { "None", "Pulse", "Rainbow" },
			Default = "None",
			Tooltip = "Pulse breathes the fill, Rainbow cycles the colors.",
			Flag = "Visuals/Chams/Effect",
			DependsOn = Enabled,
		})
	end
end
