// A lighthouse in a storm at night. Waves break on its rock where the water really is high: water_get_height decides when and how strongly.

/// How high the rock is.
function demo_rock_ground(x, y) {
    var d = sqrt(x * x + y * y * 1.25), a = demo_noise(x * 0.10 + 20, y * 0.10 + 20), b = demo_noise(x * 0.33 + 61, y * 0.33 + 17), c = demo_noise(x * 0.9 + 5, y * 0.9 + 71), h, q;
    d += (a - 0.5) * 11 + (b - 0.5) * 3.4;
    if (d < 8.5) h = 8 + (c - 0.5) * 0.35;
    else {
        h = 8 - (d - 8.5) * (d < 18 ? 0.86 : 1.15) + (d >= 18 ? 2.75 : 0);
        // broken into steps
        q = h / 2.3 + a * 2;
        h = lerp(h, (floor(q) + power(frac(q + 100), 3) - a * 2) * 2.3, 0.72) + (c - 0.5) * 1.1;
    }
    return clamp(h, -16, 9);
}

function demo_rock(b) {
    static spread = function(t) { t = t * 2 - 1; return 46 * (0.62 * t + 0.38 * t * t * t); };
    var n = 160, g = [], i, j, k, q, px0, py0, z, e = 0.3, nx, ny, l, order = [0, 1, 2, 2, 1, 3];
    for (j = 0; j <= n; j++) for (i = 0; i <= n; i++) {
        px0 = spread(i / n); py0 = spread(j / n);
        z = demo_rock_ground(px0, py0);
        nx = (demo_rock_ground(px0 - e, py0) - demo_rock_ground(px0 + e, py0)) / (2 * e); ny = (demo_rock_ground(px0, py0 - e) - demo_rock_ground(px0, py0 + e)) / (2 * e);
        l = 1 / sqrt(nx * nx + ny * ny + 1);
        array_push(g, [px0, py0, z, nx * l, ny * l, l, z > 7.3 && l > 0.8 ? #5c6a4a : #6a665f]);
    }
    for (j = 0; j < n; j++) for (i = 0; i < n; i++) for (k = 0; k < 6; k++) {
        q = g[j * (n + 1) + i + (order[k] & 1) + (order[k] >> 1) * (n + 1)];
        vertex_position_3d(b, q[0], q[1], q[2]);
        vertex_normal(b, q[3], q[4], q[5]);
        vertex_colour(b, q[6], 1);
        vertex_texcoord(b, 8, 0.25);
    }
    var D = new DemoDice(66), a, r;
    repeat (70) {
        a = D.roll(0, 360); r = D.roll(13, 23); k = D.roll(0.7, 2.6);
        px0 = dcos(a) * r; py0 = dsin(a) * r * 0.9;
        demo_ball(b, px0, py0, demo_rock_ground(px0, py0) + k * 0.15, k, k * 0.8, merge_colour(#6a665f, #3e3c3a, D.roll()), 8, 1.3, 12);
    }
}

/// The tower stands at (0, 0) on z = 8; its lamp is at z = 35.4. The keeper's house is beside it.
function demo_lighthouse(b) {
    static wide = function(z) { return lerp(3.5, 2.05, power((z - 7.5) / 24.5, 0.8)); };
    var i, a, c, s, w;
    // foot and tower, with its bands
    demo_patch(b, 36, 1, function(u, v) { return [dcos(u * 360) * lerp(4.3, 4.1, v), dsin(u * 360) * lerp(4.3, 4.1, v), 7 + v * 1.9]; }, #8c877c, 8, 0);
    demo_patch(b, 36, 1, function(u, v) { return [dcos(u * 360) * lerp(4.1, 3.3, v), dsin(u * 360) * lerp(4.1, 3.3, v), 8.9 + v * 0.1]; }, #a09a8c, 8, 0);
    for (i = 0; i < 7; i++) demo_patch(b, 48, 3, method({ i: i, wide: wide }, function(u, v) { var z = 8.9 + (i + v) * 3.3; return [dcos(u * 360) * wide(z), dsin(u * 360) * wide(z), z]; }), i mod 2 == 0 ? #ece6da : #c42a22, 10);
    // windows, one above the other, and the door
    for (i = 0; i < 4; i++) {
        a = 200 + i * 42; w = wide(12 + i * 5.2);
        c = dcos(a); s = dsin(a);
        demo_slab(b, c * w, s * w, 12 + i * 5.2, a, 0.50, 0.85, 0.16, #4a4038);
        demo_slab(b, c * (w + 0.03), s * (w + 0.03), 12 + i * 5.2, a, 0.34, 0.66, 0.20, #ffb450, 3, 1.5);
    }
    demo_slab(b, dcos(250) * 3.42, dsin(250) * 3.42, 10.1, 250, 0.75, 1.3, 0.25, #5a2c1c);
    // the gallery
    demo_patch(b, 40, 2, function(u, v) { var r = [2.0, 3.5, 3.5][round(v * 2)]; return [dcos(u * 360) * r, dsin(u * 360) * r, [31.2, 32.2, 32.55][round(v * 2)]]; }, #d8d2c6, 10);
    demo_patch(b, 40, 1, function(u, v) { return [dcos(u * 360) * 3.5 * v, dsin(u * 360) * 3.5 * v, 32.55]; }, #8a8378);
    for (i = 0; i < 24; i++) {
        c = dcos(i * 15) * 3.4; s = dsin(i * 15) * 3.4;
        demo_pole(b, c, s, 32.5, c, s, 33.75, 0.045, 0.045, #20242a, 0, 0, 5);
        for (a = 0; a < 2; a++) demo_pole(b, c, s, 33.15 + a * 0.6, dcos(i * 15 + 15) * 3.4, dsin(i * 15 + 15) * 3.4, 33.15 + a * 0.6, 0.045, 0.045, #20242a, 0, 0, 5);
    }
    // the lantern: glass that is lit, bars, roof
    demo_patch(b, 24, 1, function(u, v) { return [dcos(u * 360) * 1.55, dsin(u * 360) * 1.55, 32.5 + v * 1.1]; }, #c42a22, 10);
    demo_patch(b, 24, 6, function(u, v) { return [dcos(u * 360) * (0.55 + 0.45 * sin(v * pi)), dsin(u * 360) * (0.55 + 0.45 * sin(v * pi)), 33.8 + v * 2.7]; }, #ffe2a0, 3, 2.4);
    for (i = 0; i < 10; i++) {
        c = dcos(i * 36) * 1.5; s = dsin(i * 36) * 1.5;
        demo_pole(b, c, s, 33.5, c, s, 36.9, 0.07, 0.07, #1c2026, 0, 0, 5);
        demo_pole(b, c, s, 35.2, dcos(i * 36 + 36) * 1.5, dsin(i * 36 + 36) * 1.5, 35.2, 0.045, 0.045, #1c2026, 0, 0, 4);
    }
    demo_patch(b, 32, 8, function(u, v) { var r = 2.15 * dcos(v * 86); return [dcos(u * 360) * r, dsin(u * 360) * r, 36.8 + 1.9 * dsin(v * 90)]; }, #b02820, 10);
    demo_patch(b, 32, 1, function(u, v) { return [dcos(u * 360) * 2.15 * v, dsin(u * 360) * 2.15 * v, 36.8]; }, #402018);
    demo_ball(b, 0, 0, 38.9, 0.34, 0.34, #d8a840, 10, 0, 12);
    demo_pole(b, 0, 0, 39, 0, 0, 41.2, 0.06, 0.02, #1c2026, 0, 0, 5);
    // the keeper's house
    var x1 = -7.6, x2 = -3.0, y1 = -2.6, y2 = 2.6, z1 = 7.2, z2 = 11.0, k;
    demo_box(b, x1, y1, z1, x2, y2, z2, #dcd4c4, 10);
    for (k = -1; k <= 1; k += 2) demo_patch(b, 10, 8, method({ k: k }, function(u, v) { return [lerp(-8.1, -2.5, u), k * lerp(3.15, 0, v), lerp(10.7, 13.3, v)]; }), #39434e, 1, 0);
    demo_patch(b, 1, 4, function(u, v) { return [-7.62, (u * 2 - 1) * 2.6 * (1 - v), 11.0 + v * 2.1]; }, #dcd4c4, 10);
    demo_patch(b, 1, 4, function(u, v) { return [-2.98, (u * 2 - 1) * 2.6 * (1 - v), 11.0 + v * 2.1]; }, #dcd4c4, 10);
    demo_box(b, -6.9, -0.5, 12.2, -6.1, 0.4, 14.5, #7a4436);
    for (i = 0; i < 2; i++) for (k = -1; k <= 1; k += 2) {
        demo_slab(b, -6.5 + i * 2.2, k * 2.6, 9.4, k > 0 ? 90 : 270, 0.55, 0.65, 0.10, #40352c);
        demo_slab(b, -6.5 + i * 2.2, k * 2.63, 9.4, k > 0 ? 90 : 270, 0.43, 0.53, 0.12, #ffb04c, 3, 1.6);
        demo_slab(b, -6.5 + i * 2.2, k * 2.68, 9.4, k > 0 ? 90 : 270, 0.03, 0.53, 0.12, #40352c);
    }
    demo_slab(b, -7.6, 0, 9.3, 180, 0.55, 0.6, 0.12, #ffb04c, 3, 1.6);
    demo_slab(b, -7.65, 0, 9.3, 180, 0.04, 0.6, 0.12, #40352c);
    // a rail around the top of the rock
    var rx, ry, rz, ox, oy, oz;
    for (i = 0; i <= 26; i++) {
        a = 150 + i * 10; rx = dcos(a) * 8.2; ry = dsin(a) * 7.4; rz = max(demo_rock_ground(rx, ry), 6.6);
        demo_pole(b, rx, ry, rz - 0.3, rx, ry, rz + 1.15, 0.06, 0.06, #c8c2b4, 0, 0, 5);
        if (i > 0) for (k = 0; k < 2; k++) demo_pole(b, ox, oy, oz + 0.6 + k * 0.5, rx, ry, rz + 0.6 + k * 0.5, 0.045, 0.045, #c8c2b4, 0, 0, 4);
        ox = rx; oy = ry; oz = rz;
    }
}

/// A flat box on a wall that looks to an angle: half width, half height, thickness.
function demo_slab(b, x, y, z, angle, w, h, thick, colour, kind = 0, number = 0) {
    var c = dcos(angle), s = dsin(angle), i, k, e, f, sides = [[1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]], ends = [[-1, -1], [1, -1], [-1, 1], [-1, 1], [1, -1], [1, 1]], p;
    for (i = 0; i < 5; i++) for (k = 0; k < 6; k++) {
        f = sides[i]; e = ends[k];
        if (f[0] != 0) p = [1, e[0], e[1]];
        else if (f[1] != 0) p = [e[0], f[1], e[1]];
        else p = [e[0], e[1], f[2]];
        vertex_position_3d(b, x + c * p[0] * thick - s * p[1] * w, y + s * p[0] * thick + c * p[1] * w, z + p[2] * h);
        vertex_normal(b, c * f[0] - s * f[1], s * f[0] + c * f[1], f[2]);
        vertex_colour(b, colour, 1);
        vertex_texcoord(b, kind, number);
    }
}

function PageLighthouse() : DemoPage() constructor {
    film_seconds = 11;
    shot_frames = 90;
    film = global.demo.film != "";
    water = water_create({ cells: 128, seed: 5 });
    water_preset(water, "storm");
    storm = 1;
    water.models_fade = true;
    water.foam_from = 0.84;
    water.haze = 0.0042;
    water.roughness = 0.14;
    water.shore_foam = 1;
    water.shore_width = 2.6;
    water.clearness = 3.4;
    water.colour_deep = #062a34;
    water.colour_shallow = #3aa89c;
    water_ripples(water, 80, 512);
    water_ripples_follow(water, 0, 0);
    water_set_ground(water, -60, -60, 60, 60, demo_rock_ground, 256);
    stage = new DemoStage(water);
    var S = stage.sky;
    // the last light of the evening comes from behind the tower
    S.sun = [-0.80, 0.52, 0.20];
    S.sun_colour = [1.05, 1.22, 1.32];
    S.horizon = [0.37, 0.51, 0.58];
    S.zenith = [0.065, 0.12, 0.21];
    S.clouds = 0.96;
    S.dark = 0.55;
    stage.wet = 1;
    stage.shadow_at = [0, 0, 18]; stage.shadow_size = 76; stage.shadow_far = 110;
    stage.glow_from = 0.93; stage.rays = 0.9; stage.glow_power = 0.8; stage.corners = 0.75; stage.contrast = 1.08; stage.colourful = 1.16;
    rock = demo_model(demo_rock);
    tower = demo_model(demo_lighthouse);
    cam = new DemoOrbit(0, 0, 13, 318, 7, 62);
    lamp_turn = 200;
    wind = 205;                 // where the waves run to
    breaks = [];                // places on the rock where waves break
    for (var i = -4; i <= 4; i++) array_push(breaks, { x: -dcos(wind + i * 19) * 17, y: dsin(wind + i * 19) * 15.5, was: 0, rest: i * 0.2 });
    dice = new DemoDice(12);
    next_flash = 1.0;
    bolt = [];
    demo_slider(40, 660, 300, "Calm to storm", 0, 1, 1, method(self, function(v) { storm = v; }));
    static waves = function() { water_set_waves(water, lerp(0.5, 8.6, storm), lerp(30, 68, storm), wind, 0.9); };
    waves();

    static step = function(dt) {
        var i, o, h, rise, k, out_x, out_y;
        if (!film) waves();
        water_update(water, dt);
        // waves that hit the rock
        for (i = 0; i < array_length(breaks); i++) {
            o = breaks[i];
            h = water_get_height(water, o.x, o.y);
            rise = dt > 0 ? (h - o.was) / dt : 0;
            o.was = h; o.rest -= dt;
            if (o.rest > 0 || h < 0.6 || rise < 1.1) continue;
            o.rest = dice.roll(2.6, 3.6);
            k = clamp((h * 0.5 + rise * 0.35) / 3.4, 0.25, 1.25);
            out_x = o.x / 17; out_y = o.y / 17;
            var warm = [1.16, 1.02, 0.92];
            // a wall of water, and a low broad one in front of it
            stage.burst(o.x * 0.97, o.y * 0.97, h - 0.6, 15 + 16 * k, { vx: -out_x * 2.5, vy: -out_y * 2.5, out: 3.5 + 2.5 * k, line: [-out_y * 4.2, out_x * 4.2, 0], wide: 1.6, size: 1.25 + 1.0 * k, life: 2.6 + k * 0.9, thick: 0.52, weight: 10.5, air: 0.42, tint: warm });
            stage.burst(o.x * 1.04, o.y * 1.04, h - 0.8, 6 + 7 * k, { vx: out_x * 4, vy: out_y * 4, out: 7, line: [-out_y * 5, out_x * 5, 0], wide: 2, size: 1.5, life: 1.9, thick: 0.5, tint: warm });
            water_splash(water, o.x * 1.15, o.y * 1.15, 5, 0.35 * k, 1);
        }
        // lightning
        stage.flash = max(0, stage.flash - dt * (stage.flash > 0.5 ? 9 : 2.4));
        next_flash -= dt;
        if (next_flash < 0 && storm > 0.6) {
            stage.flash = 1;
            if (dice.roll() < 0.5) next_flash = 0.14;
            else { next_flash = dice.roll(2.2, 4.4); strike(); }
        }
        lamp_turn += dt * 42;
        var away = cam.turn;
        if (film) {
            k = demo_keys([[-1, 322, 58, 3.2, 15, 50], [0, 318, 55, 3.4, 15, 50], [5, 300, 49, 4.4, 16, 51], [9, 284, 47, 7, 17, 52], [12, 274, 49, 10, 17, 52]], stage.t - film_from);
            stage.eye = [dcos(k[0]) * k[1], -dsin(k[0]) * k[1], k[2]];
            stage.at = [0, 0, k[3]];
            stage.fov = k[4];
        }
        else {
            cam.step(dt);
            stage.eye = [cam.ex, cam.ey, cam.ez];
            stage.at = [0, 0, 16];
        }
        stage.eye[2] = max(stage.eye[2], water_get_height(water, stage.eye[0], stage.eye[1]) + 2.0, demo_rock_ground(stage.eye[0], stage.eye[1]) + 1.5);
        // the beams light up the spray as they pass over it
        for (i = 0; i < array_length(stage.bursts); i++) {
            o = stage.bursts[i]; k = beam_at(o.x, o.y) * 0.55;
            o.tint = [1.16 + k * 0.75, 1.02 + k * 0.42, 0.92 + k * 0.08];
        }
        stage.lean = sin(stage.t * 0.7) * 1.1 * storm;
        stage.step(dt);
    };
    /// a line of light in the clouds, far behind the tower
    static strike = function() {
        var e = stage.eye, a = point_direction(e[0], e[1], 0, 0) + dice.roll(-26, 26), bx = e[0] + dcos(a) * 700, by = e[1] - dsin(a) * 700, z = 300, off = 0;
        bolt = [];
        while (z > 0 && array_length(bolt) < 40) {
            array_push(bolt, [bx - dsin(a) * off, by - dcos(a) * off, z, 1.6, 1]);
            z -= dice.roll(8, 22); off += dice.roll(-15, 15);
        }
    };
    static models = function(pass) { stage.put(rock); stage.put(tower); };
    /// how much of the beams' light falls on this side of the rock
    static beam_at = function(bx, by) {
        var d = (bx * dcos(lamp_turn) - by * dsin(lamp_turn)) / sqrt(bx * bx + by * by);
        return power(abs(d), 6);
    };
    static lights = function() {
        var k, i, p, c, s, e = stage.eye, d, toward;
        // two beams, and their light in the eye when they look this way
        for (k = 0; k < 2; k++) {
            c = dcos(lamp_turn + k * 180); s = -dsin(lamp_turn + k * 180);
            p = [];
            for (i = 0; i <= 24; i++) { d = 1.0 + i * 6; array_push(p, [c * d, s * d, 35.2 - d * 0.035, 0.9 + d * 0.25, 0.42 * power(1 - i / 24, 1.1)]); }
            stage.shine(p, #ffd48c);
            for (i = 0; i <= 24; i++) { p[i][3] *= 0.5; p[i][4] *= 0.8; }
            stage.shine(p, #ffe6b0);
            toward = (e[0] * c + e[1] * s) / sqrt(e[0] * e[0] + e[1] * e[1]);
            if (toward > 0) stage.halo(c * 1.4, s * 1.4, 35.2, 3 + 20 * power(toward, 50), #ffe0a0, 0.35 + 0.65 * power(toward, 30));
        }
        stage.halo(0, 0, 35.2, 5.5, #ffb860, 0.55);
        if (stage.flash > 0.25 && array_length(bolt) > 1) stage.shine(bolt, #d8e8ff);
    };
    static draw = function() { stage.mirrored = method(self, lights); stage.draw(method(self, models), method(self, lights)); };
    static gui = function() { demo_text(210, 24, "Drag to look around, wheel to come closer", 17, #e0ecf0); };
    static clean = function() { vertex_delete_buffer(rock); vertex_delete_buffer(tower); stage.clean(); water_destroy(water); };
    // the film begins when the sea is already at work
    film_from = 0;
    if (film) { film_from = real("0" + demo_switch("from")); if (film_from == 0) film_from = 7.2; repeat (round(film_from * 60)) step(1 / 60); }
}
