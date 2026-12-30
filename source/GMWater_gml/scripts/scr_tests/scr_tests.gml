// The checks of the self-test. Each is [title, function].

function test_list() {
    return [
        ["wrong input", test_wrong],
        ["waves", test_waves],
        ["time", test_time],
        ["surface", test_surface],
        ["raycast", test_raycast],
        ["floating", test_floating],
        ["ground", test_ground],
        ["river", test_river],
        ["2D water", test_2d],
        ["clip plane", test_clip],
        ["drawn height", test_drawn],
        ["mirror and what lies in the water", test_views],
        ["splashes", test_splashes],
        ["shore", test_shore],
        ["speed", test_speed]
    ];
}

function test_wrong() {
    var bad = [undefined, "text", NaN, infinity, -5, {}, [], noone], i, w, v, r, f, p;
    for (i = 0; i < array_length(bad); i++) {
        v = bad[i];
        w = water_create(v);
        test_ok(is_struct(w), "water_create gives a water for settings " + string(i));
        water_set_waves(w, v, v, v, v);
        water_update(w, v);
        water_set_time(w, v);
        water_ripples(w, v, v);
        water_splash(w, v, v, v, v, v);
        water_wake(w, 0, 0, 0, 1, 1, 1, 0.01);
        water_ripples_follow(w, v, v);
        water_set_ground(w, 0, 0, 10, 10, v);
        r = water_get_height(w, v, v);
        test_ok(is_numeric(r) && !is_nan(r) && !is_infinity(r), "a height for wrong input " + string(i));
        test_ok(is_struct(water_get_surface(w, v, v)), "a surface for wrong input " + string(i));
        test_ok(water_preset(w, v) == false, "no preset " + string(i));
        test_ok(water_preset_mix(w, "lake", v, 0.5) == false, "no mix " + string(i));
        test_ok(is_undefined(water_river_create(v)), "no river " + string(i));
        test_ok(is_undefined(water_2d_create(0, 0, i == 3 ? NaN : -1, 10)), "no pool " + string(i));
        f = water_floater_create(w, 1, 1, v);
        water_floater_update(f, v);
        test_ok(is_array(f.matrix) && !is_nan(f.matrix[14]), "a floater " + string(i));
        water_destroy(w);
        // functions that get no water at all do nothing
        water_update(v, 1); water_destroy(v); water_set_waves(v, 1, 1); water_set_time(v, 0); water_splash(v, 0, 0, 1, 1); water_remove_ground(v);
        test_ok(water_get_height(v, 0, 0) == 0 && is_undefined(water_get_depth(v, 0, 0)) && is_undefined(water_raycast(v, 0, 0, 1, 0, 0, -1)), "no water " + string(i));
        test_ok(water_draw(v) == false && water_prepare(v, function() { }) == false && water_is_under(v) == false && water_river_draw(v, v) == false && water_2d_draw(v) == false, "draws nothing " + string(i));
        test_ok(is_undefined(water_river_get(v, 0, 0)) && water_2d_get_height(v, 0) == 0 && water_2d_inside(v, 0, 0) == 0, "no river, no pool " + string(i));
        water_2d_update(v, 1); water_2d_splash(v, 0, 1, 1); water_2d_destroy(v); water_river_destroy(v);
    }
    w = water_create();
    water_destroy(w);
    water_destroy(w);
    test_ok(water_draw(w) == false, "a destroyed water isn't drawn");
}

function test_waves() {
    var w = water_create(), i, j, h, low, high, sum, sq, n, names = ["pool", "lake", "tropical", "ocean", "storm"], text = "", heights;
    test_ok(water_get_height(w, 3, 4) != 0, "a new water has waves");
    water_set_waves(w, 0, 40);
    water_update(w, 3);
    test_near(water_get_height(w, 12, 5), 0, 0, "height 0 is a mirror");
    for (i = 0; i < 5; i++) {
        test_ok(water_preset(w, names[i]), names[i]);
        low = 1000; high = -1000; sum = 0; sq = 0; n = 0;
        heights = w.wave_length * 0.37;
        for (j = 0; j < 1500; j++) {
            h = water_get_height(w, (j mod 40) * heights, (j div 40) * heights * 1.13);
            low = min(low, h); high = max(high, h); sum += h; sq += h * h; n++;
            if (j mod 100 == 0) text += string_format(h, 1, 3) + " ";
        }
        // the mean of the highest third is four times the standard deviation
        h = 4 * sqrt(sq / n - sqr(sum / n));
        test_ok(h > w.wave_height * 0.75 && h < w.wave_height * 1.25, names[i] + " is as high as asked: " + string(h) + " for " + string(w.wave_height));
        test_ok(high <= w.__top + 0.0001 && low >= -w.__top - 0.0001, names[i] + " stays between its limits");
        test_ok(w.__sharp > 0 && w.__sharp <= 1, names[i] + " can't fold over");
    }
    // half-way is between the two
    water_preset_mix(w, "lake", "storm", 0.5);
    test_ok(w.wave_height > 0.12 && w.wave_height < 6, "a mix is between its presets");
    // the level moves everything
    h = water_get_height(w, 7, 9);
    w.level = 25;
    test_near(water_get_height(w, 7, 9) - h, 25, 0.0001, "the level lifts the water");
    test_log("heights " + string_copy(text, 1, 80));
    test_sum("heights", text);
    water_destroy(w);
}

function test_time() {
    var a = water_create({ seed: 5 }), b = water_create({ seed: 5 }), c = water_create({ seed: 6 }), i, h, before, most = 0;
    water_preset(a, "ocean"); water_preset(b, "ocean"); water_preset(c, "ocean");
    repeat (600) water_update(a, 1 / 60);
    repeat (300) water_update(b, 1 / 30);
    for (i = 0; i < 40; i++) test_near(water_get_height(a, i * 13, i * 7), water_get_height(b, i * 13, i * 7), 0.0002, "60 and 30 steps a second");
    water_set_time(b, 10);
    for (i = 0; i < 40; i++) test_near(water_get_height(a, i * 13, i * 7), water_get_height(b, i * 13, i * 7), 0.0002, "set to the same time");
    h = 0;
    for (i = 0; i < 40; i++) h += abs(water_get_height(b, i * 13, i * 7) - water_get_height(c, i * 13, i * 7));
    test_ok(h > 4, "another seed is another sea");
    // a slow storm doesn't jump
    before = water_get_height(a, 50, 60);
    for (i = 0; i <= 600; i++) {
        water_preset_mix(a, "lake", "storm", i / 600);
        water_update(a, 1 / 60);
        h = water_get_height(a, 50, 60);
        if (i > 0) most = max(most, abs(h - before));
        before = h;
    }
    test_ok(most < 0.25, "a storm comes up smoothly: at most " + string(most) + " in a step");
    // a day later it is still exact
    water_set_time(b, 86400);
    h = water_get_height(b, 100000, -250000);
    test_ok(is_numeric(h) && abs(h) < 5, "far away and a day later");
    water_destroy(a); water_destroy(b); water_destroy(c);
}

function test_surface() {
    var w = water_create(), i, s = undefined, e = 0.01, gx, gy, px, py, k, h0, h1, t;
    water_preset(w, "ocean");
    water_set_time(w, 7);
    for (i = 0; i < 60; i++) {
        px = i * 5.3; py = i * -3.1;
        s = water_get_surface(w, px, py, s);
        test_near(s.height, water_get_height(w, px, py), 0.0001, "the same height");
        test_near(s.nx * s.nx + s.ny * s.ny + s.nz * s.nz, 1, 0.0001, "the normal is 1 long");
        gx = (water_get_height(w, px + e, py) - water_get_height(w, px - e, py)) / (2 * e);
        gy = (water_get_height(w, px, py + e) - water_get_height(w, px, py - e)) / (2 * e);
        test_near(-s.nx / s.nz, gx, 0.03, "the slope along x");
        test_near(-s.ny / s.nz, gy, 0.03, "the slope along y");
        test_ok(s.foam >= 0 && s.foam <= 1, "foam is 0 to 1");
        // the water moves up as fast as it says: a drop that is carried along stays on the surface
        h0 = s.height; t = 0.01;
        k = [s.vx, s.vy, s.vz];
        water_update(w, t);
        h1 = water_get_height(w, px + k[0] * t, py + k[1] * t);
        test_near((h1 - h0) / t, k[2], 0.12, "how fast it rises");
    }
    water_destroy(w);
}

function test_raycast() {
    var w = water_create(), i, a, r, hits = 0;
    water_preset(w, "ocean");
    water_set_time(w, 3);
    for (i = 0; i < 40; i++) {
        a = i * 9;
        r = water_raycast(w, i, -i, 12, dcos(a), dsin(a), -0.2 - i * 0.05, 500);
        if (!test_ok(is_struct(r), "ray " + string(i) + " hits")) continue;
        hits++;
        test_near(r.z, water_get_height(w, r.x, r.y), 0.01, "the hit is on the water");
        test_near(point_distance_3d(i, -i, 12, r.x, r.y, r.z), r.distance, 0.01, "its distance");
    }
    test_ok(is_undefined(water_raycast(w, 0, 0, 12, 1, 0, 0.4, 500)), "a ray to the sky misses");
    test_ok(is_undefined(water_raycast(w, 0, 0, 12, 0, 0, -1, 4)), "a short ray misses");
    test_ok(is_undefined(water_raycast(w, 0, 0, 12, 0, 0, 0)), "no direction");
    r = water_raycast(w, 0, 0, -12, 0, 0, 1);
    test_ok(is_struct(r) && abs(r.z - water_get_height(w, 0, 0)) < 0.01, "from below");
    w.area = [100, 100, 200, 200];
    test_ok(is_undefined(water_raycast(w, 0, 0, 12, 0, 0, -1)), "outside the water's area");
    water_destroy(w);
}

function test_floating() {
    var w = water_create(), a, b, i, most = 0, tilt = 0, m, big;
    water_set_waves(w, 0, 20);
    a = water_floater_create(w, 4, 2, { height: 0.3 });
    a.x = 5; a.y = 6; a.direction = 90;
    water_floater_update(a, 0.1);
    m = a.matrix;
    test_near(m[14], 0.3, 0.0001, "still water: its height");
    test_near(m[0], 0, 0.0001, "direction 90 looks to -y"); test_near(m[1], -1, 0.0001, "direction 90 looks to -y");
    test_near(m[10], 1, 0.0001, "upright");
    water_preset(w, "ocean");
    a = water_floater_create(w, 3, 2); b = water_floater_create(w, 3, 2);
    big = water_floater_create(w, 80, 30);
    var big_tilt = 0;
    for (i = 0; i < 900; i++) {
        water_update(w, 1 / 60);
        a.x += 3 / 60;
        water_floater_update(a, 1 / 60);
        if (i mod 2 == 1) { b.x += 3 / 30; water_floater_update(b, 1 / 30); }
        water_floater_update(big, 1 / 60);
        if (i > 120) {
            most = max(most, abs(a.z - water_get_height(w, a.x, a.y)));
            tilt = max(tilt, abs(a.pitch)); big_tilt = max(big_tilt, abs(big.pitch));
        }
        m = a.matrix;
        if (i mod 60 == 0) {
            test_near(m[0] * m[4] + m[1] * m[5] + m[2] * m[6], 0, 0.0001, "right angles");
            test_near(m[8] * m[8] + m[9] * m[9] + m[10] * m[10], 1, 0.0001, "no stretching");
        }
    }
    test_ok(most < 0.9, "it stays on the water: at most " + string(most) + " off");
    test_ok(tilt > 3 && tilt < 40, "it leans with the waves: " + string(tilt));
    test_ok(big_tilt < tilt * 0.6, "a ship leans less than a boat: " + string(big_tilt));
    test_near(a.z, b.z, 0.12, "60 and 30 steps a second");
    // things that are carried along
    a = water_floater_create(w, 1, 1, { drift: 1 });
    repeat (600) { water_update(w, 1 / 60); water_floater_update(a, 1 / 60); }
    test_ok(point_distance(0, 0, a.x, a.y) > 0.05, "waves carry it");
    water_destroy(w);
    water_floater_update(a, 1 / 60);
    test_ok(true, "no water any more");
}

function test_ground() {
    var w = water_create(), i, px, py, d, list = array_create(32 * 32, -4);
    test_ok(is_undefined(water_get_depth(w, 0, 0)), "no ground yet");
    water_set_ground(w, -50, -50, 50, 50, function(gx, gy) { return gx * 0.1 - 2; }, 64);
    for (i = 0; i < 30; i++) {
        px = -48 + i * 3.2; py = 40 - i * 2.7;
        test_near(water_get_depth(w, px, py), 2 - px * 0.1, 0.01, "the depth");
    }
    test_ok(is_undefined(water_get_depth(w, 51, 0)), "outside the map");
    w.level = 1;
    test_near(water_get_depth(w, 0, 0), 3, 0.01, "the level counts");
    water_set_ground(w, 0, 0, 10, 10, list, 32);
    test_near(water_get_depth(w, 5, 5), 5, 0.0001, "from an array");
    water_set_ground(w, 0, 0, 10, 10, [1, 2, 3], 32);
    test_near(water_get_depth(w, 5, 5), 5, 0.0001, "a wrong array changes nothing");
    water_remove_ground(w);
    test_ok(is_undefined(water_get_depth(w, 5, 5)), "removed");
    water_destroy(w);
}

function test_river() {
    var r = water_river_create([[0, 0, 10, 4], [20, 0, 9, 4], [30, 0, 4, 4], [60, 10, 3.8, 8]]), a, b, c, i, last = 100, px, py, t = 0, s = undefined, n;
    test_ok(is_struct(r), "a river");
    a = water_river_get(r, 10, 0); b = water_river_get(r, 25, 0); c = water_river_get(r, 10, 1.7);
    test_ok(is_struct(a) && is_struct(b) && is_struct(c), "places in it");
    test_ok(a.height < 10 && a.height > 9, "its height");
    test_ok(b.speed > a.speed * 2, "faster where it falls");
    test_ok(b.white > 0.3 && a.white < 0.1, "white where it falls");
    test_ok(c.speed < a.speed, "slower at the bank");
    test_ok(c.across * a.across >= 0 || abs(a.across) < 0.01, "across");
    test_ok(a.vx > 0 && abs(a.vy) < 0.2, "it runs to its mouth");
    test_ok(is_undefined(water_river_get(r, 10, 3)), "beside it");
    n = array_length(r.rows);
    for (i = 0; i < n; i++) { test_ok(r.rows[i].z <= last + 0.0001, "water never runs up"); last = r.rows[i].z; }
    // a leaf gets to the mouth
    px = 1; py = 0.3;
    repeat (6000) {
        s = water_river_get(r, px, py);
        if (is_undefined(s)) break;
        px += s.vx / 60; py += s.vy / 60; t += 1 / 60;
        if (s.along > 0.98) break;
    }
    test_ok(is_struct(s) && s.along > 0.98, "a leaf reaches the mouth, after " + string(t) + " s");
    test_sum("river", string_format(px, 1, 2) + string_format(t, 1, 2) + string_format(b.speed, 1, 4));
    test_ok(is_undefined(water_river_create([[0, 0, 0, 1]])) && is_undefined(water_river_create([[0, 0, 0, 1], [0, 0, 0, 1]])) && is_undefined(water_river_create([[0, 0, 0, -1], [1, 0, 0, 1]])), "wrong points");
    water_river_destroy(r);
    water_river_destroy(r);
}

function test_2d() {
    var a = water_2d_create(0, 100, 800, 300, { swell: 0 }), b = water_2d_create(0, 100, 800, 300, { swell: 0 }), i, before, sum = 0, text = "", reached = 0;
    test_near(water_2d_get_height(a, 400), 100, 0.0001, "still");
    test_near(water_2d_inside(a, 400, 150), 50, 0.0001, "50 pixels deep");
    test_ok(water_2d_inside(a, 400, 90) == 0 && water_2d_inside(a, 900, 150) == 0 && water_2d_inside(a, 400, 310) == 0, "outside");
    a.drops_amount = 0; b.drops_amount = 0;
    water_2d_splash(a, 400, 60, 500); water_2d_splash(b, 400, 60, 500);
    repeat (30) water_2d_update(a, 1 / 60);
    repeat (15) water_2d_update(b, 1 / 30);
    for (i = 0; i < 40; i++) {
        test_near(water_2d_get_height(a, i * 20), water_2d_get_height(b, i * 20), 0.0001, "60 and 30 steps a second");
        text += string_format(water_2d_get_height(a, i * 20), 1, 2) + " ";
    }
    test_ok(abs(water_2d_get_height(a, 400) - 100) > 0.2, "it moves where it was hit");
    test_ok(abs(water_2d_get_height(a, 300) - 100) > 0.2, "the wave runs out");
    test_ok(abs(water_2d_get_height(a, 30) - 100) < 0.2, "and isn't everywhere at once");
    test_near(water_2d_get_height(a, 360), water_2d_get_height(a, 440), 0.0001, "the same to both sides");
    test_sum("pool", text);
    repeat (1500) water_2d_update(a, 1 / 60);
    for (i = 0; i < 40; i++) reached = max(reached, abs(water_2d_get_height(a, i * 20) - 100));
    test_ok(reached < 0.05, "it comes to rest: " + string(reached));
    // hit hard, again and again: still sane
    a.drops_amount = 1;
    for (i = 0; i < 300; i++) { water_2d_splash(a, (i * 137) mod 800, 40, 3000); water_2d_update(a, 0.2); }
    for (i = 0; i < 40; i++) sum += abs(water_2d_get_height(a, i * 20));
    test_ok(!is_nan(sum) && sum < 40 * 5000, "wild input");
    test_ok(array_length(a.drops) <= 400, "not too many drops");
    water_2d_destroy(a); water_2d_destroy(b);
    test_ok(water_2d_draw(a) == false, "destroyed");
}

/// What a point becomes on the screen: [x, y, depth, w], depth from 0 to 1 on every platform.
function test_project(px, py, pz, v, p) {
    var m = matrix_multiply(v, p), r = [], i;
    for (i = 0; i < 4; i++) r[i] = px * m[i] + py * m[i + 4] + pz * m[i + 8] + m[i + 12];
    var z = r[2] / r[3];
    if (__water_up() > 0) z = z * 0.5 + 0.5;
    return [r[0] / r[3], r[1] / r[3], z, r[3]];
}

function test_clip() {
    var i, j, v, p, q, side, a, b, c, up = __water_up() < 0 ? 1 : -1, near_ok, eye;
    for (i = 0; i < 24; i++) {
        side = i mod 2 == 0 ? 1 : -1;
        eye = 3 * -side + (i mod 5) * -side;         // the camera is on the side that is cut off
        a = i * 31;
        v = matrix_build_lookat(4, 5, eye, 4 + dcos(a) * 9, 5 + dsin(a) * 9, eye + side * (2 + (i mod 4)), 0, 0, 1);
        p = matrix_build_projection_perspective_fov(up * (40 + i), up * 1.7, 0.1, 900);
        q = __water_clip(p, v, 0, side);
        for (j = 1; j < 8; j++) {
            // points along the middle of the view
            var t = (j * 1.7 - eye * 0) * 1.0, k = side * (2 + (i mod 4)), z = side * j * 0.6, far = (z - eye) / k;
            b = test_project(4 + dcos(a) * 9 * far, 5 + dsin(a) * 9 * far, z, v, q);
            c = test_project(4 + dcos(a) * 9 * far, 5 + dsin(a) * 9 * far, z, v, p);
            test_near(b[0], c[0], 0.001, "the picture stays the same"); test_near(b[1], c[1], 0.001, "the picture stays the same");
            test_ok(b[2] > 0 && b[2] <= 1.0001, "a point on the kept side is seen: " + string(b[2]));
            z = -side * j * 0.12; far = (z - eye) / k;
            if (far < 0.05) continue;
            b = test_project(4 + dcos(a) * 9 * far, 5 + dsin(a) * 9 * far, z, v, q);
            test_ok(b[2] < 0, "a point on the other side is cut off: " + string(b[2]));
        }
    }
}

/// Reads a picture. get(x, y) gives [red, green, blue].
function TestPicture(s) constructor {
    w = surface_get_width(s); h = surface_get_height(s);
    b = buffer_create(w * h * 4, buffer_fixed, 1);
    buffer_get_surface(b, s, 0);
    static get = function(px, py) {
        var o = (clamp(floor(py), 0, h - 1) * w + clamp(floor(px), 0, w - 1)) * 4;
        return [buffer_peek(b, o, buffer_u8), buffer_peek(b, o + 1, buffer_u8), buffer_peek(b, o + 2, buffer_u8)];
    };
    static free = function() { buffer_delete(b); };
}

/// What is drawn is what water_get_height says: small plates just over the computed height are seen from above, plates just under it aren't.
function test_drawn() {
    var w = water_create(), s = surface_create(512, 512), up = __water_up() < 0 ? 1 : -1, round_, i, side, b, px, py, z, pic, c, seen, names = ["tropical", "ocean", "storm"], gaps = [0.05, 0.10, 0.30], format, wrong, ox = 12345.5, oy = -9876.25;
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_colour();
    format = vertex_format_end();
    for (round_ = 0; round_ < 6; round_++) {
        side = round_ mod 2 == 0 ? 1 : -1;
        water_preset(w, names[round_ div 2]);
        water_set_time(w, 5 + round_);
        w.foam = 0;
        surface_set_target(s);
        draw_clear(c_fuchsia);
        matrix_set(matrix_world, matrix_build_identity());
        matrix_set(matrix_view, matrix_build_lookat(ox, oy, 40, ox, oy, 0, 0, -1, 0));
        matrix_set(matrix_projection, matrix_build_projection_ortho(24, up * 24, 1, 100));
        gpu_push_state();
        gpu_set_ztestenable(true); gpu_set_zwriteenable(true); gpu_set_cullmode(cull_noculling); gpu_set_blendenable(false);
        water_draw(w);
        b = vertex_create_buffer();
        vertex_begin(b, format);
        for (i = 0; i < 64; i++) {
            px = ox + (i mod 8 - 3.5) * 2.8; py = oy + (i div 8 - 3.5) * 2.8;
            z = water_get_height(w, px, py) + side * gaps[round_ div 2];
            var k, q = [[-1, -1], [1, -1], [-1, 1], [-1, 1], [1, -1], [1, 1]];
            for (k = 0; k < 6; k++) { vertex_position_3d(b, px + q[k][0] * 0.06, py + q[k][1] * 0.06, z); vertex_colour(b, c_red, 1); }
        }
        vertex_end(b);
        shader_set(shd_test_plain);
        vertex_submit(b, pr_trianglelist, -1);
        shader_reset();
        vertex_delete_buffer(b);
        gpu_pop_state();
        surface_reset_target();
        draw_flush();
        pic = new TestPicture(s);
        wrong = 0; seen = 0;
        for (i = 0; i < 64; i++) {
            // the picture may be turned: the plates lie the same in all directions, and all must be seen, or none
            c = pic.get(256 + (i mod 8 - 3.5) * 2.8 / 24 * 512, 256 + (i div 8 - 3.5) * 2.8 / 24 * 512);
            if (c[0] > 200 && c[1] < 60 && c[2] < 60) seen++;
        }
        c = pic.get(256, 256);
        if (!test_ok(c[0] < 200, "there is water in the picture " + string(round_) + string(c)) && !test_web()) surface_save(s, "gmwater_drawn" + string(round_) + ".png");
        if (side > 0) test_ok(seen == 64, names[round_ div 2] + ": plates " + string(gaps[round_ div 2]) + " over the water are seen: " + string(seen) + " of 64");
        else test_ok(seen == 0, names[round_ div 2] + ": plates " + string(gaps[round_ div 2]) + " under the water are hidden: " + string(64 - seen) + " of 64");
        pic.free();
    }
    surface_free(s);
    vertex_format_delete(format);
    water_destroy(w);
}

/// A red wall over still water and a green one under it: the mirror shows red, the water shows green, both the right way up.
function test_views() {
    var w = water_create(), s = surface_create(256, 256), up = __water_up() < 0 ? 1 : -1, b, pic, c, d, format;
    global.test_water = w;
    vertex_format_begin(); vertex_format_add_position_3d(); vertex_format_add_colour();
    format = vertex_format_end();
    // of small squares: the iOS simulator leaves out triangles that reach far out of the picture
    static wall = function(b, z1, z2, colour) {
        var rows = ceil((z2 - z1) / 4), q, k, m, n, ya, yb, za, zb;
        for (m = 0; m < rows; m++) for (n = -15; n < 15; n++) {
            ya = n * 2; yb = ya + 2; za = lerp(z1, z2, m / rows); zb = lerp(z1, z2, (m + 1) / rows);
            q = [[ya, za], [yb, za], [ya, zb], [ya, zb], [yb, za], [yb, zb]];
            for (k = 0; k < 6; k++) { vertex_position_3d(b, 14, q[k][0], q[k][1]); vertex_colour(b, colour, 1); }
        }
    };
    b = vertex_create_buffer();
    vertex_begin(b, format);
    wall(b, 0.1, 3, c_red); wall(b, 3, 40, c_blue); wall(b, -12, -0.1, c_lime);
    vertex_end(b);
    water_set_waves(w, 0, 20);
    w.detail = 0; w.roughness = 0; w.haze = 0; w.clearness = 1000; w.sun = [-1, 0, 0.1]; w.sun_power = 0; w.sky_horizon = [0, 0, 0]; w.sky_zenith = [0, 0, 0];
    w.reflection_scale = 1;
    var look = function(s, up, b, ez, tz) {
        var w = global.test_water;
        surface_set_target(s);
        draw_clear(c_black);
        matrix_set(matrix_world, matrix_build_identity());
        matrix_set(matrix_view, matrix_build_lookat(0, 0, ez, 14, 0, tz, 0, 0, 1));
        matrix_set(matrix_projection, matrix_build_projection_perspective_fov(up * 50, up, 0.1, 500));
        gpu_push_state();
        gpu_set_ztestenable(true); gpu_set_zwriteenable(true); gpu_set_cullmode(cull_noculling); gpu_set_blendenable(false);
        var scene = method({ b: b }, function(pass) { shader_set(shd_test_plain); vertex_submit(b, pr_trianglelist, -1); shader_reset(); });
        test_ok(water_prepare(w, scene), "prepared");
        scene("");
        water_draw(w);
        gpu_pop_state();
        surface_reset_target();
        draw_flush();
    };
    // flat over the water: mostly a mirror. The waterline of the wall is in the middle
    look(s, up, b, 1.2, 0);
    pic = new TestPicture(s);
    c = pic.get(128, 128 - 14); d = pic.get(128, 128 + 14);
    test_ok(c[0] > 200 && c[1] < 40, "the red wall stands over the water " + string(c));
    test_ok(d[0] > 60 && d[0] > d[2] * 2, "and is mirrored in it " + string(d));
    c = pic.get(128, 40); d = pic.get(128, 235);
    test_ok(c[2] > 200, "the blue wall above " + string(c));
    test_ok(d[1] > 100 && d[0] < 60, "straight below, the green wall in the water " + string(d));
    pic.free();
    // from above, one sees into it
    look(s, up, b, 9, -3);
    pic = new TestPicture(s);
    c = pic.get(128, 128);
    test_ok(c[1] > 120 && c[0] < 60, "the green wall is seen through the surface " + string(c));
    pic.free();
    vertex_delete_buffer(b);
    vertex_format_delete(format);
    surface_free(s);
    water_destroy(w);
}

/// Rings run out from a splash, at the right place on every platform.
function test_splashes() {
    var w = water_create(), s = surface_create(128, 128), up = __water_up() < 0 ? 1 : -1, pic, i, c, r, m = 0, here = 0, there = 0, n;
    water_ripples(w, 20, 128);
    water_ripples_follow(w, 0, 0);
    n = 40;
    for (i = 0; i < n; i++) {
        if (i == 0) water_splash(w, 5, -3, 1, 1, 1);
        water_update(w, 1 / 60);
        surface_set_target(s);
        draw_clear(c_black);
        demo_camera(0, 0, 20, 1, 0, 0, 50);
        test_ok(water_draw(w), "drawn");
        surface_reset_target();
    }
    draw_flush();
    r = w.__ripple_on;
    test_ok(is_struct(r), "the splashes have a picture");
    if (is_struct(r)) {
        pic = new TestPicture(r.surfaces[r.map_at]);
        // the map holds slopes in red and green, 128 is level
        var cx = (5 - r.left) / 20 * 128, cy = (-3 - r.top) / 20 * 128, px, py, d, a;
        for (py = 2; py < 126; py += 2) for (px = 2; px < 126; px += 2) {
            c = pic.get(px, py);
            a = abs(c[0] - 128) + abs(c[1] - 128);
            d = point_distance(px, py, cx, cy);
            if (d < 36) here = max(here, a);
            else if (d > 48) there = max(there, a);
        }
        test_ok(here > 8, "waves around the splash: " + string(here));
        test_ok(there <= 3, "and still water far from it: " + string(there));
        pic.free();
    }
    water_ripples(w, 0);
    test_ok(water_draw(w), "turned off again");
    surface_free(s);
    water_destroy(w);
}

/// Foam at the shore and none in the deep, and the ground's map the right way round.
function test_shore() {
    var w = water_create(), s = surface_create(256, 256), up = __water_up() < 0 ? 1 : -1, pic, i, near = 0, deep = 0, c, px, py, side;
    water_set_waves(w, 0, 10);
    w.sun_colour = [1, 1, 1]; w.colour_deep = c_black; w.sky_horizon = [0.1, 0.1, 0.1]; w.sky_zenith = [0.1, 0.1, 0.1];
    w.shore_width = 1; w.haze = 0; w.clearness = 0.5;
    // land to +x and +y of a corner: asks for both directions
    water_set_ground(w, -20, -20, 20, 20, function(gx, gy) { return max(gx, gy) > 6 ? -0.03 : -8; }, 64);
    surface_set_target(s);
    draw_clear(c_black);
    matrix_set(matrix_world, matrix_build_identity());
    matrix_set(matrix_view, matrix_build_lookat(0, 0, 30, 0, 0, 0, 0, -1, 0));
    matrix_set(matrix_projection, matrix_build_projection_ortho(30, up * 30, 1, 100));
    gpu_push_state();
    gpu_set_ztestenable(true); gpu_set_zwriteenable(true); gpu_set_cullmode(cull_noculling);
    water_draw(w);
    gpu_pop_state();
    surface_reset_target();
    draw_flush();
    pic = new TestPicture(s);
    // where on the picture is +x, +y? up is -y, so +y is below; +x is to one side
    var sum = [0, 0, 0, 0], v = matrix_build_lookat(0, 0, 30, 0, 0, 0, 0, -1, 0), right = v[0], top = v[5];
    for (i = 0; i < 400; i++) {
        px = (i mod 20 - 9.5) * 1.2; py = (i div 20 - 9.5) * 1.2;
        c = pic.get(128 + px * right / 30 * 256, 128 - py * top / 30 * 256);
        c = c[0] + c[1] + c[2];
        if (max(px, py) > 7) { sum[0] += c; sum[1]++; }
        if (max(px, py) < 5) { sum[2] += c; sum[3]++; }
    }
    near = sum[0] / sum[1]; deep = sum[2] / sum[3];
    test_ok(near > deep + 60, "white at the shore: " + string(near) + ", dark where it is deep: " + string(deep));
    pic.free();
    surface_free(s);
    water_destroy(w);
}

function test_speed() {
    var w = water_create(), t, i, h = 0, s, u = undefined;
    water_preset(w, "ocean");
    t = get_timer();
    for (i = 0; i < 1000; i++) h += water_get_height(w, i * 3, i);
    s = (get_timer() - t) / 1000;
    test_log("speed: water_get_height " + string_format(s, 1, 1) + " us each");
    t = get_timer();
    for (i = 0; i < 300; i++) u = water_get_surface(w, i * 3, i, u);
    test_log("speed: water_get_surface " + string_format((get_timer() - t) / 300, 1, 1) + " us each");
    var p = water_2d_create(0, 0, 1280, 100);
    water_2d_splash(p, 500, 50, 400);
    t = get_timer();
    repeat (100) water_2d_update(p, 1 / 60);
    test_log("speed: water_2d_update, 161 springs, " + string_format((get_timer() - t) / 100, 1, 1) + " us each");
    test_ok(!is_nan(h), "done");
    water_2d_destroy(p);
    // drawing: the time until the picture is finished, read back so that nothing is left waiting
    var sizes = [[96, 8, 1280, 720], [64, 7, 1280, 720], [96, 8, 320, 180]], j, target, b, times, many = 20;
    for (j = 0; j < 3; j++) {
        target = surface_create(sizes[j][2], sizes[j][3]);
        b = buffer_create(sizes[j][2] * sizes[j][3] * 4, buffer_fixed, 1);
        water_destroy(w);
        w = water_create({ cells: sizes[j][0], levels: sizes[j][1] });
        water_preset(w, "ocean");
        for (i = 0; i < 2; i++) {
            if (i == 1) many = get_timer() - t > 600000 ? 1 : 20;     // slow without a graphics card
            t = get_timer();
            repeat (i == 0 ? 2 : many) {
                water_update(w, 1 / 60);
                surface_set_target(target);
                draw_clear(c_black);
                demo_camera(0, 0, 4, 10, 0, 3, 55);
                water_draw(w);
                surface_reset_target();
            }
            buffer_get_surface(b, target, 0);
        }
        times = (get_timer() - t) / 1000 / many;
        test_log("speed: water_draw at " + string(sizes[j][2]) + " x " + string(sizes[j][3]) + ", cells " + string(sizes[j][0]) + ", levels " + string(sizes[j][1]) + ": " + string_format(times, 1, 2) + " ms each");
        buffer_delete(b);
        surface_free(target);
    }
    water_destroy(w);
    // for comparison: the usual way without shaders, a grid that GML fills again for each picture, four sine waves
    var grid = vertex_create_buffer(), n = 64, k, e, gx, gy, gz, q = [0, 1, 2, 2, 1, 3], format;
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_colour();
    format = vertex_format_end();
    t = get_timer();
    for (k = 0; k < 5; k++) {
        vertex_begin(grid, format);
        for (j = 0; j < n; j++) for (i = 0; i < n; i++) for (e = 0; e < 6; e++) {
            gx = i + (q[e] & 1); gy = j + (q[e] >> 1);
            gz = sin(gx * 0.3 + k) * 0.5 + sin(gy * 0.4 + k) * 0.4 + sin((gx + gy) * 0.7 + k) * 0.2 + sin((gx - gy) * 0.9 + k) * 0.1;
            vertex_position_3d(grid, gx, gy, gz);
            vertex_colour(grid, c_aqua, 1);
        }
        vertex_end(grid);
    }
    test_log("speed: plain GML, a grid of 64 x 64 squares filled again: " + string_format((get_timer() - t) / 5000, 1, 2) + " ms each");
    vertex_delete_buffer(grid);
    vertex_format_delete(format);
}
