// ===== MODIFICATIONS ===== //
/*
 Modified 2026-11-29 by Jeff Feige + claude-sonnet-5-5.
 This is a port of our earlier bin modifications onto upstream's new src/core structure (branch port-to-src-core).
 Based on kennetek's gridfinity-rebuilt-openscad; the upstream code and comments below are kept.
 The earlier version for the old flat library is on branch my-changes (gridfinity-rebuilt-bins.scad).
 With the added features off (Wall_thickness 0, Divider_thickness 0, Split_mode Off) the output matches upstream.

 Features added so far (ported):
 - Wall_thickness: thicker outer walls. Growth is inward only, so the external Gridfinity footprint is unchanged;
   the thickening stops 5 mm below the top of the wall, clear of the stacking lip.
 - Divider_thickness: thicker dividers between compartments (inward/both sides of the divider centre line).
 - Splitting for the build plate (Split_mode Off/Auto/Manual, Build_plate_x/y, Plate_margin): auto-split on the grid
   lines into the fewest even parts, or manual cut positions in grid units (fractions allowed) or mm.
 - Part_to_render: 0 = assembled, -1 = preview of all parts with Explode_gap separation, 1..n = one part ready to print.

 Not ported yet: the slide-together seam joints (dovetail with key) and the floor keys. Until then a seam is a plain cut.
*/

// ===== INFORMATION ===== //
/*
 IMPORTANT: rendering will be better in development builds and not the official release of OpenSCAD, but it makes rendering only take a couple seconds, even for comically large bins.
 the magnet holes can have an extra cut in them to make it easier to print without supports
 tabs will automatically be disabled when gridz is less than 3, as the tabs take up too much space
 base functions can be found in "gridfinity-rebuilt-utility.scad"
 comments like ' //.5' after variables are intentional and used by the customizer
 examples at end of file

 #BIN HEIGHT
 The original gridfinity bins had the overall height defined by 7mm increments.
 A bin would be 7*u millimeters tall with a stacking lip at the top of the bin (4.4mm) added onto this height.
 The stock bins have unit heights of 2, 3, and 6:
 * Z unit 2 -> 7*2 + 4.4 -> 18.4mm
 * Z unit 3 -> 7*3 + 4.4 -> 25.4mm
 * Z unit 6 -> 7*6 + 4.4 -> 46.4mm

 ## Note:
 The stacking lip provided here has a 0.6mm fillet instead of coming to a sharp point.
 Which has a height of 3.55147mm instead of the specified 4.4mm.
 This **has no impact on stacking height, and can be ignored.**

https://github.com/kennetek/gridfinity-rebuilt-openscad
*/

include <src/core/standard.scad>
use <src/core/gridfinity-rebuilt-utility.scad>
use <src/core/gridfinity-rebuilt-holes.scad>
use <src/core/bin.scad>
use <src/core/cutouts.scad>
use <src/helpers/generic-helpers.scad>
use <src/helpers/grid.scad>
use <src/helpers/grid_element.scad>
use <src/helpers/generic-helpers.scad>

// ===== PARAMETERS ===== //

/* [Setup Parameters] */
$fa = 4;
$fs = 0.25; // .01

/* [General Settings] */
// number of bases along x-axis
gridx = 3;
// number of bases along y-axis
gridy = 2;
// bin height. See bin height information and "gridz_define" below.
gridz = 6; //.1

// Half grid sized bins.  Implies "only corners".
half_grid = false;

/* [Height] */
// How "gridz" is used to calculate height.  Some exclude 7mm/1U base, others exclude ~3.5mm (4.4mm nominal) stacking lip.
gridz_define = 0; // [0:7mm increments - Excludes Stacking Lip, 1:Internal mm - Excludes Base & Stacking Lip, 2:External mm - Excludes Stacking Lip, 3:External mm]
// Overrides internal block height of bin (for solid containers). Leave zero for default height. Units: mm
height_internal = 0;
// snap gridz height to nearest 7mm increment
enable_zsnap = false;
// If the top lip should exist.  Not included in height calculations.
include_lip = true;

/* [Compartments] */
// number of X Divisions (set to zero to have solid bin)
divx = 1;
// number of Y Divisions (set to zero to have solid bin)
divy = 1;
// Leave zero for default. Units: mm
depth = 0;  //.1

/* [Cylindrical Compartments] */
// Use this instead of bins
cut_cylinders = false;
// diameter of cylindrical cut outs
cd = 10; // .1
// chamfer around the top rim of the holes
c_chamfer = 0.5; // .1

/* [Compartment Features] */
// the type of tabs
style_tab = 1; //[0:Full,1:Auto,2:Left,3:Center,4:Right,5:None]
// which divisions have tabs
place_tab = 0; // [0:Everywhere-Normal,1:Top-Left Division]
// scoop weight percentage. 0 disables scoop, 1 is regular scoop. Any real number will scale the scoop.
scoop = 1; //[0:0.1:1]

/* [Base Hole Options] */
// only cut magnet/screw holes at the corners of the bin to save uneccesary print time
only_corners = false;
//Use gridfinity refined hole style. Not compatible with magnet_holes!
refined_holes = true;
// Base will have holes for 6mm Diameter x 2mm high magnets.
magnet_holes = false;
// Base will have holes for M3 screws.
screw_holes = false;
// Magnet holes will have crush ribs to hold the magnet.
crush_ribs = true;
// Magnet/Screw holes will have a chamfer to ease insertion.
chamfer_holes = true;
// Magnet/Screw holes will be printed so supports are not needed.
printable_hole_top = true;
// Enable "gridfinity-refined" thumbscrew hole in the center of each base: https://www.printables.com/model/413761-gridfinity-refined
enable_thumbscrew = false;

hole_options = bundle_hole_options(refined_holes, magnet_holes, screw_holes, crush_ribs, chamfer_holes, printable_hole_top);

/* [Wall and divider thickness] */
// Total outer wall thickness in mm (0 = stock wall, 0.95 mm). Grows INWARD only, so the outside stays on the Gridfinity grid. Stops below the stacking lip.
Wall_thickness = 0; // [0:0.1:6]
// Divider thickness in mm for the X/Y divisions (0 = stock, 0.6 mm). Grows equally to both sides of each divider. Not used for cylindrical compartments.
Divider_thickness = 0; // [0:0.1:6]

/* [Splitting for build plate] */
// Off = one piece. Auto = split on the Gridfinity grid into the fewest even parts that fit the build plate. Manual = split at the positions below.
Split_mode = "Off"; // [Off, Auto, Manual]
// Build plate size of the printer you will use (mm). Set these per printer.
Build_plate_x = 256; // [100:1:500]
Build_plate_y = 256; // [100:1:500]
// Safety margin kept free on the plate in mm (skirt/brim, purge line, etc.).
Plate_margin = 4; // [0:1:30]
// Unit for the manual split positions. Positions are measured from the left (X) / front (Y) outer edge of the bin.
Split_units = "grid units"; // [grid units, mm]
// Manual X split positions (0 = unused). Grid units may be fractional, e.g. 1.5 splits between the grid lines. Must be ascending.
Split_x1 = 0;
Split_x2 = 0;
Split_x3 = 0;
// Manual Y split positions (0 = unused), same rules.
Split_y1 = 0;
Split_y2 = 0;
Split_y3 = 0;
// -1 = preview of all parts, slightly separated (default); 0 = assembled bin; 1..n = one part centred on the origin, ready to print (parts are numbered left to right, then front to back).
Part_to_render = -1; // [-1:1:40]
// Gap between parts in the preview (mm).
Explode_gap = 6; // [0:1:50]

// ===== IMPLEMENTATION ===== //

bin1 = new_bin(
    grid_size = [gridx, gridy],
    height_mm = height(gridz, gridz_define, enable_zsnap),
    fill_height = height_internal,
    include_lip = include_lip,
    hole_options = hole_options,
    only_corners = only_corners || half_grid,
    thumbscrew = enable_thumbscrew,
    grid_dimensions = GRID_DIMENSIONS_MM / (half_grid ? 2 : 1)
);

echo(str(
    "\n",
    "Infill Dimensions*: ", bin_get_infill_size_mm(bin1), "\n",
    "Bounding Box: ", bin_get_bounding_box(bin1), "\n",
    "  *Excludes Stacking Lip Support Height (if stacking lip enabled)\n",
));
echo("Height breakdown:");
pprint(bin_get_height_breakdown(bin1));

// ===== ADDED: wall/divider thickness, splitting (Jeff Feige + claude-sonnet-5-5) ===== //
// Sizes come from the bin object so they follow upstream's definitions.
bin_box = bin_get_bounding_box(bin1);          // [x, y, height incl. lip]
bin_lx = bin_box.x;
bin_ly = bin_box.y;
bin_h = height(gridz, gridz_define, enable_zsnap); // top of the wall below the stacking lip
infill = bin_get_infill_size_mm(bin1);         // inside of the stock walls: [x, y, z]
unit_mm = GRID_DIMENSIONS_MM.x / (half_grid ? 2 : 1);
z_liner_top = bin_h - 5;                       // thickening stops here, clear of the lip support
z_div_top = bin_h - STACKING_LIP_SUPPORT_HEIGHT; // stock top of the dividers
wall_eff = max(Wall_thickness, d_wall);

// Extra wall thickness: a ring just inside the stock wall (inward growth only).
module wall_liner() {
    if (Wall_thickness > d_wall + 0.01)
        translate([0, 0, BASE_HEIGHT]) linear_extrude(z_liner_top - BASE_HEIGHT)
        difference() {
            rounded_square_2d([bin_lx - 2*(d_wall - 0.01), bin_ly - 2*(d_wall - 0.01)], BASE_TOP_RADIUS);
            rounded_square_2d([bin_lx - 2*Wall_thickness, bin_ly - 2*Wall_thickness],
                max(BASE_TOP_RADIUS - (Wall_thickness - d_wall), 1));
        }
}
module rounded_square_2d(size, r) {
    offset(r=r) offset(delta=-r) square(size, center=true);
}
// Thicker dividers: extra material centred on each division line (the dividers sit at equal spacing across the infill).
module thick_dividers() {
    if (!cut_cylinders && Divider_thickness > 0.6 + 0.01 && (divx > 1 || divy > 1))
        intersection() {
            translate([0, 0, BASE_HEIGHT]) linear_extrude(z_div_top - BASE_HEIGHT)
                square([infill.x + 0.02, infill.y + 0.02], center=true);
            union() {
                if (divx > 1) for (i=[1:divx-1])
                    translate([-infill.x/2 + i*infill.x/divx - Divider_thickness/2, -bin_ly, BASE_HEIGHT])
                        cube([Divider_thickness, 2*bin_ly, z_div_top - BASE_HEIGHT]);
                if (divy > 1) for (j=[1:divy-1])
                    translate([-bin_lx, -infill.y/2 + j*infill.y/divy - Divider_thickness/2, BASE_HEIGHT])
                        cube([2*bin_lx, Divider_thickness, z_div_top - BASE_HEIGHT]);
            }
        }
}

// The whole (unsplit) bin: upstream bin + wall liner + thick dividers.
module bin_full() {
    union() {
        bin_render(bin1) {
            bin_subdivide(bin1, [divx, divy]) {
                depth_real = cgs(height=depth).z;
                if (cut_cylinders) {
                    cut_chamfered_cylinder(cd/2, depth_real, c_chamfer);
                } else {
                    cut_compartment_auto(
                        cgs(height=depth),
                        style_tab,
                        place_tab != 0,
                        scoop
                    );
                }
            }
        }
        wall_liner();
        thick_dividers();
    }
}

// ----- split positions (mm from the low edge of the bin) -----
seam_extra = 0;   // how far a part sticks out past its seam (tongues); 0 until the joints are ported
function to_mm(v) = Split_units == "mm" ? v : v*unit_mm;
function used(a) = [for (v=a) if (v > 0) to_mm(v)];
function auto_cuts(n_units, plate) =
    let(per = max(1, floor((plate - Plate_margin - seam_extra)/unit_mm)),
        n = ceil(n_units/per))
    n < 2 ? [] : [for (i=[1:n-1]) round(i*n_units/n)*unit_mm];
cuts_x = Split_mode == "Off" ? [] : Split_mode == "Auto" ? auto_cuts(gridx, Build_plate_x)
         : used([Split_x1,Split_x2,Split_x3]);
cuts_y = Split_mode == "Off" ? [] : Split_mode == "Auto" ? auto_cuts(gridy, Build_plate_y)
         : used([Split_y1,Split_y2,Split_y3]);
x_edge = -gridx*unit_mm/2;
y_edge = -gridy*unit_mm/2;
// region boundaries in world coordinates (outer entries reach past the bin)
bnd_x = concat([x_edge-10], [for (c=cuts_x) x_edge+c], [-x_edge+10]);
bnd_y = concat([y_edge-10], [for (c=cuts_y) y_edge+c], [-y_edge+10]);
nx = len(bnd_x)-1;
ny = len(bnd_y)-1;
// printed extent of a part along one axis
function ext_lo(b, i, lx) = i == 0 ? -lx/2 : b[i];
function ext_hi(b, i, n, lx) = i == n-1 ? lx/2 : b[i+1] + seam_extra;

assert(len([for (i=[0:len(cuts_x)-2]) if (cuts_x[i+1] <= cuts_x[i]) 1]) == 0, "Split_x positions must be ascending.");
assert(len([for (i=[0:len(cuts_y)-2]) if (cuts_y[i+1] <= cuts_y[i]) 1]) == 0, "Split_y positions must be ascending.");
assert(len([for (c=cuts_x) if (c >= gridx*unit_mm - 1) 1]) == 0, "A Split_x position is outside the bin.");
assert(len([for (c=cuts_y) if (c >= gridy*unit_mm - 1) 1]) == 0, "A Split_y position is outside the bin.");

if (Split_mode != "Off") {
    echo(str("Split into ", nx, " x ", ny, " = ", nx*ny, " part(s); X cuts at ", cuts_x, " mm, Y cuts at ", cuts_y, " mm"));
    for (j=[0:ny-1], i=[0:nx-1]) {
        w = ext_hi(bnd_x,i,nx,bin_lx) - ext_lo(bnd_x,i,bin_lx);
        d = ext_hi(bnd_y,j,ny,bin_ly) - ext_lo(bnd_y,j,bin_ly);
        echo(str("Part ", j*nx+i+1, ": ", w, " x ", d, " mm", (w > Build_plate_x - Plate_margin || d > Build_plate_y - Plate_margin) ? "  <-- DOES NOT FIT the build plate with margin" : ""));
    }
}

// ----- one part of the split bin (ci = column, cj = row) -----
module bin_part(ci, cj) {
    x0 = bnd_x[ci];  x1 = bnd_x[ci+1];
    y0 = bnd_y[cj];  y1 = bnd_y[cj+1];
    intersection() {
        bin_full();
        translate([x0, y0, -1]) cube([x1-x0, y1-y0, 500]);
    }
}

if (Split_mode == "Off" || Part_to_render == 0) {
    bin_full();
} else if (Part_to_render < 0) {
    for (j=[0:ny-1], i=[0:nx-1]) translate([i*Explode_gap, j*Explode_gap, 0]) color(((i+j)%2==0) ? "tomato" : "steelblue") bin_part(i, j);
} else {
    assert(Part_to_render <= nx*ny, str("Part_to_render must be 1 to ", nx*ny));
    for (j=[0:ny-1], i=[0:nx-1]) if (j*nx+i+1 == Part_to_render) {
        cx = (ext_lo(bnd_x,i,bin_lx) + ext_hi(bnd_x,i,nx,bin_lx))/2;
        cy = (ext_lo(bnd_y,j,bin_ly) + ext_hi(bnd_y,j,ny,bin_ly))/2;
        translate([-cx, -cy, 0]) bin_part(i, j);
    }
}

// ===== EXAMPLES ===== //
/*
// 1x1 bin
bin_11 = new_bin([1, 1], fromGridfinityUnits(2));
// 3x3 bin
bin_33 = new_bin([3, 3], fromGridfinityUnits(6));

// Centered custom sized compartment.
translate([200, 200, 0])
bin_render(bin_11) {
    bin_translate(bin_11, [0.5, 0.5])
    compartment_cutter([10, 20,cgs().z]);
}

//Vary radius per child
translate([150, 200, 0])
bin_render(bin_11) {
    depth = bin_get_infill_size_mm(bin_11).z;
    bin_subdivide(bin_11, [3, 1]) {
        element = grid_element_current();
        r = 3 + grid_element_get_sequence_number(element);

        cut_chamfered_cylinder(r, depth);
    }
}

// One child per subdivision.
translate([150, 150, 0])
bin_render(bin_11) {
    depth = bin_get_infill_size_mm(bin_11).z;
    bin_subdivide(bin_11, [3, 1]) {
        translate([0, 0, -depth])
        child_per_element() {
            cylinder(r=3, h=depth);

            linear_extrude(depth)
            square(4, center=true);

            rotate([0, 0, 90])
            linear_extrude(depth)
            text("text", halign="center");
        }
    }
}

// 3x3 even spaced grid
translate([150, 0, 0])
bin_render(bin_33) {
    bin_subdivide(bin_33, [3, 3]) {
        cut_compartment_auto(cgs());
    }
}

// Compartments can be placed anywhere (this includes non-integer positions like 1/2 or 1/3). The grid is defined as [0, 0] being the bottom left corner of the bin, with each unit being 1 base long.
//  Use `bin_translate` to go to the correct coordinates within the bin.
//  Use `compartment_cutter(cgs([x, y]), center_top=false);` to cut a compartment of approximately size [x, y] bases.

translate([-150, 0, 0])
bin_render(bin_33) {
    bin_translate(bin_33, [0, 0])
    compartment_cutter(cgs([1.5, 0.5]), center_top=false);
    bin_translate(bin_33, [0, 0.5])
    compartment_cutter(cgs([1.5, 0.5]), center_top=false);
    bin_translate(bin_33, [0, 1])
    compartment_cutter(cgs([1.5, 0.5]), center_top=false);

    bin_translate(bin_33, [0, 1.5])
    compartment_cutter(cgs([0.5, 1.5]), center_top=false);
    bin_translate(bin_33, [0.5, 1.5])
    echo(cgs([0.5, 1.5]))
    compartment_cutter(cgs([0.5, 1.5]), center_top=false);
    bin_translate(bin_33, [1, 1.5])
    compartment_cutter(cgs([0.5, 1.5]), center_top=false);

    bin_translate(bin_33, [1.5, 0])
    compartment_cutter(cgs([1.5, 5/3]), center_top=false);
    bin_translate(bin_33, [1.5, 5/3])
    compartment_cutter(cgs([1.5, 4/3]), center_top=false);
}

// Compartments can overlap! This allows for weirdly shaped compartments, such as this "2" bin.
translate([0, 150, 0])
bin_render(bin_33) {
    bin_translate(bin_33, [0, 2])
    compartment_cutter(cgs([2, 1]), center_top=false);
    bin_translate(bin_33, [1, 0])
    compartment_cutter(cgs([1, 3]), center_top=false);
    bin_translate(bin_33, [1, 0])
    compartment_cutter(cgs([2, 1]), center_top=false);
    bin_translate(bin_33, [0, 0])
    compartment_cutter(cgs([1, 2]), center_top=false);
    bin_translate(bin_33, [2, 1])
    compartment_cutter(cgs([1, 2]), center_top=false);
}

// A pattern of three cylinderical holes.
translate([0, -150, 0])
bin_render(bin_33) {
    depth = bin_get_infill_size_mm(bin_33).z;
    bin_translate(bin_33, [0, 0])
    compartment_cutter(cgs([2, 3]), center_top=false);
    bin_translate(bin_33, [0, 0])
    compartment_cutter(cgs([3, 1]), center_top=false);

    bin_translate(bin_33, [2.5, 2])
    pattern_grid([1, 3], [42/2, 42/2], true, true) {
        // Cannot use `cgs` here!
        cut_chamfered_cylinder(5, depth);
    }
}

// You can use loops as well as the bin dimensions to make different parametric functions, such as this one, which divides the box into columns, with a small 1x1 top compartment and a long vertical compartment below
translate([150, -150, 0])
bin_render(bin_33) {
    gx = bin_get_bases(bin_33).x;
    for(i=[0:gx-1]) {
        bin_translate(bin_33, [i, 0])
        compartment_cutter(cgs([1, gx-1]), center_top=false);
        bin_translate(bin_33, [i, gx-1])
        compartment_cutter(cgs([1, 1]), center_top=false);
    }
}

// Pyramid scheme bin
bin_44 = new_bin([4, 4], fromGridfinityUnits(6));

translate([-200, -200, 0])
bin_render(bin_44) {
    gx = bin_get_bases(bin_44).x;
    gy = bin_get_bases(bin_44).y;
    for (i = [0:gx-1])
    for (j = [0:i])
    bin_translate(bin_44, [j*gx/(i+1), gy-i-1])
    compartment_cutter(cgs([gx/(i+1), 1]), center_top=false);
}
*/
