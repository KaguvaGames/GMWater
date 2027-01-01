// White water: a kayak runs down a river through a canyon. water_river_get says how fast the water is there, and where it falls.

/// The middle of the river, and how high it is, at x. It runs from x = -30 to 330.
function demo_canyon_y(x) { return 13 * sin(x * 0.031 + 0.4) + 5 * sin(x * 0.077 + 1.0); }

/// Where the river falls: [x, how long, how far down]
function demo_canyon_falls() {
    static falls = [[10, 7, 1.5], [34, 9, 2.3], [62, 6, 1.5], [84, 10, 2.9], [116, 7, 1.8], [141, 9, 2.4], [170, 8, 2.1], [200, 9, 2.6], [232, 7, 1.7], [262, 9, 2.4], [295, 8, 2.0]];
    return falls;
}

function demo_canyon_z(x) {
    var f = demo_canyon_falls(), i, z = 30 - x * 0.012, t;
    for (i = 0; i < array_length(f); i++) {
        t = clamp((x - f[i][0]) / f[i][1], 0, 1);
        z -= f[i][2] * t * t * (3 - 2 * t);
    }
    return z;
}

function demo_canyon_half(x) { return 5.0 + 1.1 * sin(x * 0.052) + 0.7 * sin(x * 0.13 + 2); }

/// A point of the canyon's side: u along (0 to 1), v from the river's bed (0) up the wall and out over the plain (1). side is 1 or -1.
function demo_canyon_wall(u, v, side) {
    static profile = [[-0.55, -1.2], [0.82, -0.7], [1.12, 0.5], [1.5, 1.0], [1.9, 2.2], [2.0, 6.5], [2.25, 9.6], [2.95, 10.4], [3.15, 14.5], [3.3, 19.5], [4.1, 20.4], [4.3, 25.5], [5.0, 27.6], [7.5, 28.6], [13, 29.5], [26, 30.5]];
    var x0 = lerp(-34, 334, u), n = array_length(profile) - 1, k = min(floor(v * n), n - 1), f = v * n - k, half = demo_canyon_half(x0), out = lerp(profile[k][0], profile[k + 1][0], f), up = lerp(profile[k][1], profile[k + 1][1], f);
    var rough = clamp((out - 1.0) * 1.4, 0, 1), s = side * 200 + x0, a, b, c, tall, slope = (demo_canyon_y(x0 + 0.5) - demo_canyon_y(x0 - 0.5)), q = 1 / sqrt(1 + slope * slope), dist;
    a = demo_noise(s * 0.045 + 300, 3.5); b = demo_noise(s * 0.17 + 320, up * 0.05 + 9); c = demo_noise(s * 0.55 + 340, up * 0.35 + 20);
    tall = 0.72 + 0.62 * demo_noise(s * 0.021 + 310, 30);
    if (up > 2) up = 2 + (up - 2) * tall + (out > 4.5 ? (b - 0.5) * 3 : 0);
    dist = half * min(out, 1.12) + max(0, out - 1.12) * 5.4 + rough * ((a - 0.42) * 13 + (b - 0.5) * 5.5 + (c - 0.5) * 1.5) * (out > 1.9 ? 1 : 0.25);
    if (out > 1.12) dist = max(dist, half * 1.12 + 0.3);
    up += (c - 0.5) * 0.7 * clamp(out, 0, 1);
    return [x0 - slope * q * dist * side, demo_canyon_y(x0) + q * dist * side, demo_canyon_z(x0) + up];
}

function demo_canyon(b) {
    for (var side = -1; side <= 1; side += 2) demo_patch(b, 300, 42, method({ side: side }, function(u, v) { var p = demo_canyon_wall(u, v, side); p[3] = v > 0.84 ? 0.15 : 0.9; return p; }), method({ side: side }, function(u, v) {
        if (v < 0.19) return #a88868;
        if (v > 0.84) return merge_colour(#c8905c, #8c9458, clamp(demo_noise(u * 90, v * 14 + side * 5) * 2 - 0.7, 0, 1));
        return #c8703c;
    }), 8, 0, side > 0);
}

/// What throws a shadow: stones in and beside the river, and the arches. (The walls would only draw stripes on themselves.)
function demo_canyon_loose(b) {
    var D = new DemoDice(5), i, k, p, s, x0, r, a;
    for (i = 0; i < 260; i++) {
        x0 = D.roll(-20, 325); s = D.roll() < 0.5 ? -1 : 1; r = D.roll(0.90, 1.25) * demo_canyon_half(x0); k = D.roll(0.35, 1.5);
        demo_ball(b, x0, demo_canyon_y(x0) + r * s, demo_canyon_z(x0) + k * 0.1, k, k * 0.8, merge_colour(#b07850, #6c5040, D.roll()), 8, 0.45, 14);
    }
    var stones = demo_canyon_stones();
    for (i = 0; i < array_length(stones); i++) { p = stones[i]; demo_ball(b, p[0], p[1], p[2] - 0.1, p[3], p[3] * 0.95, #80604c, 8, 0.45, 18); }
    // two arches over the river
    demo_arch(b, 74, 15, 3.2);
    demo_arch(b, 186, 17, 4.2);
}

/// Stones in the river that the kayak goes around: x, y, z, size
function demo_canyon_stones() {
    static list = undefined;
    if (!is_undefined(list)) return list;
    list = [];
    var f = demo_canyon_falls(), i, j, x0, s, D = new DemoDice(15);
    for (i = 0; i < array_length(f); i++) for (j = 0; j < 3; j++) {
        x0 = f[i][0] + D.roll(0, f[i][1] + 5); s = (j mod 2 == 0 ? 1 : -1) * D.roll(0.48, 0.86) * demo_canyon_half(x0);
        array_push(list, [x0, demo_canyon_y(x0) + s, demo_canyon_z(x0), D.roll(0.7, 1.35)]);
    }
    return list;
}

function demo_arch(b, x, high, thick) {
    demo_patch(b, 22, 40, method({ x: x, high: high, thick: thick, y: demo_canyon_y(x), z: demo_canyon_z(x) }, function(u, v) {
        var a = u * 360, e = (v * 2 - 1) * 17, top = high * (1 - 0.55 * sqr(v * 2 - 1)), n = demo_noise(v * 9 + x, dcos(a) * 1.3 + 40) - 0.5, m = demo_noise(v * 26 + x, dsin(a) * 2 + dcos(a) * 2 + 60) - 0.5;
        var r = thick * (0.72 + 0.7 * sqr(v * 2 - 1)) * (1 + n * 0.9 + m * 0.3);
        return [x + dcos(a) * r * 1.15 + n * 2, y + e, z + top + dsin(a) * r * 0.72 + m * 0.6];
    }), #c8703c, 8, 0.9);
}

/// Junipers and bushes on the plain and the ledges.
function demo_canyon_green(b) {
    var D = new DemoDice(83), i, side, u, v, p, s, k, a, c;
    for (i = 0; i < 300; i++) {
        side = D.roll() < 0.5 ? -1 : 1; u = D.roll(0.02, 0.98); v = D.roll() < 0.62 ? D.roll(0.83, 0.97) : 0.455 + D.roll(0, 0.02);
        p = demo_canyon_wall(u, v, side); s = D.roll(0.7, 1.5) * (v < 0.6 ? 0.7 : 1.15);
        c = merge_colour(#3c6a34, #7c8c3c, D.roll());
        if (i mod 3 == 0) {
            demo_pole(b, p[0], p[1], p[2] - 0.4, p[0], p[1], p[2] + 1.6 * s, 0.16 * s, 0.1 * s, #6c4c34, 0, 0, 5);
            for (k = 0; k < 4; k++) demo_pole(b, p[0], p[1], p[2] + (0.9 + k * 0.95) * s, p[0], p[1], p[2] + (2.3 + k * 1.0) * s, (1.25 - k * 0.27) * s, 0.05, merge_colour(#24502c, c, 0.3 + k * 0.12), 7, 0, 9);
        }
        else for (k = 0; k < 3; k++) { a = D.roll(0, 360); demo_ball(b, p[0] + dcos(a) * 0.5 * s, p[1] + dsin(a) * 0.5 * s, p[2] + 0.3 * s, 0.75 * s, 0.6 * s, c, 7, 1.2, 8); }
    }
}

/// The boat, 4.2 long, bow to +x; and who sits in it.
function demo_kayak(b) {
    demo_patch(b, 20, 30, function(u, v) {
        var a = u * 360, t = v * 2 - 1, w = 0.40 * power(max(0, 1 - power(abs(t), 2.3)), 0.75), rise = 0.24 * power(abs(t), 3.2);
        return [t * 2.1, dcos(a) * w, 0.10 + rise + dsin(a) * (dsin(a) > 0 ? 0.17 : 0.20) * power(max(0, 1 - sqr(t)), 0.45)];
    }, function(u, v) { return dsin(u * 360) > -0.1 && (v > 0.90 || v < 0.1 || abs(v - 0.72) < 0.018) ? #fff4e0 : (dsin(u * 360) > -0.1 ? #f03c14 : #c82408); }, 9);
    demo_patch(b, 18, 3, function(u, v) { var r = lerp(0.36, 0.25, v); return [-0.12 + dcos(u * 360) * r * 1.25, dsin(u * 360) * r, 0.24 + v * 0.12]; }, #20242c);
    // body and life vest
    demo_patch(b, 20, 18, function(u, v) { var r = (0.19 + 0.07 * sin(v * pi * 0.9)) * sqrt(max(0, 1 - power(v, 7))); return [-0.14 + dcos(u * 360) * r * 0.80 + v * 0.05, dsin(u * 360) * r * 1.18, 0.28 + v * 0.62]; }, function(u, v) { return v < 0.14 ? #243c5c : (abs(v - 0.5) < 0.07 ? #e8ecec : #ffc81c); });
    demo_pole(b, -0.08, 0, 0.84, -0.07, 0, 1.0, 0.06, 0.055, #d89c74, 0, 0, 10);
    demo_ball(b, -0.07, 0, 1.06, 0.115, 0.14, #d89c74, 0, 0, 14);
    demo_patch(b, 20, 8, function(u, v) { var e = v * 100 - 10; return [-0.085 + dcos(u * 360) * dcos(e) * 0.155, dsin(u * 360) * dcos(e) * 0.145, 1.09 + dsin(e) * 0.14]; }, #f8f4ec, 9);
    demo_patch(b, 20, 1, function(u, v) { return [-0.085 + dcos(u * 360) * lerp(0.155, 0.158, v), dsin(u * 360) * lerp(0.145, 0.148, v), 1.07 + v * 0.05]; }, #f03c14, 9);
}

/// Paddle and arms: they turn together around the chest, (0, 0, 0).
function demo_paddle(b) {
    var k;
    demo_pole(b, 0.34, -1.12, 0, 0.34, 1.12, 0, 0.018, 0.018, #20242c, 0, 0, 7);
    for (k = -1; k <= 1; k += 2) {
        demo_patch(b, 12, 8, method({ k: k }, function(u, v) { var a = u * 360, w = 0.10 * power(sin((0.1 + v * 0.85) * pi), 0.5); return [0.34 + dcos(a) * 0.018, k * lerp(1.05, 1.5, v), dsin(a) * w]; }), #ffd020, 9);
        demo_pole(b, -0.10, k * 0.24, 0.10, 0.06, k * 0.46, -0.08, 0.065, 0.055, #ffc81c, 0, 0, 8);
        demo_pole(b, 0.06, k * 0.46, -0.08, 0.33, k * 0.40, 0.0, 0.052, 0.045, #d89c74, 0, 0, 8);
        demo_ball(b, 0.34, k * 0.40, 0, 0.055, 0.055, #20242c, 0, 0, 8);
    }
}

function PageCanyon() : DemoPage() constructor {
    film_seconds = 11;
    shot_frames = 120;
    film = global.demo.film != "";
    water = water_create();             // never drawn: it has the colours, the sky and the time of the river
    water_preset(water, "lake");
    water.colour_shallow = #54c0a8;
    water.colour_deep = #0c5450;
    water.haze = 0.0032;
    water.roughness = 0.22;
    stage = new DemoStage(water);
    stage.sea = false;
    var S = stage.sky, i, x0, points = [], f = demo_canyon_falls();
    // the morning sun from behind, on the walls ahead
    S.sun = [-0.52, 0.34, 0.66];
    S.sun_colour = [1.95, 1.50, 1.06];
    S.horizon = [0.86, 0.84, 0.82];
    S.zenith = [0.16, 0.38, 0.72];
    S.clouds = 0.42;
    stage.shadow_size = 88; stage.shadow_far = 110;
    stage.rays = 0.75; stage.glow_from = 0.92; stage.colourful = 1.10; stage.contrast = 1.10;
    for (x0 = -32; x0 <= 332; x0 += 4) array_push(points, [x0, demo_canyon_y(x0), demo_canyon_z(x0) + 0.05, demo_canyon_half(x0) * 2.05]);
    river = water_river_create(points, { speed: 3.4, steep: 3.2, pattern: 2.8, waves: 1.2, columns: 14, step: 1.2 });
    river.clear = 0.55; river.foam = 0.85;
    land = demo_model(demo_canyon);
    loose = demo_model(demo_canyon_loose);
    green = demo_model(demo_canyon_green);
    boat = demo_model(demo_kayak);
    paddle = demo_model(demo_paddle);
    stones = demo_canyon_stones();
    dice = new DemoDice(9);
    place = film ? 16 : 0; side = 0; vx = 6; z = 0; vz = 0; pitch = 0; roll = 0; stroke = 0; aim = 0; spray = 0; yaw = 0; steer = 0;
    look = [0, 0, 0]; began = false;
    stage.fov = 62;
    static height = function(hx, hy, now) {
        // the ribbon is flat across; the boat also feels small waves, higher in white water
        return demo_canyon_z(hx) + 0.05 + (sin(now * 5.1 + hx * 0.9) * 0.6 + sin(now * 7.7 + hx * 1.7 + hy) * 0.4) * 0.11 * (1 + demo_steep(hx) * 7);
    };
    static step = function(dt) {
        var D = global.demo, r, want, now, k, i, s, y0, h1, h2, c, n, e, bow;
        water_update(water, dt);
        now = stage.t;
        y0 = demo_canyon_y(place) + side;
        r = water_river_get(river, place, y0);
        want = is_undefined(r) ? 5 : 3.4 + r.speed * 1.05;
        vx = lerp(vx, want, 1 - exp(-dt * 1.6));
        k = (demo_canyon_y(place + 0.5) - demo_canyon_y(place - 0.5));
        place += vx / sqrt(1 + k * k) * dt;
        if (place > 318) { place = 0; began = false; }
        // steering: keys, a finger on the left or right half, or by itself around the stones
        steer = keyboard_check(vk_right) + keyboard_check(ord("D")) - keyboard_check(vk_left) - keyboard_check(ord("A"));
        if (D.held && !D.over_ui) steer = D.mx > DEMO_W / 2 ? 1 : -1;
        if (steer != 0) aim = clamp(aim + steer * dt * 5, -3, 3);
        else {
            want = 0;
            for (i = 0; i < array_length(stones); i++) {
                s = stones[i];
                if (s[0] < place - 2 || s[0] > place + 13) continue;
                want -= sign(s[1] - demo_canyon_y(s[0])) * 1.5;
            }
            aim = lerp(aim, clamp(want, -1.9, 1.9), 1 - exp(-dt * 1.5));
        }
        c = side;
        side = lerp(side, aim, 1 - exp(-dt * 2.2));
        yaw = -darctan(k + (dt > 0 ? (side - c) / dt / max(2, vx) : 0));
        y0 = demo_canyon_y(place) + side;
        c = dcos(yaw); s = -dsin(yaw);
        h1 = height(place + c * 1.6, y0 + s * 1.6, now); h2 = height(place - c * 1.6, y0 - s * 1.6, now);
        want = (h1 + h2) / 2 - 0.03;
        if (!began) { z = want; vz = 0; }
        vz += ((want - z) * 55 - vz * 6) * dt;
        if (z > want + 0.25) vz -= 9 * dt;
        z += vz * dt;
        pitch = lerp(pitch, darctan2(h1 - h2, 3.2) * 1.15 - (z - want) * 20, 1 - exp(-dt * 7));
        roll = lerp(roll, sin(now * 3.1) * 7 + aim * 3 + sin(now * 5.3) * 11 * demo_steep(place), 1 - exp(-dt * 6));
        stroke += dt * 5.2;
        // spray: at the bow in white water, and where the river meets stones
        bow = [place + c * 1.8, y0 + s * 1.8];
        spray -= dt;
        n = demo_steep(place + 1);
        if (spray < 0 && n > 0.25) {
            spray = 0.16;
            stage.burst(bow[0] + 0.5, bow[1], h1 - 0.1, 2.0 + 3.2 * n + dice.roll(0, 1.2), { vx: vx * 0.75, vy: s * vx * 0.6, out: 1.8 + 1.4 * n, wide: 0.45, size: 0.20 + 0.14 * n, life: 0.5, thick: 0.30, tint: [0.72, 0.76, 0.80] });
        }
        for (i = 0; i < array_length(stones); i++) {
            s = stones[i];
            if (s[0] < place - 12 || s[0] > place + 60 || dice.roll() > dt * 2.6) continue;
            stage.burst(s[0] - s[3] * 0.9, s[1], s[2], 1.8 + dice.roll(0, 1.8), { vx: 1.5, out: 1.5, wide: s[3] * 0.8, size: 0.26, life: 0.8, thick: 0.34, tint: [0.72, 0.76, 0.80], line: [0, s[3] * 0.7, 0] });
        }
        // the camera behind the boat, above the water
        k = film ? demo_keys([[0, 6.4, 2.3, 1.6], [3, 5.8, 2.4, -1.5], [6, 8.0, 4.0, -2.5], [9, 5.8, 2.3, 1.8], [12, 6.6, 2.6, 2.0]], now) : [7.5, 2.7, 0.8];
        e = place - k[0];
        want = [e, demo_canyon_y(e) + side * 0.35 + k[2], demo_canyon_z(e + 3) + k[1]];
        h1 = place + 7;
        h2 = [h1, demo_canyon_y(h1), demo_canyon_z(h1 + 2) + 1.0];
        k = began ? 1 - exp(-dt * 7) : 1;
        for (i = 0; i < 3; i++) { stage.eye[i] = lerp(stage.eye[i], want[i], i == 0 ? 1 : k); look[i] = lerp(look[i], h2[i], i == 0 ? 1 : k); }
        stage.eye[2] = max(stage.eye[2], demo_canyon_z(stage.eye[0]) + 0.9);
        stage.at = look;
        stage.lean = sin(now * 1.3) * 1.6 - side * 0.8;
        stage.shadow_at = [place + 18, demo_canyon_y(place + 18), demo_canyon_z(place) + 6];
        began = true;
        stage.step(dt);
    };
    static models = function(pass) {
        if (pass != "shadow") stage.put(land);
        stage.put(loose);
        stage.put(green);
        var y0 = demo_canyon_y(place) + side, m = matrix_build(place, y0, z, roll, -pitch, yaw, 1, 1, 1);
        stage.put(boat, m);
        stage.put(paddle, matrix_multiply(matrix_build(0, 0, 0.66, dsin(stroke * 57.3) * 34, 0, dcos(stroke * 57.3) * 20, 1, 1, 1), m));
    };
    static clear = function() { water_river_draw(river, water); };
    static draw = function() { stage.draw(method(self, models), method(self, clear)); };
    static gui = function() { demo_text(210, 24, "Arrow keys, or touch the left or right side: steer", 17, #ffffff); };
    static clean = function() {
        var i, m = [land, loose, green, boat, paddle];
        for (i = 0; i < 5; i++) vertex_delete_buffer(m[i]);
        water_river_destroy(river);
        stage.clean(); water_destroy(water);
    };
}

/// How steep the river is at x, 0 to 1.
function demo_steep(x) { return clamp((demo_canyon_z(x - 0.5) - demo_canyon_z(x + 0.5)) * 2.4, 0, 1); }
