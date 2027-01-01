// The demo's pages, and what they share: a camera, a sky and a builder of models.

#macro DEMO_LINE "Oceans, lakes, rivers and 2D water. Everything floats on the waves that you see."

function demo_pages() {
    return [
        { name: "voyage", title: "Voyage: out of the storm", make: function() { return new PageVoyage(); } },
        { name: "lighthouse", title: "A lighthouse in the storm", make: function() { return new PageLighthouse(); } },
        { name: "canyon", title: "White water in a canyon", make: function() { return new PageCanyon(); } },
        { name: "ducks", title: "A hundred ducks", make: function() { return new PageDucks(); } },
        { name: "dolphins", title: "Dolphins, in 2D", make: function() { return new PageDolphins(); } },
        { name: "sea", title: "From a mirror to a storm", make: function() { return new PageSea(); } },
        { name: "float", title: "Things that float", make: function() { return new PageFloat(); } },
        { name: "shore", title: "A shore", make: function() { return new PageShore(); } },
        { name: "river", title: "A river", make: function() { return new PageRiver(); } },
        { name: "side", title: "Water from the side, in 2D", make: function() { return new Page2D(); } }
    ];
}

/// Sets a camera and remembers it.
function demo_camera(ex, ey, ez, tx, ty, tz, fov = 50, far = 6000, lean = 0) {
    // Direct3D and OpenGL draw into pictures the other way round
    var up = (os_type == os_windows && os_browser == browser_not_a_browser) ? 1 : -1;
    var d = point_direction(ex, ey, tx, ty);
    matrix_set(matrix_world, matrix_build_identity());
    matrix_set(matrix_view, matrix_build_lookat(ex, ey, ez, tx, ty, tz, dsin(d) * dsin(lean), dcos(d) * dsin(lean), dcos(lean)));
    matrix_set(matrix_projection, matrix_build_projection_perspective_fov(up * fov, up * DEMO_W / DEMO_H, 0.1, far));
}

/// The light of a scene: the sky's shader and the water use the same numbers.
function DemoSky() constructor {
    sun = [0.5, 0.35, 0.55];
    sun_colour = [1.0, 0.95, 0.85];
    horizon = [0.72, 0.84, 0.93];
    zenith = [0.18, 0.42, 0.78];
    clouds = 0.5;
    dark = 0;
    flash = 0;
    time = 0;
    vertex_format_begin();
    vertex_format_add_position_3d();
    format = vertex_format_end();
    dome = vertex_create_buffer();
    vertex_begin(dome, format);
    static corner = function(a, b) { vertex_position_3d(dome, dcos(a) * dcos(b) * 100, dsin(a) * dcos(b) * 100, dsin(b) * 100); };
    static rows = [-12, -4, 0, 4, 9, 16, 26, 40, 60, 90];
    for (var j = 0; j < array_length(rows) - 1; j++) for (var i = 0; i < 360; i += 10) {
        corner(i, rows[j]); corner(i + 10, rows[j]); corner(i, rows[j + 1]);
        corner(i, rows[j + 1]); corner(i + 10, rows[j]); corner(i + 10, rows[j + 1]);
    }
    vertex_end(dome);
    vertex_freeze(dome);
    static draw = function(ex, ey, ez) {
        gpu_push_state();
        gpu_set_ztestenable(false);
        gpu_set_zwriteenable(false);
        gpu_set_cullmode(cull_noculling);
        gpu_set_blendenable(false);
        matrix_set(matrix_world, matrix_build(ex, ey, ez, 0, 0, 0, 1, 1, 1));
        shader_set(shd_demo_sky);
        var s = shd_demo_sky, k = 1 / sqrt(sun[0] * sun[0] + sun[1] * sun[1] + sun[2] * sun[2]);
        shader_set_uniform_f(shader_get_uniform(s, "u_sun"), sun[0] * k, sun[1] * k, sun[2] * k);
        shader_set_uniform_f(shader_get_uniform(s, "u_sun_colour"), sun_colour[0], sun_colour[1], sun_colour[2]);
        shader_set_uniform_f(shader_get_uniform(s, "u_horizon"), horizon[0], horizon[1], horizon[2]);
        shader_set_uniform_f(shader_get_uniform(s, "u_zenith"), zenith[0], zenith[1], zenith[2]);
        shader_set_uniform_f(shader_get_uniform(s, "u_sky"), time, clouds, dark, flash);
        vertex_submit(dome, pr_trianglelist, -1);
        shader_reset();
        matrix_set(matrix_world, matrix_build_identity());
        gpu_pop_state();
    };
    static to_water = function(w) {
        w.sun = sun; w.sun_colour = sun_colour; w.sky_horizon = horizon; w.sky_zenith = zenith;
    };
    static clean = function() { vertex_delete_buffer(dome); vertex_format_delete(format); };
}

/// The sea, from a mirror to a storm, with one number. A buoy shows how high the waves are.
function PageSea() : DemoPage() constructor {
    film_seconds = 11;
    shot_frames = 90;
    film = global.demo.film != "";
    water = water_create({ cells: 128, seed: 9 });
    water_preset(water, "ocean");
    water.models_fade = true;
    water_ripples(water, 40, 256);
    water_ripples_follow(water, 0, 0);
    stage = new DemoStage(water);
    stage.shadow_size = 14; stage.shadow_far = 40;
    buoy = demo_model(demo_buoy);
    thing = water_floater_create(water, 3.4, 3.4, { height: 0.1, stiffness: 3, damping: 0.45, lean: 0.9 });
    dice = new DemoDice(3);
    cam = new DemoOrbit(0, 0, 2, 20, 9, 17);
    storm = film ? 0 : 0.5; was = 0; rest = 0;
    demo_slider(40, 660, 300, "From a mirror to a storm", 0, 1, 0.5, method(self, function(v) { storm = v; }));
    static weather = function() {
        var k = storm, S = stage.sky, far = k * k * (3 - 2 * k);
        water_preset_mix(water, "tropical", "storm", k);
        water_set_waves(water, 0.05 + 5.6 * power(k, 1.35), lerp(16, 62, k), 200, 0.85);
        water.colour_deep = merge_colour(#0a3a50, #08222c, k);
        water.colour_shallow = merge_colour(#48b0b0, #3c8c8c, k);
        water.foam_from = lerp(0.5, 0.8, k);
        water.haze = lerp(0.0006, 0.0030, k);
        water.detail = lerp(0.10, 1.1, sqrt(k));
        S.sun = [-0.95, 0.12, lerp(0.16, 0.13, k)];
        S.sun_colour = [1.5, lerp(0.92, 0.76, far), lerp(0.56, 0.40, far)];
        S.horizon = [lerp(0.95, 0.46, far), lerp(0.66, 0.38, far), lerp(0.54, 0.37, far)];
        S.zenith = [lerp(0.20, 0.08, far), lerp(0.36, 0.13, far), lerp(0.66, 0.24, far)];
        S.clouds = lerp(0.42, 0.95, far);
        S.dark = lerp(0, 0.5, far);
    };
    static step = function(dt) {
        var k, h, v;
        if (film) storm = clamp((stage.t - 1.2) / 7.5, 0, 1);
        weather();
        water_update(water, dt);
        water_floater_update(thing, dt);
        // the buoy makes rings, and spray in the storm
        h = water_get_height(water, 2.2, 0);
        v = dt > 0 ? (h - was) / dt : 0;
        was = h; rest -= dt;
        water_splash(water, 0, 0, 1.6, clamp(-thing.vz * dt * 0.35, -0.2, 0.2), 0.004);
        if (storm > 0.45 && v > 2.4 && rest < 0) {
            rest = 1.3;
            stage.burst(1.6, 0, h, 3.5 + v * 0.8, { vx: -3, out: 2.4, wide: 1.2, size: 0.55, life: 1.5, thick: 0.45 });
            water_splash(water, 1.5, 0, 2, 0.3, 0.8);
        }
        cam.step(dt);
        stage.eye = [cam.ex, cam.ey, cam.ez];
        stage.at = [0, 0, 2.0 + thing.z * 0.5];
        if (film) {
            k = demo_keys([[0, 14, 15, 1.5, 48], [4, 6, 15, 1.9, 48], [11, -14, 17, 3.0, 50], [13, -18, 17, 3.0, 50]], stage.t);
            stage.eye = [dcos(k[0]) * k[1], -dsin(k[0]) * k[1], k[2] + thing.z * 0.55];
            stage.fov = k[3];
        }
        stage.eye[2] = max(stage.eye[2], water_get_height(water, stage.eye[0], stage.eye[1]) + 1.0);
        stage.step(dt);
    };
    static models = function(pass) { stage.put(buoy, thing.matrix); };
    static lights = function() {
        var p = matrix_transform_vertex(thing.matrix, 0, 0, 4.62), on = frac(stage.t * 0.55) < 0.45 ? 1 : 0.15;
        stage.halo(p[0], p[1], p[2], 1.5, #ff6030, on);
    };
    static draw = function() { stage.mirrored = method(self, lights); stage.draw(method(self, models), method(self, lights)); };
    static clean = function() { vertex_delete_buffer(buoy); stage.clean(); water_destroy(water); };
}

/// A buoy, 4.7 high.
function demo_buoy(b) {
    var i, a, c, s;
    demo_patch(b, 32, 14, function(u, v) { var q = [[0, -0.9], [1.3, -0.7], [1.72, -0.15], [1.72, 0.35], [1.5, 0.55], [0, 0.62]], k = min(floor(v * 5), 4), f = v * 5 - k; return [dcos(u * 360) * lerp(q[k][0], q[k + 1][0], f), dsin(u * 360) * lerp(q[k][0], q[k + 1][0], f), lerp(q[k][1], q[k + 1][1], f)]; }, function(u, v) { return v > 0.42 && v < 0.62 ? #f0e8dc : #d83820; }, 9);
    demo_patch(b, 28, 6, function(u, v) { var r = 1.74 + 0.10 * dcos(v * 360); return [dcos(u * 360) * r, dsin(u * 360) * r, 0.1 + 0.10 * dsin(v * 360)]; }, #26282c);
    for (i = 0; i < 4; i++) {
        a = i * 90 + 45; c = dcos(a); s = dsin(a);
        demo_pole(b, c * 1.15, s * 1.15, 0.5, c * 0.36, s * 0.36, 3.7, 0.075, 0.06, #d83820, 9, 0, 8);
        demo_pole(b, c * 0.90, s * 0.90, 1.5, dcos(a + 90) * 0.90, dsin(a + 90) * 0.90, 1.5, 0.045, 0.045, #d83820, 9, 0, 6);
        demo_pole(b, c * 0.62, s * 0.62, 2.65, dcos(a + 90) * 0.62, dsin(a + 90) * 0.62, 2.65, 0.045, 0.045, #d83820, 9, 0, 6);
        demo_pole(b, c * 1.0, s * 1.0, 1.1, dcos(a + 90) * 0.63, dsin(a + 90) * 0.63, 2.6, 0.03, 0.03, #d83820, 9, 0, 5);
    }
    // its bell, its lamp
    demo_patch(b, 20, 6, function(u, v) { var r = 0.13 + 0.25 * v * v + 0.06 * v; return [dcos(u * 360) * r, dsin(u * 360) * r, 2.45 - v * 0.55]; }, #c8963c, 9);
    demo_patch(b, 24, 2, function(u, v) { var r = [0, 0.55, 0.50][round(v * 2)]; return [dcos(u * 360) * r, dsin(u * 360) * r, [3.80, 3.78, 3.68][round(v * 2)]]; }, #f0e8dc, 9);
    demo_pole(b, 0, 0, 3.75, 0, 0, 4.3, 0.20, 0.16, #26282c, 0, 0, 12);
    demo_ball(b, 0, 0, 4.58, 0.21, 0.30, #ff7038, 3, 0, 14, 2.2);
}
