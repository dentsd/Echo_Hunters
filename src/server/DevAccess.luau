--!strict
-- Developer test tools: who may use them and where. Server-only (ServerScriptService never replicates).
-- Numeric Roblox UserIds only; names can change and must never grant access.
return {
	USER_IDS = {
		[724356793] = true, -- project owner
	} :: { [number]: boolean },
	-- Places (besides Studio) where the tools work, e.g. a private test place. Never the live place.
	TEST_PLACE_IDS = {} :: { [number]: boolean },
}
