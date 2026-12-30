// GMWater: water seen from the side, for 2D games. A row of springs: things that fall in make waves, and things float on it. y goes down.

/// @func water_2d_create(x1, y1, x2, y2, [settings])
/// @desc A pool from (x1, y1), the left end of its surface, to (x2, y2), its lower right corner. settings, each optional: spacing (8: the distance between
/// its springs), speed (260: how fast waves run, in pixels each second), calm (0.9: how fast they die down, each second), pull (18: how fast the surface
/// goes back to its height), swell (2.5: the height of waves that are always there), swell_length (170), seed (1).
/// @returns {struct} the pool, or undefined when the size is wrong
function water_2d_create(x1, y1, x2, y2, settings = {}) {
    x1 = __water_number(x1, undefined); y1 = __water_number(y1, undefined); x2 = __water_number(x2, undefined); y2 = __water_number(y2, undefined);
    if (is_undefined(x1) || is_undefined(x2) || is_undefined(y1) || is_undefined(y2) || x2 <= x1 || y2 <= y1) return undefined;
    return new __Water2D(x1, y1, x2, y2, is_struct(settings) ? settings : {});
}

/// @func water_2d_destroy(pool)
function water_2d_destroy(pool) {
    if (!is_instanceof(pool, __Water2D)) return;
    if (pool.__mesh >= 0) vertex_delete_buffer(pool.__mesh);
    if (surface_exists(pool.__scene)) surface_free(pool.__scene);
    pool.__mesh = -1;
}

/// @func water_2d_update(pool, seconds)
/// @desc Moves its waves on. Call it once each step.
function water_2d_update(pool, seconds) {
    if (is_instanceof(pool, __Water2D)) pool.__update(__water_number(seconds, 0, 0, 0.25));
}

/// @func water_2d_splash(pool, x, width, speed)
/// @desc Something hits the surface at x: speed in pixels each second, above 0 pushes it down. Waves run out from there, and drops fly up when it is fast.
function water_2d_splash(pool, x, width, speed) {
    if (!is_instanceof(pool, __Water2D)) return;
    x = __water_number(x, 0); width = __water_number(width, 1, 0.001); speed = __water_number(speed, 0, -4000, 4000);
    with (pool) {
        var r = max(width / 2, spacing), a = max(0, floor((x - r - x1) / spacing)), b = min(count - 1, ceil((x + r - x1) / spacing)), i, d;
        for (i = a; i <= b; i++) {
            d = clamp(1 - sqr((x1 + i * spacing - x) / (r + spacing)), 0, 1);
            v[i] += speed * d;
            white[i] = min(1, white[i] + abs(speed) / 700 * d);
        }
        if (abs(speed) > 60 && x > x1 && x < x2) {
            var n = min(40, ceil(abs(speed) / 26 * drops_amount)), k = abs(speed);
            repeat (n) {
                if (array_length(drops) >= 400) break;
                d = __dice() * 2 - 1;
                i = -k * (0.35 + 0.75 * __dice()) * (1 - abs(d) * 0.45);
                array_push(drops, [x + d * r, water_2d_get_height(self, x + d * r) - 2, d * k * 0.45, i, 1.5 + 3 * __dice()]);
            }
        }
    }
}

/// @func water_2d_get_height(pool, x)
/// @desc The y of the surface at x now.
/// @returns {real}
function water_2d_get_height(pool, x) {
    if (!is_instanceof(pool, __Water2D)) return 0;
    var p = (clamp(__water_number(x, 0), pool.x1, pool.x2) - pool.x1) / pool.spacing, i = min(floor(p), pool.count - 2);
    return pool.y1 + lerp(pool.h[i] + pool.__swell(i), pool.h[i + 1] + pool.__swell(i + 1), p - i);
}

/// @func water_2d_get_slope(pool, x)
/// @desc How the surface leans at x, in degrees for image_angle.
/// @returns {real}
function water_2d_get_slope(pool, x) {
    if (!is_instanceof(pool, __Water2D)) return 0;
    var d = pool.spacing * 1.5;
    return point_direction(-d, water_2d_get_height(pool, x - d), d, water_2d_get_height(pool, x + d));
}

/// @func water_2d_inside(pool, x, y)
/// @desc How far this point is under the surface; 0 when it isn't in the water.
/// @returns {real}
function water_2d_inside(pool, x, y) {
    if (!is_instanceof(pool, __Water2D) || !(x >= pool.x1) || !(x <= pool.x2) || !(y <= pool.y2)) return 0;
    return max(0, y - water_2d_get_height(pool, x));
}

/// @func water_2d_draw(pool, [scene])
/// @desc Draws it over what is there. scene is the picture that sways and is mirrored in it: application_surface by itself; -1 for none (faster).
/// @returns {bool} false when it couldn't
function water_2d_draw(pool, scene = undefined) {
    if (!is_instanceof(pool, __Water2D) || pool.__mesh < 0) return false;
    static at = function(n) { return shader_get_uniform(shd_water_2d, n); };
    static u = { look: at("u_look"), view: at("u_view"), mirror: at("u_mirror"), shallow: at("u_shallow"), deep: at("u_deep"), scene: shader_get_sampler_index(shd_water_2d, "u_scene"), caustics: shader_get_sampler_index(shd_water_2d, "u_caustics") };
    var p = pool, old = shader_current(), have = false, w, hh, i;
    if (is_undefined(scene)) {
        // a copy: a picture can't be read while it is drawn to
        if (surface_exists(application_surface)) {
            w = surface_get_width(application_surface); hh = surface_get_height(application_surface);
            if (surface_exists(p.__scene) && (surface_get_width(p.__scene) != w || surface_get_height(p.__scene) != hh)) surface_free(p.__scene);
            if (!surface_exists(p.__scene)) p.__scene = surface_create(w, hh);
            surface_copy(p.__scene, 0, 0, application_surface);
            scene = p.__scene;
        }
        else scene = -1;
    }
    have = scene != -1 && surface_exists(scene);
    __water_tile();
    __water_caustics(p.time);
    var kit = __water_kit(), m = p.__mesh, n = p.count, q = p.y2 - p.y1, top, xx, x3, top2, g, g2, white = p.white, c = c_white;
    vertex_begin(m, p.__format());
    // near the surface a second row, so that foam keeps to it
    var band = min(q, 90);
    for (i = 0; i < n - 1; i++) {
        xx = p.x1 + i * p.spacing; x3 = min(p.x2, xx + p.spacing);
        top = p.y1 + p.h[i] + p.__swell(i); top2 = p.y1 + p.h[i + 1] + p.__swell(i + 1);
        g = make_colour_rgb(0, white[i] * 255, 0); g2 = make_colour_rgb(0, white[i + 1] * 255, 0);
        vertex_position_3d(m, xx, top, 0); vertex_colour(m, g, 1); vertex_texcoord(m, 0, xx);
        vertex_position_3d(m, x3, top2, 0); vertex_colour(m, g2, 1); vertex_texcoord(m, 0, x3);
        vertex_position_3d(m, xx, p.y1 + band, 0); vertex_colour(m, g, 1); vertex_texcoord(m, p.y1 + band - top, xx);
        vertex_position_3d(m, xx, p.y1 + band, 0); vertex_colour(m, g, 1); vertex_texcoord(m, p.y1 + band - top, xx);
        vertex_position_3d(m, x3, top2, 0); vertex_colour(m, g2, 1); vertex_texcoord(m, 0, x3);
        vertex_position_3d(m, x3, p.y1 + band, 0); vertex_colour(m, g2, 1); vertex_texcoord(m, p.y1 + band - top2, x3);
        if (band < q) {
            vertex_position_3d(m, xx, p.y1 + band, 0); vertex_colour(m, g, 1); vertex_texcoord(m, p.y1 + band - top, xx);
            vertex_position_3d(m, x3, p.y1 + band, 0); vertex_colour(m, g2, 1); vertex_texcoord(m, p.y1 + band - top2, x3);
            vertex_position_3d(m, xx, p.y2, 0); vertex_colour(m, c_black, 1); vertex_texcoord(m, q, xx);
            vertex_position_3d(m, xx, p.y2, 0); vertex_colour(m, c_black, 1); vertex_texcoord(m, q, xx);
            vertex_position_3d(m, x3, p.y1 + band, 0); vertex_colour(m, g2, 1); vertex_texcoord(m, p.y1 + band - top2, x3);
            vertex_position_3d(m, x3, p.y2, 0); vertex_colour(m, c_black, 1); vertex_texcoord(m, q, x3);
        }
    }
    vertex_end(m);
    var vp = matrix_multiply(matrix_get(matrix_view), matrix_get(matrix_projection));
    gpu_push_state();
    gpu_set_cullmode(cull_noculling);
    gpu_set_blendenable(true);
    gpu_set_blendmode_ext_sepalpha(bm_one, bm_inv_src_alpha, bm_one, bm_inv_src_alpha);
    gpu_set_tex_filter(true);
    gpu_set_tex_repeat(true);
    shader_set(shd_water_2d);
    shader_set_uniform_f(u.look, p.time mod 1000, p.clearness, p.light, p.pattern);
    shader_set_uniform_f(u.view, abs(vp[0]) * 0.5, abs(vp[5]) * 0.5, __water_up(), have ? 1 : 0);
    shader_set_uniform_f(u.mirror, p.mirror, p.mirror_depth, p.line, p.sway);
    shader_set_uniform_f(u.shallow, colour_get_red(p.colour_shallow) / 255, colour_get_green(p.colour_shallow) / 255, colour_get_blue(p.colour_shallow) / 255);
    shader_set_uniform_f(u.deep, colour_get_red(p.colour_deep) / 255, colour_get_green(p.colour_deep) / 255, colour_get_blue(p.colour_deep) / 255);
    texture_set_stage(u.scene, surface_get_texture(have ? scene : kit.tile_surface));
    texture_set_stage(u.caustics, surface_get_texture(kit.caustics_surface));
    vertex_submit(m, pr_trianglelist, surface_get_texture(kit.tile_surface));
    shader_reset();
    gpu_set_blendmode(bm_normal);
    var d, dn = array_length(p.drops), old_colour = draw_get_colour(), old_alpha = draw_get_alpha();
    draw_set_colour(merge_colour(p.colour_shallow, c_white, 0.65));
    draw_set_alpha(0.85);
    for (i = 0; i < dn; i++) {
        d = p.drops[i];
        draw_circle(d[0], d[1], d[4], false);
    }
    draw_set_colour(old_colour);
    draw_set_alpha(old_alpha);
    gpu_pop_state();
    if (old != -1) shader_set(old);
    return true;
}

/// @ignore
function __Water2D(_x1, _y1, _x2, _y2, settings) constructor {
    static take = function(s, name, other_value, low, high) {
        return variable_struct_exists(s, name) ? __water_number(variable_struct_get(s, name), other_value, low, high) : other_value;
    };
    x1 = _x1; y1 = _y1; x2 = _x2; y2 = _y2;
    var want = take(settings, "spacing", 8, 0.0001, 1000000);
    count = clamp(ceil((x2 - x1) / want) + 1, 3, 4097);
    spacing = (x2 - x1) / (count - 1);
    speed = take(settings, "speed", 260, 0, 1000000);
    calm = take(settings, "calm", 0.9, 0, 100);
    pull = take(settings, "pull", 18, 0, 1000);
    swell = take(settings, "swell", 2.5, 0, 1000000);
    swell_length = take(settings, "swell_length", 170, 0.001, 1000000);
    // the look
    colour_shallow = #52c8d8;
    colour_deep = #0a3a66;
    clearness = 190;                    // pixels until it is mostly its deep colour
    light = 1;
    pattern = 90;                       // size of its patterns
    mirror = 0.45;
    mirror_depth = 60;
    line = 3;                           // the bright edge
    sway = 9;                           // pixels
    drops_amount = 1;
    time = 0;
    h = array_create(count, 0);         // springs: how far down, how fast, how white
    v = array_create(count, 0);
    white = array_create(count, 0);
    drops = [];                         // x, y, speeds, size
    __left = 0;
    __rng = max(1, floor(take(settings, "seed", 1, 1, 2000000000)));
    __mesh = vertex_create_buffer();
    __scene = -1;
    static __dice = function() {
        __rng = (__rng * 16807) mod 2147483647;
        return __rng / 2147483647;
    };
    static __format = function() {
        static format = undefined;
        if (is_undefined(format)) {
            vertex_format_begin();
            vertex_format_add_position_3d();
            vertex_format_add_colour();
            vertex_format_add_texcoord();
            format = vertex_format_end();
        }
        return format;
    };
    static __swell = function(i) {
        var p = i * spacing / swell_length * 2 * pi;
        return swell * (sin(p - time * 1.7) * 0.6 + sin(p * 1.73 + time * 1.3 + 1) * 0.3 + sin(p * 3.1 - time * 2.9) * 0.15);
    };
    static __update = function(dt) {
        time += dt;
        // fixed small steps: the same waves at 30, 60 and 120 pictures a second, and never unstable
        var most = min(1 / 120, speed > 0 ? spacing / speed * 0.7 : 1), k, keep, i, i2, n = count, a = h, b = v, c, fade, d;
        __left += dt;
        var steps = floor(__left / most + 0.000001);
        if (steps > 400) { steps = 400; __left = steps * most; }
        __left = max(0, __left - steps * most);
        k = sqr(speed / spacing) * most;
        c = pull * most;
        keep = exp(-calm * most);
        repeat (steps) {
            b[0] = (b[0] + (a[1] - a[0]) * k - a[0] * c) * keep;
            for (i = 1; i < n - 1; i++) b[i] = (b[i] + (a[i - 1] + a[i + 1] - 2 * a[i]) * k - a[i] * c) * keep;
            b[n - 1] = (b[n - 1] + (a[n - 2] - a[n - 1]) * k - a[n - 1] * c) * keep;
            for (i = 0; i < n; i++) a[i] += b[i] * most;
        }
        fade = exp(-dt * 0.9);
        for (i = 0; i < n; i++) white[i] *= fade;
        for (i = array_length(drops) - 1; i >= 0; i--) {
            d = drops[i];
            d[3] += 1100 * dt;
            d[0] += d[2] * dt;
            d[1] += d[3] * dt;
            if (d[3] > 0 && (d[1] > water_2d_get_height(self, d[0]) || d[1] > y2)) {
                if (d[0] > x1 && d[0] < x2) {
                    i2 = clamp(round((d[0] - x1) / spacing), 0, n - 1);
                    v[i2] += min(60, d[3] * 0.06) * d[4] / 3;
                    white[i2] = min(1, white[i2] + 0.05);
                }
                array_delete(drops, i, 1);
            }
        }
    };
}
