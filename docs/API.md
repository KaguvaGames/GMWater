# GMWater API

Written by `tools/make_api_docs.py` from the comments in the scripts; edit those, not this file. [The guide](GUIDE.md) shows how they work together.

Parameters in [brackets] can be left out. Wrong input never stops the game: the function does nothing, or returns 0, false or undefined.

## The water

### water_create

`water_create([settings])`

A new water surface. settings is a struct, each entry is optional: level (0), longest and shortest (120 and 2.2: the lengths of its longest and shortest wave), cell (0.4: the smallest triangles), cells (96; 64 for phones), levels (8), seed (1), area ([x1, y1, x2, y2], or undefined: as far as you see), gravity (9.81: with other units, for example 100 for each metre, use 981). The waves start as a light breeze: water_set_waves changes them.

Returns `struct` the water: give it to the other functions, and set its variables (colours and so on, see the guide) as you like

### water_destroy

`water_destroy(water)`

Frees its textures, buffers and splashes. Call it in Clean Up.

### water_set_waves

`water_set_waves(water, height, length, [direction], [choppiness])`

The sea state. height: from trough to crest of the larger waves (the mean of the highest third), 0 is a mirror. length: of the main waves, from crest to crest. direction: where they run to, in degrees as everywhere in GameMaker: 0 is +x, 90 is -y. choppiness: 0 round to 1 sharp crests. Call it every step with values that change slowly and a storm comes up without a jump. Only a new direction makes the waves jump.

### water_preset

`water_preset(water, name)`

Waves and colours in one go: "pool", "lake", "tropical", "ocean" or "storm".

Returns `bool` false when there is no such preset

### water_preset_mix

`water_preset_mix(water, from, to, amount)`

Between two presets, amount 0 to 1. Raise it slowly and a storm calms down.

Returns `bool` false when a name is wrong

### water_update

`water_update(water, seconds)`

Moves the waves, splashes and foam on. Call it once each step, for example with delta_time / 1000000.

### water_set_time

`water_set_time(water, seconds)`

Puts the waves where they are at this time. Two games with the same settings and time have the same sea: for multiplayer and replays.

## Asking

### water_get_height

`water_get_height(water, x, y)`

How high the water is at this place now, the same that is drawn there. Splashes are left out, and outside the water's area it is still the height of its waves.

Returns `real`

### water_get_surface

`water_get_surface(water, x, y, [result])`

All about the water at this place: height, nx, ny, nz (which way it faces), vx, vy, vz (how the water moves there) and foam (0 to 1, from sharp crests). Give a struct from an earlier call as result to fill it again instead of making a new one.

Returns `struct`

### water_get_depth

`water_get_depth(water, x, y)`

How deep the still water is there: needs water_set_ground. 0 or less is land.

Returns `real` undefined outside the ground's map, or without one

### water_raycast

`water_raycast(water, x, y, z, dx, dy, dz, [distance])`

Where a ray from (x, y, z) along (dx, dy, dz) meets the water: for the mouse, or a stone that is thrown.

Returns `struct` x, y, z and distance, or undefined

## Floating

### water_floater_create

`water_floater_create(water, length, width, [settings])`

Something that floats: a boat, a crate, a buoy. length and width of what lies in the water; larger things ride over small waves. settings, each optional: height (0: how high its middle stands over the water), stiffness (3: how fast it follows, in 1 / seconds), damping (0.55: 1 stops at once, 0.2 bobs for long), drift (0: 0 to 1, how much waves carry it along), lean (1: how much it tilts).

Returns `struct` a floater: x, y, direction (you set them), z, pitch, roll, wet, matrix (it sets them)

### water_floater_update

`water_floater_update(floater, seconds)`

Moves it with the waves. Set its x, y and direction first; then draw your model with matrix_set(matrix_world, floater.matrix). Your model's front looks to +x and z is up.

## Splashes and wakes

### water_ripples

`water_ripples(water, size, [resolution])`

Turns on splashes, wakes and their foam, in a square of this size around the camera or around water_ripples_follow. 0 turns them off. resolution: 256, or 128 for slow phones.

### water_ripples_follow

`water_ripples_follow(water, x, y)`

Keeps the square of the splashes around this place, for example the player's boat. Without it, it stays in front of the camera.

### water_splash

`water_splash(water, x, y, radius, strength, [foam])`

Pushes the water down (strength above 0) or up, at most 1, and rings run out from there. foam 0 to 1 is how much stays on the water for a while. It is only seen: water_get_height doesn't know it.

### water_wake

`water_wake(water, x, y, direction, length, width, speed, seconds)`

The trail of a boat: call it every step with the boat's middle, where it points, its size at the waterline and how fast it goes.

## The ground under the water

### water_set_ground

`water_set_ground(water, x1, y1, x2, y2, height, [size])`

Tells the water how deep it is: for foam at the shore, the colour of shallow water and light patterns on the ground. height is a function(x, y) that returns how high the ground is, or an array of size * size heights, row by row. size: 128 points in each direction, or 16 to 512. Outside the map the water is as deep as at its edge.

### water_remove_ground

`water_remove_ground(water)`

Forgets the ground: the water is deep everywhere.

## Drawing

### water_draw

`water_draw(water)`

Draws the water, with the camera that is set now. Call it in a Draw event after your solid models, and after water_prepare when you use that.

Returns `bool` false when it couldn't

### water_prepare

`water_prepare(water, draw)`

Makes the pictures of what is mirrored in the water and of what lies in it. Call it with your camera set, before you draw the scene. draw is a function(pass) that draws your models with their shaders: pass is "reflection" (what stands above the water, seen in the mirror) or "underwater" (what lies in it). It must not set another camera. Leave out in it what isn't needed. Without water_prepare the water mirrors only the sky's colours and is see-through. water.reflections and water.underwater turn each one off.

Returns `bool` false when it couldn't

### water_is_under

`water_is_under(water)`

Whether the camera that is set now is under the water: then draw your own models with shd_water_model, or with fog in the water's colour.

Returns `bool`

### water_fog_colour

`water_fog_colour(water)`

The colour that far things under water fade to, as [red, green, blue] from 0 to 1. While the camera is under water, clear the screen with it instead of drawing your sky (times 1.1, as shd_water_model does for what is as high as the camera).

Returns `array`

### water_model_shader

`water_model_shader(water, [pass])`

Sets shd_water_model: a simple shader for your models (position, normal, colour, texture; or build them with water_model_format) with sun, sky light, light patterns under water and the water's colour with depth. Then vertex_submit your models, then shader_reset. pass is what water_prepare gave your function, or "" in the scene itself. Set water.models_fade to true when all things in the water are drawn with it.

### water_model_format

`water_model_format()`

The vertex format of shd_water_model: position (3D), normal, colour, texture coordinates. Don't delete it.

## Rivers

### water_river_create

`water_river_create(points, [settings])`

A river through points: an array of [x, y, z, width], from the spring to the mouth, z is the water's height there. settings, each optional: speed (1.5: how fast it runs where it is level), steep (6: how much faster for each unit it falls along one unit), pattern (3: size of its small waves), waves (0.9: their strength), step (the distance between rows of its mesh: a third of the first width), columns (8).

Returns `struct` the river, or undefined when the points are wrong

### water_river_destroy

`water_river_destroy(river)`

### water_river_draw

`water_river_draw(river, water)`

Draws it with the camera that is set, after your solid models. The colours, the sun, the sky and the time are those of water.

Returns `bool` false when it couldn't

### water_river_get

`water_river_get(river, x, y)`

The river at this place, for things that float down it: height, vx, vy (how the water runs), speed, across (-1 to 1, 0 is the middle), along (0 to 1, from spring to mouth) and white (0 to 1).

Returns `struct` undefined beside the river

## Water from the side (2D)

### water_2d_create

`water_2d_create(x1, y1, x2, y2, [settings])`

A pool from (x1, y1), the left end of its surface, to (x2, y2), its lower right corner. settings, each optional: spacing (8: the distance between its springs), speed (260: how fast waves run, in pixels each second), calm (0.9: how fast they die down, each second), pull (18: how fast the surface goes back to its height), swell (2.5: the height of waves that are always there), swell_length (170), seed (1).

Returns `struct` the pool, or undefined when the size is wrong

### water_2d_destroy

`water_2d_destroy(pool)`

### water_2d_update

`water_2d_update(pool, seconds)`

Moves its waves on. Call it once each step.

### water_2d_splash

`water_2d_splash(pool, x, width, speed)`

Something hits the surface at x: speed in pixels each second, above 0 pushes it down. Waves run out from there, and drops fly up when it is fast.

### water_2d_get_height

`water_2d_get_height(pool, x)`

The y of the surface at x now.

Returns `real`

### water_2d_get_slope

`water_2d_get_slope(pool, x)`

How the surface leans at x, in degrees for image_angle.

Returns `real`

### water_2d_inside

`water_2d_inside(pool, x, y)`

How far this point is under the surface; 0 when it isn't in the water.

Returns `real`

### water_2d_draw

`water_2d_draw(pool, [scene])`

Draws it over what is there. scene is the picture that sways and is mirrored in it: application_surface by itself; -1 for none (faster).

Returns `bool` false when it couldn't
