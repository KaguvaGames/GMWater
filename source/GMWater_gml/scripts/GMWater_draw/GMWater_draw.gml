// GMWater: drawing. Needs a 3D camera that is already set (a view and a projection), z up.

/// @func water_draw(water)
/// @desc Draws the water, with the camera that is set now. Call it in a Draw event after your solid models, and after water_prepare when you use that.
/// @returns {bool} false when it couldn't
function water_draw(water) {
    if (!is_instanceof(water, __Water) || water.destroyed) return false;
    var w = water, c = __water_camera(), kit = __water_kit(), old_world = matrix_get(matrix_world), old_view = matrix_get(matrix_view), old_shader = shader_current();
    __water_mesh(w);
    __water_tile();
    __water_caustics(w.time);
    __water_ground_picture(w);
    __water_ripple_steps(w, c);
    var S = shd_water, u = kit.water, i, k, waves = array_create(WATER_WAVES * 4), below = c.z < w.level + w.__top && c.z < water_get_height(w, c.x, c.y);
    for (i = 0; i < WATER_WAVES; i++) {
        waves[i * 4] = w.__kx[i];
        waves[i * 4 + 1] = w.__ky[i];
        waves[i * 4 + 2] = w.__amp[i];
        waves[i * 4 + 3] = (w.__kx[i] * c.x + w.__ky[i] * c.y - w.__phase[i]) mod (2 * pi);
    }
    gpu_push_state();
    gpu_set_cullmode(cull_noculling);
    gpu_set_ztestenable(true);
    gpu_set_zwriteenable(true);
    gpu_set_zfunc(cmpfunc_lessequal);
    gpu_set_alphatestenable(false);
    gpu_set_blendenable(true);
    gpu_set_blendmode_ext_sepalpha(bm_one, bm_inv_src_alpha, bm_one, bm_inv_src_alpha);
    gpu_set_tex_filter(true);
    gpu_set_tex_repeat(true);
    gpu_set_tex_mip_enable(mip_off);
    shader_set(S);
    shader_set_uniform_f_array(u.vwave, waves);
    shader_set_uniform_f_array(u.fwave, waves);
    shader_set_uniform_f(u.vshape, w.__sharp, w.cell, w.cells / 4, 0);
    shader_set_uniform_f(u.fshape, w.__sharp, c.pixel, max(0.0001, w.wave_height), w.time mod 1000);
    if (is_undefined(w.area)) shader_set_uniform_f(u.area, -10000000, -10000000, 10000000, 10000000);
    else shader_set_uniform_f(u.area, w.area[0] - c.x, w.area[1] - c.y, w.area[2] - c.x, w.area[3] - c.y);
    // the painted waves: sizes that follow the shortest real wave
    var small = w.shortest * 2.2, large = w.shortest * 9.7;
    shader_set_uniform_f(u.tile, frac(c.x / small), frac(c.y / small), frac(c.x / large), frac(c.y / large));
    shader_set_uniform_f(u.tile_size, small, large, w.detail, w.foam);
    shader_set_uniform_f(u.look, w.roughness, w.glow, w.foam_from, w.refraction);
    shader_set_uniform_f(u.shore, w.shore_foam, max(0.0001, w.shore_width), w.caustics, max(0.0001, w.caustics_size));
    var g = w.__ground, ripple = w.__ripple_on;
    if (is_undefined(g)) shader_set_uniform_f(u.ground, 0, 0, 0.5, 0.5);
    else shader_set_uniform_f(u.ground, 1 / (g.x2 - g.x1), 1 / (g.y2 - g.y1), (c.x - g.x1) / (g.x2 - g.x1), (c.y - g.y1) / (g.y2 - g.y1));
    shader_set_uniform_f(u.ground_on, is_undefined(g) ? 0 : 1, is_undefined(g) ? w.clearness * 0.35 : g.range, frac(c.x / w.caustics_size), frac(c.y / w.caustics_size));
    if (is_undefined(ripple)) {
        shader_set_uniform_f(u.ripple, 0, 0, -10, -10);
        shader_set_uniform_f(u.ripple_on, 0, 0, 0, 0);
    }
    else {
        k = 1 / w.ripple_size;
        shader_set_uniform_f(u.ripple, k, k, (c.x - ripple.left) * k, (c.y - ripple.top) * k);
        shader_set_uniform_f(u.ripple_on, w.ripple_height, 1, 0, 0);
    }
    var seen = w.__seen, mirror = !is_undefined(seen) && surface_exists(w.__views.reflection) && seen.reflection, sunk = !is_undefined(seen) && surface_exists(w.__views.underwater) && seen.underwater && !below;
    if (mirror && seen.below != below) mirror = false;
    shader_set_uniform_f(u.screen, mirror ? 1 : 0, sunk ? 1 : 0, __water_up() , below ? 1 : 0);
    var a = __water_absorb(w);
    shader_set_uniform_f(u.shallow, a[0], a[1], a[2]);
    shader_set_uniform_f(u.deep, colour_get_red(w.colour_deep) / 255, colour_get_green(w.colour_deep) / 255, colour_get_blue(w.colour_deep) / 255);
    var fog = water_fog_colour(w);
    shader_set_uniform_f(u.fog, fog[0], fog[1], fog[2]);
    shader_set_uniform_f(u.glow_colour, colour_get_red(w.colour_shallow) / 255 * 0.8, colour_get_green(w.colour_shallow) / 255, colour_get_blue(w.colour_shallow) / 255 * 0.9);
    k = 1 / max(0.0001, sqrt(w.sun[0] * w.sun[0] + w.sun[1] * w.sun[1] + w.sun[2] * w.sun[2]));
    shader_set_uniform_f(u.sun, w.sun[0] * k, w.sun[1] * k, w.sun[2] * k);
    shader_set_uniform_f(u.sun_colour, w.sun_colour[0] * w.sun_power, w.sun_colour[1] * w.sun_power, w.sun_colour[2] * w.sun_power);
    shader_set_uniform_f(u.horizon, w.sky_horizon[0], w.sky_horizon[1], w.sky_horizon[2]);
    shader_set_uniform_f(u.zenith, w.sky_zenith[0], w.sky_zenith[1], w.sky_zenith[2]);
    shader_set_uniform_f(u.haze, w.haze, w.models_fade ? 1 : 0, 1, 0);
    var tile = surface_get_texture(kit.tile_surface);
    texture_set_stage(u.s_reflection, mirror ? surface_get_texture(w.__views.reflection) : tile);
    texture_set_stage(u.s_underwater, sunk ? surface_get_texture(w.__views.underwater) : tile);
    texture_set_stage(u.s_ground, is_undefined(g) ? tile : surface_get_texture(g.surface));
    texture_set_stage(u.s_ripple, is_undefined(ripple) ? tile : surface_get_texture(ripple.surfaces[ripple.map_at]));
    texture_set_stage(u.s_caustics, surface_get_texture(kit.caustics_surface));
    // the camera is the middle: the view only turns
    var view = [];
    array_copy(view, 0, old_view, 0, 16);
    view[12] = 0; view[13] = 0; view[14] = 0;
    matrix_set(matrix_view, view);
    matrix_set(matrix_world, matrix_build(0, 0, w.level - c.z, 0, 0, 0, 1, 1, 1));
    var half = w.cells / 2, size = w.cell, hx = 0, hy = 0, hs = -1, ox, oy;
    for (i = 0; i < w.levels; i++) {
        ox = floor(c.x / (size * 2)) * size * 2 - c.x;
        oy = floor(c.y / (size * 2)) * size * 2 - c.y;
        shader_set_uniform_f(u.vlevel, size, ox, oy, half);
        shader_set_uniform_f(u.hole, hx, hy, hs, 0);
        vertex_submit(i == 0 ? w.__mesh.full : w.__mesh.ring, pr_trianglelist, tile);
        hx = ox; hy = oy; hs = half * size;
        size *= 2;
    }
    shader_reset();
    matrix_set(matrix_world, old_world);
    matrix_set(matrix_view, old_view);
    gpu_pop_state();
    if (old_shader != -1) shader_set(old_shader);
    return true;
}

/// @func water_prepare(water, draw)
/// @desc Makes the pictures of what is mirrored in the water and of what lies in it. Call it with your camera set, before you draw the scene. draw is a
/// function(pass) that draws your models with their shaders: pass is "reflection" (what stands above the water, seen in the mirror) or "underwater"
/// (what lies in it). It must not set another camera. Leave out in it what isn't needed. Without water_prepare the water mirrors only the sky's
/// colours and is see-through. water.reflections and water.underwater turn each one off.
/// @returns {bool} false when it couldn't
function water_prepare(water, draw) {
    if (!is_instanceof(water, __Water) || water.destroyed || !__water_callable(draw)) return false;
    var w = water, c = __water_camera(), view = matrix_get(matrix_view), projection = matrix_get(matrix_projection), world = matrix_get(matrix_world), cull = gpu_get_cullmode();
    var below = c.z < w.level + w.__top && c.z < water_get_height(w, c.x, c.y);
    w.__seen = { reflection: false, underwater: false, below: below };
    if (w.reflections && __water_view(w, "reflection", c.width * w.reflection_scale, c.height * w.reflection_scale)) {
        // from below, this picture is what stands over the water, not mirrored
        var v = below ? view : matrix_multiply([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, -1, 0, 0, 0, 2 * w.level, 1], view);
        surface_set_target(w.__views.reflection);
        draw_clear_alpha(c_black, 0);
        matrix_set(matrix_view, v);
        matrix_set(matrix_projection, __water_clip(projection, v, w.level - 0.02 * w.wave_height - 0.01 * w.cell, 1));
        matrix_set(matrix_world, matrix_build_identity());
        if (!below && cull != cull_noculling) gpu_set_cullmode(cull == cull_clockwise ? cull_counterclockwise : cull_clockwise);
        water.pass_eye = [c.x, c.y, below ? c.z : 2 * w.level - c.z];
        draw("reflection");
        shader_reset();
        gpu_set_cullmode(cull);
        surface_reset_target();
        w.__seen.reflection = true;
    }
    // VMware's virtual graphics card on Linux keeps showing the old content of this surface, so there it is made new each time
    if (__water_stale_surfaces() && surface_exists(w.__views.underwater)) { surface_free(w.__views.underwater); w.__views.underwater = -1; }
    if (w.underwater && !below && __water_view(w, "underwater", c.width * w.underwater_scale, c.height * w.underwater_scale)) {
        surface_set_target(w.__views.underwater);
        draw_clear_alpha(c_black, 0);
        matrix_set(matrix_view, view);
        matrix_set(matrix_projection, __water_clip(projection, view, w.level + w.wave_height * 0.45 + 0.05 * w.cell, -1));
        matrix_set(matrix_world, matrix_build_identity());
        water.pass_eye = [c.x, c.y, c.z];
        draw("underwater");
        shader_reset();
        gpu_set_cullmode(cull);
        surface_reset_target();
        w.__seen.underwater = true;
    }
    matrix_set(matrix_view, view);
    matrix_set(matrix_projection, projection);
    matrix_set(matrix_world, world);
    return true;
}

/// Is this a graphics driver that shows old content? Asked once. When Linux doesn't say which one it is, better safe: a new surface costs little.
function __water_stale_surfaces() {
    static answer = undefined;
    if (is_undefined(answer)) {
        answer = false;
        if (os_type == os_linux) {
            var info = os_get_info(), vendor = undefined;
            if (ds_exists(info, ds_type_map)) {
                vendor = info[? "gl_vendor_string"];
                ds_map_destroy(info);
            }
            answer = !is_string(vendor) || string_pos("VMware", vendor) > 0;
        }
    }
    return answer;
}

/// @func water_is_under(water)
/// @desc Whether the camera that is set now is under the water: then draw your own models with shd_water_model, or with fog in the water's colour.
/// @returns {bool}
function water_is_under(water) {
    if (!is_instanceof(water, __Water)) return false;
    var c = __water_camera();
    return c.z < water_get_height(water, c.x, c.y);
}

/// @func water_fog_colour(water)
/// @desc The colour that far things under water fade to, as [red, green, blue] from 0 to 1. While the camera is under water, clear the screen with it
/// instead of drawing your sky (times 1.1, as shd_water_model does for what is as high as the camera).
/// @returns {array}
function water_fog_colour(water) {
    if (!is_instanceof(water, __Water)) return [0, 0, 0];
    var w = water, k = max(0, w.sun[2]) / max(0.0001, sqrt(w.sun[0] * w.sun[0] + w.sun[1] * w.sun[1] + w.sun[2] * w.sun[2])) * w.sun_power, d = w.colour_deep, s = w.colour_shallow;
    return [
        lerp(colour_get_red(d), colour_get_red(s), 0.22) / 255 * (w.sun_colour[0] * k + (w.sky_horizon[0] + w.sky_zenith[0]) * 0.35),
        lerp(colour_get_green(d), colour_get_green(s), 0.30) / 255 * (w.sun_colour[1] * k + (w.sky_horizon[1] + w.sky_zenith[1]) * 0.35),
        lerp(colour_get_blue(d), colour_get_blue(s), 0.30) / 255 * (w.sun_colour[2] * k + (w.sky_horizon[2] + w.sky_zenith[2]) * 0.35)
    ];
}

/// @func water_model_shader(water, [pass])
/// @desc Sets shd_water_model: a simple shader for your models (position, normal, colour, texture; or build them with water_model_format) with sun, sky
/// light, light patterns under water and the water's colour with depth. Then vertex_submit your models, then shader_reset. pass is what water_prepare gave
/// your function, or "" in the scene itself. Set water.models_fade to true when all things in the water are drawn with it.
function water_model_shader(water, pass = "") {
    if (!is_instanceof(water, __Water)) return;
    var w = water, kit = __water_kit(), u = kit.model, c, a = __water_absorb(w), k, under;
    __water_caustics(w.time);
    if (pass == "") {
        c = __water_camera();
        under = c.z < w.level + w.__top && c.z < water_get_height(w, c.x, c.y);
        c = [c.x, c.y, c.z];
    }
    else {
        c = w.pass_eye;
        under = false;
    }
    shader_set(shd_water_model);
    gpu_set_tex_repeat(true);
    gpu_set_tex_filter(true);
    shader_set_uniform_f(u.eye, c[0], c[1], c[2]);
    k = 1 / max(0.0001, sqrt(w.sun[0] * w.sun[0] + w.sun[1] * w.sun[1] + w.sun[2] * w.sun[2]));
    shader_set_uniform_f(u.sun, w.sun[0] * k, w.sun[1] * k, w.sun[2] * k);
    shader_set_uniform_f(u.sun_colour, w.sun_colour[0] * w.sun_power, w.sun_colour[1] * w.sun_power, w.sun_colour[2] * w.sun_power);
    shader_set_uniform_f(u.horizon, w.sky_horizon[0], w.sky_horizon[1], w.sky_horizon[2]);
    shader_set_uniform_f(u.zenith, w.sky_zenith[0], w.sky_zenith[1], w.sky_zenith[2]);
    shader_set_uniform_f(u.shallow, a[0], a[1], a[2]);
    shader_set_uniform_f(u.deep, colour_get_red(w.colour_deep) / 255, colour_get_green(w.colour_deep) / 255, colour_get_blue(w.colour_deep) / 255);
    var fog = water_fog_colour(w);
    shader_set_uniform_f(u.fog, fog[0], fog[1], fog[2]);
    shader_set_uniform_f(u.water, w.level, w.caustics, 1 / max(0.0001, w.caustics_size), under ? 1 : 0);
    shader_set_uniform_f(u.haze, under || pass == "underwater" ? 0 : w.haze, pass == "underwater" ? 1 : 0, w.__top, 0);
    texture_set_stage(u.s_caustics, surface_get_texture(kit.caustics_surface));
}

/// @func water_model_format()
/// @desc The vertex format of shd_water_model: position (3D), normal, colour, texture coordinates. Don't delete it.
function water_model_format() {
    static format = undefined;
    if (is_undefined(format)) {
        vertex_format_begin();
        vertex_format_add_position_3d();
        vertex_format_add_normal();
        vertex_format_add_colour();
        vertex_format_add_texcoord();
        format = vertex_format_end();
    }
    return format;
}

// ---- Inside ----------------------------------------------------------------------------------------------------------

/// @ignore 1 where a picture's first row is at the lower end of the screen's y, -1 on Direct3D
function __water_up() {
    static up = (os_type == os_windows && os_browser == browser_not_a_browser) ? -1 : 1;
    return up;
}

/// @ignore the camera that is set now
function __water_camera() {
    var v = matrix_get(matrix_view), p = matrix_get(matrix_projection), t = surface_get_target(), r = {};
    if (t == -1 || !surface_exists(t)) t = application_surface;
    r.width = surface_exists(t) ? surface_get_width(t) : window_get_width();
    r.height = surface_exists(t) ? surface_get_height(t) : window_get_height();
    r.x = -(v[12] * v[0] + v[13] * v[1] + v[14] * v[2]);
    r.y = -(v[12] * v[4] + v[13] * v[5] + v[14] * v[6]);
    r.z = -(v[12] * v[8] + v[13] * v[9] + v[14] * v[10]);
    r.pixel = 2 / max(0.0001, abs(p[5]) * r.height);
    // a camera without perspective, as in games seen from above: a pixel is as large everywhere
    if (p[11] == 0) r.pixel /= max(1, abs(r.z));
    r.fx = v[2]; r.fy = v[6]; r.fz = v[10];     // where it looks
    return r;
}

/// @ignore what one unit of water takes from the light
function __water_absorb(w) {
    var k = 1 / max(0.0001, w.clearness);
    return [-ln(clamp(colour_get_red(w.colour_shallow) / 255, 0.02, 0.98)) * k * 1.5, -ln(clamp(colour_get_green(w.colour_shallow) / 255, 0.02, 0.96)) * k * 1.5, -ln(clamp(colour_get_blue(w.colour_shallow) / 255, 0.02, 0.96)) * k * 1.5];
}

/// @ignore a projection whose near plane is the water: nothing on the other side is drawn, with any shader. side 1 keeps what is above, -1 below.
function __water_clip(p, v, height, side) {
    // the plane (0, 0, side, -side * height) seen from the camera
    var a = v[8] * side, b = v[9] * side, c = v[10] * side, d = -side * height - (v[12] * a + v[13] * b + v[14] * c), r = [], k;
    array_copy(r, 0, p, 0, 16);
    if (d > -0.0001) return r;          // the camera is on the side that stays: a near plane can't be behind it
    // the far corner opposite to the plane, back in the camera's space (a usual projection, also mirrored or off the middle)
    var qx = (sign(a) * sign(p[0]) - p[8] * sign(p[11])) / p[0], qy = (sign(b) * sign(p[5]) - p[9] * sign(p[11])) / p[5], qz = sign(p[11]);
    var far = p[14] != 0 ? (abs(p[11] - p[10]) > 0.0000001 ? p[14] / (p[11] - p[10]) : 1000000) : 1000000, dot4, qw;
    qw = 1 / max(0.000001, abs(far));
    dot4 = a * qx + b * qy + c * qz + d * qw;
    if (abs(dot4) < 0.0000001) return r;
    if (__water_up() < 0) {
        // Direct3D: depth from 0 to 1
        k = 1 / dot4;
        r[2] = a * k; r[6] = b * k; r[10] = c * k; r[14] = d * k;
    }
    else {
        // OpenGL: from -1 to 1
        k = 2 / dot4;
        r[2] = a * k - p[3]; r[6] = b * k - p[7]; r[10] = c * k - p[11]; r[14] = d * k - p[15];
    }
    return r;
}

/// @ignore a picture of the right size. Returns false when there is none
function __water_view(w, name, width, height) {
    width = max(16, round(width));
    height = max(16, round(height));
    var s = w.__views[$ name];
    if (surface_exists(s) && (surface_get_width(s) != width || surface_get_height(s) != height)) surface_free(s);
    if (!surface_exists(s)) {
        s = surface_create(width, height);
        w.__views[$ name] = s;
    }
    return surface_exists(s);
}

/// @ignore the grid around the camera: a full square, and a ring for the coarser levels
function __water_mesh(w) {
    static format = undefined;
    if (is_undefined(format)) {
        vertex_format_begin();
        vertex_format_add_position_3d();
        format = vertex_format_end();
    }
    if (!is_undefined(w.__mesh)) return;
    var n = w.cells / 2, q = n / 2, full = vertex_create_buffer(), ring = vertex_create_buffer(), i, j, b, t;
    vertex_begin(full, format);
    vertex_begin(ring, format);
    for (j = -n; j < n; j++) for (i = -n; i < n; i++) {
        // the ring's hole is a step smaller than the level in it, on the sides where that can lie
        t = (i >= -q + 1 && i < q && j >= -q + 1 && j < q) ? 1 : 2;
        b = full;
        repeat (t) {
            vertex_position_3d(b, i, j, 0); vertex_position_3d(b, i + 1, j, 0); vertex_position_3d(b, i, j + 1, 0);
            vertex_position_3d(b, i, j + 1, 0); vertex_position_3d(b, i + 1, j, 0); vertex_position_3d(b, i + 1, j + 1, 0);
            b = ring;
        }
    }
    vertex_end(full);
    vertex_end(ring);
    vertex_freeze(full);
    vertex_freeze(ring);
    w.__mesh = { full: full, ring: ring };
}

/// @ignore the parts all waters share
function __water_kit() {
    static kit = undefined;
    if (!is_undefined(kit)) return kit;
    var at = function(s, n) { return shader_get_uniform(s, n); }, smp = function(s, n) { return shader_get_sampler_index(s, n); }, s = shd_water, m = shd_water_model;
    kit = { tile_surface: -1, caustics_surface: -1, caustics_time: undefined };
    kit.water = {
        vwave: at(s, "u_vWave"), vlevel: at(s, "u_vLevel"), vshape: at(s, "u_vShape"), fwave: at(s, "u_fWave"), fshape: at(s, "u_fShape"), hole: at(s, "u_hole"), area: at(s, "u_area"),
        tile: at(s, "u_tile"), tile_size: at(s, "u_tile_size"), look: at(s, "u_look"), shore: at(s, "u_shore"), ground: at(s, "u_ground"), ground_on: at(s, "u_ground_on"),
        ripple: at(s, "u_ripple"), ripple_on: at(s, "u_ripple_on"), screen: at(s, "u_screen"), shallow: at(s, "u_shallow"), deep: at(s, "u_deep"), fog: at(s, "u_fog"), glow_colour: at(s, "u_glow_colour"),
        sun: at(s, "u_sun"), sun_colour: at(s, "u_sun_colour"), horizon: at(s, "u_horizon"), zenith: at(s, "u_zenith"), haze: at(s, "u_haze"),
        s_reflection: smp(s, "u_reflection"), s_underwater: smp(s, "u_underwater"), s_ground: smp(s, "u_ground_map"), s_ripple: smp(s, "u_ripple_map"), s_caustics: smp(s, "u_caustics")
    };
    kit.model = {
        eye: at(m, "u_eye"), sun: at(m, "u_sun"), sun_colour: at(m, "u_sun_colour"), horizon: at(m, "u_horizon"), zenith: at(m, "u_zenith"), shallow: at(m, "u_shallow"), deep: at(m, "u_deep"), fog: at(m, "u_fog"),
        water: at(m, "u_water"), haze: at(m, "u_haze"), s_caustics: smp(m, "u_caustics")
    };
    return kit;
}

/// @ignore the camera's matrices, or puts them back: a change of target changes them
function __water_matrices(old = undefined) {
    if (is_undefined(old)) return [matrix_get(matrix_view), matrix_get(matrix_projection), matrix_get(matrix_world)];
    matrix_set(matrix_view, old[0]);
    matrix_set(matrix_projection, old[1]);
    matrix_set(matrix_world, old[2]);
    return old;
}

/// @ignore draws one picture into another with a shader that is already set
function __water_pass(to, from) {
    surface_set_target(to);
    draw_surface_stretched(from, 0, 0, surface_get_width(to), surface_get_height(to));
    surface_reset_target();
}

/// @ignore the pattern of small waves and foam: made again when it was lost
function __water_tile() {
    var kit = __water_kit();
    if (surface_exists(kit.tile_surface)) return kit.tile_surface;
    var s = surface_create(512, 512), white = surface_create(8, 8), old = __water_matrices();
    matrix_set(matrix_world, matrix_build_identity());
    gpu_push_state();
    gpu_set_blendenable(false);
    gpu_set_alphatestenable(false);
    gpu_set_ztestenable(false);
    gpu_set_cullmode(cull_noculling);
    surface_set_target(white);
    draw_clear(c_white);
    surface_reset_target();
    shader_set(shd_water_tile);
    __water_pass(s, white);
    shader_reset();
    gpu_pop_state();
    __water_matrices(old);
    surface_free(white);
    kit.tile_surface = s;
    return s;
}

/// @ignore the light patterns of this moment
function __water_caustics(time) {
    var kit = __water_kit(), fresh = !surface_exists(kit.caustics_surface);
    if (!fresh && kit.caustics_time == time) return;
    if (fresh) kit.caustics_surface = surface_create(256, 256);
    kit.caustics_time = time;
    var old = __water_matrices(), shader = shader_current();
    __water_tile();
    matrix_set(matrix_world, matrix_build_identity());
    gpu_push_state();
    gpu_set_blendenable(false);
    gpu_set_alphatestenable(false);
    gpu_set_ztestenable(false);
    gpu_set_cullmode(cull_noculling);
    shader_set(shd_water_caustics);
    shader_set_uniform_f(shader_get_uniform(shd_water_caustics, "u_now"), time mod 1000, 0.30);
    __water_pass(kit.caustics_surface, kit.tile_surface);
    shader_reset();
    gpu_pop_state();
    __water_matrices(old);
    if (shader != -1) shader_set(shader);
}

/// @ignore the depth map as a picture: fine steps near the shore, coarse ones where it is deep
function __water_ground_picture(w) {
    var g = w.__ground;
    if (is_undefined(g)) return;
    var n = g.size, i, d, v;
    if (g.buffer < 0 || g.level != w.level) {
        var most = 0.001;
        for (i = 0; i < n * n; i++) most = max(most, abs(w.level - g.heights[i]));
        g.range = min(most, w.clearness * 12 + w.shore_width * 4);
        if (g.buffer >= 0) buffer_delete(g.buffer);
        g.buffer = buffer_create(n * n * 4, buffer_fixed, 1);
        g.level = w.level;
        for (i = 0; i < n * n; i++) {
            d = clamp((w.level - g.heights[i]) / g.range, -1, 1);
            v = (sign(d) * sqrt(abs(d)) * 0.5 + 0.5) * 255 + (((i * 7919) mod 97) / 97 - 0.5) * 0.9;
            v = clamp(round(v), 0, 255);
            buffer_write(g.buffer, buffer_u32, 0xff000000 | (v * 0x010101));
        }
        if (surface_exists(g.surface)) surface_free(g.surface);
    }
    if (!surface_exists(g.surface)) {
        g.surface = surface_create(n, n);
        buffer_set_surface(g.buffer, g.surface, 0);
    }
}

/// @ignore moves splashes and foam on, 60 steps for each second
function __water_ripple_steps(w, c) {
    if (w.ripple_size <= 0) return;
    var n = w.__ripple_res, texel = w.ripple_size / n, r = w.__ripple_on, i, fresh = false;
    // the square's place: whole texels, so that nothing blurs when it moves
    var mx, my;
    if (is_array(w.__ripple_at)) { mx = w.__ripple_at[0]; my = w.__ripple_at[1]; }
    else {
        var ahead = w.ripple_size * 0.35, len = max(0.0001, sqrt(c.fx * c.fx + c.fy * c.fy));
        mx = c.x + c.fx / len * ahead;
        my = c.y + c.fy / len * ahead;
    }
    var left = floor(mx / texel - n / 2), top = floor(my / texel - n / 2);
    if (is_undefined(r)) {
        r = { surfaces: array_create(5, -1), at: 0, map_at: 3, col: left, row: top, left: left * texel, top: top * texel };
        w.__ripple_on = r;
        fresh = true;
    }
    for (i = 0; i < 5; i++) if (!surface_exists(r.surfaces[i])) { r.surfaces[i] = surface_create(n, n); fresh = true; }
    var old = __water_matrices(), shader = shader_current();
    matrix_set(matrix_world, matrix_build_identity());
    gpu_push_state();
    gpu_set_ztestenable(false);
    gpu_set_cullmode(cull_noculling);
    gpu_set_alphatestenable(false);
    gpu_set_tex_repeat(false);
    if (fresh) {
        gpu_set_blendenable(false);
        for (i = 0; i < 5; i++) {
            surface_set_target(r.surfaces[i]);
            // height 0 in 16 bits is 128 and 0; foam and pushes start empty
            if (i < 2) draw_clear_alpha(make_colour_rgb(128, 0, 128), 0);
            else draw_clear_alpha(i == 2 ? c_black : make_colour_rgb(128, 128, 128), 0);
            surface_reset_target();
        }
        r.col = left; r.row = top;
    }
    var steps = min(4, floor(w.__ripple_time * 60));
    w.__ripple_time = min(w.__ripple_time - steps / 60, 1 / 60);
    var stamps = w.__stamps, count = array_length(stamps);
    if (steps > 0) for (i = 0; i < steps; i++) {
        var dx = left - r.col, dy = top - r.row, a = r.at, b = 1 - a, m = r.map_at, m2 = m == 3 ? 4 : 3, s, q, k;
        r.col = left; r.row = top;
        r.left = left * texel; r.top = top * texel;
        // pushes: red down, green up, blue foam
        surface_set_target(r.surfaces[2]);
        draw_clear_alpha(c_black, 0);
        if (i == 0 && count > 0) {
            gpu_set_blendenable(true);
            gpu_set_blendmode_ext(bm_one, bm_one);
            gpu_set_tex_filter(true);
            for (k = 0; k < count; k++) {
                s = stamps[k];
                q = max(s[2] / texel, 1);
                __water_stamp((s[0] - r.left) / texel, (s[1] - r.top) / texel, q, make_colour_rgb(max(0, s[3]) * 255, max(0, -s[3]) * 255, s[4] * 255));
            }
        }
        surface_reset_target();
        gpu_set_blendenable(false);
        gpu_set_tex_filter(false);
        shader_set(shd_water_ripple);
        shader_set_uniform_f(shader_get_uniform(shd_water_ripple, "u_way"), 1 / n, 1 / n, dx, dy);
        shader_set_uniform_f(shader_get_uniform(shd_water_ripple, "u_calm"), clamp(sqr(w.ripple_speed / 60 / texel), 0.02, 0.48), 0.994);
        texture_set_stage(shader_get_sampler_index(shd_water_ripple, "u_push"), surface_get_texture(r.surfaces[2]));
        __water_pass(r.surfaces[b], r.surfaces[a]);
        shader_set(shd_water_ripple_map);
        shader_set_uniform_f(shader_get_uniform(shd_water_ripple_map, "u_way"), 1 / n, 1 / n, dx, dy);
        shader_set_uniform_f(shader_get_uniform(shd_water_ripple_map, "u_foam"), 1 - 1 / (60 * max(0.05, w.ripple_foam_seconds) * 0.5), 6, 0.0045);
        texture_set_stage(shader_get_sampler_index(shd_water_ripple_map, "u_push"), surface_get_texture(r.surfaces[2]));
        texture_set_stage(shader_get_sampler_index(shd_water_ripple_map, "u_before"), surface_get_texture(r.surfaces[m]));
        __water_pass(r.surfaces[m2], r.surfaces[b]);
        shader_reset();
        r.at = b;
        r.map_at = m2;
    }
    if (steps > 0) w.__stamps = [];
    gpu_pop_state();
    __water_matrices(old);
    if (shader != -1) shader_set(shader);
}

/// @ignore a soft round spot, added to what is there
function __water_stamp(x, y, r, colour) {
    draw_primitive_begin(pr_trianglefan);
    draw_vertex_colour(x, y, colour, 1);
    for (var i = 0; i <= 12; i++) draw_vertex_colour(x + dcos(i * 30) * r, y + dsin(i * 30) * r, c_black, 1);
    draw_primitive_end();
}
