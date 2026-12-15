-- Acesso ao DataStore é opcional em uma sessão de QA do Studio.
local RunService = game:GetService("RunService")

return function(reason)
	if not RunService:IsStudio() then
		return false
	end
	local message = string.lower(tostring(reason))
	return string.find(message, "studio access to apis is not allowed", 1, true) ~= nil
		or string.find(message, "you must publish this place", 1, true) ~= nil
end
