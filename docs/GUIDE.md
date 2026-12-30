# GMWater: the guide

Everything is GML and shaders. There is nothing to install and nothing to build. [API.md](API.md) lists every function.

## Contents

1. [The first water](#1-the-first-water)
2. [Waves](#2-waves)
3. [Things that float](#3-things-that-float)
4. [Mirror, and what lies in the water](#4-mirror-and-what-lies-in-the-water)
5. [Shores](#5-shores)
6. [Splashes and wakes](#6-splashes-and-wakes)
7. [Under water](#7-under-water)
8. [Rivers](#8-rivers)
9. [Water from the side (2D)](#9-water-from-the-side-2d)
10. [The look](#10-the-look)
11. [Speed](#11-speed)
12. [When something is wrong](#12-when-something-is-wrong)

## 1. The first water

```gml
// Create
water = water_create();
water_preset(water, "ocean");       // "pool", "lake", "tropical", "ocean" or "storm"

// Step
water_update(water, delta_time / 1000000);

// Draw: your 3D camera is set (a view and a projection), z is up
draw_my_models();
water_draw(water);

// Clean Up
water_destroy(water);
```

The water reaches as far as the camera sees. For a lake or a pool with edges, give it an area: `water_create({ area: [x1, y1, x2, y2], level: 4 })`.

**Units.** Numbers are metres and seconds. When 100 of your units are one metre, everything grows with them: `water_create({ longest: 12000, shortest: 220, cell: 40, gravity: 981 })`, and heights and lengths of waves also times 100.

**A camera**, if you have none yet:

```gml
// Draw. On Windows y must be turned the other way than on all other platforms
var up = (os_type == os_windows && os_browser == browser_not_a_browser) ? 1 : -1;
matrix_set(matrix_view, matrix_build_lookat(0, 0, 4, 10, 0, 3, 0, 0, 1));
matrix_set(matrix_projection, matrix_build_projection_perspective_fov(up * 55, up * 16 / 9, 0.1, 5000));
gpu_set_ztestenable(true);
gpu_set_zwriteenable(true);
```

## 2. Waves

```gml
water_set_waves(water, height, length, direction, choppiness);
```

- **height:** from trough to crest of the larger waves. 0 is a mirror.
- **length:** from crest to crest of the main waves.
- **direction:** where they run to, 0 is +x, 90 is -y, as everywhere in GameMaker.
- **choppiness:** 0 round, 1 sharp.

A storm that comes up in a minute: call `water_preset_mix(water, "lake", "storm", amount)` every step, while `amount` grows from 0 to 1. Nothing jumps.

`water_get_height(water, x, y)` is the height that is drawn at this place. The self-test draws small plates just over and just under the computed height and looks which of them can be seen.

`water_get_surface(water, x, y)` also tells the slope, how the water moves there, and whether it foams.

**Multiplayer and replays.** The sea depends only on its settings and its time. Give all players the same `seed`, and call `water_set_time(water, server_seconds)`.

## 3. Things that float

```gml
// Create
boat = water_floater_create(water, 6, 2);      // length and width at the waterline

// Step
boat.x += 4 * dt;                              // you move it
boat.direction = 30;
water_floater_update(boat, dt);                // the waves lift and tilt it

// Draw
matrix_set(matrix_world, boat.matrix);         // the model's front looks to +x
vertex_submit(model, pr_trianglelist, texture);
matrix_set(matrix_world, matrix_build_identity());
```

A large ship rides over small waves by itself. `{ height: 0.4 }` lets it float higher, `{ damping: 0.2 }` lets it bob for longer, `{ drift: 1 }` lets the waves carry it along.

This is not physics: things don't push each other. With a physics engine, use `water_get_height` for the lift at a few points of the body.

## 4. Mirror, and what lies in the water

`water_draw` alone mirrors the colours of the sky. To see your models in the water, draw them two more times:

```gml
scene = function(pass) {
    // "reflection": what stands over the water, "underwater": what lies in it, "": the scene itself
    if (pass != "underwater") draw_my_sky();
    draw_my_models();
};

// Draw, with the camera set
water_prepare(water, scene);
scene("");
water_draw(water);
```

- Leave out what isn't needed. A far island without its bushes is enough for the mirror.
- What is on the wrong side of the water is cut off for every shader. You don't have to do anything for it.
- `water.pass_eye` is where the camera is in each pass, when your shader needs it.
- `water.reflections = false` or `water.underwater = false` saves one of the two.
- `water.reflection_scale` (0.5) is the size of the mirror's picture.

**A shader for your models.** `water_model_shader(water, pass)` sets one with sun, sky light, light patterns under water and the water's colour with depth. Then set `water.models_fade = true`. It wants a texture: `vertex_submit(model, pr_trianglelist, texture)`.

## 5. Shores

Tell the water how high the ground is:

```gml
water_set_ground(water, 0, 0, 500, 500, function(x, y) { return my_terrain_height(x, y); });
```

Then it has foam at the shore, is clear where it is shallow, and has light patterns on the ground. `size` (128) is how fine the map is. Call it again when the ground changes; it takes a moment.

`water_get_depth(water, x, y)` answers how deep it is: 0 or less is land.

## 6. Splashes and wakes

```gml
water_ripples(water, 60);                                     // a square 60 wide around the camera
water_ripples_follow(water, boat.x, boat.y);                  // or around the boat
water_splash(water, x, y, 1, 0.8, 1);                         // radius, strength, foam
water_wake(water, boat.x, boat.y, boat.direction, 6, 2, speed, dt);   // every step
```

They run on the graphics card. They are only seen: `water_get_height` doesn't know them. No float textures are needed.

`water_raycast` tells where the mouse or a stone meets the water.

## 7. Under water

`water_is_under(water)` is true while the camera is in the water. Then:

- draw no sky; clear the screen with `water_fog_colour(water)`,
- draw your models with `water_model_shader(water)`, or with fog of that colour in your own shader,
- call `water_draw` as always: from below it shows the bright window to the sky and the mirror around it.

## 8. Rivers

```gml
river = water_river_create([[0, 0, 10, 4], [20, 0, 9, 4], [30, 5, 4, 3], [60, 10, 3.8, 8]]);   // x, y, height, width
water_river_draw(river, water);        // after your models; colours, sun and time are those of water
```

It runs faster and turns white where it falls. The bed is yours to make. For a leaf or a raft:

```gml
var r = water_river_get(river, x, y);  // undefined beside the river
if (r != undefined) { x += r.vx * dt; y += r.vy * dt; z = r.height; }
```

A river doesn't mirror your models and has no real waves.

## 9. Water from the side (2D)

```gml
// Create
pool = water_2d_create(0, 400, room_width, room_height);

// Step
water_2d_update(pool, delta_time / 1000000);
if (it_falls_in) water_2d_splash(pool, x, sprite_width, vspeed * 60);
var deep = water_2d_inside(pool, x, bbox_bottom);      // 0: not in the water
image_angle = water_2d_get_slope(pool, x);

// Draw, after everything that is in the water or behind it
water_2d_draw(pool);
```

What is in the water sways, and what is over it is mirrored. `water_2d_draw(pool, -1)` leaves both out and is faster. Colours and more: `colour_shallow`, `colour_deep`, `clearness`, `light`, `mirror`, `sway`, `line`, `drops_amount`.

## 10. The look

Set these on the water whenever you like. A preset sets the first group again.

| | | |
|---|---|---|
| `clearness` | 7 | how far you see into it |
| `colour_shallow` | | white sand under that much water |
| `colour_deep` | | where it is deep |
| `detail` | 0.9 | small waves that are only painted |
| `foam` | 0.8 | how much |
| `glow` | 0.8 | light that shines through crests |
| `foam_from` | 0.5 | how sharp a crest must be to foam: 1 all, 0 none |
| `shore_foam`, `shore_width` | 1, 1.2 | foam where it is less deep than this |
| `caustics`, `caustics_size` | 1, 9 | light patterns on the ground |
| `refraction` | 1 | how much it bends what lies in it |
| `roughness` | 0.12 | small: a sharp sun in the water, large: a wide shine |
| `sun`, `sun_colour`, `sun_power` | | the direction to the sun, its colour as `[r, g, b]` |
| `sky_horizon`, `sky_zenith` | | your sky's colours, `[r, g, b]` |
| `haze` | 0.0006 | how fast the distance fades into the horizon |

The water looks right when `sun`, `sun_colour`, `sky_horizon` and `sky_zenith` are those of your sky.

## 11. Speed

- For phones and small graphics chips: `water_create({ cells: 64, levels: 7 })`.
- `water_prepare` draws your scene two more times. That is often more than the water itself costs. Draw less in it, or switch it off.
- `water_get_height` costs a few hundredths of a millisecond. A hundred boats are too many for one step on slow machines: update those far away less often.
- One water for the whole sea. Each `water_draw` costs the same, whatever its area.

## 12. When something is wrong

| | |
|---|---|
| Nothing is seen | Is the camera set in the same event, before `water_draw`? Is z up? |
| It is drawn over everything | Turn on `gpu_set_ztestenable(true)` and `gpu_set_zwriteenable(true)` before your models. |
| The picture is upside down in a surface | On Windows a 3D projection needs its y turned the other way than elsewhere: see chapter 1. |
| Things in the water are too dark | They are drawn with `water_model_shader`, but `water.models_fade` is false: the water's colour counts twice. |
| My shore has no foam | `water_set_ground` is missing, or `shore_width` is too small for your units. |
| The mirror doesn't fit | Your shader ignores the view and projection that are set. Use `gm_Matrices`. |
| Boats sink in waves | Give `water_floater_create` the size at the waterline, and set `height`. |
