local Base = require("@core/Base")

-- Guns, ammo, melee and grenades. Targets for melee and grenades come from Aim > Selection.
-- How No Spread works is written where it is done, in Routes/AR2/Hooks.luau.
return function(self)
	local Tab = Base.Window:Tab({
		Name = "Weapons",
		Icon = "bullet",
	})

	--@ guns
	do
		local Section = Tab:Section({ Name = "Gun Mods", Icon = "bullet", Side = 1 })

		Section:Toggle({
			Name = "Shoot From Inventory",
			Default = false,
			KeybindName = "Shoot From Inventory",
			Description = "With no gun in your hands, the fire button shoots a gun you carry without taking it out. A melee weapon still swings. The server may refuse these shots.",
			Warning = true,
			Flag = "Combat/Guns/FromInventory",
		})
		local LoadTargets = Section:Toggle({
			Name = "Load Far Targets",
			Default = false,
			Description = "Shooting at someone far away builds the map around them and draws their character as if near, for a while. How often the server updates where they are is up to it.",
			Flag = "Combat/Guns/LoadTargets",
		})
		LoadTargets:Settings():Slider({
			Name = "Keep Loaded",
			Min = 5,
			Max = 60,
			Default = 15,
			Suffix = " s",
			Tooltip = "How long after your last shot at them.",
			Flag = "Combat/Guns/LoadTargets/Time",
		})
		Section:Toggle({
			Name = "Explain Far Shots",
			Default = false,
			Description = "After a shot at someone far away, says where the bullet goes: on them, stopped short, out of range, or passing under or beside them.",
			Flag = "Combat/Guns/ExplainShots",
		})
		local LongRange = Section:Toggle({
			Name = "Longer Bullet Range",
			Default = false,
			Description = "Lets your bullets fly past the game's own limit. The server can refuse a hit from that far, and may notice it.",
			Warning = true,
			Flag = "Combat/Guns/LongRange",
		})
		LongRange:Settings():Toggle({
			Name = "Aim Far Shots",
			Default = true,
			Description = "Shoot close to someone over 250 studs away and the bullet gets the drop, lead and no spread it needs to reach them.",
			Flag = "Combat/Guns/LongRange/Aim",
		})
		LongRange:Settings():Slider({
			Name = "Range",
			Min = 2000,
			Max = 10000,
			Default = 6000,
			Suffix = " st",
			Tooltip = "How far a bullet flies before it ends.",
			Flag = "Combat/Guns/LongRange/Distance",
		})
		local NoRecoil = Section:Toggle({
			Name = "No Recoil",
			Default = false,
			Description = "Removes the kick your gun and camera get when you fire.",
			Flag = "Combat/Guns/NoRecoil",
		})
		-- a partial cut, only meaningful while No Recoil is off
		Section:Slider({
			Name = "Recoil Reduction",
			Min = 0,
			Max = 100,
			Default = 0,
			Suffix = "%",
			Tooltip = "Cuts the kick by this share instead of removing it.",
			Flag = "Combat/Guns/RecoilReduction",
			DependsOn = function()
				return not NoRecoil.Value
			end,
		})
		Section:Toggle({
			Name = "No Spread",
			Default = false,
			Description = "Bullets go where you aim, moving or not. Shotgun pellets still fan out.",
			Flag = "Combat/Guns/NoSpread",
		})
		Section:Toggle({
			Name = "Always Head",
			Default = false,
			Description = "Shots on a player or zombie count as headshots.",
			Flag = "Combat/Guns/AlwaysHead",
		})
		local Instant = Section:Toggle({
			Name = "Instant Hit",
			Default = false,
			Description = "Bullets hit sooner. Pick how below.",
			Flag = "Combat/Guns/InstantHit",
		})
		local Method = Section:Segmented({
			Name = "Method",
			Options = { "Delayed Packet", "Server Time", "Bullet Velocity" },
			Default = "Delayed Packet",
			Tooltip = "Delayed Packet: lands at once on your screen, the server is told later. Server Time: lands at once and is sent at once, stamped as fired earlier. Bullet Velocity: a faster bullet, sent as it lands.",
			Flag = "Combat/Guns/InstantMode",
			DependsOn = Instant,
		})
		local function Delayed()
			return Instant.Value and Method.Value == "Delayed Packet"
		end

		local Match = Section:Toggle({
			Name = "Match Travel Time",
			Default = true,
			Description = "Holds the hit back from the server until the bullet would really have got there, so it does not arrive too fast. Damage numbers and the kill come that much later, the impact on your screen does not.",
			Flag = "Combat/Guns/InstantDelay",
			DependsOn = Delayed,
		})
		Section:Slider({
			Name = "Travel Time",
			Min = 10,
			Max = 100,
			Default = 100,
			Suffix = "%",
			Tooltip = "How much of the flight the hit is held for, or with Server Time how far back the shot is stamped. The server may refuse a hit with too little.",
			Flag = "Combat/Guns/InstantDelay/Share",
			-- a plain DependsOn = Match would leave it up with its toggle hidden
			DependsOn = function()
				return (Delayed() and Match.Value) or (Instant.Value and Method.Value == "Server Time")
			end,
		})
		Section:Slider({
			Name = "Velocity",
			Min = 1.5,
			Max = 10,
			Default = 3,
			Decimals = 1,
			Suffix = "x",
			Tooltip = "How many times the gun's own bullet speed. The server may refuse a hit that arrives too fast, so start low.",
			Flag = "Combat/Guns/InstantVelocity",
			DependsOn = function()
				return Instant.Value and Method.Value == "Bullet Velocity"
			end,
		})
		local Wallbang = Section:Toggle({
			Name = "Wallbang",
			Default = false,
			Description = "Shots go through walls when a player or zombie is behind them. Missed shots still hit walls. The server may reject hits through walls.",
			Flag = "Combat/Guns/Wallbang",
		})
		Wallbang:Settings():Slider({
			Name = "Max Walls",
			Min = 1,
			Max = 20,
			Default = 8,
			Tooltip = "The most walls one shot goes through. A path with more is left as a normal shot.",
			Flag = "Combat/Guns/Wallbang/Max",
		})
		local Manipulation = Section:Toggle({
			Name = "Manipulation",
			Default = false,
			Description = "When a silent aim shot is blocked, it starts beside, above or below your head, where the way is clear. Targets behind cover it can reach are picked too. The server may refuse it.",
			Flag = "Combat/Guns/Manipulation",
		})
		Section:Slider({ Name = "Shift", Min = 1.5, Max = 10.5, Default = 4.5, Decimals = 1, Suffix = "st", Flag = "Combat/Guns/ManipulationRange", DependsOn = Manipulation })
		Section:Toggle({
			Name = "All Fire Modes",
			Default = false,
			Description = "Every gun can switch between semi, burst and automatic. The server may not agree with modes a gun does not have.",
			Flag = "Combat/Guns/AllFireModes",
		})
		Section:Toggle({
			Name = "Always Suppressed",
			Default = false,
			Tooltip = "No tracer and a quieter sound on your screen.",
			Flag = "Combat/Guns/Suppressed",
		})
	end

	--@ ammo
	do
		local Section = Tab:Section({ Name = "Ammo", Icon = "cube", Side = 2 })

		Section:Toggle({ Name = "Instant Reload", Default = false, Tooltip = "Finishes a reload straight away.", Flag = "Combat/Guns/InstantReload" })
		Section:Toggle({ Name = "Auto Reload", Default = false, Tooltip = "Reloads by itself when your gun runs empty.", Flag = "Combat/Guns/AutoReload" })
		Section:Toggle({
			Name = "Keep Firing",
			Default = true,
			Tooltip = "Holding the fire button on an automatic gun keeps shooting after a reload, without letting go.",
			Flag = "Combat/Guns/KeepFiring",
		})

		local Fill = Section:Toggle({
			Name = "Auto Fill Mags",
			Default = false,
			Description = "Fills empty magazines from the ammo you carry.",
			Flag = "Combat/Guns/AutoFillMags",
		})
		Section:Slider({
			Name = "Minimum Rounds",
			Min = 1,
			Max = 60,
			Default = 10,
			Description = "A magazine is only filled when at least this many rounds would go into it.",
			Flag = "Combat/Guns/MinFillRounds",
			DependsOn = Fill,
		})
		Section:Toggle({
			Name = "Grab Ground Ammo",
			Default = false,
			Description = "Picks up ammo within reach when you have room for it.",
			Flag = "Combat/Guns/GrabAmmo",
		})
	end

	--@ melee
	do
		local Section = Tab:Section({ Name = "Melee", Icon = "wrench", Side = 2, Collapsible = true })

		Section:Toggle({
			Name = "Melee Aura",
			Default = false,
			Description = "Swings your melee weapon whenever a target is within reach.",
			Flag = "Combat/Melee/Aura",
		})
		Section:Toggle({
			Name = "Shove Aura",
			Default = false,
			Description = "Shoves the nearest target within about 4 studs.",
			Flag = "Combat/Melee/ShoveAura",
		})

		local BurstMelee = Section:Toggle({ Name = "Burst Melee", Default = false, Description = "Sends several hits for each swing that has a target. The server may drop the extra ones.", Flag = "Combat/Melee/Burst" })
		Section:Slider({ Name = "Hits", Min = 2, Max = 5, Default = 2, Flag = "Combat/Melee/BurstHits", DependsOn = BurstMelee })
		local Reach = Section:Toggle({
			Name = "Long Reach",
			Default = false,
			Description = "Hits targets further away. The server may check the distance.",
			Flag = "Combat/Melee/Reach",
		})
		Section:Number({
			Name = "Reach",
			Min = 4,
			Max = 30,
			Step = 1,
			Default = 12,
			Suffix = " st",
			Tooltip = "How far from you a target can be hit.",
			Flag = "Combat/Melee/ReachStuds",
			DependsOn = Reach,
		})
		Section:Number({
			Name = "Reported Gap",
			Min = 0,
			Max = 10,
			Step = 0.5,
			Default = 3,
			Suffix = " st",
			Tooltip = "How far in front of the target the reported hit starts.",
			Flag = "Combat/Melee/ReportedGap",
			DependsOn = Reach,
		})
	end

	--@ grenades
	do
		local Section = Tab:Section({ Name = "Grenades", Icon = "bomb", Side = 1, Collapsible = true })

		local Throw = Section:Toggle({
			Name = "Throw Aim",
			Default = false,
			Description = "Lands grenades on the selected target, leading it while it runs.",
			Flag = "Combat/Grenades/ThrowAim",
		})
		Throw:Settings():Slider({
			Name = "Aim Hold Tail",
			Min = 0,
			Max = 1,
			Default = 0.4,
			Decimals = 2,
			Suffix = "s",
			Tooltip = "How long the aim is kept after you let go.",
			Flag = "Combat/Grenades/HoldTail",
		})
		Section:Slider({
			Name = "Range",
			Min = 10,
			Max = 150,
			Default = 60,
			Suffix = "st",
			Tooltip = "Only targets this close are aimed at.",
			Flag = "Combat/Grenades/Range",
			DependsOn = Throw,
		})
		Section:Slider({
			Name = "Tolerance",
			Min = 1,
			Max = 10,
			Default = 2,
			Suffix = "st",
			Tooltip = "Only aimed when the simulated landing is this close to the target.",
			Flag = "Combat/Grenades/Tolerance",
			DependsOn = Throw,
		})
	end
end
