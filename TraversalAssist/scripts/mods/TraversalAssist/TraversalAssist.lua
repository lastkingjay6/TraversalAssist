local mod = get_mod("TraversalAssist")

local enabled = false
local only_forward = false
local hotkey_enabled = true

local last_trigger_t = 0
local trigger_cooldown = 0.2

mod.on_enabled = function()
    enabled = true
    only_forward = mod:get("onlyForward")
end

mod.on_disabled = function()
    enabled = false
end

mod.on_setting_changed = function()
    only_forward = mod:get("onlyForward")
end

function mod.toggle_traversal_assist_hotkey()
    hotkey_enabled = not hotkey_enabled

    mod:echo("Traversal Assist: " .. (hotkey_enabled and "ON" or "OFF"))
end

local function get_time()
    local managers = rawget(_G, "Managers")
    return managers and managers.time and managers.time:time("main") or os.clock()
end

local function is_moving(self)
    local f = self:_get("move_forward")
    local b = self:_get("move_backward")
    local l = self:_get("move_left")
    local r = self:_get("move_right")

    if only_forward then
        return f == 1
    end

    return (f == 1) or (b == 1) or (l == 1) or (r == 1)
end

local function better_movement_active()
    local bm = get_mod("BetterMovement")
    return bm and bm:is_enabled()
end

local function better_movement_wants_jump()
    -- If BetterMovement is active, let it fully control jump during vault states
    local managers = rawget(_G, "Managers")
    local player = managers and managers.player and managers.player:local_player_safe(1)

    if not player or not player.player_unit then
        return false
    end

    local unit = player.player_unit
    if not unit then
        return false
    end

    local ScriptUnit = rawget(_G, "ScriptUnit")
    if not ScriptUnit or not ScriptUnit.has_extension then
        return false
    end

    if ScriptUnit.has_extension(unit, "locomotion_system") then
        local locomotion = ScriptUnit.extension(unit, "locomotion_system")
        local state = locomotion and (locomotion._current_state_name or locomotion.current_state_name)

        if state == "jumping" or state == "falling" or state == "vaulting" or state == "climbing" then
            return true
        end
    end

    return false
end

mod:hook("InputService", "_get", function(func, self, action_name)
    local result = func(self, action_name)

    if action_name ~= "jump_held" then
        return result
    end

    -- respect manual input first
    if result then
        return result
    end

    if not enabled or not hotkey_enabled then
        return result
    end

    -- if BetterMovement is active and already handling traversal -> do nothing
    if better_movement_active() and better_movement_wants_jump() then
        return result
    end

    -- require movement
    if not is_moving(self) then
        return result
    end

    -- cooldown so we don't spam
    local t = get_time()
    if (t - last_trigger_t) < trigger_cooldown then
        return result
    end

    last_trigger_t = t

    return true
end)