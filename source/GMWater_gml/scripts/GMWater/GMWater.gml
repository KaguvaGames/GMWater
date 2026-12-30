// GMWater: oceans, lakes, rivers and 2D water for GameMaker. This script holds the waves, what GML can ask about them, floating things,
// splashes and the ground under the water. GMWater_draw draws it. z goes up, lengths are in your game's own units ("metres" below).

#macro WATER_VERSION "1.0.0"
#macro WATER_WAVES 16

/// @func water_create([settings])
/// @desc A new water surface. settings is a struct, each entry is optional: level (0), longest and shortest (120 and 2.2: the lengths of its
/// longest and shortest wave), cell (0.4: the smallest triangles), cells (96; 64 for phones), levels (8), seed (1), area ([x1, y1, x2, y2], or
/// undefined: as far as you see), gravity (9.81: with other units, for example 100 for each metre, use 981). The waves start as a light breeze: water_set_waves changes them.
/// @returns {struct} the water: give it to the other functions, and set its variables (colours and so on, see the guide) as you like
function water_create(settings = {}) {
    var w = new __Water(is_struct(settings) ? settings : {});
    water_set_waves(w, 0.4, 14, 20, 0.8);
    return w;
}

/// @func water_destroy(water)
/// @desc Frees its textures, buffers and splashes. Call it in Clean Up.
function water_destroy(water) {
    if (!is_instanceof(water, __Water) || water.destroyed) return;
    water.__free();
    water.destroyed = true;
}

/// @func water_set_waves(water, height, length, [direction], [choppiness])
/// @desc The sea state. height: from trough to crest of the larger waves (the mean of the highest third), 0 is a mirror. length: of the main
/// waves, from crest to crest. direction: where they run to, in degrees as everywhere in GameMaker: 0 is +x, 90 is -y. choppiness: 0 round to 1 sharp crests. Call it every
/// step with values that change slowly and a storm comes up without a jump. Only a new direction makes the waves jump.
function water_set_waves(water, height, length, direction = undefined, choppiness = undefined) {
    if (!is_instanceof(water, __Water)) return;
    water.wave_height = __water_number(height, 0, 0, 1000000);
    water.wave_length = __water_number(length, 10, 0.001, 1000000);
    if (!is_undefined(direction)) water.wave_direction = __water_number(direction, 0, -1000000, 1000000);
    if (!is_undefined(choppiness)) water.choppiness = __water_number(choppiness, 0.8, 0, 1);
    water.__waves();
}

/// @func water_preset(water, name)
/// @desc Waves and colours in one go: "pool", "lake", "tropical", "ocean" or "storm".
/// @returns {bool} false when there is no such preset
function water_preset(water, name) {
    var p = __water_preset(name);
    if (is_undefined(p) || !is_instanceof(water, __Water)) return false;
    __water_mix(water, p, p, 0);
    return true;
}

/// @func water_preset_mix(water, from, to, amount)
/// @desc Between two presets, amount 0 to 1. Raise it slowly and a storm calms down.
/// @returns {bool} false when a name is wrong
function water_preset_mix(water, from, to, amount) {
    var a = __water_preset(from), b = __water_preset(to);
    if (is_undefined(a) || is_undefined(b) || !is_instanceof(water, __Water)) return false;
    __water_mix(water, a, b, __water_number(amount, 0, 0, 1));
    return true;
}

/// @func water_update(water, seconds)
/// @desc Moves the waves, splashes and foam on. Call it once each step, for example with delta_time / 1000000.
function water_update(water, seconds) {
    if (!is_instanceof(water, __Water)) return;
    seconds = __water_number(seconds, 0, 0, 10);
    water.time += seconds;
    for (var i = 0; i < WATER_WAVES; i++) water.__phase[i] = (water.__phase[i] + water.__omega[i] * seconds) mod (2 * pi);
    water.__ripple_time += seconds;
}

/// @func water_set_time(water, seconds)
/// @desc Puts the waves where they are at this time. Two games with the same settings and time have the same sea: for multiplayer and replays.
function water_set_time(water, seconds) {
    if (!is_instanceof(water, __Water)) return;
    seconds = __water_number(seconds, 0, -1000000000, 1000000000);
    water.time = seconds;
    for (var i = 0; i < WATER_WAVES; i++) water.__phase[i] = (water.__start[i] + water.__omega[i] * seconds) mod (2 * pi);
}

// ---- Asking ----------------------------------------------------------------------------------------------------------

/// @func water_get_height(water, x, y)
/// @desc How high the water is at this place now, the same that is drawn there. Splashes are left out, and outside the water's area it is still
/// the height of its waves.
/// @returns {real}
function water_get_height(water, x, y) {
    if (!is_instanceof(water, __Water)) return 0;
    water.__solve(__water_number(x, 0), __water_number(y, 0));
    return water.__z;
}

/// @func water_get_surface(water, x, y, [result])
/// @desc All about the water at this place: height, nx, ny, nz (which way it faces), vx, vy, vz (how the water moves there) and foam (0 to 1,
/// from sharp crests). Give a struct from an earlier call as result to fill it again instead of making a new one.
/// @returns {struct}
function water_get_surface(water, x, y, result = undefined) {
    var r = is_struct(result) ? result : { height: 0, nx: 0, ny: 0, nz: 1, vx: 0, vy: 0, vz: 0, foam: 0 };
    if (!is_instanceof(water, __Water)) return r;
    with (water) {
        __solve(__water_number(x, 0), __water_number(y, 0));
        var sx = 0, sy = 0, xx = 0, xy = 0, yy = 0, vx = 0, vy = 0, vz = 0, i, a, s, c, kx, ky, o;
        for (i = 0; i < WATER_WAVES; i++) {
            a = __amp[i];
            if (a == 0) continue;
            kx = __kx[i]; ky = __ky[i];
            s = kx * __px + ky * __py - __phase[i];
            c = cos(s) * a; s = sin(s) * a;
            o = __omega[i];
            sx -= kx * s; sy -= ky * s;
            a = c * __sharp / __k[i];
            xx += kx * kx * a; xy += kx * ky * a; yy += ky * ky * a;
            vz += s * o;
            a = c * o * __sharp / __k[i];
            vx += kx * a; vy += ky * a;
        }
        // the slopes over the moved places: the inverse of how the waves squeeze the surface
        var d = (1 - xx) * (1 - yy) - xy * xy;
        if (d < 0.02) d = 0.02;
        var gx = (sx * (1 - yy) + sy * xy) / d, gy = (sy * (1 - xx) + sx * xy) / d, len = sqrt(gx * gx + gy * gy + 1);
        r.height = __z;
        r.nx = -gx / len; r.ny = -gy / len; r.nz = 1 / len;
        r.vx = vx; r.vy = vy; r.vz = vz;
        r.foam = clamp((foam_from - d) / max(0.01, foam_from) * 2, 0, 1);
    }
    return r;
}

/// @func water_get_depth(water, x, y)
/// @desc How deep the still water is there: needs water_set_ground. 0 or less is land.
/// @returns {real} undefined outside the ground's map, or without one
function water_get_depth(water, x, y) {
    if (!is_instanceof(water, __Water) || is_undefined(water.__ground)) return undefined;
    var g = water.__ground, n = g.size, u = (__water_number(x, 0) - g.x1) / (g.x2 - g.x1) * n - 0.5, v = (__water_number(y, 0) - g.y1) / (g.y2 - g.y1) * n - 0.5;
    if (u < -0.5 || v < -0.5 || u > n - 0.5 || v > n - 0.5) return undefined;
    u = clamp(u, 0, n - 1); v = clamp(v, 0, n - 1);
    var i = min(floor(u), n - 2), j = min(floor(v), n - 2), h = g.heights, k = j * n + i;
    return water.level - lerp(lerp(h[k], h[k + 1], u - i), lerp(h[k + n], h[k + n + 1], u - i), v - j);
}

/// @func water_raycast(water, x, y, z, dx, dy, dz, [distance])
/// @desc Where a ray from (x, y, z) along (dx, dy, dz) meets the water: for the mouse, or a stone that is thrown.
/// @returns {struct} x, y, z and distance, or undefined
function water_raycast(water, x, y, z, dx, dy, dz, distance = 1000) {
    if (!is_instanceof(water, __Water)) return undefined;
    var len = sqrt(dx * dx + dy * dy + dz * dz);
    if (!(len > 0) || !(distance > 0)) return undefined;
    dx /= len; dy /= len; dz /= len;
    var top = water.level + water.__top, low = water.level - water.__top, a = 0, b = distance, t;
    // only the part between the highest crest and the lowest trough
    if (abs(dz) > 0.000001) {
        var t1 = (top - z) / dz, t2 = (low - z) / dz;
        a = max(0, min(t1, t2)); b = min(distance, max(t1, t2) + 0.001);
        if (a > b) return undefined;
    }
    else if (z > top || z < low) return undefined;
    var n = 48, side = sign(z + dz * a - water_get_height(water, x + dx * a, y + dy * a)), i, m;
    if (side == 0) side = 1;
    for (i = 1; i <= n; i++) {
        t = lerp(a, b, i / n);
        if (sign(z + dz * t - water_get_height(water, x + dx * t, y + dy * t)) != side) {
            var t0 = lerp(a, b, (i - 1) / n);
            repeat (14) {
                m = (t0 + t) / 2;
                if (sign(z + dz * m - water_get_height(water, x + dx * m, y + dy * m)) == side) t0 = m; else t = m;
            }
            if (!is_undefined(water.area) && (x + dx * t < water.area[0] || y + dy * t < water.area[1] || x + dx * t > water.area[2] || y + dy * t > water.area[3])) return undefined;
            return { x: x + dx * t, y: y + dy * t, z: z + dz * t, distance: t };
        }
    }
    return undefined;
}

// ---- Floating --------------------------------------------------------------------------------------------------------

/// @func water_floater_create(water, length, width, [settings])
/// @desc Something that floats: a boat, a crate, a buoy. length and width of what lies in the water; larger things ride over small waves.
/// settings, each optional: height (0: how high its middle stands over the water), stiffness (3: how fast it follows, in 1 / seconds), damping
/// (0.55: 1 stops at once, 0.2 bobs for long), drift (0: 0 to 1, how much waves carry it along), lean (1: how much it tilts).
/// @returns {struct} a floater: x, y, direction (you set them), z, pitch, roll, wet, matrix (it sets them)
function water_floater_create(water, length, width, settings = {}) {
    return new __WaterFloater(water, __water_number(length, 1, 0.001), __water_number(width, 1, 0.001), is_struct(settings) ? settings : {});
}

/// @func water_floater_update(floater, seconds)
/// @desc Moves it with the waves. Set its x, y and direction first; then draw your model with matrix_set(matrix_world, floater.matrix). Your model's
/// front looks to +x and z is up.
function water_floater_update(floater, seconds) {
    if (is_instanceof(floater, __WaterFloater)) floater.__update(__water_number(seconds, 0, 0, 0.25));
}

// ---- Splashes and wakes ----------------------------------------------------------------------------------------------

/// @func water_ripples(water, size, [resolution])
/// @desc Turns on splashes, wakes and their foam, in a square of this size around the camera or around water_ripples_follow. 0 turns them off.
/// resolution: 256, or 128 for slow phones.
function water_ripples(water, size, resolution = 256) {
    if (!is_instanceof(water, __Water)) return;
    water.__ripple_free();
    water.ripple_size = __water_number(size, 0, 0);
    water.__ripple_res = clamp(round(__water_number(resolution, 256)), 32, 1024);
}

/// @func water_ripples_follow(water, x, y)
/// @desc Keeps the square of the splashes around this place, for example the player's boat. Without it, it stays in front of the camera.
function water_ripples_follow(water, x, y) {
    if (is_instanceof(water, __Water)) water.__ripple_at = [__water_number(x, 0), __water_number(y, 0)];
}

/// @func water_splash(water, x, y, radius, strength, [foam])
/// @desc Pushes the water down (strength above 0) or up, at most 1, and rings run out from there. foam 0 to 1 is how much stays on the water for a while.
/// It is only seen: water_get_height doesn't know it.
function water_splash(water, x, y, radius, strength, foam = 0) {
    if (!is_instanceof(water, __Water) || water.ripple_size <= 0 || array_length(water.__stamps) >= 4096) return;
    array_push(water.__stamps, [__water_number(x, 0), __water_number(y, 0), __water_number(radius, 1, 0.001), __water_number(strength, 0, -1, 1), __water_number(foam, 0, 0, 1)]);
}

/// @func water_wake(water, x, y, direction, length, width, speed, seconds)
/// @desc The trail of a boat: call it every step with the boat's middle, where it points, its size at the waterline and how fast it goes.
function water_wake(water, x, y, direction, length, width, speed, seconds) {
    if (!is_instanceof(water, __Water) || water.ripple_size <= 0) return;
    var c = dcos(direction), s = -dsin(direction), force = clamp(abs(speed) / 8, 0, 1) * clamp(seconds * 60, 0, 3), turned = sign(speed), texel = water.ripple_size / water.__ripple_res;
    if (force <= 0.001) return;
    var r = max(width * 0.3, texel * 1.5);
    water_splash(water, x + c * length * 0.45 * turned, y + s * length * 0.45 * turned, r, 0.10 * force, 0.10 * force);
    water_splash(water, x - c * length * 0.42 * turned, y - s * length * 0.42 * turned, r * 1.1, -0.08 * force, 0.16 * force);
    // foam that the bow throws to both sides
    for (var side = -1; side <= 1; side += 2) {
        water_splash(water, x + c * length * 0.28 * turned - s * side * width * 0.5, y + s * length * 0.28 * turned + c * side * width * 0.5, r * 0.6, 0.03 * force, 0.10 * force);
        water_splash(water, x - s * side * width * 0.55, y + c * side * width * 0.55, r * 0.5, 0, 0.05 * force);
    }
}

// ---- The ground under the water ----------------------------------------------------------------------------------------

/// @func water_set_ground(water, x1, y1, x2, y2, height, [size])
/// @desc Tells the water how deep it is: for foam at the shore, the colour of shallow water and light patterns on the ground. height is a function(x, y)
/// that returns how high the ground is, or an array of size * size heights, row by row. size: 128 points in each direction, or 16 to 512.
/// Outside the map the water is as deep as at its edge.
function water_set_ground(water, x1, y1, x2, y2, height, size = 128) {
    if (!is_instanceof(water, __Water)) return;
    size = clamp(round(__water_number(size, 128)), 16, 512);
    if (!(x2 > x1) || !(y2 > y1)) return;
    var h = array_create(size * size, 0), i, j, v;
    if (is_array(height)) {
        if (array_length(height) < size * size) return;
        for (i = 0; i < size * size; i++) h[i] = __water_number(height[i], 0);
    }
    else if (__water_callable(height)) {
        for (j = 0; j < size; j++) {
            v = y1 + (y2 - y1) * (j + 0.5) / size;
            for (i = 0; i < size; i++) h[j * size + i] = __water_number(height(x1 + (x2 - x1) * (i + 0.5) / size, v), 0);
        }
    }
    else return;
    if (!is_undefined(water.__ground)) water.__ground_free();
    water.__ground = { x1: x1, y1: y1, x2: x2, y2: y2, size: size, heights: h, level: undefined, buffer: -1, surface: -1 };
}

/// @func water_remove_ground(water)
/// @desc Forgets the ground: the water is deep everywhere.
function water_remove_ground(water) {
    if (is_instanceof(water, __Water)) water.__ground_free();
}

// ---- Inside ----------------------------------------------------------------------------------------------------------

/// @ignore whether this is a function of the game: a small number is only the index of one of GameMaker's own
function __water_callable(f) {
    return is_callable(f) && (!is_real(f) || f >= 100000);
}

/// @ignore a number that can be trusted
function __water_number(v, other_value, low = undefined, high = undefined) {
    if (!is_numeric(v) || is_nan(v) || is_infinity(v)) return other_value;
    if (!is_undefined(low) && v < low) return low;
    if (!is_undefined(high) && v > high) return high;
    return v;
}

/// @ignore
function __water_preset(name) {
    static list = {
        pool:     { height: 0.03, length: 2.4, chop: 0.5, clear: 14, shallow: #a8f4f0, deep: #0a86a8, detail: 0.35, foam: 0, glow: 0.2 },
        lake:     { height: 0.12, length: 6, chop: 0.7, clear: 3.5, shallow: #8c9c5c, deep: #0c2a2c, detail: 0.7, foam: 0.3, glow: 0.3 },
        tropical: { height: 0.35, length: 14, chop: 0.8, clear: 9, shallow: #58e8d8, deep: #03587c, detail: 0.7, foam: 0.7, glow: 0.7 },
        ocean:    { height: 1.8, length: 46, chop: 0.9, clear: 7, shallow: #3c9c98, deep: #04283c, detail: 0.9, foam: 0.8, glow: 0.8 },
        storm:    { height: 6.0, length: 90, chop: 1, clear: 4, shallow: #3a7470, deep: #081c24, detail: 1.1, foam: 1.25, glow: 1.0 }
    };
    if (!is_string(name)) return undefined;
    return variable_struct_exists(list, name) ? variable_struct_get(list, name) : undefined;
}

/// @ignore
function __water_mix(w, a, b, t) {
    // heights grow by their logarithm: half-way between a storm and a calm sea is a fresh breeze, not half a storm
    var hh = exp(lerp(ln(a.height), ln(b.height), t)), ll = exp(lerp(ln(a.length), ln(b.length), t));
    w.clearness = lerp(a.clear, b.clear, t);
    w.colour_shallow = merge_colour(a.shallow, b.shallow, t);
    w.colour_deep = merge_colour(a.deep, b.deep, t);
    w.detail = lerp(a.detail, b.detail, t);
    w.foam = lerp(a.foam, b.foam, t);
    w.glow = lerp(a.glow, b.glow, t);
    water_set_waves(w, hh, ll, undefined, lerp(a.chop, b.chop, t));
}

/// @ignore
function __Water(settings) constructor {
    static take = function(s, name, other_value, low = undefined, high = undefined) {
        return variable_struct_exists(s, name) ? __water_number(variable_struct_get(s, name), other_value, low, high) : other_value;
    };
    destroyed = false;
    level = take(settings, "level", 0);
    longest = take(settings, "longest", 120, 0.01);
    shortest = take(settings, "shortest", 2.2, 0.001, longest);
    cell = take(settings, "cell", 0.4, 0.0001);
    cells = clamp(round(take(settings, "cells", 96) / 4) * 4, 16, 160);
    levels = clamp(round(take(settings, "levels", 8)), 1, 14);
    gravity_z = take(settings, "gravity", 9.81, 0.0001);
    area = undefined;
    if (variable_struct_exists(settings, "area") && is_array(settings.area) && array_length(settings.area) == 4) area = settings.area;
    // the look: all of these can be changed at any time
    clearness = 7;                      // how far you see in the water
    colour_shallow = #3c9c98;           // white sand under that much water
    colour_deep = #04283c;
    detail = 0.9;                       // small waves that are only painted
    foam = 0.8;
    foam_from = 0.5;                    // how sharp a crest must be to foam: 1 all, 0 none
    shore_foam = 1;
    shore_width = 1.2;                  // foam where the water is less deep than this
    glow = 0.8;                         // light that shines through crests
    caustics = 1;                       // light patterns on the ground
    caustics_size = 9;
    refraction = 1;
    roughness = 0.12;
    sun = [0.5, 0.3, 0.6];              // the direction to the sun
    sun_colour = [1.0, 0.94, 0.82];
    sun_power = 1;
    sky_horizon = [0.72, 0.82, 0.90];
    sky_zenith = [0.22, 0.42, 0.72];
    haze = 0.0006;                      // how fast the distance fades to the horizon's colour
    reflections = true;                 // what water_prepare draws, see there
    underwater = true;
    models_fade = false;                // true: things in the water are drawn with water_model_shader and fade by themselves
    pass_eye = [0, 0, 0];               // where the camera is, while water_prepare draws
    reflection_scale = 0.5;             // the size of those pictures
    underwater_scale = 1;
    // the waves
    time = 0;
    wave_height = 0;
    wave_length = 10;
    wave_direction = 0;
    choppiness = 0.8;
    __amp = array_create(WATER_WAVES, 0);
    __k = array_create(WATER_WAVES, 1);
    __kx = array_create(WATER_WAVES, 1);
    __ky = array_create(WATER_WAVES, 0);
    __omega = array_create(WATER_WAVES, 0);
    __phase = array_create(WATER_WAVES, 0);
    __start = array_create(WATER_WAVES, 0);
    __turned = array_create(WATER_WAVES, 0);
    __sharp = 0;
    __top = 0;
    __px = 0; __py = 0; __z = 0;
    var i, r = (take(settings, "seed", 1) * 7919 + 17) mod 2147483647, f;
    if (r <= 0) r += 2147483646;
    r = floor(r);
    for (i = 0; i < WATER_WAVES; i++) {
        f = i / (WATER_WAVES - 1);
        r = (r * 16807) mod 2147483647;
        __k[i] = 2 * pi / (longest * power(shortest / longest, f) * (0.94 + 0.12 * r / 2147483647));
        __omega[i] = sqrt(gravity_z * __k[i]);
        r = (r * 16807) mod 2147483647;
        // long waves run with the wind, short ones to all sides
        __turned[i] = (r / 2147483647 * 2 - 1) * lerp(24, 78, f);
        if (i == 0) __turned[i] *= 0.4;
        r = (r * 16807) mod 2147483647;
        __start[i] = r / 2147483647 * 2 * pi;
        __phase[i] = __start[i];
    }

    /// what each wave is now, from height, length, direction and choppiness
    static __waves = function() {
        var wp = sqrt(gravity_z * 2 * pi / wave_length), i, w, q, step = ln(longest / shortest) / (WATER_WAVES - 1) / 2, total = 0, steep = 0, top = 0;
        for (i = 0; i < WATER_WAVES; i++) {
            w = __omega[i];
            q = wp / w;
            q = q * q * q * q;
            __amp[i] = sqrt(q * exp(-1.25 * q) * step);
            total += __amp[i] * __amp[i] / 2;
        }
        q = total > 0 ? wave_height / (4 * sqrt(total)) : 0;
        for (i = 0; i < WATER_WAVES; i++) {
            __amp[i] *= q;
            __kx[i] = __k[i] * dcos(wave_direction + __turned[i]);
            __ky[i] = -__k[i] * dsin(wave_direction + __turned[i]);
            steep += __amp[i] * __k[i];
            top += __amp[i];
        }
        // sharper than this and crests would fold over themselves
        __sharp = choppiness * min(1, 0.98 / max(0.000001, steep));
        __top = top;
    };

    /// finds the point of the still water that is now at (ax, ay), and how high it is
    static __solve = function(ax, ay) {
        var x0 = ax, y0 = ay, i, a, s, c, kx, ky, ex, ey, xx, xy, yy, zz, d, k;
        repeat (6) {
            ex = x0 - ax; ey = y0 - ay; xx = 0; xy = 0; yy = 0; zz = 0;
            for (i = 0; i < WATER_WAVES; i++) {
                a = __amp[i];
                if (a == 0) continue;
                kx = __kx[i]; ky = __ky[i];
                s = kx * x0 + ky * y0 - __phase[i];
                c = cos(s) * a;
                zz += c;
                k = __sharp / __k[i];
                s = sin(s) * a * k;
                ex -= kx * s; ey -= ky * s;
                c *= k;
                xx += kx * kx * c; xy += kx * ky * c; yy += ky * ky * c;
            }
            if (abs(ex) + abs(ey) < 0.0002 * wave_length * 0.1) break;
            xx = 1 - xx; yy = 1 - yy;
            d = xx * yy - xy * xy;
            if (d < 0.02) d = 0.02;
            x0 -= (ex * yy + ey * xy) / d;
            y0 -= (ey * xx + ex * xy) / d;
        }
        __px = x0; __py = y0;
        __z = level + zz;
    };

    // splashes
    ripple_size = 0;
    ripple_height = 1;                  // how strongly they are seen
    ripple_speed = 5;                   // how fast rings run
    ripple_foam_seconds = 7;            // how long their foam stays
    __ripple_res = 256;
    __ripple_at = undefined;
    __ripple_time = 0;
    __ripple_on = undefined;
    __stamps = [];
    static __ripple_free = function() {
        if (!is_undefined(__ripple_on)) {
            var s = __ripple_on.surfaces;
            for (var i = 0; i < array_length(s); i++) if (surface_exists(s[i])) surface_free(s[i]);
        }
        __ripple_on = undefined;
        __stamps = [];
    };
    // the ground
    __ground = undefined;
    static __ground_free = function() {
        if (is_undefined(__ground)) return;
        if (__ground.buffer >= 0) buffer_delete(__ground.buffer);
        if (surface_exists(__ground.surface)) surface_free(__ground.surface);
        __ground = undefined;
    };
    // drawing
    __mesh = undefined;
    __views = { reflection: -1, underwater: -1 };
    __seen = undefined;
    static __free = function() {
        __ripple_free();
        __ground_free();
        if (surface_exists(__views.reflection)) surface_free(__views.reflection);
        if (surface_exists(__views.underwater)) surface_free(__views.underwater);
        if (!is_undefined(__mesh)) { vertex_delete_buffer(__mesh.full); vertex_delete_buffer(__mesh.ring); }
        __mesh = undefined;
    };
}

/// @ignore
function __WaterFloater(w, l, b, settings) constructor {
    static take = function(s, name, other_value, low, high) {
        return variable_struct_exists(s, name) ? __water_number(variable_struct_get(s, name), other_value, low, high) : other_value;
    };
    water = w;
    length = l;
    width = b;
    height = take(settings, "height", 0, -1000000, 1000000);
    stiffness = take(settings, "stiffness", 3, 0.01, 60);
    damping = take(settings, "damping", 0.55, 0, 4);
    drift = take(settings, "drift", 0, 0, 1);
    lean = take(settings, "lean", 1, 0, 3);
    x = 0; y = 0; direction = 0;
    z = 0; pitch = 0; roll = 0;         // degrees: bow up, right side down
    wet = true;                         // false while it is thrown out of the water
    vz = 0; vp = 0; vr = 0;
    matrix = matrix_build_identity();
    __began = false;
    __spot = undefined;

    static __spring = function(at, v, want, dt) {
        // exact for any step: a damped spring
        var w0 = stiffness * 2, d = damping, e = at - want, r1, r2;
        if (d < 0.999) {
            var wd = w0 * sqrt(1 - d * d), f = exp(-d * w0 * dt), c = cos(wd * dt), s = sin(wd * dt), k = (v + d * w0 * e) / wd;
            __e = f * (e * c + k * s);
            __v = f * (v * c - (w0 * w0 * e + d * w0 * v) / wd * s);
        }
        else {
            var g = exp(-w0 * dt), q = v + w0 * e;
            __e = (e + q * dt) * g;
            __v = (v - w0 * q * dt) * g;
        }
    };
    static __update = function(dt) {
        if (!is_instanceof(water, __Water)) return;
        var c = dcos(direction), s = -dsin(direction), a = length * 0.4, b = width * 0.4;
        var h1 = water_get_height(water, x + c * a, y + s * a), h2 = water_get_height(water, x - c * a, y - s * a);
        var h3 = water_get_height(water, x - s * b, y + c * b), h4 = water_get_height(water, x + s * b, y - c * b), h0 = water_get_height(water, x, y);
        var wz = (h1 + h2 + h3 + h4 + h0) / 5 + height, wp = darctan2(h1 - h2, 2 * a) * lean, wr = darctan2(h3 - h4, 2 * b) * lean;
        if (!__began) {
            __began = true;
            z = wz; pitch = wp; roll = wr;
        }
        else if (dt > 0) {
            __spring(z, vz, wz, dt); z = wz + __e; vz = __v;
            __spring(pitch, vp, wp, dt); pitch = wp + __e; vp = __v;
            __spring(roll, vr, wr, dt); roll = wr + __e; vr = __v;
        }
        wet = z - height < h0 + max(length, width) * 0.2;
        if (drift > 0 && dt > 0) {
            __spot = water_get_surface(water, x, y, __spot);
            x += __spot.vx * drift * dt;
            y += __spot.vy * drift * dt;
        }
        // forward (fx, fy, fz), left and up, all at right angles
        var fx = c * dcos(pitch), fy = s * dcos(pitch), fz = dsin(pitch), lx = -s * dcos(roll), ly = c * dcos(roll), lz = dsin(roll);
        var k = fx * lx + fy * ly + fz * lz;
        lx -= fx * k; ly -= fy * k; lz -= fz * k;
        k = 1 / sqrt(lx * lx + ly * ly + lz * lz);
        lx *= k; ly *= k; lz *= k;
        matrix = [fx, fy, fz, 0, lx, ly, lz, 0, fy * lz - fz * ly, fz * lx - fx * lz, fx * ly - fy * lx, 0, x, y, z, 1];
    };
}
