// The frame of the self-test. The checks are in scr_tests: test_list() names them. The log (gmwater_log.txt) ends with RESULT=PASS or RESULT=FAIL;
// in a browser it goes to the test server. "SUM" lines are checksums that must be the same on every platform.

function test_web() {
    return os_browser != browser_not_a_browser;
}

function test_log(line) {
    if (variable_global_exists("tests")) array_push(global.tests.lines, line);
    show_debug_message("[gmwater] " + line);
    if (test_web()) return;
    var f = file_text_open_append("gmwater_log.txt");  // at once: a crash must not take the log with it
    file_text_write_string(f, line);
    file_text_writeln(f);
    file_text_close(f);
}

function test_ok(good, what) {
    if (good) {
        global.tests.pass++;
        return true;
    }
    global.tests.fail++;
    if (global.tests.fail <= 60) test_log("FAIL " + global.tests.title + ": " + what);
    return false;
}

function test_near(a, b, most, what) {
    return test_ok(is_numeric(a) && abs(a - b) <= most, what + ": " + string_format(a, 1, 6) + ", expected " + string_format(b, 1, 6) + " within " + string(most));
}

function test_sum(name, text) {
    var h1 = 5381, h2 = 7, i, c, n = string_length(text);
    for (i = 1; i <= n; i++) {
        c = ord(string_char_at(text, i));
        h1 = (h1 * 33 + c) mod 4294967296;
        h2 = (h2 * 131 + c + 1) mod 2147483647;
    }
    test_log("SUM " + name + " " + string_format(h1, 1, 0) + "-" + string_format(h2, 1, 0) + " (" + string(n) + " chars)");
}

function test_begin() {
    global.tests = { lines: [], pass: 0, fail: 0, jobs: test_list(), done: false, quit_in: 40, title: "", page_t: 0, t0: get_timer() };
    if (!test_web() && file_exists("gmwater_log.txt")) file_delete("gmwater_log.txt");
    test_log("GMWater, GameMaker " + GM_runtime_version + (test_web() ? ", browser" : ", os " + string(os_type)) + (code_is_compiled() ? ", compiled" : ""));
}

/// One test each step, then the pages. Returns true while pages are shown.
function test_step() {
    var T = global.tests, D = global.demo, job, p0, f0, t0;
    if (T.done) {
        T.quit_in--;
        if (T.quit_in == 0 && !test_web()) game_end();
        return false;
    }
    if (D.shots >= 0) return true;
    if (array_length(T.jobs) == 0) {
        D.shots = 0;
        demo_open(array_length(D.pages) > 0 ? D.pages[0].name : "");
        return true;
    }
    job = T.jobs[0];
    array_delete(T.jobs, 0, 1);
    T.title = job[0];
    p0 = T.pass; f0 = T.fail; t0 = get_timer();
    job[1]();
    test_log(T.title + ": " + string(T.pass - p0) + " passed, " + string(T.fail - f0) + " failed, " + string(round((get_timer() - t0) / 1000)) + " ms");
    return false;
}

/// After a page is drawn: its picture, then the next page, then the menu.
function test_draw() {
    var T = global.tests, D = global.demo, name;
    if (T.done || D.shots < 0) return;
    if (D.frames <= 1) T.page_t = get_timer();
    // without a graphics card a page is very slow: after 20 seconds its picture is taken early
    if (D.name != "" && D.frames < D.page.shot_frames && (D.frames < 10 || get_timer() - T.page_t < 20000000)) return;
    name = D.name == "" ? "menu" : D.name;
    // with the buttons and texts over it
    var whole = surface_create(1280, 720);
    surface_set_target(whole);
    draw_clear(c_black);
    gpu_push_state();
    gpu_set_ztestenable(false); gpu_set_cullmode(cull_noculling); gpu_set_blendenable(false);
    draw_surface_stretched(application_surface, 0, 0, 1280, 720);
    gpu_set_blendenable(true);
    demo_gui();
    gpu_pop_state();
    surface_reset_target();
    test_picture(whole, name);
    surface_free(whole);
    test_ok(true, "page " + name);
    D.shots++;
    if (D.name == "") { test_finish(); return; }
    demo_open(D.shots < array_length(D.pages) ? D.pages[D.shots].name : "");
}

/// Saves a surface as gmwater_<name>.png; from a browser it goes to the test server as text, half the size.
function test_picture(surf, name) {
    if (!test_web()) {
        surface_save(surf, "gmwater_" + name + ".png");
        return;
    }
    var w = surface_get_width(surf) div 2, h = surface_get_height(surf) div 2, s = surface_create(w, h), b = buffer_create(w * h * 4, buffer_fixed, 1);
    surface_set_target(s);
    draw_clear(c_black);
    draw_surface_stretched(surf, 0, 0, w, h);
    surface_reset_target();
    buffer_get_surface(b, s, 0);
    http_request("/save?name=gmwater_" + name + "_" + string(w) + "x" + string(h) + ".b64", "POST", ds_map_create(), buffer_base64_encode(b, 0, w * h * 4));
    buffer_delete(b);
    surface_free(s);
}

function test_finish() {
    var T = global.tests, text = "", i;
    test_log("RESULT=" + (T.fail == 0 ? "PASS" : "FAIL") + " passed " + string(T.pass) + " failed " + string(T.fail) + " in " + string(round((get_timer() - T.t0) / 1000000)) + " s");
    if (test_web()) {
        for (i = 0; i < array_length(T.lines); i++) text += T.lines[i] + "\n";
        http_request("/save?name=gmwater_log.txt", "POST", ds_map_create(), text);
    }
    T.done = true;
}
