--[[
	The drawing kit shared by the player, zombie, loot and vehicle ESP, in the classic shooter style: one pixel lines
	with a black edge and plain outlined text, nothing behind it.

	Everything is drawn with Volt's immediate drawing (https://volt.rs/docs/drawing/immediate): nothing is kept between
	frames. A feature calls Begin, then the pieces below, which write draw commands into a queue that the paint callback
	replays.

	Nothing is required here, the flags and the cleanup are handed in. Layer is the paint layer: a higher one is drawn
	over a lower one. The ESP uses 0 to 2 (players on top), aim indicators and the crosshair are above at 3 and 4.
]]

local Black = Color3.new(0, 0, 0)
local Red = Color3.fromRGB(255, 40, 40)
local Yellow = Color3.fromRGB(255, 220, 40)
local Green = Color3.fromRGB(60, 255, 60)

local FadeStart = 0.35 -- share of the range past which things fade
local FadeFloor = 0.45 -- opacity left at the far end of the range
local FillOpacity = 0.2 -- of the box color

local FontSizes = { Small = 13, Medium = 15, Large = 18 }
local FontNames = { UI = "UI", System = "System", Plex = "Plex", Mono = "Monospace" }

-- how many arguments each draw function takes
local Arity = {
	Line = 5, Circle = 6, FilledCircle = 5, Triangle = 6, FilledTriangle = 5,
	Rectangle = 6, FilledRectangle = 5, Text = 7, OutlinedText = 9,
}

return function(States, OnCleanup, Layer)
	local Immediate = DrawingImmediate
	local Fonts = (Immediate and Immediate.Fonts) or (Drawing and Drawing.Fonts) or {}

	local Kit = {
		Ready = Immediate ~= nil,
		TextSize = 15,
	}

	local Queue, Count = {}, 0
	local Font = Fonts.Plex or Fonts.UI or 2
	local Outline = true
	local Fading = true

	local function Push(Kind, A, B, C, D, E, F, G, H, I)
		Count += 1
		local Command = Queue[Count]
		if not Command then
			Command = {}
			Queue[Count] = Command
		end

		Command[1], Command[2], Command[3], Command[4], Command[5] = Kind, A, B, C, D
		Command[6], Command[7], Command[8], Command[9], Command[10] = E, F, G, H, I
	end

	Kit.Push = Push

	--// Frame
	if Immediate then
		local Paint = Immediate.GetPaint(Layer):Connect(function()
			for Index = 1, Count do
				local Command = Queue[Index]
				local Kind = Command[1]
				Immediate[Kind](table.unpack(Command, 2, Arity[Kind] + 1))
			end
		end)

		OnCleanup(function()
			Count = 0
			pcall(function()
				Paint:Disconnect()
			end)
		end)
	end

	function Kit.Clear()
		Count = 0
	end

	-- a new frame: the queue is emptied and the text settings are read from the Players tab's Style section
	function Kit.Begin()
		Count = 0

		Font = Fonts[FontNames[States["Visuals/Players/Font"].Value] or "Plex"] or Fonts.Plex or 2
		Kit.TextSize = FontSizes[States["Visuals/Players/TextSize"].Value] or FontSizes.Medium
		Outline = States["Visuals/Players/TextOutline"].Value
		Fading = States["Visuals/Players/Fade"].Value
	end

	-- the share of its opacity something keeps at this distance
	function Kit.Fade(Distance, Range)
		if not Fading then
			return 1
		end

		local Far = (Distance / math.max(Range, 1) - FadeStart) / (1 - FadeStart)
		return 1 - math.clamp(Far, 0, 1) * (1 - FadeFloor)
	end

	--// Lines and text
	function Kit.Line(From, To, Color, Opacity)
		Push("Line", From, To, Color, Opacity, 1)
	end

	-- Position is the top middle of the text, or its top left when Left is true
	function Kit.Text(Text, Position, Color, Opacity, Size, Left)
		Size = Size or Kit.TextSize

		if Outline then
			Push("OutlinedText", Position, Font, Size, Color, Opacity, Black, Opacity, Text, not Left)
		else
			Push("Text", Position, Font, Size, Color, Opacity, Text, not Left)
		end
	end

	-- the flags column: small text down the right side of a box, { { Text, Color }, ... }, from Y at the top
	function Kit.Flags(Lines, X, Y, Opacity)
		local Size = math.max(Kit.TextSize - 3, 11)

		for Index, Line in Lines do
			Kit.Text(Line[1], Vector2.new(X, Y + (Index - 1) * (Size - 1)), Line[2], Opacity, Size, true)
		end
	end

	-- A stack of text, { { Text, Color }, ... }, the first Used of them (all of them when Used is left out). Y is the
	-- bottom of the stack when Above is true, its top when it is not.
	function Kit.Stack(Lines, X, Y, Opacity, Above, Used)
		Used = Used or #Lines
		local Step = Kit.TextSize - 1
		local Top = if Above then Y - Used * Step else Y

		for Index = 1, Used do
			Kit.Text(Lines[Index][1], Vector2.new(X, Top + (Index - 1) * Step), Lines[Index][2], Opacity)
		end
	end

	--// Boxes
	-- the direction each corner's two lines run in, made once
	local CornerAcross = { Vector2.new(1, 0), Vector2.new(-1, 0), Vector2.new(1, 0), Vector2.new(-1, 0) }
	local CornerDown = { Vector2.new(0, 1), Vector2.new(0, 1), Vector2.new(0, -1), Vector2.new(0, -1) }

	-- Style is "Full" or "Corners", Fill washes the inside with the box color
	function Kit.Box(Left, Top, Right, Bottom, Color, Opacity, Style, Fill)
		local Width, Height = Right - Left, Bottom - Top

		if Fill then
			Push("FilledRectangle", Vector2.new(Left, Top), Vector2.new(Width, Height), Color, Opacity * FillOpacity, 0)
		end

		if Style == "Corners" then
			local Length = math.max(math.floor(math.min(Width, Height) * 0.25), 3)

			-- the black edges first, so that the colored lines are drawn over them
			for Index = 1, 4 do
				local Point = Vector2.new(if Index % 2 == 0 then Right else Left, if Index > 2 then Bottom else Top)
				local Across, Down = CornerAcross[Index], CornerDown[Index]
				Push("Line", Point - Across, Point + Across * (Length + 1), Black, Opacity, 3)
				Push("Line", Point - Down, Point + Down * (Length + 1), Black, Opacity, 3)
			end

			for Index = 1, 4 do
				local Point = Vector2.new(if Index % 2 == 0 then Right else Left, if Index > 2 then Bottom else Top)
				local Across, Down = CornerAcross[Index], CornerDown[Index]
				Push("Line", Point, Point + Across * Length, Color, Opacity, 1)
				Push("Line", Point, Point + Down * Length, Color, Opacity, 1)
			end
		else
			local Position, Size = Vector2.new(Left, Top), Vector2.new(Width, Height)
			Push("Rectangle", Position, Size, Black, Opacity, 0, 3)
			Push("Rectangle", Position, Size, Color, Opacity, 0, 1)
		end
	end

	--// Around a box
	-- Text on one side of a box: { { Text, Color, Opacity, Size }, ... }, the first line at the top. Clear is the room
	-- to leave on that side for the health bar.
	function Kit.Side(Side, Lines, Left, Top, Right, Bottom, Clear)
		local Y = Top - 2

		if Side == "Top" then
			Y = Top - 3 - Clear
			for _, Line in Lines do
				Y -= Line[4] - 1
			end
		elseif Side == "Bottom" then
			Y = Bottom + 2 + Clear
		end

		for _, Line in Lines do
			local Text, Size = Line[1], Line[4]

			if Side == "Right" then
				Kit.Text(Text, Vector2.new(Right + 4 + Clear, Y), Line[2], Line[3], Size, true)
			elseif Side == "Left" then
				-- the draw functions have no right alignment, so the width is taken as half the size per letter
				Kit.Text(Text, Vector2.new(Left - 4 - Clear - #Text * Size * 0.25, Y), Line[2], Line[3], Size)
			else
				Kit.Text(Text, Vector2.new((Left + Right) / 2, Y), Line[2], Line[3], Size)
			end

			Y += Size - 1
		end
	end

	--// Health
	-- A thin bar along one side of the box, going from green over yellow to red. It fills from the bottom when it
	-- stands and from the left when it lies. A hurt one says how much. Returns the room it takes on that side.
	function Kit.Health(Left, Top, Right, Bottom, Fraction, Opacity, Side)
		local Color = if Fraction > 0.5 then Yellow:Lerp(Green, Fraction * 2 - 1) else Red:Lerp(Yellow, Fraction * 2)
		local Hurt = Fraction < 0.995
		local Text = tostring(math.floor(Fraction * 100 + 0.5))
		local Size = math.max(Kit.TextSize - 2, 11)
		local TextAt

		if Side == "Top" or Side == "Bottom" then
			local Width = Right - Left
			local Y = if Side == "Top" then Top - 7 else Bottom + 3

			Push("FilledRectangle", Vector2.new(Left - 1, Y), Vector2.new(Width + 2, 4), Black, Opacity, 0)
			Push("FilledRectangle", Vector2.new(Left, Y + 1), Vector2.new(math.floor(Width * Fraction + 0.5), 2), Color, Opacity, 0)
			TextAt = Vector2.new(Right + 3 + #Text * Size * 0.25, Y + 2 - Size / 2)
		else
			local Height = Bottom - Top
			local Fill = math.floor(Height * Fraction + 0.5)
			local X = if Side == "Right" then Right + 3 else Left - 7

			Push("FilledRectangle", Vector2.new(X, Top - 1), Vector2.new(4, Height + 2), Black, Opacity, 0)
			Push("FilledRectangle", Vector2.new(X + 1, Bottom - Fill), Vector2.new(2, Fill), Color, Opacity, 0)
			TextAt = Vector2.new(if Side == "Right" then X + 6 + #Text * Size * 0.25 else X - 2 - #Text * Size * 0.25, Bottom - Fill - Size / 2)
		end

		if Hurt then
			Kit.Text(Text, TextAt, Color3.new(1, 1, 1), Opacity, Size)
		end

		if Side == "Top" or Side == "Bottom" then
			return 7
		end
		return if Hurt then 25 else 7
	end

	--// Markers
	-- the small square that marks a spot in the world
	function Kit.Dot(Point, Color, Opacity)
		Push("FilledRectangle", Point - Vector2.new(3, 3), Vector2.new(6, 6), Black, Opacity, 0)
		Push("FilledRectangle", Point - Vector2.new(2, 2), Vector2.new(4, 4), Color, Opacity, 0)
	end

	-- a triangle at Center pointing along Direction, for someone off screen
	function Kit.Arrow(Center, Direction, Color, Opacity, Size)
		local Side = Vector2.new(-Direction.Y, Direction.X)
		local Tip = Center + Direction * Size
		local Left = Center + Side * Size * 0.6
		local Right = Center - Side * Size * 0.6

		Push("FilledTriangle", Tip, Left, Right, Color, Opacity)
		Push("Triangle", Tip, Left, Right, Black, Opacity, 1)
	end

	return Kit
end
