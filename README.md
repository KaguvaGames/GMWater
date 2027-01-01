# GMWater

Water for GameMaker: oceans, lakes and rivers in 3D, and water from the side in 2D. What floats on it rides the waves that you see. Every function starts with `water_`.

![A ship in a storm at sunset](docs/pictures/storm.jpg)

[The film](docs/voyage.mp4) (28 seconds): out of a storm, into clear water, and under the ship. All of it is drawn by GameMaker; the ship, the island and the fish are made in GML.

- **Waves you can ask:** `water_get_height` is the height that is drawn. Boats lift and tilt with `water_floater_create`.
- **From a mirror to a storm** with one number, without a jump.
- **Looks like water:** colour with depth, foam on crests and shores, light that shines through waves, a mirror, bent sight of what lies below, light patterns on the ground.
- **Answers to touch:** splashes, wakes and foam behind boats.
- **From below too:** the bright round window to the sky, and a mirror around it.
- **Rivers** that run faster and turn white where they fall, and carry things along.
- **2D water** for platform games: springs, splashes, drops, a mirror.
- **Only GML and shaders:** nothing to install, no extension files, all platforms. It works with GameMaker's own 3D: vertex buffers and a camera.

```gml
// Create
water = water_create();
water_preset(water, "ocean");
boat = water_floater_create(water, 6, 2);

// Step
water_update(water, delta_time / 1000000);
water_floater_update(boat, delta_time / 1000000);

// Draw, with your 3D camera set
matrix_set(matrix_world, boat.matrix);
vertex_submit(boat_model, pr_trianglelist, -1);
matrix_set(matrix_world, matrix_build_identity());
water_draw(water);
```

[The guide](docs/GUIDE.md) shows everything step by step. [API.md](docs/API.md) lists the functions.

| | |
|---|---|
| ![A lagoon](docs/pictures/lagoon.jpg) | ![Under the ship](docs/pictures/dive.jpg) |
| ![Crates and barrels float](docs/pictures/float.jpg) | ![A shore](docs/pictures/shore.jpg) |
| ![A river](docs/pictures/river.jpg) | ![2D water](docs/pictures/side.jpg) |

## Before and now

| | The usual ways in GameMaker | With GMWater |
|---|---|---|
| Waves | a grid that GML fills again for each picture, or a shader | a shader, 16 waves |
| 64 x 64 squares on a Mac mini M1 | 16 ms for each picture, in GML | the whole sea to the horizon: 1.6 ms, graphics card included |
| Where is the water at this place? | the shader's formula written again in GML, and kept the same by hand | `water_get_height` |
| A boat | sine waves that don't fit those that you see | rides the same waves, and ignores those that are too small for it |
| Foam, depth, mirror, splashes | each is a project of its own | there |

## When to use it

**A good choice for** seas, lakes, pools and rivers in 3D games, boats, islands, diving, and water in 2D games seen from the side.

**Better with something else:**

- **Water that fills and pours:** the water here has a level. It doesn't flow into a cup.
- **Breaking waves that roll over:** a surface can't fold back on itself.
- **2D water from above:** a shader that sways a picture is enough.
- **Very weak graphics chips:** see the times below.

## Speed

`water_draw` at 1280 x 720 without your models, until the picture is finished:

| | Full (`cells` 96, `levels` 8) | For phones (64, 7) | One `water_get_height` |
|---|---:|---:|---:|
| Mac mini, Apple M1 | 1.6 ms | 1.1 ms | 0.04 ms |
| Windows PC, Intel HD 630 (built into a processor of 2017) | 6.7 ms | 5.5 ms | 0.09 ms |
| iPhone 13 | 5.6 ms | 3.4 ms | 0.04 ms |
| Pixel 9 | 4.6 ms | 2.9 ms | 0.06 ms |

- With `water_prepare` your own scene is drawn up to two more times, for the mirror and for what lies in the water. That often costs more than the water.
- The phones drew 1280 x 720 too, for one short test. Their own screens have more pixels, and a phone that gets warm is slower.
- In a browser (Edge on a laptop with an Intel Iris Xe that was busy with other work, so only roughly): 6 to 7 ms for one `water_draw`. GML is much slower there: the demo's page with 100 ducks ran at 9 pictures a second, most others at 60. Without a graphics card a browser is far too slow for this.
- Games compiled with YYC were not measured. They run GML faster.

## Results of the tests

The demo tests itself: wrong input, waves as high as asked, the same at 30 and 60 steps a second, slopes, floating, rivers, springs, and the drawn pixels: small plates just over and just under the computed height show whether the picture fits (5 cm in a calm sea, 30 cm in a storm with waves of 6 m). A checksum shows that heights are the same everywhere.

| Where | Result |
|---|---|
| Windows PC, Intel HD 630 | 1,611 of 1,611 checks pass. In one of 12 runs the demo crashed at its start (0xC0000094). It never happened again, and the cause is unknown |
| macOS, Mac mini M1 | 1,615 of 1,615 checks pass |
| Linux, Ubuntu 24.04 in a virtual machine | 1,615 of 1,615 checks pass. VMware's virtual graphics card showed an old picture of what lies in the water; on that card GMWater now makes this picture new each time |
| HTML5, Microsoft Edge on a laptop, Intel Iris Xe | 1,615 of 1,615 checks pass |
| Android 15 emulator, arm64 | 1,611 of 1,611 checks pass |
| iOS simulator | 1,611 of 1,611 checks pass |
| Pixel 9, a real phone | 1,611 of 1,611 checks pass |
| iPhone 13, a real phone | 1,611 of 1,611 checks pass |

**Never tried:** Firefox, Safari and Chrome, dedicated graphics cards, and games compiled with YYC.

## Install

Copy these into your project: the scripts `GMWater`, `GMWater_draw`, `GMWater_river` and `GMWater_2d`, and the shaders `shd_water`, `shd_water_tile`, `shd_water_caustics`, `shd_water_ripple`, `shd_water_ripple_map`, `shd_water_model`, `shd_water_river` and `shd_water_2d`. GameMaker 2024.14.

The demo is [source/GMWater_gml/GMWater.yyp](source/GMWater_gml/GMWater.yyp).

## Limits

- **z is up**, and the camera is a normal one: perspective or without.
- **Splashes and wakes are only seen.** `water_get_height` doesn't know them, and only one square around the camera or a boat has them.
- **Floating is not physics:** things don't push each other or the water. For real physics, use `water_get_height` for the lift.
- **No waves around islands:** they run through land and don't get lower where it is shallow. For a beach, choose low waves.
- **A river** has no mirror of your models, and it can't cross itself.
- **One mirror:** each water with `water_prepare` draws the scene again.
- **HTML5** needs WebGL, which GameMaker uses by default.

## Other extensions

YoYo Games has no water extension. There are good water shaders on the GameMaker Marketplace and itch.io; we know of none that also answers where the surface is, but one may exist.

## Support

GMWater is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

[LICENSE](LICENSE): free, with the line "Uses GMWater by Kaguva" in your credits. The demo's font is Noto Sans (SIL Open Font License): [LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt).
