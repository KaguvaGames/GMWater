// Models for the demo, all made here in code: a brig, an island, palms, coral and fish. Position, normal, colour, and what it is made of (see shd_demo_model).

/// A smooth surface from a function f(u, v) that returns [x, y, z], u and v from 0 to 1. paint(u, v) returns a colour, or is a colour.
function demo_patch(b, nu, nv, f, paint, kind = 0, number = 0, flip = false) {
    var i, j, k, p = [], n = [], c = [], u, v, a, q, r, e = 0.02, ax, ay, az, bx, by, bz, nx, ny, nz, l, order = [0, 1, 2, 2, 1, 3];
    for (j = 0; j <= nv; j++) for (i = 0; i <= nu; i++) {
        u = i / nu; v = j / nv;
        a = f(u, v);
        // at a pole the point itself gives no direction: look a little beside it
        var u1 = clamp(u, e, 1 - e), v1 = clamp(v, e, 1 - e);
        q = f(u1 - e, v1); r = f(u1 + e, v1);
        ax = r[0] - q[0]; ay = r[1] - q[1]; az = r[2] - q[2];
        q = f(u1, v1 - e); r = f(u1, v1 + e);
        bx = r[0] - q[0]; by = r[1] - q[1]; bz = r[2] - q[2];
        nx = ay * bz - az * by; ny = az * bx - ax * bz; nz = ax * by - ay * bx;
        l = sqrt(nx * nx + ny * ny + nz * nz);
        l = l * 1000000 > 0.001 ? (flip ? -1 : 1) / l : 0;
        array_push(p, a);
        array_push(n, [nx * l, ny * l, nz * l]);
        array_push(c, is_callable(paint) ? paint(u, v) : paint);
    }
    for (j = 0; j < nv; j++) for (i = 0; i < nu; i++) for (k = 0; k < 6; k++) {
        q = j * (nu + 1) + i + (order[k] & 1) + (order[k] >> 1) * (nu + 1);
        a = p[q]; r = n[q];
        vertex_position_3d(b, a[0], a[1], a[2]);
        vertex_normal(b, r[0], r[1], r[2]);
        vertex_colour(b, c[q], 1);
        vertex_texcoord(b, kind, array_length(a) > 3 ? a[3] : number);
    }
}

/// A round pole from one point to another.
function demo_pole(b, x1, y1, z1, x2, y2, z2, r1, r2, paint, kind = 0, number = 0, sides = 8) {
    var dx = x2 - x1, dy = y2 - y1, dz = z2 - z1, l = sqrt(dx * dx + dy * dy + dz * dz);
    dx /= l; dy /= l; dz /= l;
    var ax = abs(dz) < 0.9 ? -dy : 0, ay = abs(dz) < 0.9 ? dx : -dz, az = abs(dz) < 0.9 ? 0 : dy, q = sqrt(ax * ax + ay * ay + az * az);
    ax /= q; ay /= q; az /= q;
    demo_patch(b, sides, 1, method({ x1: x1, y1: y1, z1: z1, ax: ax, ay: ay, az: az, bx: dy * az - dz * ay, by: dz * ax - dx * az, bz: dx * ay - dy * ax, dx: dx * l, dy: dy * l, dz: dz * l, r1: r1, r2: r2 }, function(u, v) {
        var c = dcos(u * 360), s = dsin(u * 360), r = lerp(r1, r2, v);
        return [x1 + dx * v + (ax * c + bx * s) * r, y1 + dy * v + (ay * c + by * s) * r, z1 + dz * v + (az * c + bz * s) * r];
    }), paint, kind, number);
}

/// A box, turned by nothing.
function demo_box(b, x1, y1, z1, x2, y2, z2, colour, kind = 0, number = 0) {
    static sides = [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]];
    static ends = [[-1, -1], [1, -1], [-1, 1], [-1, 1], [1, -1], [1, 1]];
    var i, k, s, e, px, py, pz, mx = (x1 + x2) / 2, my = (y1 + y2) / 2, mz = (z1 + z2) / 2, hx = (x2 - x1) / 2, hy = (y2 - y1) / 2, hz = (z2 - z1) / 2;
    for (i = 0; i < 6; i++) {
        s = sides[i];
        for (k = 0; k < 6; k++) {
            e = ends[k];
            if (s[0] != 0) { px = s[0]; py = e[0]; pz = e[1]; }
            else if (s[1] != 0) { px = e[0]; py = s[1]; pz = e[1]; }
            else { px = e[0]; py = e[1]; pz = s[2]; }
            vertex_position_3d(b, mx + px * hx, my + py * hy, mz + pz * hz);
            vertex_normal(b, s[0], s[1], s[2]);
            vertex_colour(b, colour, 1);
            vertex_texcoord(b, kind, kind == 1 ? (my + py * hy) * 4 + (mz + pz * hz) * 4 * abs(s[1]) : number);
        }
    }
}

/// Runs build(buffer) and returns the finished buffer.
function demo_model(build) {
    var b = vertex_create_buffer();
    vertex_begin(b, water_model_format());
    build(b);
    vertex_end(b);
    vertex_freeze(b);
    return b;
}

// ---- the brig: 26 long, bow to +x, water at z = 0 ------------------------------------------------------------------------

/// Half the hull's width at t (0 stern, 1 bow), and how high its rail and how deep its keel are.
function demo_hull(t) {
    var wide = 3.4 * power(max(0, 1 - power(max(0, (t - 0.42) / 0.58), 2.5)), 0.72) * (t < 0.42 ? 1 - 0.30 * sqr((0.42 - t) / 0.42) : 1);
    return [wide, 2.0 + 1.5 * sqr(max(0, t - 0.4) / 0.6) + 1.1 * sqr(max(0, 0.45 - t) / 0.45), -2.3 + 1.9 * power(max(0, (t - 0.72) / 0.28), 2) + 0.5 * sqr(max(0, 0.25 - t) / 0.25)];
}

function demo_hull_point(t, v, side) {
    var h = demo_hull(t), k = power(sin(v * pi / 2), 0.62), z = lerp(h[2], h[1], v), rake = (t - 0.5) * 1.2 * max(0, z) * (t > 0.5 ? 0.62 : 0.30);
    // full below, a little narrower at the rail
    return [-13 + 26 * t + rake, side * h[0] * k * (1 - 0.10 * sqr(max(0, v - 0.55) / 0.45)), z, z * 3.3 + 40];
}

function demo_ship_hull(b) {
    var side;
    for (side = -1; side <= 1; side += 2) {
        demo_patch(b, 44, 22, method({ side: side }, function(u, v) { return demo_hull_point(u, v, side); }), method({ side: side }, function(u, v) {
            var h = demo_hull(u), z = lerp(h[2], h[1], v);
            if (z < 0.25) return #6e2c20;
            if (z < 0.42) return #d8ccb0;
            if (v > 0.93) return #c89a3c;
            if (v > 0.66 && v < 0.80) return #d8c8a0;
            return #4a2f1e;
        }), 1, 0, side > 0);
        // inside of the bulwark
        demo_patch(b, 40, 2, method({ side: side }, function(u, v) {
            var p = demo_hull_point(u * 0.98 + 0.005, lerp(0.78, 1, v), side);
            p[1] *= 0.955; p[2] += 0.02;
            return p;
        }), #7c5638, 1, 0, side < 0);
        // rail
        demo_patch(b, 44, 2, method({ side: side }, function(u, v) {
            var p = demo_hull_point(u, 1, side);
            p[1] += side * lerp(-0.22, 0.12, v); p[2] += 0.07;
            return p;
        }), #6b4226, 0, 0, side < 0);
        // gun ports
        for (var i = 0; i < 6; i++) {
            var p = demo_hull_point(0.24 + i * 0.09, 0.73, side);
            demo_box(b, p[0] - 0.24, p[1] - 0.07, p[2] - 0.20, p[0] + 0.24, p[1] + 0.07, p[2] + 0.22, #2a1a10);
            demo_box(b, p[0] - 0.26, p[1] + side * 0.05 - 0.03, p[2] + 0.22, p[0] + 0.26, p[1] + side * 0.32 + 0.03, p[2] + 0.28, #8a2a1c);
        }
    }
    // the stern: a flat back with windows that shine
    demo_patch(b, 12, 10, function(u, v) {
        var p = demo_hull_point(0, v, 1);
        return [p[0] - 0.02, p[1] * (u * 2 - 1), p[2], p[2] * 3.3];
    }, #5a3420, 1, 0, true);
    // decks: the main one, a higher one behind
    demo_patch(b, 40, 6, function(u, v) {
        var t = 0.01 + u * 0.97, p = demo_hull_point(t, 0.78, 1), py0 = p[1] * 0.97 * (v * 2 - 1);
        return [p[0], py0, p[2] + 0.06 * (1 - sqr(v * 2 - 1)), py0 * 3.5 + 50];
    }, #a88458, 1);
    demo_patch(b, 14, 6, function(u, v) {
        var t = 0.004 + u * 0.24, p = demo_hull_point(t, 1, 1), py0 = p[1] * 0.98 * (v * 2 - 1);
        return [p[0], py0, p[2] - 0.18, py0 * 3.5 + 50];
    }, #a88458, 1);
    var q = demo_hull_point(0.244, 1, 1);
    demo_box(b, q[0] - 0.08, -q[1] * 0.96, 0.9, q[0] + 0.08, q[1] * 0.96, q[2] - 0.16, #6b4428, 1);
    for (var k = -1; k <= 1; k += 2) {
        demo_box(b, q[0] + 0.05, k * 1.2 - 0.32, 1.35, q[0] + 0.12, k * 1.2 + 0.32, 2.35, #ffb050, 3, 1.1);
        demo_box(b, q[0] + 0.06, k * 1.2 - 0.03, 1.35, q[0] + 0.15, k * 1.2 + 0.03, 2.35, #3a2414);
        demo_box(b, q[0] + 0.06, k * 1.2 - 0.32, 1.82, q[0] + 0.15, k * 1.2 + 0.32, 1.88, #3a2414);
    }
    // hatch, boat, wheel, posts of the rail
    demo_box(b, -1.6, -1.0, 1.3, 1.4, 1.0, 1.95, #6b4428, 1);
    demo_box(b, -1.4, -0.8, 1.9, 1.2, 0.8, 2.02, #3c2818);
    demo_patch(b, 14, 6, function(u, v) {
        var w = 0.62 * power(max(0, 1 - sqr(u * 2 - 1)), 0.6), a = v * 180;
        return [-1.9 + u * 3.6, -dcos(a) * w, 2.45 - dsin(a) * 0.5 * power(max(0.02, 1 - power(abs(u * 2 - 1), 3)), 0.5)];
    }, #e4dcc4, 0, 0, true);
    var w0 = demo_hull_point(0.12, 1, 1);
    for (k = 0; k < 8; k++) demo_pole(b, w0[0], 0, w0[2] + 0.75, w0[0], dcos(k * 45) * 0.62, w0[2] + 0.75 + dsin(k * 45) * 0.62, 0.035, 0.03, #7a4c28, 0, 0, 5);
    demo_patch(b, 20, 6, method({ wx: w0[0], wz: w0[2] + 0.75 }, function(u, v) {
        var a = u * 360, r = 0.46 + 0.05 * dcos(v * 360);
        return [wx + 0.05 * dsin(v * 360), dcos(a) * r, wz + dsin(a) * r];
    }), #6a3f20);
    demo_pole(b, w0[0] - 0.05, 0, w0[2] - 0.2, w0[0] - 0.05, 0, w0[2] + 0.75, 0.12, 0.10, #4a2c18);
    for (k = -1; k <= 1; k += 2) for (i = 0; i < 9; i++) {
        p = demo_hull_point(0.01 + i * 0.028, 1, k);
        demo_pole(b, p[0], p[1] * 0.96, p[2], p[0], p[1] * 0.96, p[2] + 0.72, 0.045, 0.045, #d8c8a0, 0, 0, 5);
        if (i < 8) { q = demo_hull_point(0.01 + (i + 1) * 0.028, 1, k); demo_pole(b, p[0], p[1] * 0.96, p[2] + 0.72, q[0], q[1] * 0.96, q[2] + 0.72, 0.06, 0.06, #6b4226, 0, 0, 5); }
    }
    // stern windows and lantern
    p = demo_hull_point(0, 0.86, 1);
    for (i = -2; i <= 2; i++) demo_box(b, p[0] - 0.12, i * 0.85 - 0.30, p[2] - 0.42, p[0] + 0.02, i * 0.85 + 0.30, p[2] + 0.36, #ffac48, 3, 1.15);
    demo_box(b, p[0] - 0.16, -2.6, p[2] + 0.40, p[0] + 0.02, 2.6, p[2] + 0.52, #c89a3c);
    demo_box(b, p[0] - 0.16, -2.6, p[2] - 0.58, p[0] + 0.02, 2.6, p[2] - 0.46, #c89a3c);
    demo_pole(b, -13.6, 0, 3.0, -14.1, 0, 4.5, 0.06, 0.05, #2c2018);
    demo_pole(b, -14.1, 0, 4.45, -14.1, 0, 4.95, 0.17, 0.21, #ffb850, 3, 1.5, 6);
    demo_pole(b, -14.1, 0, 4.95, -14.1, 0, 5.2, 0.27, 0.02, #c89a3c, 0, 0, 6);
    // bowsprit and masts
    demo_pole(b, 12.2, 0, 3.0, 19.6, 0, 5.4, 0.24, 0.10, #6b4226);
    var m, masts = demo_ship_masts();
    for (i = 0; i < 2; i++) {
        m = masts[i];
        demo_pole(b, m.mx, 0, 1.2, m.mx, 0, 12.2, 0.32, 0.25, #7c5230, 0, 0, 10);
        demo_pole(b, m.mx + 0.32, 0, 10.6, m.mx + 0.32, 0, 20.4, 0.19, 0.07, #8a5e38, 0, 0, 8);
        // the top
        demo_patch(b, 16, 1, method({ mx: m.mx + 0.15 }, function(u, v) { return [mx + dcos(u * 360) * 1.05 * v, dsin(u * 360) * 1.3 * v, 10.75]; }), #5a3a20);
        demo_patch(b, 16, 1, method({ mx: m.mx + 0.15 }, function(u, v) { return [mx + dcos(u * 360) * lerp(0.85, 1.05, v), dsin(u * 360) * lerp(1.1, 1.3, v), 10.5 + v * 0.55]; }), #6b4226);
        for (j = 0; j < 3; j++) demo_pole(b, m.mx + 0.42, -m.yards[j][1], m.yards[j][0], m.mx + 0.42, m.yards[j][1], m.yards[j][0], 0.13, 0.13, #5a3a20, 0, 0, 7);
        // ropes: shrouds with steps, and stays
        for (k = -1; k <= 1; k += 2) {
            var foot = [], t0 = clamp((m.mx + 13) / 26, 0, 1);
            for (var s = 0; s < 5; s++) {
                p = demo_hull_point(t0 - 0.10 + s * 0.036, 1, k);
                array_push(foot, p);
                demo_pole(b, p[0], p[1], p[2], m.mx + 0.1, k * 0.35, 10.6, 0.028, 0.022, #1c1612, 0, 0, 4);
            }
            for (s = 1; s < 13; s++) {
                var f = s / 14, a0 = foot[0], a1 = foot[4];
                demo_pole(b, lerp(a0[0], m.mx + 0.1, f), lerp(a0[1], k * 0.35, f), lerp(a0[2], 10.6, f), lerp(a1[0], m.mx + 0.1, f), lerp(a1[1], k * 0.35, f), lerp(a1[2], 10.6, f), 0.016, 0.016, #2a2018, 0, 0, 3);
            }
            demo_pole(b, m.mx + 0.1, k * 1.2, 10.8, m.mx + 0.32, k * 0.1, 17.8, 0.018, 0.016, #1c1612, 0, 0, 4);
        }
    }
    demo_pole(b, 19.2, 0, 5.25, 4.6, 0, 17.8, 0.022, 0.022, #1c1612, 0, 0, 4);
    demo_pole(b, 16.4, 0, 4.4, 4.6, 0, 10.8, 0.026, 0.026, #1c1612, 0, 0, 4);
    demo_pole(b, 4.4, 0, 10.8, -4.5, 0, 17.8, 0.022, 0.022, #1c1612, 0, 0, 4);
    demo_pole(b, 4.4, 0, 17.8, -4.5, 0, 20.0, 0.020, 0.020, #1c1612, 0, 0, 4);
    demo_pole(b, -4.8, 0, 17.8, -13.2, 0, 3.9, 0.022, 0.022, #1c1612, 0, 0, 4);
    // boom and gaff of the last sail
    demo_pole(b, -5.0, 0, 4.4, -13.6, 0, 4.9, 0.12, 0.09, #6b4226);
    demo_pole(b, -5.0, 0, 9.6, -11.6, 0, 12.4, 0.10, 0.07, #6b4226);
}

/// Where the masts stand, and the yards: how high and how long to each side.
function demo_ship_masts() {
    return [{ mx: 4.4, yards: [[9.4, 5.6], [14.0, 4.5], [18.0, 3.2]] }, { mx: -4.8, yards: [[9.4, 5.4], [14.0, 4.3], [18.0, 3.1]] }];
}

/// The sails: part 0 those that a storm leaves, 1 the others. They hang at z = 0 of each yard so that they can be let down.
function demo_ship_sail(b, i, j) {
    var m = demo_ship_masts()[i], top = m.yards[j], low = j == 0 ? [3.9, top[1] * 1.0] : m.yards[j - 1];
    demo_patch(b, 14, 12, method({ mx: m.mx + 0.56, w1: top[1] * 0.93, w0: low[1] * 0.93, tall: top[0] - low[0] - 0.35 }, function(u, v) {
        var py0 = (u * 2 - 1) * lerp(w1, w0, v), full = sin(v * pi * 0.86) * (1 - 0.55 * sqr(u * 2 - 1));
        return [mx + full * tall * 0.30, py0, -v * tall + 0.22 * tall * sqr(v) * (1 - sqr(u * 2 - 1)) * 0.7, full];
    }), #ece2c8, 2);
}

function demo_ship_other_sails(b) {
    // jibs
    demo_patch(b, 10, 10, function(u, v) { return demo_three([18.6, 0, 5.3], [6.0, 0, 15.8], [7.4, 0.9, 5.4], u, v, 0.8); }, #ece2c8, 2);
    demo_patch(b, 10, 10, function(u, v) { return demo_three([15.6, 0, 4.5], [5.4, 0, 10.0], [6.2, 0.7, 4.6], u, v, 0.6); }, #e6dabc, 2);
    // the one behind
    demo_patch(b, 12, 10, function(u, v) {
        var full = sin(u * pi) * sin((0.15 + v * 0.7) * pi) * 1.0;
        return [lerp(lerp(-5.2, -13.3, u), lerp(-5.2, -11.4, u), v), full * 0.95, lerp(lerp(4.6, 5.1, u), lerp(9.4, 12.1, u), v), full];
    }, #ece2c8, 2);
    // the flag
    demo_patch(b, 10, 5, function(u, v) { return [-4.5 + u * 1.9, 0.18 * dsin(u * 400) * u, 20.4 - v * 1.1 - u * 0.15, 2]; }, function(u, v) { return abs(v - 0.5) < 0.2 ? #f0e8d8 : #b8261c; }, 2);
}

/// A sail with three corners that is filled by the wind.
function demo_three(a, b, c, u, v, belly) {
    var k = 1 - v, p = u * k, q = v, r = 1 - p - q, full = 27 * p * q * r;
    return [a[0] * r + b[0] * q + c[0] * p, a[1] * r + b[1] * q + c[1] * p + full * belly, a[2] * r + b[2] * q + c[2] * p, full];
}

// ---- the island --------------------------------------------------------------------------------------------------------

/// Soft noise that is the same everywhere.
function demo_noise(x, y) {
    static dice = function(i, j) {
        var h = ((i * 374761 + j * 668265) mod 1000003 + 1000003) mod 1000003;
        h = (h * h + 7919) mod 1000003;
        h = (h * h + 104729) mod 1000003;
        return h / 1000003;
    };
    var i = floor(x), j = floor(y), u = x - i, v = y - j;
    u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v);
    return lerp(lerp(dice(i, j), dice(i + 1, j), u), lerp(dice(i, j + 1), dice(i + 1, j + 1), u), v);
}

/// How high the ground is: an island at (0, 0) in a lagoon, a reef around it, and the deep sea outside.
function demo_ground(x, y) {
    var d = sqrt(x * x + y * y * 1.5), a = demo_noise(x * 0.02 + 40, y * 0.02 + 40), b = demo_noise(x * 0.09 + 7, y * 0.09 + 7), c = demo_noise(x * 0.3 + 3, y * 0.3 + 3);
    d += (a - 0.5) * 46;
    var h;
    if (d < 50) h = 1.0 + 9 * power(1 - d / 50, 1.4) + (b - 0.5) * 2.5 * clamp(1 - d / 45, 0, 1);
    else if (d < 80) h = lerp(1.0, -2.6, power((d - 50) / 30, 0.8));
    else if (d < 175) h = -2.6 - 3.4 * sin((d - 80) / 95 * pi * 0.5);
    else h = -6.0 - 40 * power(clamp((d - 175) / 130, 0, 1), 1.3);
    return h + (b - 0.5) * clamp((d - 60) / 40, 0, 1) * 1.6 + (c - 0.5) * 0.25;
}

function demo_island(b) {
    // finer in the middle
    static spread = function(t) { t = t * 2 - 1; return 330 * (0.40 * t + 0.60 * t * t * t); };
    var n = 120, g = array_create((n + 1) * (n + 1)), i, j, k, q, px0, py0, z, e = 0.8, nx, ny, l, c, order = [0, 1, 2, 2, 1, 3];
    for (j = 0; j <= n; j++) for (i = 0; i <= n; i++) {
        px0 = spread(i / n); py0 = spread(j / n);
        z = demo_ground(px0, py0);
        nx = (demo_ground(px0 - e, py0) - demo_ground(px0 + e, py0)) / (2 * e); ny = (demo_ground(px0, py0 - e) - demo_ground(px0, py0 + e)) / (2 * e);
        l = 1 / sqrt(nx * nx + ny * ny + 1);
        c = z < 1.7 ? #f0dcb0 : merge_colour(#e4cf98, merge_colour(#4c8a34, #2f6a28, demo_noise(px0 * 0.2, py0 * 0.2)), clamp((z - 1.7) * 1.2, 0, 1));
        g[j * (n + 1) + i] = [px0, py0, z, nx * l, ny * l, l, c];
    }
    for (j = 0; j < n; j++) for (i = 0; i < n; i++) for (k = 0; k < 6; k++) {
        q = g[j * (n + 1) + i + (order[k] & 1) + (order[k] >> 1) * (n + 1)];
        vertex_position_3d(b, q[0], q[1], q[2]);
        vertex_normal(b, q[3], q[4], q[5]);
        vertex_colour(b, q[6], 1);
        vertex_texcoord(b, 4, 0);
    }
}

/// A list of numbers that look random, the same each time.
function DemoDice(_seed) constructor {
    seed = _seed;
    static roll = function(low = 0, high = 1) { seed = (seed * 16807) mod 2147483647; return low + (high - low) * seed / 2147483647; };
}

function demo_palm(b, x, y, z, tall, bend, turn, D) {
    demo_patch(b, 8, 9, method({ x: x, y: y, z: z, tall: tall, bx: dcos(turn) * bend, by: dsin(turn) * bend }, function(u, v) {
        var r = lerp(0.24, 0.13, v) * (1 + 0.10 * (floor(v * 27) mod 2)) + 0.16 * power(1 - v, 8);
        return [x + bx * v * v + dcos(u * 360) * r, y + by * v * v + dsin(u * 360) * r, z - 0.4 + (tall + 0.4) * v];
    }), #8a7452);
    var tx = x + dcos(turn) * bend, ty = y + dsin(turn) * bend, tz = z + tall, i, k, a, long, droop, s;
    for (i = 0; i < 13; i++) {
        a = i * 137.5 + D.roll(-12, 12);
        long = D.roll(2.8, 3.7); droop = D.roll(0.5, 1.5) + (i < 5 ? 0.9 : 0); s = i < 5 ? 0.2 : D.roll(0.9, 1.5);
        // two halves of a leaf, with teeth
        for (k = -1; k <= 1; k += 2) demo_patch(b, 14, 2, method({ tx: tx, ty: ty, tz: tz, c: dcos(a), s: dsin(a), long: long, droop: droop, up: s, k: k }, function(u, v) {
            var w = 0.55 * power(sin(min(1, u * 0.93 + 0.07) * pi), 0.6) * ((round(u * 14) mod 2) == 0 ? 1 : 0.45), l = long * u, side = k * w * v;
            return [tx + c * l - s * side, ty + s * l + c * side, tz + up * sin(u * pi * 0.6) - droop * u * u * 1.7 - w * v * 0.55, u];
        }), i < 5 ? #6a8a34 : merge_colour(#3c8a30, #6cb040, D.roll()), 5);
    }
    for (i = 0; i < 4; i++) demo_ball(b, tx + dcos(i * 90) * 0.2, ty + dsin(i * 90) * 0.2, tz - 0.22, 0.17, 0.2, #6a4a24);
}

function demo_ball(b, x, y, z, r, rz, colour, kind = 0, rough = 0, sides = 8, number = 0) {
    demo_patch(b, sides, max(4, sides div 2), method({ x: x, y: y, z: z, r: r, rz: rz, rough: rough }, function(u, v) {
        var a = u * 360, e = v * 180 - 90, c = dcos(e), k = 1 + (demo_noise(x * 3 + dcos(a) * c * 2 + 90, y * 3 + dsin(a) * c * 2 + dsin(e) * 2 + 90) - 0.5) * rough;
        return [x + dcos(a) * c * r * k, y + dsin(a) * c * r * k, z + dsin(e) * rz * k];
    }), colour, kind, number);
}

/// Everything that stands still on the island and in the lagoon.
function demo_garden(b) {
    var D = new DemoDice(4711), i = 0, px0, py0, z, a, r, k;
    repeat (400) {
        if (i >= 26) break;
        a = D.roll(0, 360); r = sqrt(D.roll()) * 52;
        px0 = dcos(a) * r; py0 = dsin(a) * r * 0.8;
        z = demo_ground(px0, py0);
        if (z < 1.5 || z > 7) continue;
        demo_palm(b, px0, py0, z, D.roll(5.5, 9), D.roll(0.8, 3), a + D.roll(-40, 40), D);
        i++;
    }
    repeat (24) {
        a = D.roll(0, 360); r = D.roll(44, 66); px0 = dcos(a) * r; py0 = dsin(a) * r * 0.82;
        k = D.roll(0.5, 1.9);
        demo_ball(b, px0, py0, demo_ground(px0, py0) + k * 0.1, k, k * 0.75, merge_colour(#8a8478, #5c5850, D.roll()), 7, 0.9, 10);
    }
    repeat (60) {
        a = D.roll(0, 360); r = sqrt(D.roll()) * 40; px0 = dcos(a) * r; py0 = dsin(a) * r * 0.8; z = demo_ground(px0, py0);
        if (z < 2.2) continue;
        k = D.roll(0.5, 1.3);
        demo_ball(b, px0, py0, z + k * 0.2, k, k * 0.8, merge_colour(#2e6a2a, #5a9a3a, D.roll()), 7, 1.2, 8);
    }
}

/// Coral and stones around a place.
function demo_reef(b, cx, cy) {
    static paints = [ #e8604c, #f08ab0, #f4b84c, #a868d0, #58c8b0, #f0e0c8, #e88038 ];
    var D = new DemoDice(97), i, k, px0, py0, z, a, r, s, c, n;
    for (i = 0; i < 330; i++) {
        a = D.roll(0, 360); r = 2 + sqrt(D.roll()) * 34;
        px0 = cx + dcos(a) * r; py0 = cy + dsin(a) * r; z = demo_ground(px0, py0);
        if (demo_noise(px0 * 0.16 + 11, py0 * 0.16 + 5) < 0.40) continue;
        s = D.roll(0.4, 1.2); c = paints[floor(D.roll(0, 6.999))];
        switch (i mod 4) {
            case 0: demo_ball(b, px0, py0, z, s * 1.1, s * 0.8, merge_colour(c, #d8c8a0, 0.35), 7, 0.5, 14); break;
            case 1:
                n = 9;
                for (k = 0; k < n; k++) {
                    a = k * 137.5; r = s * D.roll(0.4, 1.0);
                    demo_pole(b, px0, py0, z - 0.1, px0 + dcos(a) * r, py0 + dsin(a) * r, z + s * D.roll(0.8, 1.7), 0.10 * s, 0.05 * s, c, 7, 0, 6);
                    demo_ball(b, px0 + dcos(a) * r, py0 + dsin(a) * r, z + s * 1.2, 0.0001, 0.0001, c, 7, 0, 4);
                }
                break;
            case 2:
                // a fan
                demo_patch(b, 14, 6, method({ x: px0, y: py0, z: z, s: s * 1.3, c: dcos(a), n: dsin(a) }, function(u, v) {
                    var e = lerp(20, 160, u), r = s * v * (1 + 0.12 * dsin(u * 1400));
                    return [x + dcos(e) * r * c, y + dcos(e) * r * n, z + dsin(e) * r * 1.2, v];
                }), c, 5);
                break;
            default: demo_ball(b, px0, py0, z, s * 1.4, s * 0.7, merge_colour(#8a8070, c, 0.25), 7, 1.0, 12);
        }
    }
    // sea grass
    for (i = 0; i < 700; i++) {
        a = D.roll(0, 360); r = 4 + sqrt(D.roll()) * 32; px0 = cx + dcos(a) * r; py0 = cy + dsin(a) * r; z = demo_ground(px0, py0);
        if (demo_noise(px0 * 0.12 + 31, py0 * 0.12 + 5) < 0.48) continue;
        s = D.roll(0.6, 1.7); a = D.roll(0, 360);
        demo_patch(b, 1, 5, method({ x: px0, y: py0, z: z, s: s, c: dcos(a), n: dsin(a) }, function(u, v) {
            var w = 0.09 * (1 - v * 0.9) * (u * 2 - 1);
            return [x + c * w + n * v * v * 0.35 * s, y + n * w - c * v * v * 0.35 * s, z + v * s, v * 2.2];
        }), merge_colour(#4c9a3c, #a0b84c, D.roll()), 5);
    }
}

/// A fish, 1 long, that swims to +x.
function demo_fish(b, back, belly) {
    demo_patch(b, 10, 12, function(u, v) {
        var a = u * 360, t = v, r = 0.19 * power(sin(clamp(t * 0.94 + 0.04, 0, 1) * pi), 0.75) * (1 - 0.45 * t);
        return [0.5 - t * 0.86, dcos(a) * r * 0.55, dsin(a) * r * 1.35];
    }, method({ back: back, belly: belly }, function(u, v) { return (v > 0.32 && v < 0.42) || (v > 0.62 && v < 0.70) ? #f8f4ec : (dsin(u * 360) > 0 ? back : belly); }), 6, 0, true);
    demo_patch(b, 1, 6, function(u, v) { var s = v * 2 - 1; return [-0.32 - u * 0.24 * (0.45 + abs(s)), 0, s * 0.24 * u]; }, back, 6);
    demo_patch(b, 6, 1, function(u, v) { return [0.18 - u * 0.42 - v * 0.08, 0, 0.17 - 0.06 * u + v * 0.13 * sin((0.15 + u * 0.8) * pi)]; }, back, 6);
}
