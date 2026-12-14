local Base = require("@core/Base")
local Game = require("@routes/AR2/Game")

-- Read by Features/Visuals/Cosmetics.luau. Everything here is drawn on your own screen only: nobody else sees it.
return function(self)
	local Tab = Base.Window:Tab({
		Name = "Cosmetics",
		Icon = "smile",
	})

	local Materials = {
		"SmoothPlastic", "Plastic", "Neon", "ForceField", "Glass", "Metal", "DiamondPlate", "Foil", "Ice", "Marble",
		"Granite", "Slate", "Pebble", "Wood", "Concrete", "Brick",
	}

	--@ costume
	do
		local Section = Tab:Section({
			Name = "Costume",
			Icon = "smile",
			Side = 1,
			Description = "Turns your character into someone else, on your screen only",
		})

		Section:Dropdown({
			Name = "Costume",
			Options = { "None", "SpongeBob", "SpongeBob (Mesh)", "Steve (Mesh)", "Custom Mesh" },
			Default = "None",
			Multi = false,
			Tooltip = "Hides your body and puts a costume over it. The mesh costumes are models other people uploaded to Roblox, loaded by the game. Each part follows the limb of yours closest to it, so a model with separate arms and legs moves with you. Your hitbox and what other players see do not change.",
			Flag = "Cosmetics/Costume",
		})

		-- for the mesh costume, which is someone else's model and may face any way or be any size
		Section:Textbox({
			Name = "Mesh Asset",
			Placeholder = "Roblox asset id (empty uses the built-in list)",
			Default = "",
			Flag = "Cosmetics/Mesh/Id",
			DependsOn = "Cosmetics/Costume",
			DependsValue = { "SpongeBob (Mesh)", "Steve (Mesh)", "Custom Mesh" },
		})
		Section:Button({
			Name = "Next Mesh",
			Tooltip = "Tries the next built-in model for this costume. The notification says which asset it is: paste one you like into Mesh Asset to keep it.",
			Callback = function()
				if Game.CosmeticsNext then
					Game.CosmeticsNext()
				end
			end,
			DependsOn = "Cosmetics/Costume",
			DependsValue = { "SpongeBob (Mesh)", "Steve (Mesh)" },
		})
		Section:Slider({
			Name = "Mesh Size",
			Min = 0.5,
			Max = 2,
			Default = 1,
			Decimals = 2,
			Suffix = "x",
			Tooltip = "The mesh is fitted to your height first. This is on top of that.",
			Flag = "Cosmetics/Mesh/Size",
			DependsOn = "Cosmetics/Costume",
			DependsValue = { "SpongeBob (Mesh)", "Steve (Mesh)", "Custom Mesh" },
		})
		Section:Slider({
			Name = "Mesh Turn",
			Min = 0,
			Max = 360,
			Default = 0,
			Suffix = "°",
			Tooltip = "Turns the mesh on the spot, for one that faces away from you.",
			Flag = "Cosmetics/Mesh/Turn",
			DependsOn = "Cosmetics/Costume",
			DependsValue = { "SpongeBob (Mesh)", "Steve (Mesh)", "Custom Mesh" },
		})
		Section:Slider({
			Name = "Head Turn",
			Min = 0,
			Max = 360,
			Default = 0,
			Suffix = "°",
			Tooltip = "Turns only the head on the spot, for a model whose head faces the wrong way. 180 turns it around.",
			Flag = "Cosmetics/Mesh/Head",
			DependsOn = "Cosmetics/Costume",
			DependsValue = { "SpongeBob (Mesh)", "Steve (Mesh)", "Custom Mesh" },
		})
		Section:Slider({
			Name = "Mesh Height",
			Min = -3,
			Max = 3,
			Default = 0,
			Decimals = 1,
			Suffix = " st",
			Tooltip = "Moves the mesh up or down.",
			Flag = "Cosmetics/Mesh/Height",
			DependsOn = "Cosmetics/Costume",
			DependsValue = { "SpongeBob (Mesh)", "Steve (Mesh)", "Custom Mesh" },
		})
	end

	--@ body
	do
		local Section = Tab:Section({ Name = "Body", Icon = "smile", Side = 1, Description = "How your character looks to you" })

		local Body = Section:Toggle({
			Name = "Recolor Body",
			Default = false,
			Color = Color3.fromRGB(255, 120, 200),
			Description = "Paints your character one color. A costume takes over from this.",
			Flag = "Cosmetics/Body/Enabled",
		})
		Section:Toggle({
			Name = "Rainbow",
			Default = false,
			Tooltip = "Cycles the color through the rainbow.",
			Flag = "Cosmetics/Body/Rainbow",
			DependsOn = Body,
		})
		Section:Toggle({
			Name = "Clothes And Hair",
			Default = true,
			Tooltip = "Paints your clothes, gear and hair too, not only the skin.",
			Flag = "Cosmetics/Body/Clothes",
			DependsOn = Body,
		})
		Section:Dropdown({
			Name = "Material",
			Options = Materials,
			Default = "SmoothPlastic",
			Multi = false,
			MaxRows = 8,
			Tooltip = "Neon glows, ForceField shimmers, Glass is see-through.",
			Flag = "Cosmetics/Body/Material",
			DependsOn = Body,
		})
		Section:Slider({
			Name = "Transparency",
			Min = 0,
			Max = 0.95,
			Default = 0,
			Decimals = 2,
			Tooltip = "How see-through your body is.",
			Flag = "Cosmetics/Body/Transparency",
			DependsOn = Body,
		})
	end

	--@ gun
	do
		local Section = Tab:Section({ Name = "Weapon", Icon = "target", Side = 2, Description = "How the weapon in your hands looks" })

		local Gun = Section:Toggle({
			Name = "Recolor Weapon",
			Default = false,
			Color = Color3.fromRGB(80, 200, 255),
			Description = "Paints the weapon you are holding, guns and melee alike.",
			Flag = "Cosmetics/Gun/Enabled",
		})
		Section:Toggle({
			Name = "Rainbow",
			Default = false,
			Tooltip = "Cycles the color through the rainbow.",
			Flag = "Cosmetics/Gun/Rainbow",
			DependsOn = Gun,
		})
		Section:Toggle({
			Name = "Plain Color",
			Default = true,
			Tooltip = "Takes the weapon's textures off while this is on, so the color is the only thing you see. With it off the color only tints the textures.",
			Flag = "Cosmetics/Gun/Plain",
			DependsOn = Gun,
		})
		Section:Dropdown({
			Name = "Material",
			Options = Materials,
			Default = "Neon",
			Multi = false,
			MaxRows = 8,
			Tooltip = "Neon glows, ForceField shimmers, Glass is see-through.",
			Flag = "Cosmetics/Gun/Material",
			DependsOn = Gun,
		})
		Section:Slider({
			Name = "Transparency",
			Min = 0,
			Max = 0.95,
			Default = 0,
			Decimals = 2,
			Tooltip = "How see-through the weapon is.",
			Flag = "Cosmetics/Gun/Transparency",
			DependsOn = Gun,
		})
	end
end
