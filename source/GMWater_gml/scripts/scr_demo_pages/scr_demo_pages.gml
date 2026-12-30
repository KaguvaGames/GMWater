// One small page for each part: things that float, a shore, a river, and water from the side.

/// A camera that turns around a place: drag, and the wheel comes closer. The film and the self-test turn it slowly.
function DemoOrbit(_x, _y, _z, _turn, _tilt, _far) constructor {
    x = _x; y = _y; z = _z; turn = _turn; tilt = _tilt; far = _far; lx = 0; ly = 0; ex = 0; ey = 0; ez = 0; idle = 0;
    static step = function(dt, use_drag = true) {
        var D = global.demo;
        if (use_drag && D.held && !D.over_ui && !D.pressed) {
            turn += (D.mx - lx) * 0.25; tilt = clamp(tilt + (D.my - ly) * 0.2, 3, 85);
            idle = 0;
        }
        else { idle += dt; if (idle > 3 || D.testing || D.film != "") turn += dt * 3; }
        lx = D.mx; ly = D.my;
        if (mouse_wheel_up()) far *= 0.9;
        if (mouse_wheel_down()) far *= 1.1;
        ex = x + dcos(turn) * dcos(tilt) * far; ey = y - dsin(turn) * dcos(tilt) * far; ez = z + dsin(tilt) * far;
    };
    static set = function() { demo_camera(ex, ey, ez, x, y, z, 50); };
    /// where the mouse's ray goes
    static ray = function() {
        var D = global.demo, fx = x - ex, fy = y - ey, fz = z - ez, k = 1 / sqrt(fx * fx + fy * fy + fz * fz), rx, ry, ux, uy, uz, t = dtan(25), a = (D.mx / DEMO_W * 2 - 1) * t * DEMO_W / DEMO_H, b = (1 - D.my / DEMO_H * 2) * t;
        fx *= k; fy *= k; fz *= k;
        k = 1 / sqrt(fx * fx + fy * fy);
        rx = -fy * k; ry = fx * k;
        ux = -ry * fz; uy = rx * fz; uz = ry * fx - rx * fy;
        uz = sqrt(fx * fx + fy * fy);
        ux = -fx * fz * k; uy = -fy * fz * k;
        return [fx - rx * a + ux * b, fy - ry * a + uy * b, fz + uz * b];
    };
}

/// Crates, barrels and buoys: water_floater_create, water_ripples, water_splash, water_raycast.
function PageFloat() : DemoPage() constructor {
    sky = new DemoSky();
    water = water_create({ longest: 40, shortest: 1.0, cell: 0.22 });
    water_preset(water, "ocean");
    water_set_waves(water, 1.2, 16, 30);
    water_ripples(water, 36, 256);
    water_ripples_follow(water, 0, 0);
    sky.sun = [0.45, -0.5, 0.42];
    sky.sun_colour = [1.15, 0.96, 0.72];
    sky.to_water(water);
    cam = new DemoOrbit(0, 0, 0.6, 235, 20, 15);
    things = [];
    crate = demo_model(function(b) {
        demo_box(b, -0.5, -0.5, -0.5, 0.5, 0.5, 0.5, #b07c44);
        for (var i = -1; i <= 1; i += 2) for (var j = -1; j <= 1; j += 2) {
            demo_box(b, i * 0.46 - 0.07, j * 0.46 - 0.07, -0.53, i * 0.46 + 0.07, j * 0.46 + 0.07, 0.53, #7c5228);
            demo_box(b, i * 0.46 - 0.07, -0.53, j * 0.46 - 0.07, i * 0.46 + 0.07, 0.53, j * 0.46 + 0.07, #7c5228);
            demo_box(b, -0.53, i * 0.46 - 0.07, j * 0.46 - 0.07, 0.53, i * 0.46 + 0.07, j * 0.46 + 0.07, #7c5228);
        }
    });
    barrel = demo_model(function(b) {
        demo_patch(b, 18, 8, function(u, v) { var r = 0.42 + 0.10 * sin(v * pi); return [-0.65 + v * 1.3, dcos(u * 360) * r, dsin(u * 360) * r]; }, function(u, v) { return abs(v - 0.2) < 0.06 || abs(v - 0.8) < 0.06 ? #48484c : #9c5c30; }, 0, 0, true);
        for (var i = -1; i <= 1; i += 2) demo_patch(b, 18, 1, method({ i: i }, function(u, v) { return [i * 0.62, dcos(u * 360) * 0.43 * v, dsin(u * 360) * 0.43 * v]; }), #7c4824, 0, 0, i > 0);
    });
    buoy = demo_model(function(b) {
        demo_ball(b, 0, 0, 0, 0.8, 0.45, #e04830, 0, 0, 20);
        demo_pole(b, 0, 0, 0.2, 0, 0, 1.7, 0.36, 0.12, #f4f0e8, 0, 0, 14);
        demo_pole(b, 0, 0, 0.75, 0, 0, 1.15, 0.29, 0.205, #e04830, 0, 0, 14);
        demo_ball(b, 0, 0, 1.85, 0.16, 0.2, #ffd860, 0, 0, 12);
    });
    static add = function(kind, tx, ty, tz) {
        var f = water_floater_create(water, kind == 2 ? 1.5 : 1.0, kind == 1 ? 0.8 : (kind == 2 ? 1.5 : 1.0), { height: kind == 0 ? 0.15 : 0.12, stiffness: 2.4, damping: 0.22, drift: 0.8 });
        f.x = tx; f.y = ty; f.direction = array_length(things) * 73;
        if (array_length(things) >= 40) array_delete(things, 0, 1);
        array_push(things, { f: f, kind: kind, air: tz, fall: 0, turn: array_length(things) * 40 });
    };
    add(0, -2.5, 1, 0); add(1, 1.5, 2.2, 0); add(2, 3.6, -1.5, 0); add(0, 0.5, -2.6, 0); add(1, -3.8, -2.4, 0); add(0, 0, 0.5, 5);
    next = 1.3;
    count = 0;
    static step = function(dt) {
        var i, o, D = global.demo, f, h, s;
        cam.step(dt);
        if (D.pressed && !D.over_ui) {
            s = cam.ray();
            h = water_raycast(water, cam.ex, cam.ey, cam.ez, s[0], s[1], s[2], 200);
            if (!is_undefined(h)) { add(count mod 3, h.x, h.y, h.z + 5); count++; }
        }
        water_update(water, dt);
        for (i = array_length(things) - 1; i >= 0; i--) {
            o = things[i]; f = o.f;
            if (o.air > 0) {
                // it falls, until it is in the water
                o.fall -= 9.81 * dt;
                o.air += o.fall * dt;
                o.turn += dt * 120;
                h = water_get_height(water, f.x, f.y);
                if (o.air <= h) {
                    o.air = 0;
                    water_splash(water, f.x, f.y, 0.9, 1, 0.9);
                    water_floater_update(f, 0);
                    f.vz = o.fall * 0.9; f.vp = 160; f.vr = -90;
                }
                continue;
            }
            s = f.vz;
            water_floater_update(f, dt);
            // a thing that bobs makes rings
            water_splash(water, f.x, f.y, 0.62, clamp(-(f.vz - water_get_surface(water, f.x, f.y).vz) * dt * 0.8, -0.3, 0.3), 0.004);
            if (sqr(f.x) + sqr(f.y) > 260) array_delete(things, i, 1);
        }
        if (D.testing || D.film != "") {
            next -= dt;
            if (next < 0) { next = 1.3; add(count mod 3, dcos(count * 137) * 3.5, dsin(count * 137) * 3.5, 5); count++; }
        }
    };
    static models = function(pass) {
        var m = [crate, barrel, buoy], i, o;
        if (pass != "underwater") sky.draw(water.pass_eye[0], water.pass_eye[1], water.pass_eye[2]);
        water_model_shader(water, pass);
        gpu_set_cullmode(cull_noculling);
        for (i = 0; i < array_length(things); i++) {
            o = things[i];
            matrix_set(matrix_world, o.air > 0 ? matrix_build(o.f.x, o.f.y, o.air, o.turn, o.turn * 0.7, 0, 1, 1, 1) : o.f.matrix);
            vertex_submit(m[o.kind], pr_trianglelist, demo_white());
        }
        matrix_set(matrix_world, matrix_build_identity());
        shader_reset();
    };
    static draw = function() {
        gpu_push_state();
        gpu_set_ztestenable(true); gpu_set_zwriteenable(true);
        draw_clear(c_black);
        cam.set();
        water.models_fade = true;
        water_prepare(water, method(self, models));
        water.pass_eye = [cam.ex, cam.ey, cam.ez];
        models("");
        water_draw(water);
        gpu_pop_state();
    };
    static gui = function() { demo_text(210, 24, "Click on the water: something falls in", 17, #e0ecf0); };
    static clean = function() { vertex_delete_buffer(crate); vertex_delete_buffer(barrel); vertex_delete_buffer(buoy); water_destroy(water); sky.clean(); };
}

/// A texture that is all white, for models without one.
function demo_white() {
    static s = -1;
    if (!surface_exists(s)) {
        var old = [matrix_get(matrix_view), matrix_get(matrix_projection), matrix_get(matrix_world)];
        s = surface_create(4, 4);
        surface_set_target(s);
        draw_clear(c_white);
        surface_reset_target();
        matrix_set(matrix_view, old[0]); matrix_set(matrix_projection, old[1]); matrix_set(matrix_world, old[2]);
    }
    return surface_get_texture(s);
}

/// A beach: water_set_ground gives foam, clear shallow water and light on the sand. The slider moves the water up and down.
function PageShore() : DemoPage() constructor {
    sky = new DemoSky();
    sky.sun = [-0.35, 0.45, 0.62];
    water = water_create({ longest: 40, shortest: 1.1, cell: 0.25 });
    water_preset(water, "tropical");
    water_set_waves(water, 0.42, 13, 90);
    water.shore_width = 0.7;
    water.models_fade = true;
    water.clearness = 8;
    water.caustics_size = 5;
    sky.to_water(water);
    static ground = function(gx, gy) {
        var h = gy * 0.075 + sin(gx * 0.13) * 0.5 + (demo_noise(gx * 0.12 + 50, gy * 0.12 + 50) - 0.5) * 1.6;
        return clamp(h, -9, 9) + (demo_noise(gx * 0.5 + 9, gy * 0.5 + 3) - 0.5) * 0.18;
    };
    water_set_ground(water, -90, -90, 90, 90, ground, 256);
    land = demo_model(method(self, function(b) {
        demo_patch(b, 90, 90, method({ g: ground }, function(u, v) { var gx = (u * 2 - 1) * 90, gy = (v * 2 - 1) * 90; return [gx, gy, g(gx, gy)]; }), function(u, v) { return merge_colour(#ecd8ac, #6c9c48, clamp((v - 0.58) * 9, 0, 1)); });
        var D = new DemoDice(12), i, gx, gy, k;
        for (i = 0; i < 46; i++) { gx = D.roll(-45, 45); gy = D.roll(-28, 10); k = D.roll(0.3, 1.3); demo_ball(b, gx, gy, ground(gx, gy) + k * 0.1, k, k * 0.7, merge_colour(#8c8478, #5c5448, D.roll()), 0, 0.9, 10); }
        for (i = 0; i < 16; i++) { gx = D.roll(-45, 45); gy = D.roll(16, 40); demo_palm(b, gx, gy, ground(gx, gy), D.roll(5, 8), D.roll(0.6, 2.4), D.roll(0, 360), D); }
    }));
    cam = new DemoOrbit(0, 0, 0, 62, 17, 24);
    demo_slider(40, 660, 260, "Height of the water", -1.2, 1.2, 0, method(self, function(v) { water.level = v; }));
    demo_slider(340, 660, 260, "How clear it is", 0.5, 20, 8, method(self, function(v) { water.clearness = v; }));
    static step = function(dt) { cam.step(dt); cam.ez = max(cam.ez, ground(cam.ex, cam.ey) + 1); water_update(water, dt); };
    static models = function(pass) {
        if (pass != "underwater") sky.draw(water.pass_eye[0], water.pass_eye[1], water.pass_eye[2]);
        water_model_shader(water, pass);
        gpu_set_cullmode(cull_noculling);
        vertex_submit(land, pr_trianglelist, demo_white());
        shader_reset();
    };
    static draw = function() {
        gpu_push_state();
        gpu_set_ztestenable(true); gpu_set_zwriteenable(true);
        draw_clear(c_black);
        cam.set();
        water_prepare(water, method(self, models));
        water.pass_eye = [cam.ex, cam.ey, cam.ez];
        models("");
        water_draw(water);
        gpu_pop_state();
    };
    static clean = function() { vertex_delete_buffer(land); water_destroy(water); sky.clean(); };
}

/// A river that falls over steps into a lake: water_river_create, water_river_get.
function PageRiver() : DemoPage() constructor {
    sky = new DemoSky();
    sky.sun = [0.5, 0.35, 0.6];
    water = water_create({ longest: 14, shortest: 0.7, cell: 0.25 });
    water_preset(water, "lake");
    water.clearness = 3;
    water.shore_width = 0.35;
    water.colour_shallow = #6cb0a0;
    water.colour_deep = #0c3438;
    water.models_fade = true;
    sky.to_water(water);
    points = [[-34, 14, 9.2, 4], [-24, 8, 8.7, 4.4], [-15, 9, 8.2, 4.2], [-11.5, 7.5, 5.4, 3.8], [-4, 2, 5.0, 5], [3, 3, 4.7, 4.4], [6.4, 1.2, 2.0, 4], [13, -4, 1.4, 5.2], [20, -5, 0.5, 6], [27, -9, -0.05, 9]];
    river = water_river_create(points, { speed: 1.7, pattern: 2.6 });
    static ground = function(gx, gy) {
        // a hill that falls to the lake, and the river's bed in it
        var h = clamp(lerp(11, -2.5, clamp((gx + 40) / 74, 0, 1)), -3, 11) + (demo_noise(gx * 0.11 + 5, gy * 0.11 + 5) - 0.5) * 4, i, a, b, dx, dy, t, d, best = 1000, z = 0, half = 1;
        for (i = 0; i < array_length(river.rows) - 1; i += 2) {
            a = river.rows[i]; b = river.rows[min(i + 2, array_length(river.rows) - 1)];
            dx = b.x - a.x; dy = b.y - a.y;
            t = clamp(((gx - a.x) * dx + (gy - a.y) * dy) / max(0.0001, dx * dx + dy * dy), 0, 1);
            d = sqr(a.x + dx * t - gx) + sqr(a.y + dy * t - gy);
            if (d < best) { best = d; z = lerp(a.z, b.z, t); half = lerp(a.half, b.half, t); }
        }
        d = sqrt(best) / half;
        t = clamp((d - 1) / 2.2, 0, 1);
        h = lerp(z + 0.35 + 0.5 * demo_noise(gx * 0.4, gy * 0.4), h, t * t * (3 - 2 * t));
        if (d < 1.12) h = min(h, z - 0.75 * sqrt(max(0, 1 - sqr(d / 1.12))) + 0.3 * max(0, d - 0.9));
        return h;
    };
    land = demo_model(method(self, function(b) {
        demo_patch(b, 150, 110, method({ g: method(self, ground) }, function(u, v) { var gx = -40 + u * 84, gy = (v * 2 - 1) * 32; return [gx, gy, g(gx, gy)]; }), #6ca048);
        var D = new DemoDice(8), i, gx, gy, k, s;
        for (i = 0; i < 90; i++) {
            // stones along the river and at its steps
            s = river.rows[floor(D.roll(4, array_length(river.rows) - 6))]; k = D.roll(-1.25, 1.25);
            if (abs(k) < 0.7 && s.white < 0.4) continue;
            gx = s.x - s.dy * k * s.half; gy = s.y + s.dx * k * s.half; k = D.roll(0.25, 0.75);
            demo_ball(b, gx, gy, s.z - 0.1, k, k * 0.8, merge_colour(#9c968c, #5c5850, D.roll()), 0, 0.8, 9);
        }
        for (i = 0; i < 130; i++) {
            gx = D.roll(-38, 22); gy = D.roll(-30, 30);
            if (!is_undefined(water_river_get(river, gx, gy)) || ground(gx, gy) < 0.8) continue;
            s = D.roll(0.7, 1.4); k = ground(gx, gy);
            demo_pole(b, gx, gy, k - 0.2, gx, gy, k + 1.4 * s, 0.16 * s, 0.12 * s, #6c4c30, 0, 0, 6);
            demo_pole(b, gx, gy, k + 0.9 * s, gx, gy, k + 2.6 * s, 1.0 * s, 0.35 * s, #2c6c34, 0, 0, 9);
            demo_pole(b, gx, gy, k + 2.0 * s, gx, gy, k + 3.6 * s, 0.75 * s, 0.02, #38803c, 0, 0, 9);
        }
    }));
    water_set_ground(water, -40, -32, 44, 32, method(self, ground), 128);
    leaf = demo_model(function(b) { demo_patch(b, 6, 4, function(u, v) { return [(u * 2 - 1) * 0.32, (v * 2 - 1) * 0.2 * sin((0.06 + u * 0.88) * pi), 0.05 + 0.08 * sqr(u * 2 - 1)]; }, #e8602c); });
    leaves = [];
    cam = new DemoOrbit(9, -1.5, 1.6, 338, 19, 26);
    next = 0; count = 0;
    static step = function(dt) {
        cam.step(dt);
        water_update(water, dt);
        next -= dt;
        if (next < 0) { next = 0.35; array_push(leaves, [-33, 13.6 + ((count * 7) mod 11 - 5) * 0.12, 0]); count++; }
        for (var i = array_length(leaves) - 1; i >= 0; i--) {
            var l = leaves[i], r = water_river_get(river, l[0], l[1]);
            if (is_undefined(r) || r.along > 0.985) { array_delete(leaves, i, 1); continue; }
            // with the water, and a little back to the middle
            l[0] += (r.vx + r.vy * r.across * 0.25) * dt; l[1] += (r.vy - r.vx * r.across * 0.25) * dt;
            l[2] += r.speed * dt * 40;
            l[3] = r.height;
        }
    };
    static models = function(pass) {
        if (pass != "underwater") sky.draw(water.pass_eye[0], water.pass_eye[1], water.pass_eye[2]);
        water_model_shader(water, pass);
        gpu_set_cullmode(cull_noculling);
        vertex_submit(land, pr_trianglelist, demo_white());
        shader_reset();
    };
    static draw = function() {
        gpu_push_state();
        gpu_set_ztestenable(true); gpu_set_zwriteenable(true);
        draw_clear(c_black);
        cam.set();
        water_prepare(water, method(self, models));
        water.pass_eye = [cam.ex, cam.ey, cam.ez];
        models("");
        water_draw(water);
        water_river_draw(river, water);
        water_model_shader(water);
        for (var i = 0; i < array_length(leaves); i++) {
            matrix_set(matrix_world, matrix_build(leaves[i][0], leaves[i][1], array_length(leaves[i]) > 3 ? leaves[i][3] : -50, 0, 0, leaves[i][2], 1, 1, 1));
            vertex_submit(leaf, pr_trianglelist, demo_white());
        }
        matrix_set(matrix_world, matrix_build_identity());
        shader_reset();
        gpu_pop_state();
    };
    static clean = function() { vertex_delete_buffer(land); vertex_delete_buffer(leaf); water_river_destroy(river); water_destroy(water); sky.clean(); };
}

/// Water from the side, for 2D games: water_2d_create, water_2d_splash.
function Page2D() : DemoPage() constructor {
    shot_frames = 110;
    pool = water_2d_create(0, 430, DEMO_W, DEMO_H, { swell: 4 });
    things = [];
    next = 0.2; count = 0; t = 0;
    static drop = function(dx, dy) { array_push(things, { x: dx, y: dy, vx: random_range(-40, 40), vy: 0, r: 16 + (count * 7) mod 15, angle: 0, wet: false, kind: count mod 3 }); count++; if (array_length(things) > 24) array_delete(things, 0, 1); };
    static step = function(dt) {
        var D = global.demo, i, o, deep, up;
        t += dt;
        if (D.pressed && !D.over_ui) drop(D.mx, D.my);
        if (D.testing || D.film != "") { next -= dt; if (next < 0) { next = 0.55; drop(140 + (count * 397) mod 1000, 40); } }
        for (i = 0; i < array_length(things); i++) {
            o = things[i];
            deep = water_2d_inside(pool, o.x, o.y + o.r);
            if (deep > 0) {
                if (!o.wet) { o.wet = true; water_2d_splash(pool, o.x, o.r * 2, o.vy * 0.75); }
                up = clamp(deep / (o.r * 2), 0, 1);
                o.vy += (1000 - 1750 * up) * dt;
                o.vy *= exp(-dt * 3.2 * up);
                o.vx += dsin(water_2d_get_slope(pool, o.x)) * 500 * up * dt;
                o.vx *= exp(-dt * 1.2 * up);
                o.angle = lerp(o.angle, water_2d_get_slope(pool, o.x), 1 - exp(-dt * 6));
            }
            else { o.vy += 1000 * dt; o.wet = false; }
            o.x += o.vx * dt; o.y += o.vy * dt;
            if (o.x < o.r) { o.x = o.r; o.vx = abs(o.vx); }
            if (o.x > DEMO_W - o.r) { o.x = DEMO_W - o.r; o.vx = -abs(o.vx); }
        }
        water_2d_update(pool, dt);
    };
    static hill = function(px, seed, high) { return high * (0.6 + 0.4 * sin(px * 0.006 + seed)) + 34 * demo_noise(px * 0.012 + seed * 9, seed); };
    static draw = function() {
        var i, o, c = [ #e8583c, #f0b840, #58b868 ], px, a, b;
        demo_flat();
        draw_rectangle_colour(0, 0, DEMO_W, 470, #3c78b8, #3c78b8, #f8d8b0, #f8d8b0, false);
        draw_set_colour(#fff4d0); draw_circle(1010, 210, 46, false);
        for (i = 0; i < 3; i++) {
            draw_set_colour([ #a8b4cc, #6c94a0, #3c7868 ][i]);
            draw_primitive_begin(pr_trianglestrip);
            for (px = 0; px <= DEMO_W; px += 16) { draw_vertex(px, 445 - hill(px + i * 700, i + 1, 170 - i * 48)); draw_vertex(px, 470); }
            draw_primitive_end();
        }
        // the ground of the pool
        draw_rectangle_colour(0, 440, DEMO_W, DEMO_H, #c8b890, #c8b890, #e0cc98, #e0cc98, false);
        draw_set_colour(#a08c60);
        for (i = 0; i < 26; i++) draw_ellipse(i * 53 - 30, 684 - (i * 37) mod 40, i * 53 + 60, 760, false);
        for (i = 0; i < 14; i++) {
            draw_set_colour(i mod 2 == 0 ? #3c8c58 : #58a848);
            draw_primitive_begin(pr_trianglestrip);
            for (b = 0; b <= 10; b++) { a = b / 10; px = 50 + i * 93 + sin(t * 1.4 + i + a * 3) * 16 * a; draw_vertex(px - 9 * (1 - a), 705 - a * (90 + (i * 31) mod 70)); draw_vertex(px + 9 * (1 - a), 705 - a * (90 + (i * 31) mod 70)); }
            draw_primitive_end();
        }
        for (i = 0; i < array_length(things); i++) {
            o = things[i];
            matrix_set(matrix_world, matrix_build(o.x, o.y, 0, 0, 0, o.angle, 1, 1, 1));
            draw_set_colour(c[o.kind]);
            if (o.kind == 0) draw_circle(0, 0, o.r, false);
            else draw_roundrect_ext(-o.r, -o.r * 0.8, o.r, o.r * 0.8, 8, 8, false);
            draw_set_colour(merge_colour(c[o.kind], c_white, 0.5));
            draw_circle(-o.r * 0.35, -o.r * 0.35, o.r * 0.22, false);
        }
        matrix_set(matrix_world, matrix_build_identity());
        draw_set_colour(c_white);
        water_2d_draw(pool);
    };
    static gui = function() { demo_text(210, 24, "Click: something falls in", 17, #ffffff); };
    static clean = function() { water_2d_destroy(pool); };
}
