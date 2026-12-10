-- Counterproof. Positions are in studs, with the finished floor at y = 0.
return {
	title = "Counterproof",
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
