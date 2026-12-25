--!strict
-- Player, party, saving and scrap numbers. Every value here is a PLACEHOLDER until it was playtested.

return table.freeze({
	MaxPlayers = 4, -- one server = one party. Set the same number in the experience settings.

	Saving = table.freeze({
		StoreName = "PlayerData_v1", -- changing this resets everyone
		DefaultWeapon = "Baton",
	}),

	Player = table.freeze({
		MaxHealth = 100,
		WalkSpeed = 18,
		JumpHeight = 7.2,
		RegenPerSecond = 3, -- only after RegenDelay seconds without damage
		RegenDelay = 5,
	}),

	-- Quick burst in the walking direction. No protection from damage. Not while swimming: crossing the pool has to
	-- stay a choice with its own tools (GAME_DESIGN, section 13).
	Dash = table.freeze({
		Speed = 90,
		Seconds = 0.2,
		Cooldown = 2.5,
	}),

	Oxygen = table.freeze({
		Seconds = 20, -- a full tank
		RefillSeconds = 3,
		DamagePerSecond = 12, -- when the tank is empty
	}),

	Downed = table.freeze({
		BleedoutSeconds = 30, -- then the player is out until the next floor
		ReviveHoldSeconds = 3,
		ReviveHealth = 45,
		SoloBackups = 2, -- alone, you get back up by yourself this many times per run
		SoloBackupDelay = 4,
		ArrivalHealth = 60, -- health of downed/out players when the lift reaches the next floor
	}),

	-- In-run money. Gone when the run ends.
	Scrap = table.freeze({
		HealCost = 25,
		HealAmount = 50,
	}),

	-- Extra players make waves and bosses bigger: base x (1 + (players - 1) x value).
	CoopScaling = table.freeze({
		WaveBudget = 0.5,
		BossHealth = 0.7,
	}),
})
