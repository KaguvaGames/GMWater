// What the large scenes share: the light of shd_demo_model with a shadow picture, spray, glow, rays from the sun and the last touch.

/// A camera's way through keys: [time, number, number...]. Smooth, without stops.
function demo_keys(keys, time) {
    var k = 0, n = array_length(keys), r = [], i, a, b, c, d, s, m1, m2;
    while (k < n - 2 && keys[k + 1][0] <= time) k++;
    a = keys[max(0, k - 1)]; b = keys[k]; c = keys[k + 1]; d = keys[min(n - 1, k + 2)];
    s = clamp((time - b[0]) / (c[0] - b[0]), 0, 1);
    for (i = 1; i < array_length(b); i++) {
        m1 = (c[i] - a[i]) / max(0.01, c[0] - a[0]) * (c[0] - b[0]);
        m2 = (d[i] - b[i]) / max(0.01, d[0] - b[0]) * (c[0] - b[0]);
        r[i - 1] = (2 * s * s * s - 3 * s * s + 1) * b[i] + (s * s * s - 2 * s * s + s) * m1 + (3 * s * s - 2 * s * s * s) * c[i] + (s * s * s - s * s) * m2;
    }
    return r;
}

/// A surface of this size: the old one, when it still fits.
function demo_canvas(s, w, h) {
    if (surface_exists(s) && (surface_get_width(s) != w || surface_get_height(s) != h)) surface_free(s);
    return surface_exists(s) ? s : surface_create(w, h);
}

/// draw(solids, clear): solids(pass) submits the models, clear() what is seen through: rivers, beams.
function DemoStage(_water) constructor {
    water = _water;
    sky = new DemoSky();
    t = 0;
    eye = [0, -10, 5]; at = [0, 0, 0]; fov = 50; lean = 0;
    sea = true;                 // false: a scene without the large water
    flash = 0;                  // lightning
    wet = 0;                    // wet planks
    sway = 1;                   // how strongly leaves move
    lamp = [0, 0, -1000, 0];    // a warm light and how bright it is
    shadow_at = [0, 0, 0]; shadow_size = 60; shadow_far = 120;
    glow_from = 0.80; glow_power = 0.65; rays = 0.8; contrast = 1.06; colourful = 1.12; corners = 0.62;
    bursts = [];
    view = -1; glow = [-1, -1]; shadow = -1;
    light_matrix = matrix_build_identity();
    dice = new DemoDice(4242);
    u = {};
    var names = ["u_eye", "u_sun", "u_sun_colour", "u_horizon", "u_zenith", "u_shallow", "u_deep", "u_fog", "u_water", "u_haze", "u_lamp", "u_shade", "u_vMove", "u_vLight"], i;
    for (i = 0; i < array_length(names); i++) u[$ names[i]] = shader_get_uniform(shd_demo_model, names[i]);
    b = {};
    names = ["u_vFrom", "u_vGo", "u_vLine", "u_vHow", "u_vRight", "u_vUp", "u_tint"];
    for (i = 0; i < array_length(names); i++) b[$ names[i]] = shader_get_uniform(shd_demo_burst, names[i]);
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_colour();
    vertex_format_add_texcoord();
    flat_format = vertex_format_end();
    // the drops of one burst: only dice
    drops = vertex_create_buffer();
    vertex_begin(drops, flat_format);
    var q = [[-1, -1], [1, -1], [-1, 1], [-1, 1], [1, -1], [1, 1]], px, py, pz, c, a, k;
    repeat (1100) {
        px = dice.roll(); py = sqrt(dice.roll()); pz = dice.roll();
        c = make_colour_rgb(dice.roll(0, 255), dice.roll(0, 255), dice.roll(0, 255)); a = dice.roll();
        for (k = 0; k < 6; k++) { vertex_position_3d(drops, px, py, pz); vertex_colour(drops, c, a); vertex_texcoord(drops, q[k][0], q[k][1]); }
    }
    vertex_end(drops);
    vertex_freeze(drops);
    ribbon = vertex_create_buffer();

    /// Spray: from a place, up with a speed. more, each optional: vx, vy, out, line ([x, y, z]), wide, size, life, weight, air, thick, tint ([r, g, b])
    static burst = function(bx, by, bz, up, more = {}) {
        var o = { x: bx, y: by, z: bz, vx: 0, vy: 0, vz: up, out: up * 0.35, line: [0, 0, 0], wide: 0.5, size: 1, life: 2, weight: 9.81, air: 0.6, thick: 0.5, tint: [1, 1, 1], age: 0 }, names = variable_struct_get_names(more), i;
        for (i = 0; i < array_length(names); i++) o[$ names[i]] = more[$ names[i]];
        if (array_length(bursts) >= 40) array_delete(bursts, 0, 1);
        array_push(bursts, o);
        return o;
    };
    static step = function(dt) {
        t += dt;
        sky.time += dt;
        sky.flash = flash;
        sky.to_water(water);
        for (var i = array_length(bursts) - 1; i >= 0; i--) {
            bursts[i].age += dt;
            if (bursts[i].age > bursts[i].life * 1.25) array_delete(bursts, i, 1);
        }
    };
    static set_shader = function(pass) {
        var w = water, e = pass == "" ? eye : w.pass_eye, a = __water_absorb(w), s = w.sun, k = 1 / sqrt(s[0] * s[0] + s[1] * s[1] + s[2] * s[2]), under = pass == "" && sea && water_is_under(w), d = w.colour_deep;
        shader_set(shd_demo_model);
        gpu_set_tex_repeat(true);
        gpu_set_tex_filter(true);
        shader_set_uniform_f(u.u_eye, e[0], e[1], e[2]);
        shader_set_uniform_f(u.u_sun, s[0] * k, s[1] * k, s[2] * k);
        shader_set_uniform_f_array(u.u_sun_colour, w.sun_colour);
        shader_set_uniform_f_array(u.u_horizon, w.sky_horizon);
        shader_set_uniform_f_array(u.u_zenith, w.sky_zenith);
        shader_set_uniform_f_array(u.u_shallow, a);
        shader_set_uniform_f(u.u_deep, colour_get_red(d) / 255, colour_get_green(d) / 255, colour_get_blue(d) / 255);
        shader_set_uniform_f_array(u.u_fog, water_fog_colour(w));
        shader_set_uniform_f(u.u_water, sea ? w.level : -60, w.caustics, 1 / w.caustics_size, under ? 1 : 0);
        shader_set_uniform_f(u.u_haze, under || pass == "underwater" ? 0 : w.haze, pass == "underwater" ? 1 : 0, wet, flash);
        shader_set_uniform_f(u.u_lamp, lamp[0], lamp[1], lamp[2], lamp[3]);
        shader_set_uniform_f(u.u_shade, surface_exists(shadow) ? 1 : 0, 1 / 2048, __water_up(), 0);
        shader_set_uniform_f(u.u_vMove, t, sway, 0.5, 0);
        shader_set_uniform_matrix_array(u.u_vLight, light_matrix);
        texture_set_stage(shader_get_sampler_index(shd_demo_model, "u_caustics"), surface_get_texture(__water_kit().caustics_surface));
        if (surface_exists(shadow)) texture_set_stage(shader_get_sampler_index(shd_demo_model, "u_shadow_map"), surface_get_texture(shadow));
    };
    /// one model at a place
    static put = function(model, matrix = undefined) {
        if (!is_undefined(matrix)) matrix_set(matrix_world, matrix);
        vertex_submit(model, pr_trianglelist, -1);
        if (!is_undefined(matrix)) matrix_set(matrix_world, matrix_build_identity());
    };
    static draw_world = function(pass) {
        var e = pass == "" ? eye : water.pass_eye;
        if (pass != "underwater" && !(pass == "" && sea && water_is_under(water))) sky.draw(e[0], e[1], e[2]);
        set_shader(pass);
        gpu_set_cullmode(cull_noculling);
        gpu_set_blendenable(false);
        solids(pass);
        gpu_set_blendenable(true);
        shader_reset();
        if (pass == "reflection" && is_callable(mirrored)) mirrored();
    };
    mirrored = undefined;       // lights that are seen in the mirror too
    solids = undefined;
    static draw_shadow = function() {
        if (!surface_exists(shadow)) shadow = surface_create(2048, 2048);
        var s = water.sun, up = __water_up() < 0 ? 1 : -1, k = shadow_far / sqrt(s[0] * s[0] + s[1] * s[1] + s[2] * s[2]), p = shadow_at;
        surface_set_target(shadow);
        draw_clear(c_white);
        matrix_set(matrix_view, matrix_build_lookat(p[0] + s[0] * k, p[1] + s[1] * k, p[2] + s[2] * k, p[0], p[1], p[2], 0, 0, 1));
        matrix_set(matrix_projection, matrix_build_projection_ortho(shadow_size, up * shadow_size, 1, shadow_far * 2));
        light_matrix = matrix_multiply(matrix_get(matrix_view), matrix_get(matrix_projection));
        shader_set(shd_demo_shadow);
        shader_set_uniform_f(shader_get_uniform(shd_demo_shadow, "u_vMove"), t, sway, 0.5, 0);
        gpu_set_blendenable(false);
        gpu_set_cullmode(cull_noculling);
        solids("shadow");
        gpu_set_blendenable(true);
        shader_reset();
        surface_reset_target();
    };
    static draw_bursts = function() {
        var n = array_length(bursts), i, o, v = matrix_get(matrix_view), h = water.sky_horizon, z = water.sky_zenith, s = water.sun_colour, l = [];
        if (n == 0) return;
        for (i = 0; i < 3; i++) l[i] = min(1.25, h[i] * 0.55 + z[i] * 0.25 + s[i] * 0.45 + flash * 0.6);
        shader_set(shd_demo_burst);
        shader_set_uniform_f(b.u_vRight, v[0], v[4], v[8]);
        shader_set_uniform_f(b.u_vUp, v[1], v[5], v[9]);
        for (i = 0; i < n; i++) {
            o = bursts[i];
            shader_set_uniform_f(b.u_vFrom, o.x, o.y, o.z, o.age);
            shader_set_uniform_f(b.u_vGo, o.vx, o.vy, o.vz, o.out);
            shader_set_uniform_f(b.u_vLine, o.line[0], o.line[1], o.line[2], o.wide);
            shader_set_uniform_f(b.u_vHow, o.size, o.life, o.weight, o.air);
            shader_set_uniform_f(b.u_tint, l[0] * o.tint[0], l[1] * o.tint[1], l[2] * o.tint[2], o.thick);
            vertex_submit(drops, pr_trianglelist, -1);
        }
        shader_reset();
    };
    /// Light that shines through the air: points [x, y, z, half width, strength], one colour. It is added to the picture.
    static shine = function(points, colour) {
        var v = matrix_get(matrix_view), ex = -(v[12] * v[0] + v[13] * v[1] + v[14] * v[2]), ey = -(v[12] * v[4] + v[13] * v[5] + v[14] * v[6]), ez = -(v[12] * v[8] + v[13] * v[9] + v[14] * v[10]);
        var i, j, k, p, q, r, n = array_length(points), sx = [], sy = [], sz = [], dx, dy, dz, lx, ly, lz, l, e, order = [0, 1, 2, 2, 1, 3];
        for (i = 0; i < n; i++) {
            // the ribbon's side: across the line and across the look
            p = points[max(0, i - 1)]; q = points[min(n - 1, i + 1)]; r = points[i];
            dx = q[0] - p[0]; dy = q[1] - p[1]; dz = q[2] - p[2];
            lx = r[0] - ex; ly = r[1] - ey; lz = r[2] - ez;
            sx[i] = dy * lz - dz * ly; sy[i] = dz * lx - dx * lz; sz[i] = dx * ly - dy * lx;
            l = sqrt(sx[i] * sx[i] + sy[i] * sy[i] + sz[i] * sz[i]);
            l = l > 0.0001 ? r[3] / l : 0;
            sx[i] *= l; sy[i] *= l; sz[i] *= l;
        }
        vertex_begin(ribbon, flat_format);
        // two halves with the middle between them: one wide piece would bend the bright line
        for (i = 0; i < n - 1; i++) for (k = 0; k < 12; k++) {
            j = i + (order[k mod 6] >> 1); e = (order[k mod 6] & 1) - (k div 6); r = points[j];
            vertex_position_3d(ribbon, r[0] + sx[j] * e, r[1] + sy[j] * e, r[2] + sz[j] * e);
            vertex_colour(ribbon, colour, clamp(r[4], 0, 1));
            vertex_texcoord(ribbon, e, 0);
        }
        vertex_end(ribbon);
        light_up();
    };
    /// A round glow
    static halo = function(hx, hy, hz, size, colour, strength) {
        var v = matrix_get(matrix_view), k, q = [[-1, -1], [1, -1], [-1, 1], [-1, 1], [1, -1], [1, 1]];
        vertex_begin(ribbon, flat_format);
        for (k = 0; k < 6; k++) {
            vertex_position_3d(ribbon, hx + (v[0] * q[k][0] + v[1] * q[k][1]) * size, hy + (v[4] * q[k][0] + v[5] * q[k][1]) * size, hz + (v[8] * q[k][0] + v[9] * q[k][1]) * size);
            vertex_colour(ribbon, colour, clamp(strength, 0, 1));
            vertex_texcoord(ribbon, q[k][0], q[k][1]);
        }
        vertex_end(ribbon);
        light_up();
    };
    static light_up = function() {
        gpu_push_state();
        gpu_set_zwriteenable(false);
        gpu_set_blendenable(true);
        gpu_set_cullmode(cull_noculling);
        gpu_set_blendmode_ext_sepalpha(bm_one, bm_one, bm_zero, bm_one);
        shader_set(shd_demo_spray);
        vertex_submit(ribbon, pr_trianglelist, -1);
        shader_reset();
        gpu_pop_state();
    };
    static draw = function(_solids, _clear = undefined) {
        solids = _solids;
        var w = surface_get_width(application_surface), h = surface_get_height(application_surface), i, S, under = false;
        gpu_push_state();
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        __water_caustics(water.time);
        draw_shadow();
        view = demo_canvas(view, w, h);
        surface_set_target(view);
        draw_clear(c_black);
        demo_camera(eye[0], eye[1], eye[2], at[0], at[1], at[2], fov, 5000, lean);
        if (sea) {
            water_prepare(water, method(self, draw_world));
            under = water_is_under(water);
            if (under) {
                var f = water_fog_colour(water);
                draw_clear(make_colour_rgb(min(255, f[0] * 280), min(255, f[1] * 280), min(255, f[2] * 280)));
            }
        }
        draw_world("");
        if (sea) water_draw(water);
        if (is_callable(_clear)) _clear();
        gpu_set_zwriteenable(false);
        gpu_set_blendenable(true);
        gpu_set_blendmode_ext_sepalpha(bm_one, bm_inv_src_alpha, bm_zero, bm_one);
        gpu_set_cullmode(cull_noculling);
        if (!under) draw_bursts();
        // where the sun is on the screen
        var v = matrix_get(matrix_view), p = matrix_get(matrix_projection), s = water.sun, sx = s[0] * v[0] + s[1] * v[4] + s[2] * v[8], sy = s[0] * v[1] + s[1] * v[5] + s[2] * v[9], sz = s[0] * v[2] + s[1] * v[6] + s[2] * v[10], ray = sz > 0.05 ? min(1, sz * 2) : 0;
        if (ray > 0) { sx = sx / sz * p[0] * 0.5 + 0.5; sy = sy / sz * p[5] * 0.5 * __water_up() + 0.5; }
        surface_reset_target();
        demo_flat();
        gpu_set_ztestenable(false);
        gpu_set_blendenable(false);
        gpu_set_tex_filter(true);
        gpu_set_tex_repeat(false);
        for (i = 0; i < 2; i++) glow[i] = demo_canvas(glow[i], w div 4, h div 4);
        for (i = 0; i < 2; i++) {
            surface_set_target(glow[i]);
            shader_set(shd_demo_glow);
            shader_set_uniform_f(shader_get_uniform(shd_demo_glow, "u_way"), i == 0 ? 5.2 / w : 0, i == 0 ? 0 : 5.2 / h, i == 0 ? glow_from : 0);
            draw_surface_stretched(i == 0 ? view : glow[0], 0, 0, w div 4, h div 4);
            shader_reset();
            surface_reset_target();
        }
        demo_flat();
        S = shd_demo_post;
        shader_set(S);
        texture_set_stage(shader_get_sampler_index(S, "u_glow"), surface_get_texture(glow[1]));
        shader_set_uniform_f(shader_get_uniform(S, "u_ray"), sx, sy, ray * (under ? 1.3 : rays), glow_power);
        shader_set_uniform_f(shader_get_uniform(S, "u_grade"), contrast, colourful, corners, under ? 1 : 0);
        shader_set_uniform_f(shader_get_uniform(S, "u_time"), t);
        draw_surface_stretched(view, 0, 0, DEMO_W, DEMO_H);
        shader_reset();
        gpu_pop_state();
    };
    static clean = function() {
        var i, m = [view, glow[0], glow[1], shadow];
        for (i = 0; i < 4; i++) if (surface_exists(m[i])) surface_free(m[i]);
        vertex_delete_buffer(drops);
        vertex_delete_buffer(ribbon);
        vertex_format_delete(flat_format);
        sky.clean();
    };
}
