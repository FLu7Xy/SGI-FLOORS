--!strict
-- The player's own animation clips. The poses are made in art/anims and live as KeyframeSequences in
-- ReplicatedStorage.SGIAnims. Roblox plays those only in Studio: a live server needs the uploaded id of each clip.

return table.freeze({
	Folder = "SGIAnims",

	-- Id after the upload, for example "rbxassetid://123". Empty = not uploaded yet.
	Uploaded = table.freeze({
		SGI_BatonHold = "",
		SGI_GunHold = "",
		SGI_Swing = "",
		SGI_SwingBack = "",
		SGI_GunFire = "",
		SGI_HeavyMelee = "",
		SGI_GunCharge = "",
		SGI_ChargedShot = "",
		SGI_Dash = "",
	}) :: { [string]: string },

	-- Roblox's own animations. A live server plays them as long as the clip is not uploaded.
	Fallback = table.freeze({
		SGI_GunHold = "rbxassetid://507768375",
		SGI_Swing = "rbxassetid://522635514",
		SGI_SwingBack = "rbxassetid://522635514",
		SGI_HeavyMelee = "rbxassetid://522635514",
	}) :: { [string]: string },
})
