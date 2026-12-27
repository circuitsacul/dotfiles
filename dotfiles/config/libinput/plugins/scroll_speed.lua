if libinput:register({1}) ~= 1 then return end

-- With high-resolution scrolling enabled, hid-generic reports 120 units per
-- encoder step instead of per notch. Divide by the number of steps per notch.
local RESOLUTION = 15
local SLOW_GAIN = 1.0
local MAX_GAIN = 10.0
local DECAY_MS = 80
local RESET_MS = 200
local DETENT_IDLE_MS = 500 -- allow a very slow notch to span several reports
local RAMP_START = 0.5 -- recent travel in notches; an isolated notch still rounds to one tick
local RAMP_END = 4.0   -- lower this to reach MAX_GAIN sooner

local V120 = 120

-- Integral of a smoothstep gain curve. Subtracting two points on this curve
-- gives the same distance whether a report arrives whole or in several pieces.
local function distance(x)
    local width = RAMP_END - RAMP_START
    local t = math.min(1, math.max(0, (x - RAMP_START) / width))
    local boost = width * t^3 * (1 - t / 2) + math.max(0, x - RAMP_END)
    return SLOW_GAIN * x + (MAX_GAIN - SLOW_GAIN) * boost
end

local modifiers = {
    [evdev.KEY_LEFTCTRL] = true,  [evdev.KEY_RIGHTCTRL] = true,
    [evdev.KEY_LEFTSHIFT] = true, [evdev.KEY_RIGHTSHIFT] = true,
    [evdev.KEY_LEFTALT] = true,   [evdev.KEY_RIGHTALT] = true,
    [evdev.KEY_LEFTMETA] = true,  [evdev.KEY_RIGHTMETA] = true,
}
local modified = {} -- keyboards with at least one modifier down
local volume_keyboard, volume_remainder
local scrolls = {} -- per receiver; start fresh when switching modes

local function watch_keyboard(device, solaar)
    local held = {}
    device:connect("evdev-frame", function(dev, frame)
        local original_size = #frame
        local i = 1
        while i <= #frame do
            local e = frame[i]
            if solaar and e.usage == evdev.BTN_9 then
                -- Private marker from Solaar, never a click in the focused app.
                if e.value == 1 then
                    volume_keyboard, volume_remainder = dev, 0
                    scrolls = {}
                elseif e.value == 0 then
                    volume_keyboard = nil
                end
                table.remove(frame, i)
            else
                if modifiers[e.usage] and e.value ~= 2 then
                    held[e.usage] = e.value == 1 or nil
                    modified[dev] = next(held) and true or nil
                    scrolls = {}
                end
                i = i + 1
            end
        end
        if #frame ~= original_size then return frame end
    end)
    device:connect("device-removed", function(dev)
        modified[dev] = nil
        if volume_keyboard == dev then volume_keyboard = nil end
    end)
end

local function adjust_volume(units)
    -- Round cumulative travel because the step count varies slightly between notches.
    volume_remainder = volume_remainder + units
    local ticks = math.floor(math.abs(volume_remainder) / V120 + 0.5)
    local up = volume_remainder > 0 -- evdev, before libinput inverts the vertical axis
    volume_remainder = volume_remainder - (up and ticks or -ticks) * V120
    local key = up and evdev.KEY_VOLUMEUP or evdev.KEY_VOLUMEDOWN
    for _ = 1, ticks do
        volume_keyboard:append_frame({{ usage = key, value = 1 }})
        volume_keyboard:append_frame({{ usage = key, value = 0 }})
    end
end

local function scroll(device, units, now)
    local sign = units > 0 and 1 or -1
    local state = scrolls[device]
    local dt = state and (now - state.time) / 1000
    if not state or dt < 0 or dt >= DETENT_IDLE_MS then
        state = { direction = sign, recent = 0, remainder = 0, backtrack = 0 }
        scrolls[device] = state
    elseif dt >= RESET_MS then
        state.recent = 0
    else
        state.recent = state.recent * math.exp(-dt / DECAY_MS)
    end
    state.time = now

    -- The ratchet can spring back a few steps at rest. Require half a notch
    -- of net reverse travel before changing direction, even after a fast flick.
    local amount = units * state.direction - state.backtrack
    if amount <= 0 then
        state.backtrack = -amount
        if state.backtrack < V120 / 2 then return 0 end
        amount = state.backtrack
        state.direction = sign
        state.recent, state.remainder = 0, 0
    end
    state.backtrack = 0

    local before = state.recent
    state.recent = before + amount / V120
    if not next(modified) then
        amount = (distance(state.recent) - distance(before)) * V120
    end

    -- Keep fractional travel here. On older Wayland pointer versions, a leftover
    -- fraction in Smithay can swallow alternating full ticks in Zellij.
    local exact = amount + state.remainder
    local rounded = math.floor(exact / V120 + 0.5) * V120
    state.remainder = exact - rounded
    return state.direction * rounded
end

local function wheel_frame(device, frame, now)
    -- Both codes describe the same motion. Niri consumes only the high-res one.
    local hi, lo
    for i = #frame, 1, -1 do
        local e = frame[i]
        if e.usage == evdev.REL_WHEEL_HI_RES then
            hi = (hi or 0) + e.value
            table.remove(frame, i)
        elseif e.usage == evdev.REL_WHEEL then
            lo = (lo or 0) + e.value
            table.remove(frame, i)
        end
    end
    if not hi and not lo then return end
    local units = (hi or lo * V120) / RESOLUTION
    if volume_keyboard then
        adjust_volume(units)
    elseif units ~= 0 then
        local value = scroll(device, units, now)
        if value ~= 0 then
            frame[#frame + 1] = { usage = evdev.REL_WHEEL_HI_RES, value = value }
        end
    end
    return frame
end

libinput:connect("new-evdev-device", function(device)
    local id = device:info()
    local solaar = device:name() == "solaar-keyboard"
    if id.vid == 0x046d and id.pid == 0xc548 and device:usages()[evdev.REL_WHEEL_HI_RES] then
        device:connect("evdev-frame", wheel_frame)
        device:connect("device-removed", function(dev)
            scrolls[dev] = nil
            volume_keyboard = nil
        end)
    elseif solaar or device:udev_properties().ID_INPUT_KEYBOARD then
        watch_keyboard(device, solaar)
    end
end)
