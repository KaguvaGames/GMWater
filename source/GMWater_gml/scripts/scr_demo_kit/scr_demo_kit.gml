// The demo's frame: a menu, one page at a time, its buttons, and what the unattended runs need. The pages are in the other scr_demo scripts.
//   GMWATER_AUTOTEST=1   the self-test, then a picture of every page. Also the argument -autotest, or ?autotest=1 in a browser
//   GMWATER_SHOW=<page>  a film of that page: 30 pictures for each second in the folder "gmwater_show" (GMWATER_QUICK=1: only a few)
//                        GMWATER_FPS=60 takes twice as many, GMWATER_FINE=1 draws them twice as large and makes them smaller (smooth edges), GMWATER_TAKE=<name> is another camera.
//                        The fine ones are plain bytes, 1920 x 1080 RGBA: ffmpeg -f image2 -c:v rawvideo -pixel_format rgba -video_size 1920x1080 -i %04d.raw
//   GMWATER_PAGE=<page>  opens that page, not the menu

#macro DEMO_W 1280
#macro DEMO_H 720

/// What a switch says, "" when it is off.
function demo_switch(name) {
    var i, t, f, v;
    if (os_browser == browser_not_a_browser) {
        v = environment_get_variable("GMWATER_" + string_upper(name));
        if (v != "") return v;
    }
    for (i = 0; i <= parameter_count(); i++) {
        t = parameter_string(i);
        if (t == "-" + name) return "1";
        if (string_pos(name + "=", t) > 0) return string_delete(t, 1, string_pos(name + "=", t) + string_length(name));
    }
    if (os_browser == browser_not_a_browser && file_exists("demo_switches.txt")) {
        f = file_text_open_read("demo_switches.txt");
        t = file_text_read_string(f);
        file_text_close(f);
        if (string_pos(name, t) > 0) return "1";
    }
    return "";
}

function demo_begin() {
    var D = {
        page: undefined, name: "", pages: demo_pages(), buttons: [], sliders: [], mx: 0, my: 0, pressed: false, held: false, released: false, grabbed: -1, over_ui: false,
        testing: demo_switch("autotest") != "", film: demo_switch("show"), take: demo_switch("take"), fine: demo_switch("fine") != "", every: demo_switch("fps") == "60" ? 1 : 2, small: -1, bytes: -1, quick: demo_switch("quick") != "", frames: 0, seconds: 0, ms: 16.7, dt: 0, quiet: false, shots: -1, shot_wait: 0, flat_view: undefined, flat_projection: undefined
    };
    global.demo = D;
    if ((D.testing || D.film != "") && os_browser == browser_not_a_browser) exception_unhandled_handler(function(e) {
        // write it down and stop, instead of a window that waits for somebody
        test_log("RESULT=FAIL " + e.longMessage);
        return 1;
    });
    if (os_browser == browser_not_a_browser && os_type != os_android && os_type != os_ios) window_set_size(DEMO_W, DEMO_H);
    display_set_gui_size(DEMO_W, DEMO_H);
    draw_set_font(fnt_demo);
    gpu_set_tex_filter(true);
    if (D.film != "") {
        surface_resize(application_surface, D.fine ? 3840 : 1920, D.fine ? 2160 : 1080);
        demo_open(D.film);
    }
    else if (D.testing) test_begin();
    else demo_open(demo_switch("page"));
}

/// Opens a page by its name, "" is the menu.
function demo_open(name) {
    var D = global.demo, i;
    if (is_struct(D.page)) D.page.clean();
    D.page = undefined;
    D.name = "";
    D.buttons = [];
    D.sliders = [];
    D.frames = 0;
    D.seconds = 0;
    D.grabbed = -1;
    D.quiet = false;
    for (i = 0; i < array_length(D.pages); i++) {
        if (D.pages[i].name != name) continue;
        D.name = name;
        if (D.film == "") demo_button(20, 16, 170, "Back to menu", function() { demo_open(""); });
        D.page = D.pages[i].make();
        return;
    }
    for (i = 0; i < array_length(D.pages); i++) {
        demo_button(640 + ((i mod 2) * 2 - 1) * 245 - 230, 190 + (i div 2) * 66, 460, D.pages[i].title, method({ page: D.pages[i].name }, function() { demo_open(page); }));
    }
}

/// A button of the page: act() when pressed; on() says whether it is lit.
function demo_button(bx, by, bw, label, act, on = undefined) {
    var b = { bx: bx, by: by, bw: bw, bh: 44, label: label, act: act, on: on };
    array_push(global.demo.buttons, b);
    return b;
}

/// A slider of the page: change(value) while it is moved.
function demo_slider(bx, by, bw, label, low, high, value, change) {
    var s = { bx: bx, by: by, bw: bw, bh: 44, label: label, low: low, high: high, value: value, change: change };
    array_push(global.demo.sliders, s);
    return s;
}

/// Presses a button by its label, the way a click does: for the self-test.
function demo_press(label) {
    var bs = global.demo.buttons, i;
    for (i = 0; i < array_length(bs); i++) if (bs[i].label == label) { bs[i].act(); return true; }
    return false;
}

function demo_step() {
    var D = global.demo, i, b, hit = false;
    D.dt = (D.film != "" || D.testing) ? 1 / 60 : min(delta_time / 1000000, 0.1);
    D.ms = lerp(D.ms, delta_time / 1000, 0.05);
    if (D.testing && !test_step()) return;
    D.mx = device_mouse_x_to_gui(0);
    D.my = device_mouse_y_to_gui(0);
    D.pressed = mouse_check_button_pressed(mb_left);
    D.held = mouse_check_button(mb_left);
    D.released = mouse_check_button_released(mb_left);
    if (D.testing || D.film != "") { D.pressed = false; D.held = false; D.released = false; D.mx = -100; D.my = -100; }
    if (!D.held) D.grabbed = -1;
    for (i = 0; i < array_length(D.buttons); i++) {
        b = D.buttons[i];
        if (!point_in_rectangle(D.mx, D.my, b.bx, b.by, b.bx + b.bw, b.by + b.bh)) continue;
        hit = true;
        if (D.pressed) {
            D.pressed = false;
            D.grabbed = 1000;
            b.act();
            break;
        }
    }
    for (i = 0; i < array_length(D.sliders); i++) {
        b = D.sliders[i];
        if (point_in_rectangle(D.mx, D.my, b.bx - 10, b.by, b.bx + b.bw + 10, b.by + b.bh)) {
            hit = true;
            if (D.pressed) { D.grabbed = i; D.pressed = false; }
        }
        if (D.grabbed == i) {
            b.value = lerp(b.low, b.high, clamp((D.mx - b.bx) / b.bw, 0, 1));
            b.change(b.value);
        }
    }
    D.over_ui = hit || D.grabbed >= 0;
    if (keyboard_check_pressed(vk_escape) && D.name != "" && D.film == "") demo_open("");
    if (keyboard_check_pressed(ord("H"))) D.quiet = !D.quiet;
    if (is_struct(D.page)) D.page.step(D.dt);
    D.seconds += D.dt;
}

function demo_draw() {
    var D = global.demo;
    D.flat_view = matrix_get(matrix_view);
    D.flat_projection = matrix_get(matrix_projection);
    var every = D.quick ? 90 : D.every;
    if (D.film != "" && (D.frames + 1) mod every != 0) { D.frames++; return; }     // no picture of this moment is kept
    if (is_struct(D.page)) D.page.draw();
    else draw_clear(#10202c);
    D.frames++;
    if (D.film != "") {
        if (D.page.film_captions) {
            demo_flat();
            D.page.gui();
        }
        var s = application_surface;
        if (D.fine) {
            if (!surface_exists(D.small)) D.small = surface_create(1920, 1080);
            surface_set_target(D.small);
            gpu_push_state();
            gpu_set_ztestenable(false); gpu_set_blendenable(false); gpu_set_cullmode(cull_noculling); gpu_set_tex_filter(true);
            draw_surface_stretched(application_surface, 0, 0, 1920, 1080);
            gpu_pop_state();
            surface_reset_target();
            s = D.small;
        }
        var file = "gmwater_show/" + string_replace_all(string_format(D.frames div every - 1, 4, 0), " ", "0");
        if (D.fine) {
            // the plain bytes: far faster than a PNG
            if (D.bytes < 0) D.bytes = buffer_create(1920 * 1080 * 4, buffer_fixed, 1);
            buffer_get_surface(D.bytes, s, 0);
            buffer_save(D.bytes, file + ".raw");
        }
        else surface_save(s, file + ".png");
        if (D.frames >= D.page.film_seconds * 60) game_end();
        return;
    }
    if (D.testing) test_draw();
}

/// Back to flat drawing, x 0 to DEMO_W and y 0 to DEMO_H, on the picture.
function demo_flat() {
    matrix_set(matrix_world, matrix_build_identity());
    matrix_set(matrix_view, global.demo.flat_view);
    matrix_set(matrix_projection, global.demo.flat_projection);
}

function demo_text(tx, ty, text, size = 20, colour = c_white, h = fa_left) {
    var k = size / 32;
    draw_set_halign(h);
    draw_set_valign(fa_top);
    draw_set_colour(c_black);
    draw_set_alpha(0.6);
    draw_text_transformed(tx + 1, ty + 1.5, text, k, k, 0);
    draw_set_alpha(1);
    draw_set_colour(colour);
    draw_text_transformed(tx, ty, text, k, k, 0);
    draw_set_halign(fa_left);
}

function demo_panel(x1, y1, x2, y2, colour = #0c1822, alpha = 0.62) {
    draw_set_alpha(alpha);
    draw_set_colour(colour);
    draw_roundrect_ext(x1, y1, x2, y2, 12, 12, false);
    draw_set_alpha(1);
    draw_set_colour(c_white);
}

function demo_gui() {
    var D = global.demo, i, b, lit;
    if (D.film != "" || (D.testing && D.shots < 0)) return;
    draw_set_font(fnt_demo);
    if (D.name == "") {
        demo_text(640, 60, "GMWater", 56, c_white, fa_center);
        demo_text(640, 134, DEMO_LINE, 21, #9cc4d8, fa_center);
        demo_text(640, 684, "H hides the buttons, Escape goes back", 16, #7894a4, fa_center);
    }
    else if (!D.quiet) D.page.gui();
    if (D.quiet && D.name != "") return;
    for (i = 0; i < array_length(D.buttons); i++) {
        b = D.buttons[i];
        lit = is_callable(b.on) && b.on();
        demo_panel(b.bx, b.by, b.bx + b.bw, b.by + b.bh, lit ? #1c7c94 : #0c1822, point_in_rectangle(D.mx, D.my, b.bx, b.by, b.bx + b.bw, b.by + b.bh) ? 0.9 : 0.66);
        demo_text(b.bx + b.bw / 2, b.by + 9, b.label, 19, c_white, fa_center);
    }
    for (i = 0; i < array_length(D.sliders); i++) {
        b = D.sliders[i];
        demo_panel(b.bx - 12, b.by, b.bx + b.bw + 12, b.by + b.bh);
        demo_text(b.bx, b.by + 2, b.label, 16, #d4e8f0);
        lit = b.bx + b.bw * (b.value - b.low) / (b.high - b.low);
        draw_set_colour(#48606c);
        draw_roundrect_ext(b.bx, b.by + 30, b.bx + b.bw, b.by + 34, 4, 4, false);
        draw_set_colour(#50d0f0);
        draw_circle(lit, b.by + 32, 8, false);
        draw_set_colour(c_white);
    }
    if (D.name != "" && !D.testing) demo_text(DEMO_W - 20, 12, string(round(1000 / max(1, D.ms))) + " fps", 17, #c0d8e4, fa_right);
}

/// What every page has. A page: function MyPage() : DemoPage() constructor { step, draw, gui, clean }
function DemoPage() constructor {
    film_seconds = 10;
    film_captions = false;
    shot_frames = 60;              // when the self-test takes its picture
    static step = function(dt) { };
    static draw = function() { draw_clear(#10202c); };
    static gui = function() { };
    static clean = function() { };
}
