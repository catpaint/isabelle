local Base = require("@core/Base")
local Game = require("@routes/AR2/Game")

-- Read by Features/Misc/Horde.luau. Zombies are moved by the server, so a zombie only goes where it is put here for
-- everyone if this client owns it. Check Control says how many it does.
return function(self)
	local Tab = Base.Window:Tab({
		Name = "Horde",
		Icon = "bomb",
	})

	--@ control
	do
		local Section = Tab:Section({ Name = "Zombie Control", Icon = "bomb", Side = 1, Description = "Which zombies the features here can move" })

		Section:Toggle({
			Name = "Claim Zombies",
			Default = true,
			Description = "Raises your simulation radius so the game may hand you the zombies near you.",
			Tooltip = "If the server keeps every zombie for itself this changes nothing, and what you move is only moved on your screen. Check Control tells you which it is.",
			Flag = "Misc/Horde/Claim",
		})
		Section:Toggle({
			Name = "Only Owned",
			Default = true,
			Description = "Leave the zombies alone that you do not control.",
			Tooltip = "Off moves every zombie in range, but the ones you do not control only move on your screen, nobody else sees it and they still attack from where the server has them.",
			Flag = "Misc/Horde/OnlyOwned",
		})
		Section:Slider({
			Name = "Range",
			Min = 20,
			Max = 500,
			Default = 150,
			Suffix = "st",
			Tooltip = "Zombies further from you than this are left alone.",
			Flag = "Misc/Horde/Range",
		})
		Section:Button({
			Name = "Check Control",
			Tooltip = "Counts the zombies in range, how many you control and how many the server keeps.",
			Callback = function()
				if Game.HordeCheck then
					Game.HordeCheck()
				end
			end,
		})
	end

	--@ anti zombie
	do
		local Section = Tab:Section({ Name = "Anti Zombie", Icon = "bomb", Side = 1 })

		Section:Toggle({
			Name = "Freeze",
			Default = false,
			KeybindName = "Zombie Freeze",
			Description = "Anchors every zombie in range. Ones the server controls only freeze on your screen.",
			Flag = "Misc/Horde/Freeze",
		})
	end

	--@ orbit
	do
		local Section = Tab:Section({ Name = "Zombie Orbit", Icon = "bomb", Side = 2 })

		local Orbit = Section:Toggle({
			Name = "Orbit",
			Default = false,
			KeybindName = "Zombie Orbit",
			Description = "Spins the zombies in range around you or another player, spread evenly on a circle.",
			Flag = "Misc/Horde/Orbit",
		})
		Section:Segmented({
			Name = "Around",
			Options = { "Me", "Target Player" },
			Default = "Me",
			Tooltip = "Target Player is the one you pick in Send To Player with Set Target.",
			Flag = "Misc/Horde/Around",
			DependsOn = Orbit,
		})
		Section:Slider({ Name = "Radius", Min = 3, Max = 80, Default = 15, Suffix = "st", Tooltip = "How wide the circle is.", Flag = "Misc/Horde/OrbitRadius", DependsOn = Orbit })
		Section:Slider({ Name = "Speed", Min = -8, Max = 8, Default = 2, Decimals = 1, Suffix = " rad/s", Tooltip = "How fast it turns, negative turns the other way.", Flag = "Misc/Horde/OrbitSpeed", DependsOn = Orbit })
		Section:Slider({ Name = "Height", Min = -10, Max = 40, Default = 0, Suffix = "st", Tooltip = "Above or below the center.", Flag = "Misc/Horde/OrbitHeight", DependsOn = Orbit })
	end

	--@ send
	do
		local Section = Tab:Section({ Name = "Send To Player", Icon = "user", Side = 2, Description = "Move the nearest zombies on top of someone" })

		Section:PlayerList({
			Name = "Players",
			Actions = { "Send Zombies", "Set Target" },
			Momentary = { "Send Zombies", "Set Target" },
			Callback = function(Player, Action)
				if Action == "Send Zombies" then
					if Game.HordeSend then
						Game.HordeSend(Player)
					end
				elseif Action == "Set Target" then
					Game.HordeFocus = Player
					Base.Notify({ Text = "Orbit target: " .. Player.Name, Icon = "target" })
				end
			end,
		})

		Section:Slider({ Name = "Count", Min = 1, Max = 100, Default = 20, Tooltip = "How many of the nearest zombies are sent.", Flag = "Misc/Horde/SendCount" })
		Section:Slider({ Name = "Spread", Min = 0, Max = 20, Default = 4, Suffix = "st", Tooltip = "How far around them the zombies are put.", Flag = "Misc/Horde/Spread" })
		Section:Slider({
			Name = "Hold",
			Min = 0,
			Max = 30,
			Default = 5,
			Suffix = "s",
			Tooltip = "How long they are kept on that player. 0 puts them there once and lets go.",
			Flag = "Misc/Horde/Hold",
		})
	end
end
