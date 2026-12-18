local Base = require("@core/Base")

-- Read by Features/Visuals/World.luau (lighting and the field of view) and Features/Misc/Movement.luau (third person).
-- No weather option: the client has no rain, snow or weather code. No foliage option: the map is built from parts and
-- nothing in the client tells bushes apart from loot, ladders and windows.
return function(self)
	local Tab = Base.Window:Tab({
		Name = "World",
		Icon = "globe",
	})

	--@ light
	do
		local Section = Tab:Section({ Name = "Lighting", Icon = "globe", Side = 1 })

		local Full = Section:Toggle({
			Name = "Fullbright",
			Default = false,
			Color = Color3.fromRGB(178, 178, 178),
			Description = "Lights everything, night included. The box beside it picks the colour of the light.",
			Flag = "World/Fullbright",
		})
		Section:Slider({ Name = "Strength", Min = 0, Max = 100, Default = 100, Suffix = "%", Tooltip = "How far from the game's own light toward yours. Lower keeps some of the night.", Flag = "World/Fullbright/Strength", DependsOn = Full })
		Section:Toggle({ Name = "No Shadows", Default = false, Tooltip = "Turns off shadows everywhere.", Flag = "World/NoShadows" })

		local Time = Section:Toggle({ Name = "Custom Time", Default = false, Description = "Lights the world as it would be at this hour.", Flag = "World/CustomTime" })
		Section:Slider({
			Name = "Time of Day",
			Min = 0,
			Max = 24,
			Default = 12,
			Decimals = 1,
			Suffix = "h",
			Tooltip = "0 and 24 are midnight, 12 is noon.",
			Flag = "World/TimeOfDay",
			DependsOn = Time,
		})
	end

	--@ sky
	do
		local Section = Tab:Section({ Name = "Sky and Fog", Icon = "globe", Side = 1 })

		Section:Toggle({ Name = "No Fog", Default = false, Description = "Clears the haze and distance fog.", Flag = "World/NoFog" })

		local Fog = Section:Toggle({ Name = "Custom Fog", Default = false, Tooltip = "Sets how thick the air is yourself.", Flag = "World/Fog/Custom", LockedWhen = "World/NoFog", LockedReason = "Turn off No Fog first" })
		Section:Slider({ Name = "Fog Thickness", Min = 0, Max = 100, Default = 30, Suffix = "%", Tooltip = "Higher hides things sooner.", Flag = "World/Fog/Density", DependsOn = Fog, LockedWhen = "World/NoFog", LockedReason = "Turn off No Fog first" })
		Section:Slider({ Name = "Haze", Min = 0, Max = 10, Default = 1, Decimals = 1, Tooltip = "Glow along the horizon.", Flag = "World/Fog/Haze", DependsOn = Fog, LockedWhen = "World/NoFog", LockedReason = "Turn off No Fog first" })

		Section:Toggle({
			Name = "Sky Tint",
			Default = false,
			Color = Color3.fromRGB(120, 170, 255),
			Tooltip = "Tints the sky and haze.",
			Flag = "World/SkyColor",
			LockedWhen = "World/NoFog",
			LockedReason = "Needs fog: turn off No Fog first",
		})

		Section:Toggle({ Name = "No Clouds", Default = false, Tooltip = "Removes the clouds from the sky.", Flag = "World/NoClouds" })

		local Clouds = Section:Toggle({ Name = "Custom Clouds", Default = false, Color = Color3.fromRGB(255, 255, 255), Tooltip = "Sets the clouds yourself, in the colour beside it.", Flag = "World/Clouds/Custom", LockedWhen = "World/NoClouds", LockedReason = "Turn off No Clouds first" })
		Section:Slider({ Name = "Cloud Cover", Min = 0, Max = 100, Default = 50, Suffix = "%", Tooltip = "How much of the sky they fill.", Flag = "World/Clouds/Cover", DependsOn = Clouds, LockedWhen = "World/NoClouds", LockedReason = "Turn off No Clouds first" })
		Section:Slider({ Name = "Cloud Thickness", Min = 0, Max = 100, Default = 50, Suffix = "%", Tooltip = "How solid they look.", Flag = "World/Clouds/Density", DependsOn = Clouds, LockedWhen = "World/NoClouds", LockedReason = "Turn off No Clouds first" })

		Section:Toggle({ Name = "No Sun or Moon", Default = false, Tooltip = "Hides the sun and the moon.", Flag = "World/NoSunMoon" })
	end

	--@ color
	do
		local Section = Tab:Section({ Name = "Color", Icon = "smile", Side = 2, Collapsible = true })

		Section:Toggle({ Name = "Color Tint", Default = false, Color = Color3.fromRGB(255, 224, 196), Tooltip = "Washes the whole screen in the colour beside it.", Flag = "World/ColorTint" })
		Section:Slider({ Name = "Exposure", Min = -2, Max = 2, Default = 0, Decimals = 2, Tooltip = "Brightens or darkens what the camera sees. 0 is the game's own.", Flag = "World/Exposure" })
		Section:Slider({ Name = "Brightness", Min = -0.5, Max = 0.5, Default = 0, Decimals = 2, Tooltip = "Added to the game's own brightness.", Flag = "World/Brightness" })
		Section:Slider({ Name = "Contrast", Min = -1, Max = 1, Default = 0, Decimals = 2, Tooltip = "Added to the game's own contrast. Higher makes people stand out.", Flag = "World/Contrast" })
		Section:Slider({
			Name = "Saturation",
			Min = -1,
			Max = 1,
			Default = 0,
			Decimals = 2,
			Tooltip = "Added to the game's own saturation. -1 is grey, 1 is vivid.",
			Flag = "World/Saturation",
		})
	end

	--@ camera
	do
		local Section = Tab:Section({ Name = "Camera", Icon = "target", Side = 2 })

		local Fov = Section:Toggle({ Name = "Field of View", Default = false, Description = "Replaces the game's FoV setting, aiming still zooms from it.", Flag = "World/FOV/Enabled" })
		Section:Slider({ Name = "FoV", Min = 60, Max = 120, Default = 90, Suffix = "°", Tooltip = "Your field of view when not aiming.", Flag = "World/FOV/Amount", DependsOn = Fov })
		Section:Toggle({
			Name = "Zoom",
			Default = false,
			KeybindMode = "Hold",
			KeybindName = "Zoom",
			Description = "Zooms the view in. Click the box beside it to give it a key: it zooms while you hold the key. Right click the box to make the key switch it on and off instead.",
			Flag = "World/Zoom/Enabled",
		})
		Section:Slider({ Name = "Zoom Level", Min = 1.5, Max = 10, Default = 3, Decimals = 1, Suffix = "x", Tooltip = "How much closer things look. 3x shows a third as much of the view.", Flag = "World/Zoom/Amount" })
		Section:Toggle({
			Name = "Third Person Lock",
			Default = false,
			KeybindName = "Third Person",
			Description = "Keeps the camera out of first person, aiming included. Scopes still zoom in.",
			Flag = "Misc/ThirdPerson",
			Tooltip = "The game still reports that you are out of first person, which Hardcore servers may notice.",
		})
		Section:Toggle({ Name = "No Camera Shake", Default = false, Description = "Removes the flinch from nearby shots and the jump and landing bob.", Flag = "World/NoShake" })
	end

	--@ screen effects
	do
		local Section = Tab:Section({ Name = "Effects", Icon = "layout", Side = 2, Description = "Turn off the game's screen effects" })

		Section:Toggle({ Name = "No Blur", Default = false, Description = "Removes the damage, menu and radial menu blur.", Flag = "World/NoBlur" })
		Section:Toggle({ Name = "No Bloom", Default = false, Tooltip = "Removes the glow around bright lights.", Flag = "World/NoBloom" })
		Section:Toggle({ Name = "No Sun Rays", Default = false, Tooltip = "Removes the rays from the sun.", Flag = "World/NoSunRays" })
		Section:Toggle({ Name = "No Damage Flash", Default = false, Description = "Removes the washed out colour and blur when you are hit.", Flag = "World/NoDamageFlash" })
		Section:Toggle({ Name = "No Water Blur", Default = false, Tooltip = "Removes the blur and tint when your camera is under water.", Flag = "World/NoWater" })
	end
end
