// GMWater: rivers. A ribbon of water along a line of points, that runs faster where it is steep and turns white there.

/// @func water_river_create(points, [settings])
/// @desc A river through points: an array of [x, y, z, width], from the spring to the mouth, z is the water's height there. settings, each optional:
/// speed (1.5: how fast it runs where it is level), steep (6: how much faster for each unit it falls along one unit), pattern (3: size of its small waves), waves (0.9:
/// their strength), step (the distance between rows of its mesh: a third of the first width), columns (8).
/// @returns {struct} the river, or undefined when the points are wrong
function water_river_create(points, settings = {}) {
    if (!is_array(points) || array_length(points) < 2) return undefined;
    for (var i = 0; i < array_length(points); i++) {
        if (!is_array(points[i]) || array_length(points[i]) < 4) return undefined;
        for (var j = 0; j < 4; j++) if (is_undefined(__water_number(points[i][j], undefined))) return undefined;
        if (points[i][3] <= 0) return undefined;
        if (i > 0 && points[i][0] == points[i - 1][0] && points[i][1] == points[i - 1][1]) return undefined;
    }
    return new __WaterRiver(points, is_struct(settings) ? settings : {});
}

/// @func water_river_destroy(river)
function water_river_destroy(river) {
    if (!is_instanceof(river, __WaterRiver) || river.mesh < 0) return;
    vertex_delete_buffer(river.mesh);
    river.mesh = -1;
}

/// @func water_river_draw(river, water)
/// @desc Draws it with the camera that is set, after your solid models. The colours, the sun, the sky and the time are those of water.
/// @returns {bool} false when it couldn't
function water_river_draw(river, water) {
    if (!is_instanceof(river, __WaterRiver) || !is_instanceof(water, __Water) || river.mesh < 0) return false;
    static at = function(n) { return shader_get_uniform(shd_water_river, n); };
    static u = { eye: at("u_eye"), flow: at("u_flow"), look: at("u_look"), shallow: at("u_shallow"), deep: at("u_deep"), sun: at("u_sun"), sun_colour: at("u_sun_colour"), horizon: at("u_horizon"), zenith: at("u_zenith") };
    var w = water, c = __water_camera(), a = __water_absorb(w), k = 1 / max(0.0001, sqrt(w.sun[0] * w.sun[0] + w.sun[1] * w.sun[1] + w.sun[2] * w.sun[2])), old = shader_current(), world = matrix_get(matrix_world);
    __water_tile();
    gpu_push_state();
    gpu_set_cullmode(cull_noculling);
    gpu_set_ztestenable(true);
    gpu_set_zwriteenable(false);
    gpu_set_alphatestenable(false);
    gpu_set_blendenable(true);
    gpu_set_blendmode_ext_sepalpha(bm_one, bm_inv_src_alpha, bm_one, bm_inv_src_alpha);
    gpu_set_tex_filter(true);
    gpu_set_tex_repeat(true);
    matrix_set(matrix_world, matrix_build_identity());
    shader_set(shd_water_river);
    shader_set_uniform_f(u.eye, c.x, c.y, c.z);
    shader_set_uniform_f(u.flow, w.time mod 1000, river.fastest, river.pattern, river.waves);
    shader_set_uniform_f(u.look, clamp(w.roughness, 0.04, 1), river.foam, river.clear, w.haze);
    shader_set_uniform_f(u.shallow, a[0], a[1], a[2]);
    shader_set_uniform_f(u.deep, colour_get_red(w.colour_deep) / 255, colour_get_green(w.colour_deep) / 255, colour_get_blue(w.colour_deep) / 255);
    shader_set_uniform_f(u.sun, w.sun[0] * k, w.sun[1] * k, w.sun[2] * k);
    shader_set_uniform_f(u.sun_colour, w.sun_colour[0] * w.sun_power, w.sun_colour[1] * w.sun_power, w.sun_colour[2] * w.sun_power);
    shader_set_uniform_f(u.horizon, w.sky_horizon[0], w.sky_horizon[1], w.sky_horizon[2]);
    shader_set_uniform_f(u.zenith, w.sky_zenith[0], w.sky_zenith[1], w.sky_zenith[2]);
    vertex_submit(river.mesh, pr_trianglelist, surface_get_texture(__water_kit().tile_surface));
    shader_reset();
    matrix_set(matrix_world, world);
    gpu_pop_state();
    if (old != -1) shader_set(old);
    return true;
}

/// @func water_river_get(river, x, y)
/// @desc The river at this place, for things that float down it: height, vx, vy (how the water runs), speed, across (-1 to 1, 0 is the middle),
/// along (0 to 1, from spring to mouth) and white (0 to 1).
/// @returns {struct} undefined beside the river
function water_river_get(river, x, y) {
    if (!is_instanceof(river, __WaterRiver)) return undefined;
    var r = river.rows, n = array_length(r), i, best = -1, near = infinity, a, b, dx, dy, t, d, w, side, q;
    x = __water_number(x, 0); y = __water_number(y, 0);
    for (i = 0; i < n - 1; i++) {
        a = r[i]; b = r[i + 1];
        dx = b.x - a.x; dy = b.y - a.y;
        q = dx * dx + dy * dy;
        t = q > 0 ? clamp(((x - a.x) * dx + (y - a.y) * dy) / q, 0, 1) : 0;
        d = sqr(a.x + dx * t - x) + sqr(a.y + dy * t - y);
        if (d < near) { near = d; best = i; w = t; }
    }
    a = r[best]; b = r[best + 1];
    side = lerp(a.half, b.half, w);
    if (sqrt(near) > side) return undefined;
    dx = lerp(a.dx, b.dx, w); dy = lerp(a.dy, b.dy, w);
    t = sqrt(dx * dx + dy * dy);
    dx /= t; dy /= t;
    q = sqrt(near) / side * (((x - lerp(a.x, b.x, w)) * -dy + (y - lerp(a.y, b.y, w)) * dx) < 0 ? -1 : 1);
    // slower at the banks
    d = lerp(a.speed, b.speed, w) * (1 - 0.7 * q * q);
    return { height: lerp(a.z, b.z, w), vx: dx * d, vy: dy * d, speed: d, across: q, along: (best + w) / (n - 1), white: lerp(a.white, b.white, w) };
}

/// @ignore
function __WaterRiver(points, settings) constructor {
    static take = function(s, name, other_value, low, high) {
        return variable_struct_exists(s, name) ? __water_number(variable_struct_get(s, name), other_value, low, high) : other_value;
    };
    var level_speed = take(settings, "speed", 1.5, 0, 1000000), steep = take(settings, "steep", 6, 0, 1000), columns = clamp(round(take(settings, "columns", 8, 2, 64)), 2, 64);
    pattern = take(settings, "pattern", 3, 0.0001, 1000000);
    waves = take(settings, "waves", 0.9, 0, 10);
    foam = 1;
    clear = 0.85;                       // how much of the ground is seen
    var gap = take(settings, "step", points[0][3] / 3, 0.0001, 1000000), n = array_length(points), i, j, k, a, b, c, d, t, len, steps, o, prev, total = 0, last_z = 0, z;
    // no more rows than a mesh can take, whatever the step
    for (i = 1; i < n; i++) total += point_distance(points[i - 1][0], points[i - 1][1], points[i][0], points[i][1]);
    gap = max(gap, total / 4000);
    rows = [];
    static curve = function(a, b, c, d, t) { return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t); };
    for (i = 0; i < n - 1; i++) {
        b = points[i]; c = points[i + 1];
        a = i > 0 ? points[i - 1] : [2 * b[0] - c[0], 2 * b[1] - c[1], b[2], b[3]];
        d = i < n - 2 ? points[i + 2] : [2 * c[0] - b[0], 2 * c[1] - b[1], c[2], c[3]];
        len = point_distance(b[0], b[1], c[0], c[1]);
        steps = max(1, ceil(len / gap));
        for (j = 0; j < steps + (i == n - 2 ? 1 : 0); j++) {
            t = j / steps;
            // the height never bends up between two points: water runs down
            z = clamp(curve(a[2], b[2], c[2], d[2], t), min(b[2], c[2]), max(b[2], c[2]));
            if (j > 0 && c[2] <= b[2]) z = min(z, last_z);
            last_z = z;
            array_push(rows, { x: curve(a[0], b[0], c[0], d[0], t), y: curve(a[1], b[1], c[1], d[1], t), z: z,
                half: max(0.0001, lerp(b[3], c[3], t * t * (3 - 2 * t)) / 2), dx: 1, dy: 0, speed: 0, white: 0, v: 0, fall: 0 });
        }
    }
    n = array_length(rows);
    fastest = 0.001;
    var narrow = rows[0].half;
    for (i = 0; i < n; i++) {
        o = rows[i];
        a = rows[max(0, i - 1)]; b = rows[min(n - 1, i + 1)];
        len = max(0.000001, point_distance(a.x, a.y, b.x, b.y));
        o.dx = (b.x - a.x) / len; o.dy = (b.y - a.y) / len;
        o.fall = max(0, (a.z - b.z) / len);
        if (i > 0) { prev = rows[i - 1]; o.v = prev.v + sqrt(sqr(o.x - prev.x) + sqr(o.y - prev.y) + sqr(o.z - prev.z)); }
        o.speed = level_speed * (1 + o.fall * steep) * clamp(narrow / o.half, 0.5, 2);
        fastest = max(fastest, o.speed);
    }
    for (i = 0; i < n; i++) {
        // white where it falls, and for a while after that
        o = rows[i];
        o.white = clamp((o.fall - 0.10) * 2.2, 0, 1);
        if (i > 0) o.white = max(o.white, rows[i - 1].white - (o.v - rows[i - 1].v) / (o.half * 5));
    }
    static format = undefined;
    if (is_undefined(format)) {
        vertex_format_begin();
        vertex_format_add_position_3d();
        vertex_format_add_normal();
        vertex_format_add_colour();
        vertex_format_add_texcoord();
        format = vertex_format_end();
    }
    static corner = function(m, o, s, fast) {
        // the normal: across is level, along falls
        var q = 1 / sqrt(1 + o.fall * o.fall);
        vertex_position_3d(m, o.x - o.dy * s * o.half, o.y + o.dx * s * o.half, o.z);
        vertex_normal(m, o.dx * o.fall * q, o.dy * o.fall * q, q);
        vertex_colour(m, make_colour_rgb(clamp(o.speed / fast, 0, 1) * 255 * (1 - 0.7 * s * s), o.white * 255, abs(s) * 255), 1);
        vertex_texcoord(m, s * o.half, o.v);
    };
    mesh = vertex_create_buffer();
    vertex_begin(mesh, format);
    for (i = 0; i < n - 1; i++) for (k = 0; k < columns; k++) {
        a = k / columns * 2 - 1; b = (k + 1) / columns * 2 - 1;
        corner(mesh, rows[i], a, fastest); corner(mesh, rows[i], b, fastest); corner(mesh, rows[i + 1], a, fastest);
        corner(mesh, rows[i + 1], a, fastest); corner(mesh, rows[i], b, fastest); corner(mesh, rows[i + 1], b, fastest);
    }
    vertex_end(mesh);
    vertex_freeze(mesh);
}
