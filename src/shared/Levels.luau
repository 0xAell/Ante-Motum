type Point = { x: number, z: number }
type Block = { x: number, z: number, w: number, d: number, h: number, finish: string? }
type Spawn = { x: number, z: number, gun: string?, ammo: number? }
export type Level = {
	title: string, scene: string, prompt: string, spawn: { x: number, z: number, yaw: number },
	bounds: { minX: number, minZ: number, maxX: number, maxZ: number }, exit: Point,
	walls: {Block}, panes: {Block}, waves: {{Spawn}}, drops: {Spawn}, signals: {Point}?,
}

-- Counterproof. Positions are in studs, with the finished floor at y = 0.
local gallery: Level = {
	title = "Counterproof",
	scene = "gallery",
	prompt = "Strike the figure. Catch the pistol.",
	panes = { { x = 4, z = -5.8, w = 5.4, d = 0.08, h = 5.6 }, { x = -5.5, z = -5.8, w = 3.6, d = 0.08, h = 5.6 } },
	spawn = { x = 0, z = 15, yaw = 0 },
	bounds = { minX = -16, maxX = 16, minZ = -23, maxZ = 21 },
	walls = {
		{ x = -7.6, z = 2.8, w = 4.4, d = 5, h = 5.45, finish = "folios" },
		{ x = 8, z = 3, w = 4.2, d = 5, h = 2.65, finish = "stone" },
		{ x = -1.2, z = -6, w = 4.8, d = 1.7, h = 3.95, finish = "cabinet" },
		{ x = 9.5, z = -11, w = 3.6, d = 4, h = 5.7, finish = "folios" },
		{ x = -9.5, z = -12, w = 4.2, d = 2.4, h = 2.4, finish = "stone" },
	},
	waves = {
		{
			{ x = 0, z = 9.8, gun = "pistol" },
			{ x = -9.1, z = 8.4, gun = "fists" },
		},
		{
			{ x = 9.8, z = -5.7, gun = "pistol" },
			{ x = -6.1, z = -7.5, gun = "fists" },
			{ x = 3.8, z = -14.9, gun = "fists" },
		},
		{
			{ x = -11.9, z = -16.2, gun = "pistol" },
			{ x = 11.8, z = 12.2, gun = "pistol" },
			{ x = -5.7, z = 12.4, gun = "fists" },
			{ x = 4.8, z = -13.1, gun = "fists" },
		},
	},
	drops = {
		{ x = 1.7, z = 9.65, gun = "pistol", ammo = 4 },
	},
	exit = { x = 0, z = -20.5 },
}

-- A long run between printing cylinders. Break the screens to cross the middle.
local press: Level = {
	title = "Roller Room",
	scene = "press",
	prompt = "Shoot an incoming round to break it in midair.",
	bounds = { minX = -14, maxX = 14, minZ = -30, maxZ = 18 },
	spawn = { x = -4, z = 13, yaw = 0.09 },
	exit = { x = 4, z = -27.5 },
	walls = {
		{ x = -9.5, z = 4, w = 6, d = 4, h = 5.2, finish = "press" },
		{ x = 4.9, z = 3.1, w = 5.5, d = 5, h = 2.3, finish = "press" },
		{ x = -2.8, z = -5.1, w = 6.2, d = 4, h = 5.2, finish = "press" },
		{ x = 9, z = -10, w = 6.2, d = 4, h = 5.2, finish = "press" },
		{ x = -8.4, z = -16, w = 6.2, d = 4, h = 2.35, finish = "press" },
		{ x = 2.0, z = -20, w = 5.6, d = 3, h = 4.9, finish = "folios" },
	},
	panes = {
		{ x = -2, z = 4, w = 8.85, d = 0.08, h = 5.35 },
		{ x = 3.1, z = -7, w = 5.5, d = 0.08, h = 5.35 },
		{ x = -2.7, z = -17.8, w = 4.9, d = 0.08, h = 5.35 },
	},
	drops = { { x = -3.05, z = 7.9, gun = "pistol", ammo = 3 } },
	waves = {
		{ { x = -3.1, z = 0, gun = "prism" }, { x = 8, z = 8 }, { x = -11, z = -6 } },
		{ { x = 3, z = -15, gun = "pistol" }, { x = -10, z = -11, gun = "prism" }, { x = -7, z = 11 } },
		{ { x = 9, z = -24, gun = "prism" }, { x = -3, z = -25 }, { x = 11, z = -3 }, { x = -10, z = 12, gun = "pistol" } },
	},
}

-- An exposed central crossing with a long, partially screened perimeter.
local lightwell: Level = {
	title = "Lightwell",
	scene = "lightwell",
	prompt = "Face a close red shot and strike to return it.",
	bounds = { minX = -24, maxX = 24, minZ = -19, maxZ = 19 },
	spawn = { x = 0, z = 14, yaw = 0 },
	exit = { x = 0, z = -16.5 },
	walls = {
		{ x = -10, z = 8, w = 9, d = 2.2, h = 2.15, finish = "bench" },
		{ x = 10, z = 8, w = 9, d = 2.2, h = 2.15, finish = "bench" },
		{ x = -15.5, z = 0, w = 2.6, d = 5, h = 6, finish = "stone" },
		{ x = 15.5, z = 0, w = 2.6, d = 5, h = 6, finish = "stone" },
		{ x = -5.9, z = -2, w = 2.8, d = 5.2, h = 5.6, finish = "stone" },
		{ x = 5.9, z = -2, w = 2.8, d = 5.2, h = 5.6, finish = "stone" },
		{ x = -12.5, z = -10, w = 10, d = 2, h = 2.15, finish = "bench" },
		{ x = 12.5, z = -10, w = 10, d = 2, h = 2.15, finish = "bench" },
	},
	panes = {
		{ x = -5.9, z = 4.15, w = 0.09, d = 6.9, h = 5.6 },
		{ x = 5.9, z = 4.15, w = 0.09, d = 6.9, h = 5.6 },
		{ x = -5.9, z = -8.35, w = 0.09, d = 7.3, h = 5.6 },
		{ x = 5.9, z = -8.35, w = 0.09, d = 7.3, h = 5.6 },
	},
	drops = { { x = 8.25, z = 12.25, gun = "prism", ammo = 2 } },
	waves = {
		{ { x = 0, z = -4, gun = "pistol" }, { x = -15, z = 13 }, { x = 20, z = 10 } },
		{ { x = -20, z = -4, gun = "prism" }, { x = 20, z = -4, gun = "prism" }, { x = 0, z = -15 } },
		{ { x = 0, z = 16, gun = "pistol" }, { x = -16, z = -14 }, { x = 16, z = -14 }, { x = -3, z = -14, gun = "pistol" } },
	},
}

-- A broken ring of plinths underneath a moving orrery.
local eclipse: Level = {
	title = "Totality",
	scene = "eclipse",
	prompt = "Use the broken ring to split the crossfire.",
	bounds = { minX = -20, maxX = 20, minZ = -24, maxZ = 22 },
	spawn = { x = 0, z = 17, yaw = 0 },
	exit = { x = 0, z = -21.5 },
	walls = {
		{ x = -5, z = 9, w = 4, d = 3, h = 4.5, finish = "obelisk" },
		{ x = 5, z = 9, w = 4, d = 3, h = 4.5, finish = "obelisk" },
		{ x = -12, z = -1, w = 3, d = 7.2, h = 5.8, finish = "obelisk" },
		{ x = 12, z = -1, w = 3, d = 7.2, h = 5.8, finish = "obelisk" },
		{ x = 0, z = -1, w = 5, d = 5, h = 2.3, finish = "stone" },
		{ x = -5.8, z = -11.5, w = 5, d = 3.2, h = 3.9, finish = "obelisk" },
		{ x = 5.8, z = -11.5, w = 5, d = 3.2, h = 3.9, finish = "obelisk" },
	},
	panes = {
		{ x = 0, z = 9, w = 5.92, d = 0.08, h = 4.5 },
		{ x = -12, z = -8.15, w = 0.08, d = 7, h = 5.8 },
		{ x = 12, z = -8.15, w = 0.08, d = 7, h = 5.8 },
	},
	drops = { { x = -1.75, z = 12, gun = "prism", ammo = 2 } },
	waves = {
		{ { x = 0, z = 4, gun = "pistol" }, { x = -14.4, z = 12 }, { x = 14.4, z = 12 } },
		{ { x = -8, z = -6, gun = "prism" }, { x = 8, z = -6, gun = "prism" }, { x = -17, z = 6 }, { x = 17, z = 6 } },
		{ { x = 0, z = -19, gun = "prism" }, { x = 13, z = 15, gun = "pistol" }, { x = -13, z = 15, gun = "pistol" }, { x = -16, z = -17 }, { x = 16, z = -17 } },
	},
}

-- The two binding tables are shortcuts. Keep a continuous route around
-- both ends so the room can also be cleared entirely on foot.
local flyleaf: Level = {
	title = "Flyleaf",
	scene = "bindery",
	prompt = "Jump the long tables. Stop to hang in the air.",
	bounds = { minX = -17, maxX = 17, minZ = -26, maxZ = 22 },
	spawn = { x = 0, z = 17, yaw = 0 },
	exit = { x = 0, z = -23.5 },
	walls = {
		{ x = 0, z = 9, w = 15, d = 2.4, h = 2.35, finish = "binding" },
		{ x = -10, z = 2, w = 4, d = 4, h = 5.35, finish = "folios" },
		{ x = 10, z = 2, w = 4, d = 4, h = 5.35, finish = "folios" },
		{ x = -5.6, z = -6.9, w = 3, d = 6.6, h = 5.2, finish = "cabinet" },
		{ x = 5.6, z = -6.9, w = 3, d = 6.6, h = 5.2, finish = "cabinet" },
		{ x = 0, z = -15.9, w = 18, d = 2.7, h = 2.45, finish = "binding" },
	},
	panes = {
		{ x = 0, z = 7.5, w = 7.4, d = 0.08, h = 4.8 },
		{ x = -11.8, z = -6.9, w = 9.3, d = 0.08, h = 5.2 },
		{ x = 11.8, z = -6.9, w = 9.3, d = 0.08, h = 5.2 },
		{ x = 0, z = -17.55, w = 8, d = 0.08, h = 4.8 },
	},
	drops = {
		{ x = 1.15, z = 12.4, gun = "pistol", ammo = 4 },
		{ x = -13.5, z = -1, gun = "prism", ammo = 2 },
	},
	waves = {
		{ { x = 0, z = 2.2, gun = "pistol" }, { x = -11, z = 14 }, { x = 12, z = 11 } },
		{ { x = 0, z = -11.5, gun = "prism" }, { x = -12.7, z = -11.6 }, { x = 12.7, z = -11.6 }, { x = -3.5, z = 18 } },
		{ { x = -6, z = -20, gun = "pistol" }, { x = 6, z = -20, gun = "pistol" },
			{ x = -12, z = 11 }, { x = 12, z = 11 }, { x = 0, z = -2 } },
	},
}

-- A freight lift on the outside of the printworks. From the brass
-- diamond (4, 19), all three opening figures lie on the same diagonal.
local skyline: Level = {
	title = "Skyline",
	scene = "skyline",
	prompt = "Grab the first pickup. The center aisle stays open.",
	bounds = { minX = -15, maxX = 15, minZ = -26, maxZ = 23 },
	spawn = { x = 0, z = 19, yaw = 0 },
	exit = { x = 0, z = -23.5 },
	walls = {
		{ x = -8, z = 12, w = 6, d = 2, h = 2.25, finish = "case" },
		{ x = 9, z = 10, w = 4, d = 4, h = 5.25, finish = "case" },
		{ x = -11, z = 1, w = 3.5, d = 5, h = 5.1, finish = "case" },
		{ x = 5, z = -1, w = 6, d = 2, h = 2.2, finish = "case" },
		{ x = 0, z = -9, w = 3.4, d = 4.6, h = 4.85, finish = "case" },
		{ x = -7, z = -16, w = 7, d = 2, h = 2.35, finish = "case" },
		{ x = 9.5, z = -14, w = 4, d = 4, h = 5.4, finish = "case" },
	},
	panes = {
		{ x = -2, z = 5.5, w = 7.5, d = 0.08, h = 4.8 },
		{ x = -6, z = -3.5, w = 7.2, d = 0.08, h = 4.8 },
		{ x = 8.25, z = -6.7, w = 12.9, d = 0.08, h = 5.4 },
	},
	drops = {
		{ x = 0, z = 17.4, gun = "pistol", ammo = 4 },
		{ x = 8.6, z = -9, gun = "prism", ammo = 2 },
	},
	waves = {
		{ { x = 0, z = 10, gun = "pistol" }, { x = -4, z = 1 }, { x = -8, z = -8, gun = "prism" } },
		{ { x = 11.5, z = 4, gun = "prism" }, { x = 6, z = -11 }, { x = 0, z = 14 }, { x = -12, z = -9 } },
		{ { x = -12.5, z = -21, gun = "pistol" }, { x = 12, z = -20, gun = "prism" },
			{ x = 0, z = -17 }, { x = -13, z = 16 }, { x = 11, z = 18 } },
	},
}

-- Whiteout. The two collector lanes stay open from end to end.
-- Their hanging signals alternate between the two ends of the train.
local express: Level = {
	title="Whiteout", scene="express",
	prompt="Shoot the suspended gold diamond. Let the light cross the car.",
	spawn={x=0,z=18,yaw=-.245},
	bounds={minX=-13,maxX=13,minZ=-28,maxZ=22},
	exit={x=0,z=-25.5},
	walls={
		{x=0,z=6,w=4,d=2.6,h=2.15,finish="case"},
		{x=0,z=-6,w=4,d=5,h=5.3,finish="case"},
		{x=0,z=-17,w=4,d=2.8,h=2.15,finish="case"},
		{x=-11.5,z=9,w=2.6,d=4,h=2.15,finish="bench"},
		{x=11.5,z=-2,w=2.6,d=4,h=2.15,finish="bench"},
		{x=-11.5,z=-14,w=2.6,d=3,h=4.9,finish="case"},
	},
	panes={
		{x=6.2,z=3,w=7.6,d=.1,h=5.1},
		{x=-6.2,z=3,w=7.6,d=.1,h=5.1},
		{x=6.2,z=-11,w=7.6,d=.1,h=5.1},
		{x=-6.2,z=-11,w=7.6,d=.1,h=5.1},
	},
	signals={{x=-6.2,z=11.5},{x=6.2,z=-5.75}},
	drops={{x=1.1,z=15.35,gun="pistol",ammo=4},{x=-7,z=-9,gun="prism",ammo=2}},
	waves={
		{{x=-5.8,z=7,gun="pistol"},{x=-5.25,z=-8,gun="pistol"},{x=8.35,z=8}},
		{{x=5.25,z=-16,gun="prism"},{x=-7.7,z=14,gun="pistol"},{x=8.25,z=10}},
		{{x=-7.9,z=-17.7,gun="prism"},{x=7,z=-21,gun="pistol"},{x=4,z=14},{x=-4.8,z=1}},
	},
}

return { gallery, press, lightwell, eclipse, flyleaf, skyline, express }
