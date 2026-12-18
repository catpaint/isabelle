local Base = require("@core/Base")

-- Read by Features/Visuals/Loot.luau and Features/Visuals/Vehicles.luau (the vehicle ESP; its text size and outline come
-- from the Players tab's Style section, and it has no fuel or health: the game only reads those from the server when you
-- inspect a vehicle, other clients are not told). Rarity and category come from the game's item data (RareItem, SpecialItem,
-- LegacyItem and EventItem marks, and the item Type). Containers are left out of the filters: the game only learns
-- what is inside one when it is opened, so they cannot be filtered or hidden when empty. Items have no worth in the
-- game's data, so there is no value option.
return function(self)
	local Tab = Base.Window:Tab({
		Name = "Objects",
		Icon = "search",
	})

	--@ loot esp
	do
		local Section = Tab:Section({ Name = "Loot ESP", Icon = "search", Side = 1 })

		local Enabled = Section:Toggle({
			Name = "Enabled",
			Default = false,
			KeybindName = "Loot ESP",
			Description = "Marks lootable containers and items.",
			Flag = "World/Loot/Enabled",
		})
		Section:Toggle({ Name = "Containers", Default = true, Color = Color3.fromRGB(255, 220, 90), Tooltip = "Furniture you can search.", Flag = "World/Loot/Containers", DependsOn = Enabled })
		Section:Toggle({ Name = "Items", Default = true, Color = Color3.fromRGB(120, 200, 255), Tooltip = "Items lying in the world.", Flag = "World/Loot/Items", DependsOn = Enabled })
		Section:Toggle({ Name = "Category Colors", Default = true, Tooltip = "Items take a color from their kind, and rare ones their own. Off: every item uses the Items color.", Flag = "World/Loot/CategoryColors", DependsOn = Enabled })
		Section:Toggle({ Name = "Show Names", Default = true, Tooltip = "Off: loot shows as a dot only.", Flag = "World/Loot/Names", DependsOn = Enabled })
		Section:Slider({
			Name = "Max Distance",
			Min = 25,
			Max = 1000,
			Default = 250,
			Suffix = "st",
			Tooltip = "Loot and deployables further away are not marked.",
			Flag = "World/Loot/MaxDistance",
		})
		Section:Textbox({
			Name = "Watchlist",
			Placeholder = "Watch for: m4a1, medkit",
			Default = "",
			Tooltip = "Item names or parts of names, split by commas. Matching items get their own color, show whatever the filters say, and head their list.",
			Flag = "World/Loot/Watchlist",
			DependsOn = Enabled,
		})
		Section:Colorpicker({ Name = "Watchlist Color", Default = Color3.fromRGB(255, 60, 220), Flag = "World/Loot/WatchColor" })
	end

	--@ item filters, for item marks and the alert
	do
		local Section = Tab:Section({ Name = "Item Filters", Icon = "layout", Side = 2, Collapsible = true, Description = "Applies to items and the item alert" })

		Section:Chips({
			Name = "Rarity",
			Options = { "Normal", "Rare", "Special", "Legacy", "Event" },
			Default = { "Normal", "Rare", "Special", "Legacy", "Event" },
			Multi = true,
			Flag = "World/Loot/Rarity",
			Tooltip = "The rarity marks the game gives items.",
		})
		Section:Chips({
			Name = "Category",
			Options = { "Weapons", "Ammo", "Attachments", "Medical", "Food", "Clothing", "Other" },
			Default = { "Weapons", "Ammo", "Attachments", "Medical", "Food", "Clothing", "Other" },
			Multi = true,
			Flag = "World/Loot/Category",
			Tooltip = "The kind of item, from its type in the game's item data.",
		})
	end

	--@ world objects
	do
		local Section = Tab:Section({ Name = "World Objects", Icon = "cube", Side = 1 })

		Section:Toggle({ Name = "Deployables", Default = false, Color = Color3.fromRGB(255, 140, 90), Description = "Tents, traps, barricades and storage.", Flag = "World/Deployables" })
		Section:Toggle({ Name = "Corpses", Default = false, Color = Color3.fromRGB(200, 120, 255), Description = "Marks bodies, within the loot ESP's max distance.", Flag = "World/Corpses" })
	end

	--@ vehicle esp
	do
		local Section = Tab:Section({ Name = "Vehicle ESP", Icon = "cube", Side = 1 })

		local Enabled = Section:Toggle({
			Name = "Enabled",
			Default = false,
			KeybindName = "Vehicle ESP",
			Description = "Draws information over every vehicle in range, cars and boats.",
			Flag = "Visuals/Vehicles/Enabled",
		})

		local Boxes = Section:Toggle({
			Name = "Boxes",
			Default = false,
			Color = Color3.fromRGB(180, 140, 255),
			Tooltip = "A box that turns with the vehicle.",
			Flag = "Visuals/Vehicles/Boxes",
			DependsOn = Enabled,
		})
		Boxes:Settings():Segmented({
			Name = "Box Style",
			Options = { "Full", "Corners" },
			Default = "Full",
			Tooltip = "The whole box or its corners.",
			Flag = "Visuals/Vehicles/BoxStyle",
		})
		Boxes:Settings():Toggle({ Name = "Fill", Default = true, Tooltip = "A see-through wash of the box color inside it.", Flag = "Visuals/Vehicles/BoxFill" })

		Section:Toggle({
			Name = "Names",
			Default = false,
			Color = Color3.fromRGB(180, 140, 255),
			Tooltip = "The vehicle's name, like Humvee or Speed Boat.",
			Flag = "Visuals/Vehicles/Names",
			DependsOn = Enabled,
		})
		Section:Toggle({ Name = "Distance", Default = false, Tooltip = "Studs from you, under the box.", Flag = "Visuals/Vehicles/Distance", DependsOn = Enabled })
		Section:Toggle({
			Name = "Tracers",
			Default = false,
			Color = Color3.fromRGB(180, 140, 255),
			Tooltip = "A line from the bottom of the screen to each vehicle.",
			Flag = "Visuals/Vehicles/Tracers",
			DependsOn = Enabled,
		})
		Section:Toggle({
			Name = "Highlight",
			Default = false,
			Color = Color3.fromRGB(180, 140, 255),
			Description = "Colors the vehicle through walls. Only the nearest 25 are highlighted: the game draws no more at once.",
			Flag = "Visuals/Vehicles/Highlight",
			DependsOn = Enabled,
		})
		Section:Slider({
			Name = "Max Distance",
			Min = 100,
			Max = 5000,
			Default = 2000,
			Suffix = " studs",
			Tooltip = "Vehicles farther than this are not drawn.",
			Flag = "Visuals/Vehicles/MaxDistance",
			DependsOn = Enabled,
		})
	end

	--@ alert
	do
		local Section = Tab:Section({ Name = "Alerts", Icon = "bomb", Side = 2 })

		local Alert = Section:Toggle({
			Name = "Item Alert",
			Default = false,
			Description = "Notifies you once when an item that passes the filters comes in range. Works without the ESP.",
			Flag = "World/Loot/Alert",
		})
		Section:Slider({
			Name = "Alert Range",
			Min = 25,
			Max = 500,
			Default = 100,
			Suffix = "st",
			Tooltip = "How close an item must be to notify you.",
			Flag = "World/Loot/AlertRange",
			DependsOn = Alert,
		})
	end

	--@ event finder
	do
		local Section = Tab:Section({ Name = "Event Finder", Icon = "globe", Side = 2, Description = "The events the game has put on your map" })

		Section:Toggle({ Name = "Event Markers", Default = false, Color = Color3.fromRGB(255, 205, 80), Description = "Each event's name and distance, where it is.", Flag = "World/Events/Markers" })
		Section:Toggle({ Name = "Event List", Default = false, Description = "A panel of the events and how far off they are. Drag it while the menu is open.", Flag = "World/Events/List" })

		-- made here, on the menu's own thread; Features/Visuals/Loot.luau only fills it in
		Base.EventCard = Base.Window:Card({
			Title = "Events",
			Icon = "globe",
			Rows = 8,
			ValueWidth = 64,
			Top = 0.12,
			Empty = "No events announced",
			Shown = function()
				return Base.Flags["World/Events/List"].Value == true
			end,
		})
	end
end
