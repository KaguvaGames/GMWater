// The showcase: a brig in a storm at sunset. The storm passes, an island comes out of the haze, and the camera dives under the ship.

function PageVoyage() : DemoPage() constructor {
    film_seconds = 28;
    shot_frames = 90;
    film = global.demo.film != "";
    t = 0;                              // where the story is, in seconds
    calm = 0;                           // 0 storm, 1 clear
    calm_to = 0;
    turn = 205; high = 8; distance = 40; dive = 0; dive_to = 0; last_x = 0; last_y = 0;
    sky = new DemoSky();
    water = water_create({ cells: 128 });
    water_preset(water, "storm");
    
    water.models_fade = true;
    water_ripples(water, 90, 512);
    water_set_ground(water, -330, -330, 330, 330, demo_ground, 256);
    ship = water_floater_create(water, 26, 9, { stiffness: 1.7, damping: 0.6, height: 0, lean: 0.85 });
    ship.x = -275; ship.y = 34;
    hull = demo_model(demo_ship_hull);
    more_sails = demo_model(demo_ship_other_sails);
    sails = [];
    for (var i = 0; i < 2; i++) for (var j = 0; j < 3; j++) {
        array_push(sails, demo_model(method({ i: i, j: j }, function(b) { demo_ship_sail(b, i, j); })));
    }
    island = demo_model(demo_island);
    garden = demo_model(demo_garden);
    reef = demo_model(function(b) { demo_reef(b, -112, 26); });
    fishes = [demo_model(function(b) { demo_fish(b, #f08020, #f8b040); }), demo_model(function(b) { demo_fish(b, #2060c8, #60c8f0); }), demo_model(function(b) { demo_fish(b, #e8c820, #f8f0a0); })];
    // rain: small ribbons in a box that goes with the camera
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_texcoord();
    rain_format = vertex_format_end();
    rain = vertex_create_buffer();
    vertex_begin(rain, rain_format);
    var D = new DemoDice(5), px, py, pz, q = [[-1, 0], [1, 0], [-1, 1], [-1, 1], [1, 0], [1, 1]];
    repeat (9000) {
        px = D.roll(); py = D.roll(); pz = D.roll();
        for (i = 0; i < 6; i++) { vertex_position_3d(rain, px, py, pz); vertex_texcoord(rain, q[i][0], q[i][1]); }
    }
    vertex_end(rain);
    vertex_freeze(rain);
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_colour();
    vertex_format_add_texcoord();
    puff_format = vertex_format_end();
    puffs = [];
    puff_buffer = vertex_create_buffer();
    dice = new DemoDice(77);
    view = -1; glow = [-1, -1]; shadow = -1;
    light_matrix = matrix_build_identity();
    eye = [0, 0, 5]; at = [0, 0, 0]; fov = 50; lean = 0;
    flash = 0; next_flash = 2.2;
    bow_was = 0;
    u = {};
    var names = ["u_eye", "u_sun", "u_sun_colour", "u_horizon", "u_zenith", "u_shallow", "u_deep", "u_fog", "u_water", "u_haze", "u_lamp", "u_shade", "u_vMove", "u_vLight"];
    for (i = 0; i < array_length(names); i++) u[$ names[i]] = shader_get_uniform(shd_demo_model, names[i]);
    if (!film) {
        demo_button(1020, 660, 110, "Storm", method(self, function() { calm_to = 0; dive_to = 0; }), method(self, function() { return calm_to == 0; }));
        demo_button(1140, 660, 110, "Calm", method(self, function() { calm_to = 1; }), method(self, function() { return calm_to == 1; }));
        demo_button(900, 660, 110, "Dive", method(self, function() { dive_to = 1 - dive_to; if (dive_to == 1) calm_to = 1; }), method(self, function() { return dive_to == 1; }));
        demo_button(620, 660, 270, "To the island", method(self, function() { ship.x = -118; ship.y = 34; calm_to = 1; calm = 1; }));
    }

    /// the film's camera: time, angle round the ship, distance, height, what it looks at (along the ship, height), field of view
    keys = [[0, 150, 40, 4.5, 2, 6, 46], [4, 172, 36, 4.2, 2, 6, 46], [8.5, 200, 40, 7, 2, 6, 48], [12, 214, 50, 13, 7, 5, 50], [16, 236, 46, 10, 6, 5, 50], [19.5, 262, 34, 5.0, 2, 4, 52], [22, 276, 22, 0.9, 1, 1.2, 56], [23.6, 284, 17, -1.7, 0.5, -0.8, 60], [28, 306, 15, -3.1, 0.5, 0.5, 64], [30, 316, 15, -3.2, 0.5, 0.9, 64]];
    // other cameras for single films: the weather stays, the ship begins elsewhere
    take = film ? global.demo.take : "";
    absolute = false;
    if (take == "storm") {
        film_seconds = 10; ship.x = -285;
        keys = [[0, 24, 33, 2.2, 3, 7, 50], [3, 40, 30, 2.6, 3, 6.5, 50], [6.5, 72, 27, 4.0, 3, 6, 52], [10, 112, 30, 6.5, 2, 6, 52], [12, 130, 32, 7, 2, 6, 52]];
        repeat (240) water_update(water, 1 / 60);
    }
    if (take == "lagoon") {
        film_seconds = 10; ship.x = -172; calm = 1;
        keys = [[0, 150, 46, 26, 6, 1, 50], [4, 176, 42, 20, 5, 2, 50], [10, 214, 36, 9, 3, 5, 52], [12, 222, 35, 8, 3, 5, 52]];
    }
    if (take == "dive") {
        film_seconds = 11; ship.x = -117; calm = 1;
        keys = [[0, 322, 13.5, -3.3, 1.5, -1.2, 66], [3.5, 300, 14, -3.1, 1, -0.6, 66], [7, 276, 16.5, -2.2, 0.5, 0.2, 62], [8.8, 266, 19, -0.3, 1, 1.5, 58], [10, 262, 22, 1.8, 2, 4, 54], [12, 256, 27, 4.0, 2, 6, 52]];
    }
    if (take == "beach") {
        // along the edge of the island, low over the water that runs up the sand
        film_seconds = 10; ship.x = -128; calm = 1; absolute = true;
        keys = [[0, -74, -22, 2.0, -34, 3, 55], [5, -70, -6, 1.5, -46, 16, 55], [10, -72, 10, 1.9, -60, 40, 54], [12, -73, 14, 2.0, -64, 46, 54]];
    }
    static key_at = function(time) {
        var k = 0, n = array_length(keys), r = [], i, a, b, c, d, s;
        while (k < n - 2 && keys[k + 1][0] <= time) k++;
        a = keys[max(0, k - 1)]; b = keys[k]; c = keys[k + 1]; d = keys[min(n - 1, k + 2)];
        s = clamp((time - b[0]) / (c[0] - b[0]), 0, 1);
        for (i = 1; i < 7; i++) {
            // through the keys without stops (Hermite, for keys at any distance)
            var m1 = (c[i] - a[i]) / max(0.01, c[0] - a[0]) * (c[0] - b[0]), m2 = (d[i] - b[i]) / max(0.01, d[0] - b[0]) * (c[0] - b[0]);
            r[i] = (2 * s * s * s - 3 * s * s + 1) * b[i] + (s * s * s - 2 * s * s + s) * m1 + (3 * s * s - 2 * s * s * s) * c[i] + (s * s * s - s * s) * m2;
        }
        return r;
    };
    static smooth = function(a, b, v) { v = clamp((v - a) / (b - a), 0, 1); return v * v * (3 - 2 * v); };
    static mix3 = function(a, b, k) { return [lerp(a[0], b[0], k), lerp(a[1], b[1], k), lerp(a[2], b[2], k)]; };

    static step = function(dt) {
        t += dt;
        if (take != "") calm = take == "storm" ? 0 : 1;
        else if (film) calm = smooth(8.2, 14.5, t);
        else calm = lerp(calm, calm_to, 1 - exp(-dt * 0.6));
        var k = calm, late = smooth(0.45, 1, k), i, p;
        // weather
        water_preset_mix(water, "storm", "tropical", k);
        if (k < 1) water_set_waves(water, lerp(7.5, water.wave_height, smooth(0, 1, k)), lerp(85, water.wave_length, k), 12);
        water.foam_from = lerp(0.86, 0.5, k);
        water.haze = lerp(0.0085, 0.0007, smooth(0.1, 0.9, k));
        water.roughness = lerp(0.16, 0.08, k);
        water.shore_foam = 0.9;
        water.shore_width = 1.1;
        water.clearness = lerp(3, 15, k);
        water.caustics = k;
        water.caustics_size = 7;
        sky.sun = mix3([0.93, 0.33, 0.085], [0.34, -0.62, 0.71], late * 0.999);
        sky.sun_colour = mix3(mix3([1.5, 0.70, 0.28], [1.3, 0.80, 0.42], smooth(0, 0.5, k)), [1.22, 1.14, 0.98], smooth(0.4, 1, k));
        sky.horizon = mix3(mix3([0.25, 0.26, 0.31], [0.86, 0.60, 0.44], smooth(0, 0.5, k)), [0.66, 0.84, 0.94], smooth(0.4, 1, k));
        sky.zenith = mix3([0.10, 0.12, 0.17], [0.10, 0.36, 0.78], smooth(0.2, 0.9, k));
        sky.clouds = lerp(1.0, 0.46, k);
        sky.dark = lerp(0.72, 0, smooth(0, 0.8, k));
        sky.time += dt * lerp(3, 1, k) + dt * 40 * k * (1 - k);
        // lightning
        flash = max(0, flash - dt * (flash > 0.5 ? 9 : 2.2));
        next_flash -= dt;
        if (next_flash < 0) { if (k < 0.35) flash = 1; next_flash = flash > 0 && dice.roll() < 0.5 ? 0.13 : dice.roll(1.6, 4.2); }
        sky.flash = flash * (1 - k);
        sky.to_water(water);
        water_update(water, dt);
        // the ship
        var fast = lerp(6.5, 9.5, smooth(0, 0.5, k));
        if (ship.x > -170) fast *= clamp((-116 - ship.x) / 54, 0, 1);
        ship.x += fast * dt;
        ship.y = 34;
        water_floater_update(ship, dt);
        water_wake(water, ship.x, ship.y, 0, 25, 6.4, fast, dt);
        water_ripples_follow(water, ship.x - 12, ship.y);
        // spray where the bow goes into a wave
        var bow = matrix_transform_vertex(ship.matrix, 12.5, 0, 0.6), sea = water_get_height(water, bow[0], bow[1]), in_it = sea - bow[2], n = 0;
        if (in_it > 0 && in_it > bow_was) n = min(26, (in_it - bow_was) / dt * 2.2);
        bow_was = in_it;
        repeat (floor(n)) {
            var side = dice.roll() < 0.5 ? -1 : 1, up = dice.roll(3, 9.5) * min(1.2, 0.5 + n / 30);
            array_push(puffs, [bow[0] + dice.roll(-3.5, 1.5), bow[1] + side * dice.roll(0.3, 2.2), sea + dice.roll(-0.2, 0.6), fast * 0.75 + dice.roll(-2, 1), side * dice.roll(1.5, 6.5), up, 0, dice.roll(0.9, 1.9), dice.roll(0.18, 0.75)]);
        }
        if (n > 5) { water_splash(water, bow[0], bow[1] - 2, 1.8, 0.2, 0.5); water_splash(water, bow[0], bow[1] + 2, 1.8, 0.2, 0.5); }
        for (i = array_length(puffs) - 1; i >= 0; i--) {
            p = puffs[i];
            p[5] -= 8.5 * dt; p[3] -= (p[3] + 4) * dt * 0.9; p[4] -= p[4] * dt * 0.8;
            p[0] += p[3] * dt; p[1] += p[4] * dt; p[2] += p[5] * dt;
            p[6] += dt / p[7]; p[8] += dt * 0.75;
            if (p[6] >= 1) array_delete(puffs, i, 1);
        }
        // the camera
        var q;
        if (film) {
            q = key_at(t);
            eye = [ship.x + dcos(q[1]) * q[2], ship.y + dsin(q[1]) * q[2], q[3]];
            at = [ship.x + q[4], ship.y, q[5] + ship.z * 0.45];
            fov = q[6];
            if (absolute) { eye = [q[1], q[2], q[3]]; at = [q[4], q[5], 1.4]; }
        }
        else {
            var D = global.demo;
            if (D.held && !D.over_ui) { turn -= (D.mx - last_x) * 0.25; high = clamp(high + (D.my - last_y) * 0.12, 1.5, 40); }
            last_x = D.mx; last_y = D.my;
            if (mouse_wheel_up()) distance *= 0.9;
            if (mouse_wheel_down()) distance *= 1.1;
            distance = clamp(distance, 16, 120);
            dive = lerp(dive, dive_to, 1 - exp(-dt * 1.4));
            eye = [ship.x + dcos(turn) * lerp(distance, 17, dive), ship.y + dsin(turn) * lerp(distance, 17, dive), lerp(high, -2.2, dive)];
            at = [ship.x + 2, ship.y, lerp(5, -0.6, dive) + ship.z * 0.4];
            fov = 50;
        }
        // above the waves in the storm
        if (calm < 0.9) eye[2] = max(eye[2] + ship.z * 0.35, water_get_height(water, eye[0], eye[1]) + 1.8);
        eye[2] = max(eye[2], demo_ground(eye[0], eye[1]) + 0.7);
        lean = sin(t * 0.9) * 1.6 * (1 - calm);
    };

    static set_shader = function(pass) {
        var w = water, e = pass == "" ? eye : w.pass_eye, a = __water_absorb(w), s = w.sun, k = 1 / sqrt(s[0] * s[0] + s[1] * s[1] + s[2] * s[2]), under = pass == "" && water_is_under(w), lamp = matrix_transform_vertex(ship.matrix, -14.1, 0, 4.7);
        shader_set(shd_demo_model);
        gpu_set_tex_repeat(true);
        gpu_set_tex_filter(true);
        shader_set_uniform_f(u.u_eye, e[0], e[1], e[2]);
        shader_set_uniform_f(u.u_sun, s[0] * k, s[1] * k, s[2] * k);
        shader_set_uniform_f_array(u.u_sun_colour, w.sun_colour);
        shader_set_uniform_f_array(u.u_horizon, w.sky_horizon);
        shader_set_uniform_f_array(u.u_zenith, w.sky_zenith);
        shader_set_uniform_f_array(u.u_shallow, a);
        shader_set_uniform_f(u.u_deep, colour_get_red(w.colour_deep) / 255, colour_get_green(w.colour_deep) / 255, colour_get_blue(w.colour_deep) / 255);
        shader_set_uniform_f_array(u.u_fog, water_fog_colour(w));
        shader_set_uniform_f(u.u_water, w.level, w.caustics, 1 / w.caustics_size, under ? 1 : 0);
        shader_set_uniform_f(u.u_haze, under || pass == "underwater" ? 0 : w.haze, pass == "underwater" ? 1 : 0, 1 - calm, sky.flash);
        shader_set_uniform_f(u.u_lamp, lamp[0], lamp[1], lamp[2], lerp(5, 0.2, calm));
        shader_set_uniform_f(u.u_shade, surface_exists(shadow) ? 1 : 0, 1 / 2048, __water_up(), 0);
        shader_set_uniform_f(u.u_vMove, t, 1, lerp(1.6, 0.5, calm), 0);
        shader_set_uniform_matrix_array(u.u_vLight, light_matrix);
        texture_set_stage(shader_get_sampler_index(shd_demo_model, "u_caustics"), surface_get_texture(__water_kit().caustics_surface));
        if (surface_exists(shadow)) texture_set_stage(shader_get_sampler_index(shd_demo_model, "u_shadow_map"), surface_get_texture(shadow));
    };
    static draw_ship = function() {
        matrix_set(matrix_world, ship.matrix);
        vertex_submit(hull, pr_trianglelist, -1);
        // the storm leaves two sails, the others come down when it is over
        var yards = demo_ship_masts(), i, open;
        for (i = 0; i < 6; i++) {
            open = (i mod 3) == 1 ? 1 : smooth(0.30 + i * 0.05, 0.62 + i * 0.05, calm);
            matrix_set(matrix_world, matrix_multiply(matrix_build(0, 0, yards[i div 3].yards[i mod 3][0], 0, 0, 0, 1, 1, max(0.05, open)), ship.matrix));
            vertex_submit(sails[i], pr_trianglelist, -1);
        }
        matrix_set(matrix_world, ship.matrix);
        vertex_submit(more_sails, pr_trianglelist, -1);
        matrix_set(matrix_world, matrix_build_identity());
    };
    static draw_fish = function() {
        var i, j, a, r, px0, py0, z, D = new DemoDice(31), cx, cy, s;
        for (j = 0; j < 3; j++) {
            cx = -112 + [5, -6, 2][j]; cy = 34 + [-7.5, -4, 8][j];
            for (i = 0; i < 26; i++) {
                r = D.roll(2.5, 6.5) ; a = D.roll(0, 70) + t * (16 + j * 4) * (j == 1 ? -1 : 1) + j * 130;
                z = D.roll(-3.9, -1.6) + sin(t * 0.8 + i) * 0.2; s = D.roll(0.35, 0.62);
                px0 = cx + dcos(a) * r * 1.5; py0 = cy + dsin(a) * r;
                matrix_set(matrix_world, matrix_build(px0, py0, max(z, demo_ground(px0, py0) + 0.4), 0, 0, -(a + (j == 1 ? -90 : 90)) , s, s, s));
                vertex_submit(fishes[j], pr_trianglelist, -1);
            }
        }
        matrix_set(matrix_world, matrix_build_identity());
    };
    static draw_world = function(pass) {
        var e = pass == "" ? eye : water.pass_eye, near = ship.x > -200;
        if (pass != "underwater" && !(pass == "" && water_is_under(water))) sky.draw(e[0], e[1], e[2]);
        set_shader(pass);
        gpu_set_cullmode(cull_noculling);
        gpu_set_blendenable(false);
        draw_ship();
        if (pass != "reflection") {
            vertex_submit(island, pr_trianglelist, -1);
            if (near) { vertex_submit(reef, pr_trianglelist, -1); draw_fish(); }
        }
        else if (eye[2] > 0) vertex_submit(island, pr_trianglelist, -1);
        if (pass != "underwater") vertex_submit(garden, pr_trianglelist, -1);
        gpu_set_blendenable(true);
        shader_reset();
    };
    static draw_shadow = function() {
        if (!surface_exists(shadow)) shadow = surface_create(2048, 2048);
        var s = water.sun, up = __water_up() < 0 ? 1 : -1, k = 110 / sqrt(s[0] * s[0] + s[1] * s[1] + s[2] * s[2]), size = 50;
        surface_set_target(shadow);
        draw_clear(c_white);
        matrix_set(matrix_view, matrix_build_lookat(ship.x + s[0] * k, ship.y + s[1] * k, 4 + s[2] * k, ship.x, ship.y, 4, 0, 0, 1));
        matrix_set(matrix_projection, matrix_build_projection_ortho(size, up * size, 1, 260));
        light_matrix = matrix_multiply(matrix_get(matrix_view), matrix_get(matrix_projection));
        shader_set(shd_demo_shadow);
        shader_set_uniform_f(shader_get_uniform(shd_demo_shadow, "u_vMove"), t, 1, lerp(1.6, 0.5, calm), 0);
        gpu_set_blendenable(false);
        gpu_set_cullmode(cull_noculling);
        draw_ship();
        gpu_set_blendenable(true);
        shader_reset();
        surface_reset_target();
    };
    static draw_puffs = function() {
        var n = array_length(puffs), i, p, r, a, c, v = matrix_get(matrix_view), rx = v[0], ry = v[4], rz = v[8], ux = v[1], uy = v[5], uz = v[9], h = water.sky_horizon, s = water.sun_colour;
        static q = [[-1, -1], [1, -1], [-1, 1], [-1, 1], [1, -1], [1, 1]];
        if (n == 0) return;
        c = make_colour_rgb(min(255, (h[0] * 0.75 + s[0] * 0.42) * 255), min(255, (h[1] * 0.75 + s[1] * 0.42) * 255), min(255, (h[2] * 0.8 + s[2] * 0.42) * 255));
        vertex_begin(puff_buffer, puff_format);
        for (i = 0; i < n; i++) {
            p = puffs[i];
            r = p[8]; a = (1 - p[6]) * min(1, p[6] * 12) * 0.5;
            for (var k = 0; k < 6; k++) {
                vertex_position_3d(puff_buffer, p[0] + (rx * q[k][0] + ux * q[k][1]) * r, p[1] + (ry * q[k][0] + uy * q[k][1]) * r, p[2] + (rz * q[k][0] + uz * q[k][1]) * r);
                vertex_colour(puff_buffer, c, a);
                vertex_texcoord(puff_buffer, q[k][0], q[k][1]);
            }
        }
        vertex_end(puff_buffer);
        shader_set(shd_demo_spray);
        vertex_submit(puff_buffer, pr_trianglelist, -1);
        shader_reset();
    };
    static canvas = function(s, w, h) {
        if (surface_exists(s) && (surface_get_width(s) != w || surface_get_height(s) != h)) surface_free(s);
        return surface_exists(s) ? s : surface_create(w, h);
    };
    static draw = function() {
        var w = surface_get_width(application_surface), h = surface_get_height(application_surface), i, S, under;
        gpu_push_state();
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        __water_caustics(water.time);
        draw_shadow();
        view = canvas(view, w, h);
        surface_set_target(view);
        draw_clear(c_black);
        demo_camera(eye[0], eye[1], eye[2], at[0], at[1], at[2], fov, 5000, lean);
        water_prepare(water, method(self, draw_world));
        under = water_is_under(water);
        if (under) {
            var f = water_fog_colour(water);
            draw_clear(make_colour_rgb(min(255, f[0] * 280), min(255, f[1] * 280), min(255, f[2] * 280)));
        }
        draw_world("");
        water_draw(water);
        gpu_set_zwriteenable(false);
        gpu_set_blendenable(true);
        gpu_set_blendmode_ext_sepalpha(bm_one, bm_inv_src_alpha, bm_zero, bm_one);
        gpu_set_cullmode(cull_noculling);
        if (!under) draw_puffs();
        if (calm < 0.8) {
            S = shd_demo_rain;
            shader_set(S);
            shader_set_uniform_f(shader_get_uniform(S, "u_vEye"), eye[0], eye[1], eye[2], 34);
            shader_set_uniform_f(shader_get_uniform(S, "u_vFall"), frac(t * 11 / 34) * 34, frac(t * 4.7 / 34) * 34, -frac(t * 26 / 34) * 34, 0.8);
            shader_set_uniform_f(shader_get_uniform(S, "u_colour"), 0.78 + flash, 0.74 + flash, 0.74 + flash, 0.17 * (1 - smooth(0.2, 0.8, calm)));
            vertex_submit(rain, pr_trianglelist, -1);
            shader_reset();
        }
        // where the sun is on the screen
        var v = matrix_get(matrix_view), p = matrix_get(matrix_projection), s = water.sun, sx = s[0] * v[0] + s[1] * v[4] + s[2] * v[8], sy = s[0] * v[1] + s[1] * v[5] + s[2] * v[9], sz = s[0] * v[2] + s[1] * v[6] + s[2] * v[10], rays = sz > 0.05 ? min(1, sz * 2) : 0;
        if (rays > 0) { sx = sx / sz * p[0] * 0.5 + 0.5; sy = sy / sz * p[5] * 0.5 * __water_up() + 0.5; }
        surface_reset_target();
        demo_flat();
        gpu_set_ztestenable(false);
        gpu_set_blendenable(false);
        gpu_set_tex_filter(true);
        gpu_set_tex_repeat(false);
        for (i = 0; i < 2; i++) glow[i] = canvas(glow[i], w div 4, h div 4);
        for (i = 0; i < 2; i++) {
            surface_set_target(glow[i]);
            shader_set(shd_demo_glow);
            shader_set_uniform_f(shader_get_uniform(shd_demo_glow, "u_way"), i == 0 ? 5.2 / w : 0, i == 0 ? 0 : 5.2 / h, i == 0 ? 0.80 : 0);
            draw_surface_stretched(i == 0 ? view : glow[0], 0, 0, w div 4, h div 4);
            shader_reset();
            surface_reset_target();
        }
        demo_flat();
        S = shd_demo_post;
        shader_set(S);
        texture_set_stage(shader_get_sampler_index(S, "u_glow"), surface_get_texture(glow[1]));
        shader_set_uniform_f(shader_get_uniform(S, "u_ray"), sx, sy, rays * (under ? 1.3 : lerp(1.4, 0.5, calm)), 0.65);
        shader_set_uniform_f(shader_get_uniform(S, "u_grade"), 1.06, 1.12, 0.62, under ? 1 : 0);
        shader_set_uniform_f(shader_get_uniform(S, "u_time"), t);
        draw_surface_stretched(view, 0, 0, DEMO_W, DEMO_H);
        shader_reset();
        gpu_pop_state();
    };
    static gui = function() { demo_text(210, 24, "Drag to look around, wheel to come closer", 17, #e0ecf0); };
    static clean = function() {
        var i, m = [hull, more_sails, island, garden, reef, rain, puff_buffer];
        m = array_concat(m, sails, fishes);
        for (i = 0; i < array_length(m); i++) vertex_delete_buffer(m[i]);
        m = [view, glow[0], glow[1], shadow];
        for (i = 0; i < 4; i++) if (surface_exists(m[i])) surface_free(m[i]);
        vertex_format_delete(rain_format);
        vertex_format_delete(puff_format);
        water_destroy(water);
        sky.clean();
    };
}
