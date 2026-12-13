# Gridfinity Rebuilt in OpenSCAD

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

A ground-up port (with a few extra features) of the stock [gridfinity](https://www.youtube.com/watch?v=ra_9zU-mnl8) bins in OpenSCAD. Open to feedback, because I could not feasibly test all combinations of bins. I tried my best to exactly match the original gridfinity dimensions, but some of the geometry is slightly incorrect (mainly fillets). However, I think they are negligible differences, and will not appear in the printed model.

Full documentation can be found at the project's [website](https://kennetek.github.io/gridfinity-rebuilt-openscad/).

The project can also be found on [Printables](https://www.printables.com/model/274917-gridfinity-rebuilt-in-openscad) if you want to support the project.

[<img src="./images/base_dimension.gif" width="320">]()
[<img src="./images/compartment_dimension.gif" width="320">]()
[<img src="./images/height_dimension.gif" width="320">]()
[<img src="./images/tab_dimension.gif" width="320">]()
[<img src="./images/holes_dimension.gif" width="320">]()
[<img src="./images/custom_dimension.gif" width="320">]()

## Features
- any size of bin (width/length/height)
- height by units, internal depth, or overall size
- any number of compartments (along both X and Y axis)
- togglable scoop
- togglable tabs, split tabs, and tab alignment
- togglable holes (with togglable supportless printing hole structures)
- manual compartment construction (make the most wacky bins imaginable)
- togglable lip (if you don't care for stackability)
- dividing bases (if you want a 1.5 unit long bin, for instance)
- removed material from bases to save filament
- vase mode bins

## Added Features

Modifications by Jeff Feige + claude-sonnet-5-5 (baseplate: 2026-09-17 to 09-19; bins: 2026-11-28 to 2026-12-12). Items marked **NEW** were added in this fork; the rest are from the original project. Details are in the MODIFICATIONS block at the top of each `.scad` file, and every edit has `.before-<name>-edit` / `.after-<name>-edit` snapshot files in this folder for rollback.

### Bins (`gridfinity-rebuilt-bins.scad`)
- any size of bin (width/length/height)
- height by units, internal depth, or overall size
- any number of compartments (along both X and Y axis)
- togglable scoop, tabs, split tabs and tab alignment
- togglable holes (with supportless printing hole structures)
- manual compartment construction
- togglable lip, dividing bases, material removed from bases, vase mode
- **NEW: adjustable wall thickness** (`Wall_thickness`): grows inward only, so the external Gridfinity footprint is unchanged; stops 5 mm below the stacking lip
- **NEW: adjustable divider thickness** (`Divider_thickness`) for the divx/divy layout
- **NEW: split bins larger than the build plate** (`Split_mode` Off / Auto / Manual)
  - **NEW:** configurable build plate size and margin (`Build_plate_x/y`, `Plate_margin`) for different printers
  - **NEW:** auto-split on the grid lines into the fewest, most even parts
  - **NEW:** manual cut positions, up to 3 per axis, in grid units (fractions allowed, so cuts can fall between grid lines) or mm
  - **NEW:** per-part output (`Part_to_render`): assembled, coloured preview with separation (`Explode_gap`), or one part ready to print; the log reports part sizes and warns if one does not fit
  - **NEW:** a seam that would meet a divider or a rounded compartment corner is moved just past it (reported in the log)
- **NEW: slide-down dovetail seam joint** (`Wall_joints`): the part with the tongue is lowered into its neighbour's pocket, and a wider key at the top rests on a ledge as a hard stop. It sits low in the wall, so the rim and stacking lip are untouched and bins stack flush
  - **NEW:** sized from the nozzle line width (`Line_width`) and the flank angle (`Joint_angle`); the log prints the play along the seam. Fit is set with `Joint_clearance` and `Ledge_clearance` (the key does not hold the tongue half up)
  - **NEW:** the tongue height is computed so it clears the stacking lip (from upstream's lip geometry) and any label tab while it is lowered; pockets are cut up through scoops
  - **NEW:** also placed beside dividers that cross a seam (`Divider_joints`)
  - **NEW:** small chamfered bulge on the cavity side of the wall (`Joint_outward`, `Joint_inward_extra`, `Joint_chamfer`): about 7 mm into the interior with the defaults
- **NEW: optional floor keys** (`Floor_key_count`, `Floor_key_depth`, `Floor_key_width`): dovetail tongues set flush into the floor, sliding down like the wall joints. Can be used with the wall joints, alone, or not at all
- **NEW: glued lap seam** (`Lap_seam`, with `Wall_joints` off): a half-lap along the outer walls that keeps the whole interior open. The inner half of each wall end overlaps the neighbouring part; the tab has a 45 degree ramp underneath so it prints without supports
  - **NEW:** `Lap_length`, `Lap_clearance` (glue gap), `Lap_drop` (how far the part is lowered into place)
  - **NEW:** `Lap_min_finger`: the slicer prints a finger thinner than about 1.0 mm (0.6 mm nozzle) as a separate loose bead that snaps off at the root. The skin and the tab share the wall equally so both stay continuous, and the log warns if the wall is too thin
  - **NEW:** `Lap_local_wall` thickens the walls inward only around each seam, so the lap can have two full print lines per finger without thickening the whole bin. `Lap_local_wall_auto` sets it from the line width (2 lines per finger: 3.43 mm at 0.82 mm lines)
  - **NEW:** optional `Lap_gusset` (thickening on the cavity side of the tab root) and `Lap_end_fillet` (45 degree chamfer where the skin meets the full wall)
- **NEW: `Joint_test_piece`**: renders just the two halves of the first seam so the fit can be checked in minutes before a long print
- **NEW: `Output = Joint modifier`**: boxes around each part's joints, to load as an OrcaSlicer modifier for slower joint speeds (built while chasing a loose fit; the cause turned out not to be print speed, so it is rarely needed)

Print-tested (Elegoo PLA, 0.6 mm nozzle, 0.82 mm lines): the slide-down wall joints and floor keys at 0.2 mm clearance, the lap seam on a test piece and on full parts, a global 2.2 mm wall for the lap, and a 2.0 mm wall with a 3.43 mm local wall (a very strong glued seam). Only checked in OpenSCAD and the slicer so far: the joint modifier export, the gusset, the end fillet. Fit varied between filament rolls, so print the test piece first.

Branch note: on branch `port-to-src-core` the bins file is built on upstream's new `src/core` structure. The baseplate file still uses the older root library and is unchanged from the version that was print-tested.

### Baseplates (`gridfinity-rebuilt-baseplate.scad`)
- any size of baseplate; fit to drawer (`distancex/distancey`, `fitx/fity`)
- styles: thin, weighted, skeletonized, screw together, screw together minimal
- magnet holes with countersink or counterbore screw holes
- **NEW: split baseplates larger than the build plate** (`enable_split`, `build_plate_x/y`, `split_gap`, `part_to_render`)
- **NEW: dovetail seam joint** between parts (`seam_joint`, `joint_neck_width`, `joint_tip_width`, `joint_depth`)
- **NEW: screw-together seams**: screw holes along every internal seam so parts bolt together
- **NEW: thin plate reinforcement** (`thin_extra_height`, `thin_reinforcement_style`, `thin_foot_margin`): extra thickness below the official profile as a full slab or grid-pattern lattice, with an optional flared foot; the bin-facing profile stays to spec
- **NEW: fit-to-drawer filler support**: the overhang beyond the grid is filled solid so it is not a floating cantilever
- **NEW: bug fixes** to the reinforcement (added instead of subtracted, no style bleed into other plate styles, boundary ribs clipped flush)

### Printable Holes
The printable holes allow your slicer to bridge the gap inside the countersunk magnet hole (using the technique shown [here](https://www.youtube.com/watch?v=W8FbHTcB05w)) so that supports are not needed.

[<img src="./images/slicer_holes.png" height="200">]()
[<img src="./images/slicer_holes_top.png" height="200">]()

## Recommendations
For best results, use a [development snapshots](https://openscad.org/downloads.html#snapshots) version of OpenSCAD. This can speed up rendering from 10 minutes down to a couple of seconds, even for comically large bins. It is not a requirement to use development versions of OpenSCAD.

## External libraries

- `threads-scad` (https://github.com/rcolyer/threads-scad) is used for creating threaded holes, and is included in this project under `external/threads-scad/threads.scad`.

## Enjoy!

[<img src="./images/spin.gif" width="160">]()

[Gridfinity](https://www.youtube.com/watch?v=ra_9zU-mnl8) by [Zack Freedman](https://www.youtube.com/c/ZackFreedman/about)

This work is licensed under the same license as Gridfinity, being a
[MIT License](https://opensource.org/licenses/MIT).

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
