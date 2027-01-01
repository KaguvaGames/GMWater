// Water from the side: dolphins leap through water_2d_create's pool at sunset. Where they break the surface, water_2d_splash makes the waves.

/// A leaping animal: its body lies along the way that its nose took.
function DemoDolphin(_x, _speed, _size, _wait) constructor {
    x = _x; speed = _speed; size = _size; wait = _wait;
    y = 620; vx = speed; vy = 0; trail = []; out = false; phase = _wait * 2; jump = 0;
    repeat (80) array_push(trail, [x - array_length(trail) * 4, y]);
    static step = function(pool, dt, loud) {
        var surface = water_2d_get_height(pool, x), was = y, old = trail[0], d;
        phase += dt;
        if (y > surface) {
            // in the water: down, a turn, and up fast
            wait -= dt;
            if (wait > 0) { vy += ((surface + 170 + 30 * sin(phase * 1.3) - y) * 5 - vy * 3) * dt; vx = lerp(vx, speed, dt * 2); }
            else if (jump == 0) { vy += 900 * dt; if (y > surface + 205 || wait < -0.45) jump = 1; }
            else { vy = max(vy - 2300 * dt, -430 - size * 130); vx = lerp(vx, speed * 1.18, dt * 3); }
        }
        else { vy += 980 * dt; jump = 0; wait = 0.55 + 0.35 * frac(phase * 7.3); }
        x += vx * dt; y += vy * dt;
        surface = water_2d_get_height(pool, x);
        if ((was > surface) != (y > surface) && loud) water_2d_splash(pool, x, 60 * size, vy * (vy > 0 ? 0.42 : 0.26));
        if (x > DEMO_W + 330) { x = -330; trail = []; repeat (80) array_push(trail, [x - array_length(trail) * 4, y]); old = trail[0]; }
        // a point for each 4 pixels of its way
        d = point_distance(old[0], old[1], x, y);
        while (d >= 4) {
            old = [lerp(old[0], x, 4 / d), lerp(old[1], y, 4 / d)];
            array_insert(trail, 0, old);
            d = point_distance(old[0], old[1], x, y);
        }
        if (array_length(trail) > 90) array_resize(trail, 90);
    };
    /// where it is at this distance from the nose, and which way it looks
    static at = function(d) {
        var k = clamp(d / 4, 0, array_length(trail) - 3), i = floor(k), f = k - i, a = trail[i], b = trail[i + 1], p = trail[max(0, i - 3)], q = trail[min(array_length(trail) - 1, i + 4)], l = max(0.001, point_distance(p[0], p[1], q[0], q[1]));
        return [lerp(a[0], b[0], f), lerp(a[1], b[1], f), (p[0] - q[0]) / l, (p[1] - q[1]) / l];
    };
    static draw = function() {
        var n = 44, i, j, p, l = 215 * size, t, w, up, low, rows = [], tex = -1, c, s, kick = sin(phase * 9) * 9 * size, belly;
        // five lines along the body: back, upper side, side, white, belly
        for (i = 0; i <= n; i++) {
            t = i / n; p = at(t * l);
            w = t < 0.13 ? 5.5 + 7.5 * power(t / 0.13, 0.5) : 13 + 18 * sin(min(1, (t - 0.13) / 0.36) * pi / 2);
            if (t > 0.45) w = lerp(31, 3.2, power((t - 0.45) / 0.55, 0.85));
            if (t < 0.11) w = 4.2 + t * 22;
            w *= size;
            c = -p[3]; s = p[2];            // to the belly: a quarter turn from where it looks
            j = kick * sqr(max(0, t - 0.4) / 0.6);
            up = w * (t > 0.12 && t < 0.3 ? 1.06 : 0.95); low = w * 0.95;
            array_push(rows, [p[0] + c * j, p[1] + s * j, c, s, up, low]);
        }
        static lines = [-1, -0.55, 0.05, 0.42, 1];
        static paints = [ #223c5c, #3a6488, #6894b0, #d0e0e6, #fff2e0 ];
        for (j = 0; j < 4; j++) {
            draw_primitive_begin(pr_trianglestrip);
            for (i = 0; i <= n; i++) {
                p = rows[i];
                for (t = 0; t < 2; t++) {
                    w = lines[j + t]; w *= w < 0 ? p[4] : p[5];
                    draw_vertex_colour(p[0] + p[2] * w, p[1] + p[3] * w, paints[j + t], 1);
                }
            }
            draw_primitive_end();
        }
        // the last light along its back
        draw_primitive_begin(pr_trianglestrip);
        for (i = 4; i <= n; i++) { p = rows[i]; draw_vertex_colour(p[0] - p[2] * p[4], p[1] - p[3] * p[4], #ffc890, 0.9); draw_vertex_colour(p[0] - p[2] * p[4] * 0.74, p[1] - p[3] * p[4] * 0.74, #ffc890, 0); }
        draw_primitive_end();
        // fins: on the back, at the side, and the tail
        fin(rows[19], -1, 27 * size, 34 * size, 15, #2a4868, #1c3450);
        fin(rows[14], 0.55, 20 * size, 44 * size, 24, #34587c, #1e3854);
        p = rows[n]; i = rows[n - 2];
        var fx = p[3], fy = -p[2];          // backwards is against its look
        for (j = -1; j <= 1; j += 2) {
            draw_primitive_begin(pr_trianglestrip);
            for (t = 0; t <= 1; t += 0.125) {
                c = p[0] - fx * (t * 26 * size) + p[2] * j * t * 30 * size * (1 + 0.15 * sin(phase * 9)); s = p[1] - fy * (t * 26 * size) + p[3] * j * t * 30 * size;
                w = (1 - t) * 15 * size + 1;
                draw_vertex_colour(c + fx * w, s + fy * w, #2a4868, 1); draw_vertex_colour(c - fx * w * 0.5, s - fy * w * 0.5, #1c3450, 1);
            }
            draw_primitive_end();
        }
        // eye and mouth
        p = rows[7];
        draw_set_colour(#101820); draw_circle(p[0] + p[2] * 1.5 * size, p[1] + p[3] * 1.5 * size, 2.7 * size, false);
        draw_set_colour(c_white); draw_circle(p[0] + p[2] * 0.5 * size + 0.8, p[1] + p[3] * 0.5 * size - 0.6, 0.9 * size, false);
        for (i = 0; i < 6; i++) { p = rows[i]; c = rows[i + 1]; draw_line_width_colour(p[0] + p[2] * (2 + i * 0.7) * size, p[1] + p[3] * (2 + i * 0.7) * size, c[0] + c[2] * (2.7 + i * 0.7) * size, c[1] + c[3] * (2.7 + i * 0.7) * size, 1.6 * size, #1c3450, #1c3450); }
        draw_set_colour(c_white);
    };
    /// a bent triangle that stands on the body: r a row, side -1 back to 1 belly
    static fin = function(r, side, wide, high, back, c1, c2) {
        var fx = r[3], fy = -r[2], d = side < 0 ? -1 : 1, bx = r[0] + r[2] * side * r[4] * 0.9, by = r[1] + r[3] * side * r[4] * 0.9, t, w, px, py;
        draw_primitive_begin(pr_trianglestrip);
        for (t = 0; t <= 1.001; t += 0.125) {
            w = wide * (1 - t) * 0.62; px = bx + r[2] * d * t * high - fx * (back * t + 14 * t * t); py = by + r[3] * d * t * high - fy * (back * t + 14 * t * t);
            draw_vertex_colour(px + fx * w, py + fy * w, c1, 1); draw_vertex_colour(px - fx * w, py - fy * w, c2, 1);
        }
        draw_primitive_end();
    };
}

function PageDolphins() : DemoPage() constructor {
    film_seconds = 10;
    shot_frames = 200;
    film = global.demo.film != "";
    pool = water_2d_create(0, 428, DEMO_W, DEMO_H, { swell: 5, swell_length: 300, speed: 300 });
    pool.colour_shallow = #70d0cc;
    pool.colour_deep = #14386a;
    pool.clearness = 420;
    pool.mirror = 0.62;
    pool.mirror_depth = 90;
    pool.light = 1.5;
    pool.drops_amount = 4;
    t = 0;
    pod = [new DemoDolphin(120, 265, 1.0, 0.1), new DemoDolphin(-60, 275, 0.86, 0.5), new DemoDolphin(-215, 262, 1.12, 0.95), new DemoDolphin(760, 270, 0.95, 0.3), new DemoDolphin(560, 262, 1.05, 0.75), new DemoDolphin(-620, 268, 0.9, 0.2)];
    boat = { x: 985, vx: 0, angle: 0, y: 428 };
    fish = [];
    var D = new DemoDice(8), i;
    repeat (46) array_push(fish, { x: D.roll(0, 1280), y: D.roll(505, 660), v: D.roll(24, 62) * (D.roll() < 0.5 ? -1 : 1), s: D.roll(0.6, 1.25), c: [ #ff9a48, #ffd468, #6cd8d0, #f0708c ][floor(D.roll(0, 3.999))], p: D.roll(0, 9) });
    pale = -1;                  // the sky, drawn once
    static step = function(dt) {
        var D = global.demo, i, f, k, h;
        t += dt;
        if (D.pressed && !D.over_ui) water_2d_splash(pool, D.mx, 60, 620);
        for (i = 0; i < 6; i++) pod[i].step(pool, dt, true);
        k = water_2d_get_slope(pool, boat.x);
        if (k > 180) k -= 360;
        h = (water_2d_get_height(pool, boat.x - 60) + water_2d_get_height(pool, boat.x) + water_2d_get_height(pool, boat.x + 60)) / 3;
        boat.y = lerp(boat.y, h, 1 - exp(-dt * 7));
        boat.angle = lerp(boat.angle, clamp(k * 0.55, -13, 13), 1 - exp(-dt * 3));
        boat.vx = (boat.vx - k * 1.4 * dt) * exp(-dt * 0.6);
        boat.x += (boat.vx + (985 - boat.x) * 0.05) * dt;
        for (i = 0; i < array_length(fish); i++) { f = fish[i]; f.x += f.v * dt; if (f.x < -40) f.x += 1360; if (f.x > 1320) f.x -= 1360; }
        water_2d_update(pool, dt);
    };
    static band = function(y1, y2, c1, c2) { draw_rectangle_colour(0, y1, DEMO_W, y2, c1, c1, c2, c2, false); };
    static soft = function(sx, sy, r, colour, a) {
        gpu_set_blendmode(bm_add);
        draw_set_alpha(a);
        draw_circle_colour(sx, sy, r, colour, c_black, false);
        draw_set_alpha(1);
        gpu_set_blendmode(bm_normal);
    };
    static hills = function(seed, base, high, c1, c2, shift) {
        var px, h;
        draw_primitive_begin(pr_trianglestrip);
        for (px = 0; px <= DEMO_W; px += 8) {
            h = high * power(demo_noise((px + shift) * 0.0042 + seed * 7, seed), 1.5) * 1.7 + high * 0.30 * demo_noise((px + shift) * 0.019 + seed * 3, seed + 5) + high * 0.07 * demo_noise((px + shift) * 0.08, seed + 9);
            draw_vertex_colour(px, base - h, c1, 1); draw_vertex_colour(px, 412, c2, 1);
        }
        draw_primitive_end();
    };
    static cloud = function(cx, cy, w, h, c1, c2) {
        // a long bank, flat below, torn above, its lower side lit by the sun
        var i, q, e, top, px;
        draw_primitive_begin(pr_trianglestrip);
        for (i = 0; i <= 90; i++) {
            q = i / 90; e = sin(q * pi); px = cx + (q - 0.5) * w;
            top = h * power(e, 0.7) * (0.25 + 0.75 * demo_noise(q * w * 0.016 + cy, cy) + 0.35 * demo_noise(q * w * 0.06 + cy, cy + 5));
            draw_vertex_colour(px, cy - top, c1, 0.85 * min(1, e * 4));
            draw_vertex_colour(px, cy + h * 0.16 * e * (0.5 + demo_noise(q * w * 0.03, cy + 9)), c2, min(1, e * 4));
        }
        draw_primitive_end();
    };
    static draw = function() {
        var i, j, f, a, px, sx = 640, sy = 330, r;
        demo_flat();
        draw_clear(#12284e);
        band(0, 150, #2a2c68, #7c4484); band(150, 290, #7c4484, #f0785c); band(290, 415, #f0785c, #ffd890);
        soft(sx, sy, 620, #a04a30, 0.55); soft(sx, sy, 300, #c87840, 0.7); soft(sx, sy, 130, #e8b070, 0.9);
        draw_circle_colour(sx, sy, 62, #fffce8, #ffe8a8, false);
        // rays behind the clouds
        cloud(250 + t * 3, 205, 620, 46, #a85478, #ff9c74); cloud(1040 + t * 2.4, 160, 720, 54, #90487c, #ff8c70); cloud(720 + t * 2, 262, 460, 24, #d86c68, #ffc08c); cloud(90 + t * 2, 292, 420, 20, #d86c68, #ffb888); cloud(1190 + t * 2, 285, 360, 20, #d86c68, #ffc08c);
        hills(1, 412, 84, #a85c78, #e89478, t * 2); hills(2, 412, 62, #6c4470, #b06878, t * 4);
        hills(3.3, 412, 34, #3c2c58, #6c4468, 900 + t * 6);
        // a lighthouse on the right, a little town on the left
        draw_set_colour(#2c2248);
        draw_triangle(1126, 412, 1158, 412, 1142, 300, false); draw_rectangle(1135, 318, 1149, 412, false); draw_rectangle(1131, 306, 1153, 312, false); draw_rectangle(1137, 292, 1147, 306, false); draw_triangle(1133, 292, 1151, 292, 1142, 280, false);
        draw_set_colour(#ffe8a0); draw_rectangle(1138, 295, 1146, 304, false);
        soft(1142, 299, 46, #ffd070, 0.55 + 0.35 * sin(t * 2));
        for (i = 0; i < 9; i++) {
            px = 60 + i * 27; j = 20 + (i * 17) mod 22;
            draw_set_colour(#2c2248); draw_rectangle(px, 414 - j, px + 21, 430, false); draw_triangle(px - 3, 414 - j, px + 24, 414 - j, px + 10, 400 - j, false);
            draw_set_colour(#ffd070); draw_rectangle(px + 5, 420 - j, px + 9, 425 - j, false); if (i mod 2 == 0) draw_rectangle(px + 13, 420 - j, px + 17, 425 - j, false);
        }
        // the far sea, and the sun on it
        band(404, 440, #d87c68, #4c5c88); band(440, 720, #3c8cb0, #1c4c80);
        for (i = 0; i < 70; i++) {
            a = (i * 0.618) mod 1; r = 404 + a * 50; j = (6 + 46 * a) * (0.3 + 0.7 * abs(sin(t * 1.7 + i * 2.3)));
            px = 640 + ((i * 0.377) mod 1 - 0.5) * (90 + 190 * a);
            draw_line_width_colour(px - j, r, px + j, r, 1.2 + a * 1.6, merge_colour(#ffd89c, #e88c68, a), merge_colour(#ffd89c, #e88c68, a));
        }
        // gulls
        draw_set_colour(#3c2c58);
        for (i = 0; i < 6; i++) { px = (300 + i * 63 + t * 26) mod 1400 - 60; a = 120 + (i * 37) mod 80 + sin(t + i) * 6; r = sin(t * 6 + i * 2) * 5; draw_line_width(px, a, px - 12, a - 5 - r, 2.4); draw_line_width(px, a, px + 12, a - 5 - r, 2.4); }
        // under water: the ground, a sunken temple, plants
        draw_set_colour(#1c4468);
        for (i = 0; i < 7; i++) { px = 560 + i * 62; j = 560 + (i * 53) mod 90; if (i == 3) j = 640; draw_rectangle(px, j, px + 24, 700, false); draw_rectangle(px - 6, j - 8, px + 30, j, false); }
        draw_rectangle(548, 540, 736, 553, false); draw_triangle(548, 540, 736, 540, 642, 500, false);
        draw_primitive_begin(pr_trianglestrip);
        for (px = 0; px <= DEMO_W; px += 16) { a = 668 - 34 * demo_noise(px * 0.006, 2) - 8 * demo_noise(px * 0.03, 7); draw_vertex_colour(px, a, #d8c088, 1); draw_vertex_colour(px, 720, #7c7c6c, 1); }
        draw_primitive_end();
        for (i = 0; i < 34; i++) {
            px = (i * 211) mod 1290; r = 50 + (i * 37) mod 95;
            f = merge_colour(#1c7c68, #58c070, frac(i * 0.37));
            draw_primitive_begin(pr_trianglestrip);
            for (j = 0; j <= 12; j++) { a = j / 12; sx = px + sin(t * 1.3 + i + a * 3.5) * 17 * a; draw_vertex_colour(sx - 8 * sqrt(1 - a), 700 - a * r, f, 1); draw_vertex_colour(sx + 8 * sqrt(1 - a), 700 - a * r, merge_colour(f, #0c3c48, 0.5), 1); }
            draw_primitive_end();
        }
        for (i = 0; i < 12; i++) {
            px = 30 + (i * 347) mod 1240; f = [ #ff6c6c, #ffb04c, #e878b8, #a888f0 ][i mod 4];
            for (j = 0; j < 7; j++) { a = -60 + j * 20; r = 26 + (j * 13 + i * 7) mod 22; draw_line_width_colour(px, 690, px + dsin(a) * r, 690 - dcos(a) * r, 7, merge_colour(f, #203050, 0.45), f); draw_set_colour(f); draw_circle(px + dsin(a) * r, 690 - dcos(a) * r, 4.5, false); }
        }
        for (i = 0; i < array_length(fish); i++) {
            f = fish[i]; a = f.v > 0 ? 1 : -1; r = f.s; sy = f.y + sin(t * 1.5 + f.p) * 5; j = sin(t * 11 + f.p) * 3;
            draw_ellipse_colour(f.x - 11 * r, sy - 5.5 * r, f.x + 11 * r, sy + 5.5 * r, merge_colour(f.c, c_white, 0.45), f.c, false);
            draw_triangle_colour(f.x - a * 8 * r, sy, f.x - a * 18 * r, sy - 7 * r + j, f.x - a * 18 * r, sy + 7 * r + j, f.c, f.c, f.c, false);
            draw_set_colour(#101820); draw_circle(f.x + a * 6 * r, sy - 1, 1.5 * r, false);
        }
        draw_boat();
        for (i = 0; i < 6; i++) pod[i].draw();
        draw_set_colour(c_white);
        water_2d_draw(pool);
    };
    static draw_boat = function() {
        var i, a;
        matrix_set(matrix_world, matrix_build(boat.x, boat.y + 4, 0, 0, 0, boat.angle, 1.1, 1.1, 1));
        draw_set_colour(#4c2c2c); draw_rectangle(-3, -150, 2, -8, false);
        // sails, full of wind
        draw_primitive_begin(pr_trianglefan); draw_vertex_colour(6, -146, #fff0d8, 1);
        for (i = 0; i <= 12; i++) { a = i / 12; draw_vertex_colour(6 + 74 * a * a * 0.9 + 22 * sin(a * pi) , -146 + 124 * a, merge_colour(#fff4e0, #ffb084, a * 0.6), 1); }
        draw_vertex_colour(6, -22, #f0a078, 1); draw_primitive_end();
        draw_primitive_begin(pr_trianglefan); draw_vertex_colour(-7, -128, #f05c4c, 1);
        for (i = 0; i <= 12; i++) { a = i / 12; draw_vertex_colour(-7 - 50 * a - 9 * sin(a * pi), -128 + 104 * a, merge_colour(#f8705c, #b83c4c, a), 1); }
        draw_vertex_colour(-7, -24, #b83c4c, 1); draw_primitive_end();
        draw_primitive_begin(pr_trianglestrip);
        for (i = 0; i <= 16; i++) { a = i / 8 - 1; draw_vertex_colour(a * 70 + 6, -14 - 9 * a * a * (a > 0 ? 1.4 : 0.8), #c8643c, 1); draw_vertex_colour(a * 52 + 3, 17 - 13 * power(abs(a), 3), #6c2c34, 1); }
        draw_primitive_end();
        draw_line_width_colour(-63, -19, 77, -23, 3.5, #ffe0b0, #ffe0b0);
        draw_set_colour(#ffe8a0); draw_circle(-56, -30, 4, false);
        matrix_set(matrix_world, matrix_build_identity());
        soft(boat.x - 60, boat.y - 30, 42, #ffc060, 0.7);
    };
    static gui = function() { demo_text(210, 24, "Click or touch: a splash", 17, #ffffff); };
    static clean = function() { water_2d_destroy(pool); };
    if (film) repeat (20) step(1 / 60);
}
