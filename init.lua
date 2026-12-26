-- Bigger Stacks: replaces the maximum stack size of all stackable items,
-- depending on which of two ranges their original stack size falls into.
-- Unstackable items (stack size 1) stay unchanged.

local modname = core.get_current_modname()

-- Item counts are stored as 16-bit unsigned integers by the engine.
local ENGINE_MAX = 65535

-- Pseudo items that are not meant to end up in inventories.
local SKIP = {
	[""] = true, -- hand
	["air"] = true,
	["ignore"] = true,
	["unknown"] = true,
}

local function log(level, msg)
	core.log(level, "[" .. modname .. "] " .. msg)
end

local function read_setting(name, default)
	local raw = core.settings:get(name)
	if raw == nil or raw == "" then
		return default
	end
	local value = tonumber(raw)
	if not value or value ~= value or value < 1 then
		log("warning", ("Invalid value %q for %s, using %d"):format(raw, name, default))
		return default
	end
	value = math.floor(value)
	if value > ENGINE_MAX then
		log("warning", ("%s = %d exceeds the engine limit, using %d"):format(name, value, ENGINE_MAX))
		value = ENGINE_MAX
	end
	return value
end

local stack_max_2_31 = read_setting("bigger_stacks_stack_max_2_31", 99)
local stack_max_32 = read_setting("bigger_stacks_stack_max_32", 99)
local default_stack_max = tonumber(core.settings:get("default_stack_max")) or 99

local function new_stack_max(old)
	if old <= 1 then
		return old
	elseif old < 32 then
		return stack_max_2_31
	else
		return stack_max_32
	end
end

-- Returns the new stack size for the item, or nil if nothing changes.
local function wanted_change(name)
	local def = core.registered_items[name]
	-- Tools must never become stackable: the engine resets every tool stack
	-- to a single item when it loads an inventory from text (on the client
	-- and when loading saved inventories), so the other tools would be lost.
	if not def or SKIP[name] or def.type == "tool" then
		return nil
	end
	local old = tonumber(def.stack_max) or default_stack_max
	local new = new_stack_max(old)
	if new ~= old then
		return new
	end
end

-- Run after all mods have registered their items. Collect the changes first,
-- because override_item modifies core.registered_items.
core.register_on_mods_loaded(function()
	local changes = {}
	for name in pairs(core.registered_items) do
		changes[name] = wanted_change(name)
	end

	local count = 0
	for name, new in pairs(changes) do
		core.override_item(name, {stack_max = new})
		count = count + 1
	end

	log("action", ("Changed stack size of %d items (2-31 -> %d, >=32 -> %d)"):format(
		count, stack_max_2_31, stack_max_32))

	-- Some games register further items in their own on_mods_loaded callbacks
	-- that run after this one (e.g. Mineclonia). Adjust those directly when
	-- they are registered.
	local register_item = core.register_item
	local busy = false
	core.register_item = function(name, itemdef, ...)
		local result = register_item(name, itemdef, ...)
		if not busy then
			busy = true
			local real_name = itemdef.name or name
			local new = wanted_change(real_name)
			if new then
				core.override_item(real_name, {stack_max = new})
			end
			busy = false
		end
		return result
	end
end)
