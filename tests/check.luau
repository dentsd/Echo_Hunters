--!strict
-- Assertion that reports the caller's line (level 2).
return function(cond: any, msg: string?)
	if not cond then
		error(msg or "check failed", 2)
	end
end
