// The demo's pages, and what they share: a camera, a sky and a builder of models.

#macro DEMO_LINE "Oceans, lakes, rivers and 2D water. Everything floats on the waves that you see."

function demo_pages() {
    return [
        { name: "voyage", title: "Voyage: out of the storm", make: function() { return new PageVoyage(); } },
        { name: "sea", title: "Sea states: from a mirror to a storm", make: function() { return new PageSea(); } },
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

/// The sea, from calm to storm.
function PageSea() : DemoPage() constructor {
    sky = new DemoSky();
    water = water_create();
    water_preset(water, "ocean");
    sky.to_water(water);
    turn = 200; tilt = 9; storm = 0.5;
    t = 0;
    demo_slider(40, 660, 300, "From a tropical sea to a storm", 0, 1, 0.5, method(self, function(v) { storm = v; }));
    static step = function(dt) {
        t += dt;
        water_preset_mix(water, "tropical", "storm", storm);
        water_update(water, dt);
        if (global.demo.film != "") storm = clamp(t / 8, 0, 1);
    };
    static draw = function() {
        draw_clear(c_black);
        var ex = 0, ey = 0, ez = 3 + water.wave_height * 0.9, c = dcos(turn), s = -dsin(turn);
        demo_camera(ex, ey, ez, ex + c * 10, ey + s * 10, ez - dtan(tilt) * 10, 55);
        water_prepare(water, function(pass) { if (pass == "reflection") sky.draw(water.pass_eye[0], water.pass_eye[1], water.pass_eye[2]); });
        sky.draw(ex, ey, ez);
        water_draw(water);
    };
    static clean = function() { water_destroy(water); sky.clean(); };
}
