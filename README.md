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

Modifications by Jeff Feige + claude-sonnet-5-5 (baseplate: 2026-09-17 to 09-19; bins: 2026-11-28 to 11-29). Items marked **NEW** were added in this fork; the rest are from the original project. Details are in the MODIFICATIONS block at the top of each `.scad` file, and every edit has `.before-<name>-edit` / `.after-<name>-edit` snapshot files in this folder for rollback.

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
  - **NEW:** per-part output (`Part_to_render`): assembled, coloured preview with separation (`Explode_gap`), or one part ready to print; console reports part sizes and warns if one does not fit
- **NEW: slide-together dovetail seam joint** with a rectangular key at the top (ledge/hard stop)
  - **NEW:** joint built as a small chamfered bulge on the wall ends, using the 0.25 mm per-side gap outside and a little inside; the cavity stays open and the overall length is unchanged
  - **NEW:** also placed at dividers that cross a seam
  - **NEW:** adjustable fit (`Joint_clearance`, `Joint_taper`, `Key_height`, `Key_overhang`, `Joint_side_wall`, `Joint_chamfer`)
- **NEW: optional floor keys** (`Floor_key_count`): dovetail tongues set flush into the floor for extra seam strength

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
