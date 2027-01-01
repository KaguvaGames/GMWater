// Rubber ducks in a clear lagoon: each one is a water_floater, so it rides the waves that are drawn.

/// A duck, about 2 long, water at z = 0, it looks to +x.
function demo_duck(b) {
    var k;
    // body: wide in the middle, the tail goes up
    demo_patch(b, 36, 26, function(u, v) {
        var a = u * 360, x0 = lerp(-1.18, 0.92, v), w = power(max(0, sin(power(v, 0.78) * pi)), 0.56), up = dsin(a), tail = power(max(0, 1 - v * 2.4), 1.6);
        return [x0, dcos(a) * 0.80 * w * (1 - tail * 0.35), 0.16 + up * (up > 0 ? 0.50 : 0.52) * w + tail * 0.62 + 0.08 * v];
    }, #ffc814, 9, 0);
    // wings
    for (k = -1; k <= 1; k += 2) demo_patch(b, 16, 14, method({ k: k }, function(u, v) {
        var a = u * 360, e = v * 180 - 90, c = dcos(e), long = dcos(a) * c;
        return [-0.20 + long * 0.60 - (1 - long) * 0.03, k * (0.70 + dsin(a) * c * 0.20), 0.36 + dsin(e) * 0.27 + max(0, -long) * 0.20];
    }), #ffb80c, 9, 0);
    // neck and head
    demo_patch(b, 28, 20, function(u, v) {
        var a = u * 360, e = v * 180 - 90;
        return [0.52 + dcos(a) * dcos(e) * 0.56, dsin(a) * dcos(e) * 0.54, 1.18 + dsin(e) * 0.54];
    }, #ffcc1c, 9, 0);
    demo_patch(b, 24, 6, function(u, v) { var r = lerp(0.62, 0.40, v); return [0.42 + 0.08 * v + dcos(u * 360) * r * 0.95, dsin(u * 360) * r * 0.95, 0.50 + v * 0.34]; }, #ffc814, 9, 0);
    // beak: two halves, a little open
    for (k = 0; k < 2; k++) demo_patch(b, 18, 8, method({ k: k }, function(u, v) {
        var a = u * 360, r = sin((0.10 + v * 0.80) * pi), far = lerp(0.92, 1.42, v);
        return [far, dcos(a) * lerp(0.30, 0.22, v) * (v > 0.95 ? 0.2 : 1), (k == 0 ? 1.13 : 1.03) + dsin(a) * 0.075 * r + (k == 0 ? 0.10 * v * v : -0.06 * v)];
    }), k == 0 ? #ff7814 : #e85c08, 9, 0);
    // eyes
    for (k = -1; k <= 1; k += 2) {
        demo_ball(b, 0.86, k * 0.36, 1.38, 0.135, 0.16, #fffdf4, 9, 0, 14);
        demo_ball(b, 0.945, k * 0.395, 1.385, 0.085, 0.105, #14100c, 9, 0, 12);
        demo_ball(b, 1.005, k * 0.40, 1.43, 0.028, 0.03, #ffffff, 3, 0, 8, 1.2);
    }
}

function PageDucks() : DemoPage() constructor {
    film_seconds = 10;
    shot_frames = 200;
    film = global.demo.film != "";
    water = water_create({ cells: 128, seed: 3 });
    water_preset(water, "tropical");
    water_set_waves(water, 0.95, 17, 40, 0.75);
    water.models_fade = true;
    water.caustics = 1;
    water.caustics_size = 7;
    water.clearness = 15;
    water.shore_foam = 0.9;
    water.shore_width = 1.1;
    water.haze = 0.0007;
    water_set_ground(water, -330, -330, 330, 330, demo_ground, 256);
    cx = -106; cy = -10;             // the middle of the scene, in the island's lagoon
    water_ripples(water, 50, 512);
    water_ripples_follow(water, cx, cy);
    stage = new DemoStage(water);
    var S = stage.sky;
    S.sun = [-0.78, 0.30, 0.60];
    S.sun_colour = [1.30, 1.16, 0.94];
    S.horizon = [0.68, 0.85, 0.94];
    S.zenith = [0.10, 0.37, 0.80];
    S.clouds = 0.48;
    stage.shadow_at = [cx, cy, 0]; stage.shadow_size = 52; stage.shadow_far = 70;
    stage.rays = 0.3; stage.glow_from = 0.92; stage.colourful = 1.16; stage.sway = 1;
    duck = demo_model(demo_duck);
    island = demo_model(demo_island);
    garden = demo_model(demo_garden);
    reef = demo_model(function(b) { demo_reef(b, -112, 26); });
    cam = new DemoOrbit(cx, cy, 1.5, 200, 20, 26);
    dice = new DemoDice(21);
    ducks = [];
    next = 0; count = 0;
    /// a duck falls in from this height
    static drop = function(dx, dy, dz, size) {
        var f = water_floater_create(water, 1.7 * size, 1.4 * size, { height: 0.02 * size, stiffness: 3.2, damping: 0.24, lean: 1 });
        f.x = dx; f.y = dy; f.direction = dice.roll(0, 360);
        array_push(ducks, { f: f, size: size, air: dz, fall: -dice.roll(0, 3), roll: dice.roll(-50, 50), turn: dice.roll(-40, 40), vx: 0, vy: 0 });
        if (array_length(ducks) > 100) array_delete(ducks, 1, 1);
    };
    static step = function(dt) {
        var D = global.demo, i, j, a, b2, h, d, far, want, k;
        cam.step(dt);
        if (D.pressed && !D.over_ui) {
            k = cam.ray();
            h = water_raycast(water, cam.ex, cam.ey, cam.ez, k[0], k[1], k[2], 200);
            if (!is_undefined(h)) repeat (3) drop(h.x + dice.roll(-2, 2), h.y + dice.roll(-2, 2), 8 + dice.roll(0, 5), dice.roll(0.5, 0.95));
        }
        water_update(water, dt);
        // they come down like rain, and then the large one
        next -= dt;
        if (next < 0 && count < 99) {
            next = 0.055;
            k = count * 137.5;
            d = 4.5 + sqrt(frac(count * 0.618)) * 11.5;
            drop(cx + dcos(k) * d, cy + dsin(k) * d, 13 + dice.roll(0, 7), dice.roll(0.5, 1.0));
            count++;
            if (count == 30) {
                drop(cx, cy, 30, 3.3);
                k = ducks[array_length(ducks) - 1];
                k.f.direction = 236; k.roll = -14; k.turn = 5;
            }
        }
        for (i = array_length(ducks) - 1; i >= 0; i--) {
            a = ducks[i];
            if (a.air > 0) {
                a.fall -= 9.81 * dt; a.air += a.fall * dt;
                a.roll += a.turn * dt * 2;
                h = water_get_height(water, a.f.x, a.f.y);
                if (a.air < h) {
                    a.air = 0;
                    water_splash(water, a.f.x, a.f.y, 1.0 * a.size, 1, 0.9);
                    stage.burst(a.f.x, a.f.y, h - 0.1, 3.2 + a.size * 3.2, { out: 1.6 + 1.9 * a.size, wide: a.size * 0.8, size: 0.16 + a.size * 0.22, life: 0.9 + a.size * 0.35, thick: 0.6 });
                    water_floater_update(a.f, 0);
                    a.f.vz = a.fall * 0.55; a.f.vp = a.turn * 3; a.f.vr = a.roll;
                    if (a.size > 2) for (j = 0; j < array_length(ducks); j++) {
                        // the large one's wave lifts the others
                        b2 = ducks[j]; d = point_distance(0, 0, b2.f.x - a.f.x, b2.f.y - a.f.y);
                        if (b2.air > 0 || d < 0.1) continue;
                        k = max(0, 1 - d / 17);
                        b2.f.vz += k * 7; b2.f.vr += k * 130 * (j mod 2 == 0 ? 1 : -1); b2.vx += (b2.f.x - a.f.x) / d * k * 4; b2.vy += (b2.f.y - a.f.y) / d * k * 4;
                    }
                }
                continue;
            }
            // they push each other apart, and the wind turns them
            for (j = 0; j < i; j++) {
                b2 = ducks[j];
                if (b2.air > 0) continue;
                want = (a.size + b2.size) * 1.0; h = b2.f.x - a.f.x; d = b2.f.y - a.f.y;
                if (abs(h) > want || abs(d) > want) continue;
                far = sqrt(h * h + d * d);
                if (far > want || far < 0.01) continue;
                k = (want - far) / far * 5 * dt;
                a.vx -= h * k * b2.size; a.vy -= d * k * b2.size; b2.vx += h * k * a.size; b2.vy += d * k * a.size;
            }
            k = exp(-dt * 1.1);
            a.vx = a.vx * k + (cx - a.f.x) * dt * 0.12; a.vy = a.vy * k + (cy - a.f.y) * dt * 0.12;
            a.f.x += a.vx * dt; a.f.y += a.vy * dt;
            a.f.direction += sin(stage.t * 0.6 + i * 2.1) * (a.size > 2 ? 2 : 9) * dt;
            water_floater_update(a.f, dt);
            water_splash(water, a.f.x, a.f.y, 0.8 * a.size, clamp(-a.f.vz * dt * 0.5, -0.25, 0.25), 0.002);
        }
        stage.eye = [cam.ex, cam.ey, cam.ez]; stage.at = [cx, cy, 1.5];
        if (film) {
            k = demo_keys([[-1, 196, 23, 3.0, 4.2, 52], [0, 200, 22, 3.0, 4.0, 52], [3, 212, 19, 3.4, 3.4, 52], [6.5, 236, 18, 5.2, 2.0, 50], [10, 256, 20, 8.5, 1.0, 50], [12, 266, 21, 9, 1.0, 50]], stage.t - film_from);
            stage.eye = [cx + dcos(k[0]) * k[1], cy - dsin(k[0]) * k[1], k[2]];
            stage.at = [cx, cy, k[3]]; stage.fov = k[4];
        }
        stage.eye[2] = max(stage.eye[2], water_get_height(water, stage.eye[0], stage.eye[1]) + 0.6);
        stage.step(dt);
    };
    static models = function(pass) {
        var i, a, z;
        for (i = 0; i < array_length(ducks); i++) {
            a = ducks[i]; z = a.size;
            stage.put(duck, matrix_multiply(matrix_build(0, 0, 0, 0, 0, 0, z, z, z), a.air > 0 ? matrix_build(a.f.x, a.f.y, a.air, a.roll, a.roll * 0.6, a.f.direction, 1, 1, 1) : a.f.matrix));
        }
        if (pass == "shadow") return;
        stage.put(island);
        if (pass != "underwater") stage.put(garden);
        if (pass != "reflection") stage.put(reef);
    };
    static draw = function() { stage.draw(method(self, models)); };
    static gui = function() { demo_text(210, 24, "Click on the water: more ducks", 17, #e0ecf0); };
    static clean = function() {
        var i, m = [duck, island, garden, reef];
        for (i = 0; i < 4; i++) vertex_delete_buffer(m[i]);
        stage.clean(); water_destroy(water);
    };
    film_from = film ? 1.55 : 0;
    repeat (round(film_from * 60)) step(1 / 60);
}
