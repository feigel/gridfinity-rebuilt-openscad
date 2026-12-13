// ===== MODIFICATIONS ===== //
/*
 Modified 2026-11-29 by Jeff Feige + claude-sonnet-5-5.
 This is a port of our earlier bin modifications onto upstream's new src/core structure (branch port-to-src-core).
 Based on kennetek's gridfinity-rebuilt-openscad; the upstream code and comments below are kept.
 The earlier version for the old flat library is on branch my-changes (gridfinity-rebuilt-bins.scad).
 With the added features off (Wall_thickness 0, Divider_thickness 0, Split_mode Off) the output matches upstream.

 Features added:
 - Wall_thickness: thicker outer walls. Growth is inward only, so the external Gridfinity footprint is unchanged;
   the thickening stops 5 mm below the top of the wall, clear of the stacking lip.
 - Divider_thickness: thicker dividers between compartments (inward/both sides of the divider centre line).
 - Splitting for the build plate (Split_mode Off/Auto/Manual, Build_plate_x/y, Plate_margin): auto-split on the grid
   lines into the fewest even parts, or manual cut positions in grid units (fractions allowed) or mm.
 - Part_to_render: 0 = assembled, -1 = preview of all parts with Explode_gap separation, 1..n = one part ready to print.
 - Slide-down dovetail seam joint with a key: each seam gets joints at the wall ends (and beside dividers that cross it). The part
   carrying the tongue is LOWERED into the pocket of its neighbour; the key rests on a ledge as a hard stop. The joint is a small
   chamfered bulge beside the wall and sits low in the wall, so the rim and stacking lip are untouched and bins stack flush.
   Sizes are derived from the nozzle line width (Line_width) and the flank angle (Joint_angle), and the log shows the play along the seam.
   The tongue height is computed so the tongue clears the stacking lip support (from upstream's STACKING_LIP geometry) and any label tab
   (TAB_POLYGON) while it is lowered, and pockets are cut up through scoops. A seam that would meet a divider or a rounded compartment
   corner is moved a little past it (reported in the log).
 - Wall_joints on/off: with it off the seam is a flat cut along the walls (nothing intrudes into the interior) and the parts are held by
   floor keys and/or glue. Floor keys and wall joints can be used together, alone, or not at all.
 - Lap_seam (needs Wall_joints off, walls >= Lap_min_wall = 2 mm): a glue-friendly half-lap along the OUTER walls. The inner half of each wall
   end overlaps the neighbouring part (Lap_length, Lap_clearance as glue gap). The part that is lowered into place carries a tab with a
   45 degree ramp underneath, so it prints without supports; the other part has the matching notch. The interior stays open, the outer half
   of the wall and the stacking lip are plain flat cuts, and the tab starts below the lip so it can be lowered Lap_drop mm into place.
   Thinner walls automatically get a plain flat seam (see the log).
   The wall is shared in whole print lines (Line_width): the free-standing tab gets the larger share (two lines on a 2 mm wall) and the
   neighbouring part keeps a one-line skin, so the slicer prints full beads instead of one thin fin (override with Lap_skin).
   Lap_gusset (default off): a short chamfered thickening on the cavity side of the tab root, so the root is thicker than the wall itself
   (about 2.0 to 2.8 mm of plastic in the slice for a 1 mm gusset, against 0.8 to 1.1 mm without). It intrudes Lap_gusset mm into the interior
   at the long wall ends only, trims the neighbouring part to match, stays below a label tab, and moves a seam that would meet a divider.
   Cost: the slicer orders the wall loops around it less efficiently (about +7 minutes on a 2.6 hour part).
   Lap_min_finger (default 1.0 mm): the slicer prints a finger thinner than about 1.0 mm (0.6 mm nozzle) as a SEPARATE single bead that only butts
   against the wall at its root, which is where a thin skin snaps off. A finger of at least that thickness is printed as part of the wall's
   continuous loop. Both the skin and the tab need it, so the lap needs a wall of at least 2 x Lap_min_finger + Lap_clearance = 2.15 mm; with a
   thick enough wall the skin and the tab now share it equally, and with a thinner wall the log warns. (Measured in Orca on a 2x10x10U part:
   a 2.0 mm wall split 0.8 / 1.05 made a separate skin bead in 139 of 155 layers; a 2.2 mm wall made none, for skin and tab alike.)
   Lap_local_wall (default off): thickens the outer walls INWARD only around each lap seam (full thickness for the whole lap plus the gusset
   and 3 mm more, then a Lap_wall_taper long slope back to the bin's own wall), so the lap can have the 2.15 mm or more it needs for two
   continuous fingers while the rest of the bin keeps its normal wall. The lap, tab and gusset are sized for the local thickness.
   Lap_local_wall_auto sets it from Line_width: 2 x Lap_finger_lines x Line_width + Lap_clearance (3.43 mm at 0.82 mm lines; print-tested as a
   very strong glued seam).
   (Measured in Orca on a 2x10x10U part with a 2.0 mm wall: local 2.2 mm removed the separate skin bead in all 155 layers, adding 0.7 g and
   about 6 seconds, where a global 2.2 mm wall adds 6.4 g and 10 minutes.)
   Lap_end_fillet (default off): a 45 degree chamfer in plan at the inner corner where the thin skin of the higher part meets the full wall at
   the end of the notch, with the tab tip on the other part trimmed to match. It replaces a sharp 90 degree step (where the slicer ends the
   inner wall loop abruptly) with a gradual thickening, and adds no material to the cavity.
 - Correction: the stock outer wall under the lip is 1.25 mm (stock_wall), not d_wall = 0.95 mm. Walls of 1.25 mm and thicker and every unsplit
   bin are unchanged; only splits made with the stock wall (Wall_thickness 0) shift slightly.
 - Optional floor keys (Floor_key_count): dovetail tongues set flush into the floor, sliding down like the wall joints.
 - Joint_test_piece: renders only two short halves of the first seam so the fit can be checked in minutes before a long print.

 Known limits: the joint bulge reaches about 7 mm into the interior beyond the wall with the default sizes (a locking, slide-down dovetail
 needs that width). Parts of a bin with seams in both directions should be joined one seam at a time. Seams are checked for label tabs
 on the back wall only.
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

/* [Seam joint (slide-down dovetail with key)] */
// The cavity stays open across a seam. Each joint is a small chamfered bulge beside the wall (or a divider). The part carrying the tongue is LOWERED into the pocket of its neighbour. Bins still stack flush: the joint sits low in the wall, clear of the stacking lip.
// Your nozzle's line width (mm). Thin joint features are sized from it. 0.62 for a 0.6 mm nozzle.
Line_width = 0.62; // [0.3:0.01:1]
// Gap between tongue and pocket on every side (mm). 0.3 suits a 0.6 mm nozzle in PLA; tune with the test piece.
Joint_clearance = 0.3; // [0.1:0.05:0.6]
// How far the tongue reaches into the neighbouring part (mm).
Joint_depth = 4; // [3:0.5:12]
// Dovetail width at its root (mm). At least 3 line widths is sturdy.
Joint_neck = 2.0; // [1:0.1:6]
// Angle of the dovetail flanks (degrees). Steeper = tighter lock but a wider joint. The play along the seam is Joint_clearance / tan(angle): about 1.1 mm at 15 degrees with 0.3 mm clearance.
Joint_angle = 15; // [8:1:35]
// Height of the rectangular key on top of the tongue (mm). It rests on a ledge: a hard stop for the slide-down.
Key_height = 4; // [2:0.5:10]
// How much wider the key is than the dovetail tip, per side (mm). This is the ledge width.
Key_overhang = 0.6; // [0.3:0.05:2]
// Vertical gap between the key and its ledge (mm). The pocket's ledge is lowered by this much so a slightly drooping or rounded key underside cannot hold the tongue half up. Halves then rest on the floor, not on the key. 0 = key sits directly on the ledge.
Ledge_clearance = 0.4; // [0:0.05:1]
// Solid material beside the pocket on the cavity side (mm). 2 line widths = 1.24 is a sturdy minimum.
Joint_side_wall = 1.24; // [0.6:0.02:3]
// Extra bulge towards the interior beyond the minimum (mm). The minimum is the pocket plus the side wall.
Joint_inward_extra = 0; // [0:0.1:4]
// How far the bulge sticks out past the outer wall into the 0.25 mm per-side gap Gridfinity leaves (mm). Keep at or below 0.25 so bins still fit side by side.
Joint_outward = 0.2; // [0:0.05:0.25]
// Chamfer on the protruding edges of the bulge (mm).
Joint_chamfer = 1; // [0:0.1:2]
// Material under the bottom of the pocket (mm above the floor).
Joint_floor = 1.2; // [0.6:0.1:3]
// Tongue height (mm). 0 = as tall as possible while the tongue clears the stacking lip (and any label tab) during the slide-down. A value here caps the height.
Joint_height = 0; // [0:0.5:40]
// Clearance kept between the starting position of the tongue and the stacking lip support (mm).
Slide_margin = 0.5; // [0:0.1:3]
// Wall joints (the dovetail and key beside the walls). Turn off to keep the whole interior open: the seam is then a plain flat cut along the walls, held together by floor keys and/or glue.
Wall_joints = true;
// Also put a joint beside each divider that crosses a seam (needs Wall_joints).
Divider_joints = true;
// Shorten a back-wall joint when a label tab overhangs it (the tab would block the slide-down). Turn off only if you know no tab sits at the seam.
Joint_check_tabs = true;
// Floor keys per seam (0 = off). Dovetail tongues in the floor, sliding down like the wall joints, top flush with the floor. They sit at grid-cell centres.
Floor_key_count = 0; // [0:1:6]
// Depth of the floor key pocket below the floor (mm). Floor keys must stay clear of the base grooves.
Floor_key_depth = 4; // [2:0.5:6]
// Width of the floor key at its tip (mm).
Floor_key_width = 10; // [4:0.5:24]

/* [Lap seam for gluing] */
// Glue-friendly seam along the outer walls, for splits WITHOUT wall joints (turn Wall_joints off). The inner half of each wall overlaps the neighbouring part like a half-lap joint, which gives a much bigger glue surface than a flat cut, keeps the walls aligned, and leaves the interior open. The outer half, the top of the wall and the stacking lip are plain flat cuts.
Lap_seam = false;
// Length of the overlap along the wall (mm). A 45 degree ramp under the tab keeps it printable without supports, so it is limited by the wall height (the log shows the length actually used).
Lap_length = 20; // [6:1:60]
// Thinnest finger (the outer skin of the higher part, or the tab of the lower part) that the slicer still prints as part of the wall's continuous loop. A thinner finger is printed as a SEPARATE single bead that only butts against the wall at its root, which is a weak point that can snap off. It is about two times the slicer's minimum bead width: about 1.0 mm for a 0.6 mm nozzle (measured in Orca with min_bead_width 85 %), about 0.7 for a 0.4 mm nozzle and 1.4 for a 0.8 mm nozzle (the last two are estimates). Both fingers need this, so the wall must be at least 2 x this + Lap_clearance (2.15 mm for 0.6).
Lap_min_finger = 1.0; // [0.4:0.05:2]
// Thickness of the outer skin that the higher part keeps (mm). 0 = automatic: if the wall is thick enough, the skin and the tab share it equally and both reach Lap_min_finger; otherwise (thin wall) a whole number of line widths (Line_width), leaving the free-standing tab on the other part the larger share.
Lap_skin = 0; // [0:0.05:3]
// Gap between the two halves of the lap for the glue (mm), on every face.
Lap_clearance = 0.15; // [0.05:0.05:0.4]
// How far the lower part is lowered into place (mm). The tab has to start below the stacking lip of the neighbouring part, so a bigger drop makes the tab a little less tall. With floor keys it is at least Floor_key_depth + 1.
Lap_drop = 5; // [2:0.5:12]
// Gusset: extra thickness on the CAVITY side of the tab root (mm, 0 = off). A short bump on the inner face of the wall where the free tab leaves the wall, chamfered at both ends, with the same 45 degree underside as the tab. It makes the root of the tab thicker so it cannot be bent off. It intrudes this far into the interior, at the two long walls of each seam only. The neighbouring part is trimmed to match (Lap_clearance gap), and a seam that would meet a divider is moved just past it.
Lap_gusset = 0; // [0:0.1:2]
// Length of the gusset along the seam at full thickness (mm), centred on the seam; a chamfer of the same size as the thickness is added at each end.
Lap_gusset_length = 8; // [2:1:20]
// End fillet (mm, 0 = off): rounds off the square inner corner where the thin outer skin of the HIGHER part runs into the full wall at the end of the notch. Without it the skin meets the wall at a sharp 90 degree step that is a weak, easily split point. The fillet is a 45 degree chamfer in plan, so the skin thickens gradually into the wall (the slicer then prints a smooth transition), and the tip of the tab on the other part is trimmed to match with the same gap. It is limited to the wall thickness minus the skin, so a value above that gives a full-depth chamfer.
Lap_end_fillet = 0; // [0:0.1:3]
// Local wall thickness at the seams (mm, 0 = off). The outer walls are thickened INWARD to this total thickness only around each lap seam, so the rest of the bin keeps its Wall_thickness. Use it when the lap needs a thicker wall than you want everywhere: both fingers of the lap need about 1.0 mm (see Lap_min_finger), so a wall of at least 2 x 1.0 + Lap_clearance = 2.15 mm. The lap, the tab and the gusset are all sized for this local thickness. Ignored when it is not larger than the wall.
Lap_local_wall = 0; // [0:0.05:4]
// Set the local wall automatically from the nozzle line width: Lap_finger_lines print lines for the skin plus the same for the tab plus the glue gap (2 lines each at 0.82 mm lines and 0.15 gap = 3.43 mm, print-tested as a very strong glued seam). Used instead of Lap_local_wall; ignored when the bin's own wall is already thicker.
Lap_local_wall_auto = false;
// Print lines in each finger (skin and tab) when Lap_local_wall_auto is on.
Lap_finger_lines = 2; // [1:1:4]
// Length of the gentle slope at each end of the local thickening (mm). The thickening is full thickness over the whole lap plus a little more, then fades out over this length so there is no abrupt step on the inner face of the wall.
Lap_wall_taper = 4; // [1:0.5:12]
// Walls thinner than this get a plain flat seam instead (each half of the lap would be too thin to print). 1.5 mm walls are marginal.
Lap_min_wall = 2; // [1:0.1:4]

/* [Slicer modifier for the joints] */
// What to render. "Bin" = the bin / parts. "Joint modifier" = only boxes around the joints of the part chosen by Part_to_render (1..n), placed exactly where that part sits. Export it as its own STL and add it in OrcaSlicer as a MODIFIER on that part (right click the part > Add modifier > Load...), then give the modifier its own slower wall speeds. Printing the joints slowly makes them fit like a short test print.
Output = "Bin"; // [Bin, Joint modifier]
// Extra margin around the joint in the modifier (mm).
Modifier_margin = 1.5; // [0:0.5:6]

/* [Joint test piece] */
// Render only a small test pair (wall ends at the first seam) instead of the bin. Print it to check the fit in a few minutes before committing to a long print.
Joint_test_piece = false;
// Length of each half of the test piece along the wall (mm).
Test_piece_length = 20; // [12:1:60]
// Depth of the test piece from the outer wall (mm). 0 = just the wall joint. About 30 also includes a floor key.
Test_piece_depth = 0; // [0:1:60]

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
stock_wall = d_wall + d_div/4;                 // measured: the stock outer wall under the lip is 1.25 mm (0.95 plus half the divider inset of the cutters)
wall_eff = max(Wall_thickness, stock_wall);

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
        if (lap_local) {
            for (c = cuts_x) at_seam(0, x_edge + c, 0) lap_local_walls(bin_ly);
            for (c = cuts_y) at_seam(1, y_edge + c, 0) lap_local_walls(bin_lx);
        }
    }
}

// ----- shared by the splitting and the joints -----
// Scoop (front wall of every compartment): a quarter circle of radius scoop * cavity height / 2, from cutouts.scad.
// Pockets must be cut up through it, because it is solid material above the floor.
scoop_r = (cut_cylinders || scoop <= 0) ? 0 : scoop * (depth > 0 ? depth : infill.z) / 2;
// Height of the scoop surface at distance t from the compartment's front face (0 if there is none).
function scoop_top(t) = (scoop_r <= 0 || t >= scoop_r) ? 0
    : BASE_HEIGHT + scoop_r - sqrt(max(scoop_r*scoop_r - (scoop_r - max(t, 0))*(scoop_r - max(t, 0)), 0));
// Front face (towards -y) of the compartment that contains position pos along y.
function front_face(pos, divs, wall_face) = max(concat([wall_face], [for (d = divs) if (d + div_eff/2 <= pos) d + div_eff/2]));
// Pocket starts at the inner face of the wall: the wall above must not block the slide-down.
yp0_wall = max(wall_eff, Joint_side_wall - Joint_outward);
jc = Joint_clearance;
div_stock = d_div/2;                            // stock divider thickness in this library version
div_eff = max(Divider_thickness, div_stock);
// divider lines (constant y for divy, constant x for divx), same equal spacing as bin_subdivide
function div_lines(n, total) = n > 1 ? [for (i=[1:n-1]) -total/2 + i*total/n] : [];
divs_y = cut_cylinders ? [] : div_lines(divy, infill.y);   // run along x
divs_x = cut_cylinders ? [] : div_lines(divx, infill.x);   // run along y

// ----- Lap (rabbet) seam: overlap of the inner half of the outer walls -----
// The seam plane is cut at u = 0 as usual. In the inner half of each outer wall the LOWER part (the one that is lowered into
// place, like the floor-key tongues) reaches forward over the higher part by lap_L with a tab whose underside is a 45 degree
// ramp, so it prints without supports and lands on the matching ramp in the notch of the higher part.
lap_k = Lap_clearance*sqrt(2);                               // ramp offset giving a perpendicular gap of Lap_clearance
lap_local_req = Lap_local_wall_auto ? 2*Lap_finger_lines*Line_width + Lap_clearance : Lap_local_wall;
lap_wall = lap_local_req > wall_eff + 0.01 ? lap_local_req : wall_eff;   // wall thickness at the lap (thicker than the bin's wall when Lap_local_wall is set)
// The tab is lowered into the notch from above. Its top at the start must stay under the stacking-lip support of the
// neighbouring part, whose underside rises 1:1 from bin_h + (lowest lip point) at the outer face.
lap_D = Floor_key_count > 0 ? max(Lap_drop, Floor_key_depth + 1) : Lap_drop;
lap_lipmin = min([for (p = STACKING_LIP) p.y]);              // lowest point of the lip support (below the wall top)
// The notch is cut up to just under the lip support at its depth, so no ledge of wall is left above it.
lap_ztop = bin_h + lap_lipmin + max(lap_wall/2 - Lap_clearance/2, d_wall + 0.02) - 0.2;
lap_lip_z = bin_h + lap_lipmin + max(lap_wall/2 - Lap_clearance/2, d_wall + 0.02) + Lap_clearance - Slide_margin;
lap_tt = min(z_liner_top, lap_lip_z - lap_D, lap_ztop - Slide_margin - lap_D);   // top of the tab
lap_Lmax = lap_tt - BASE_HEIGHT - 6 - lap_k;                 // keep at least 6 mm of tab height at its far end
lap_L = min(Lap_length, lap_Lmax);
lap_why = Split_mode == "Off" ? "no split" : Wall_joints ? "Wall_joints is on (turn it off)" : lap_wall < Lap_min_wall - 0.001 ? str("wall ", lap_wall, " mm is thinner than Lap_min_wall ", Lap_min_wall) : lap_L < 4 ? "the bin is too short" : "";
lap_on = Lap_seam && lap_why == "";
lap_local = lap_on && lap_wall > wall_eff + 0.01;               // the wall is thickened locally around each seam
lap_ext = lap_on ? lap_L : 0;                                // how far the tab of the lower part reaches over the higher one
lap_avail = lap_wall - Lap_clearance;                        // wall thickness shared by skin and tab
lap_beads = lap_avail/Line_width;                            // how many print lines fit
lap_fingers_ok = lap_avail >= 2*Lap_min_finger - 0.001;      // both fingers can reach Lap_min_finger
lap_skin_auto = lap_fingers_ok ? lap_avail/2                 // equal shares: skin and tab are both continuous with the wall loop
              : max(1, floor(lap_beads/2 + 0.001))*Line_width;   // thin wall: whole lines for the skin, the rest (the more fragile free tab) is larger
lap_Dn = Lap_skin > 0 ? min(Lap_skin, lap_avail - 0.5) : min(lap_skin_auto, lap_avail - 0.5);   // depth (from the outer face) to which the higher part keeps its wall
lap_Dt = lap_Dn + Lap_clearance;                             // depth at which the tab of the lower part starts
fk_edge = lap_on ? max(3, lap_wall + 1) : 3;                 // floor keys stay clear of the wall ends
lap_fil = lap_on ? max(0, min(Lap_end_fillet, lap_wall - lap_Dn)) : 0;   // end fillet size, limited to the wall depth under the skin
// Gusset on the cavity side of the tab root (see Lap_gusset)
gus_t = lap_on ? Lap_gusset : 0;
gus_on = gus_t > 0;
gus_half = Lap_gusset_length/2;
gus_reach = gus_on ? gus_half + gus_t : 0;                   // how far it reaches past the seam plane
gus_corner = (gus_on && gus_t < r_f2) ? r_f2 - sqrt(r_f2*r_f2 - (r_f2 - gus_t)*(r_f2 - gus_t)) : 0;   // compartment corner fillet at that depth
// a label tab on the back wall sits above this height at the wall face; the gusset is lowered in from lap_D above, so its
// top must stay that far below the tab's underside
gus_tab_z = bin_h - STACKING_LIP_SUPPORT_HEIGHT - TAB_SIZE.y - lap_D - 0.3;
function gus_top(tab_hit) = tab_hit ? min(lap_tt, gus_tab_z) : lap_tt;

// ----- split positions (mm from the low edge of the bin) -----
seam_extra = (Wall_joints || Floor_key_count > 0) ? Joint_depth : 0;   // how far a part sticks out past its seam (the tongue)
function to_mm(v) = Split_units == "mm" ? v : v*unit_mm;
function used(a) = [for (v=a) if (v > 0) to_mm(v)];
function auto_cuts(n_units, plate) =
    let(per = max(1, floor((plate - Plate_margin - max(seam_extra, lap_ext))/unit_mm)),
        n = ceil(n_units/per))
    n < 2 ? [] : [for (i=[1:n-1]) round(i*n_units/n)*unit_mm];
cuts_x_raw = Split_mode == "Off" ? [] : Split_mode == "Auto" ? auto_cuts(gridx, Build_plate_x)
         : used([Split_x1,Split_x2,Split_x3]);
cuts_y_raw = Split_mode == "Off" ? [] : Split_mode == "Auto" ? auto_cuts(gridy, Build_plate_y)
         : used([Split_y1,Split_y2,Split_y3]);
x_edge = -gridx*unit_mm/2;
y_edge = -gridy*unit_mm/2;
// A divider within reach of the tongue (or on the seam) would stand in the way of the slide-down. Such a seam is
// moved to the divider's face so that one part owns the whole divider (a shift of at most a few mm).
// The compartment's rounded vertical corners (radius r_f2) are solid too: at the tongue's distance from the wall
// (y_t, from the stock wall face) the corner fillet reaches corner_clear along the seam direction, so the seam goes that much further.
y_t = max(yp0_wall + jc - d_wall, 0);
corner_clear = y_t >= r_f2 ? 0 : r_f2 - sqrt(r_f2*r_f2 - (r_f2 - y_t)*(r_f2 - y_t));
// Without wall joints only a floor key pocket (or nothing) reaches into the next part, so the reach is shorter.
nudge_reach = max(Wall_joints ? Joint_depth + jc + 1.5 : (Floor_key_count > 0 ? Joint_depth + jc + 0.5 : 0), gus_on ? gus_reach + 0.5 : 0);
function nudge_seam(sw, divs) =
    let(hit = [for (d = divs) if (d - div_eff/2 < sw + nudge_reach && d + div_eff/2 > sw - 0.01) d])
    len(hit) == 0 ? sw : hit[0] + div_eff/2 + (Wall_joints ? corner_clear + 0.3 : (gus_on ? gus_corner + 0.3 : 0.1));
cuts_x = [for (c = cuts_x_raw) nudge_seam(x_edge + c, divs_x) - x_edge];
cuts_y = [for (c = cuts_y_raw) nudge_seam(y_edge + c, divs_y) - y_edge];
// region boundaries in world coordinates (outer entries reach past the bin)
bnd_x = concat([x_edge-10], [for (c=cuts_x) x_edge+c], [-x_edge+10]);
bnd_y = concat([y_edge-10], [for (c=cuts_y) y_edge+c], [-y_edge+10]);
nx = len(bnd_x)-1;
ny = len(bnd_y)-1;
// printed extent of a part along one axis
function ext_lo(b, i, lx) = i == 0 ? -lx/2 : b[i];
function ext_hi(b, i, n, lx) = i == n-1 ? lx/2 : b[i+1] + max(seam_extra, lap_ext);

assert(len([for (i=[0:len(cuts_x)-2]) if (cuts_x[i+1] <= cuts_x[i]) 1]) == 0, "Split_x positions must be ascending.");
assert(len([for (i=[0:len(cuts_y)-2]) if (cuts_y[i+1] <= cuts_y[i]) 1]) == 0, "Split_y positions must be ascending.");
assert(len([for (c=cuts_x) if (c >= gridx*unit_mm - 1) 1]) == 0, "A Split_x position is outside the bin.");
assert(len([for (c=cuts_y) if (c >= gridy*unit_mm - 1) 1]) == 0, "A Split_y position is outside the bin.");

if (Split_mode != "Off") {
    echo(str("Split into ", nx, " x ", ny, " = ", nx*ny, " part(s); X cuts at ", cuts_x, " mm, Y cuts at ", cuts_y, " mm"));
    if (cuts_x != cuts_x_raw || cuts_y != cuts_y_raw)
        echo(str("NOTE: a seam was moved just past a divider so the tongue can slide down clear of it and of the rounded corner. Requested X ", cuts_x_raw, ", Y ", cuts_y_raw, "; used X ", cuts_x, ", Y ", cuts_y, " (mm from the low edge)."));
    for (j=[0:ny-1], i=[0:nx-1]) {
        w = ext_hi(bnd_x,i,nx,bin_lx) - ext_lo(bnd_x,i,bin_lx);
        d = ext_hi(bnd_y,j,ny,bin_ly) - ext_lo(bnd_y,j,bin_ly);
        echo(str("Part ", j*nx+i+1, ": ", w, " x ", d, " mm", (w > Build_plate_x - Plate_margin || d > Build_plate_y - Plate_margin) ? "  <-- DOES NOT FIT the build plate with margin" : ""));
    }
}

// ===== Seam joints ===== //
// All sizes derived here. Local frame at a seam: u (x) = across the seam towards the higher part,
// v (y) = along the seam, which is the direction across the wall thickness.
dt_neck = Joint_neck;
joint_taper = Joint_depth*tan(Joint_angle);      // how much wider the dovetail gets towards its tip, per side
dt_tip = Joint_neck + 2*joint_taper;            // dovetail width at the tip
key_w = dt_tip + 2*Key_overhang;                // key width
pocket_w = key_w + 2*jc;                        // pocket width across the wall
pad = Joint_depth + jc + Joint_side_wall;       // half length of a bulge along the seam
// Stacking lip geometry (from upstream): the support under the lip slopes at 45 degrees down to
// min_y below the top of the wall. At distance y from the outer face its underside is at bin_h + lip_min_y + y.
lip_min_y = min([for (p = STACKING_LIP) p.y]);
lip_tip_y = STACKING_LIP_SIZE.x;
z_pf = BASE_HEIGHT + Joint_floor;               // pocket floor
// While being lowered, the tongue starts with its bottom at the pocket mouth, i.e. its top is a tongue
// height above it. That position must stay below the lip support above the pocket.
z_start_limit = yp0_wall < lip_tip_y ? bin_h + lip_min_y + yp0_wall - Slide_margin : bin_h + 100;
// Label tabs (on the back wall of a compartment) overhang the pocket as a wedge. Its underside rises at
// the slope of TAB_POLYGON from TAB_SIZE.y below the top of the cavity, measured from the stock wall's inner face.
tab_slope = TAB_POLYGON[3].y / TAB_POLYGON[3].x;
z_tab_limit = bin_h - STACKING_LIP_SUPPORT_HEIGHT - TAB_SIZE.y + tab_slope*(yp0_wall + jc - d_wall) - Slide_margin;
// Does any label tab overlap the x range [xa, xb] along the back wall?
function tab_in_range(xa, xb) =
    style_tab == 5 || cut_cylinders ? false :
    len([for (i=[0:max(divx,1)-1])
        let(w = infill.x/max(divx,1), e0 = -infill.x/2 + i*w, cw = w - div_stock,
            st = style_tab == 1 ? (i == 0 ? 2 : i == max(divx,1)-1 ? 4 : 3) : style_tab,
            tw = style_tab == 0 ? cw : min(TAB_WIDTH_NOMINAL, cw),
            lo = st == 2 ? e0 + div_stock/2 : st == 4 ? e0 + w - div_stock/2 - tw : e0 + w/2 - tw/2)
        if ((place_tab == 0 || i == 0) && xb + 1 > lo && xa - 1 < lo + tw) 1]) > 0;
// Joint height for a joint type: 0 = low wall, 1 = high wall, 2 = divider; tab_hit = a tab overhangs it.
function joint_top(tab_hit) =
    let(lim = (tab_hit && Joint_check_tabs) ? min(z_start_limit, z_tab_limit) : z_start_limit,
        hmax = min(z_liner_top - z_pf, (lim - z_pf)/2),
        h = Joint_height > 0 ? min(Joint_height, hmax) : hmax)
    z_pf + h;
z_jt = joint_top(false);                        // lip-limited joint top (low wall, dividers)
z_jt_tab = joint_top(true);                     // joint top under a label tab
joint_inward = yp0_wall - wall_eff + pocket_w + Joint_side_wall + Joint_inward_extra;   // bulge depth beyond the wall

assert(!Wall_joints || z_jt - z_pf >= Key_height + 3, str("Bin too short for the joint: tongue height ", z_jt - z_pf, " mm is less than Key_height + 3. Lower Key_height or use a taller bin."));
assert(Joint_outward <= 0.25, "Joint_outward must be at most 0.25 mm.");
if (Split_mode != "Off" && !Wall_joints)
    echo(str("Wall joints OFF: seams are flat along the walls", Floor_key_count > 0 ? str(", joined by up to ", Floor_key_count, " floor key(s) per seam. Glue the seam along the walls.") : ". No floor keys either, so glue the whole seam."));
if (Split_mode != "Off" && Lap_seam)
    echo(lap_on ? str("Lap seam ON: ", lap_L, " mm long", lap_L < Lap_length ? str(" (limited from ", Lap_length, " by the bin height)") : "", ", tab top at z ", lap_tt, " so it can be lowered ", lap_D, " mm into place",
                      ", wall ", lap_wall, " mm: the higher part keeps ", lap_Dn, " mm of the outer wall, the tab on the lower part is ", lap_wall - lap_Dt, " mm thick (about ", (lap_wall - lap_Dt)/Line_width, " print lines; skin ", lap_Dn/Line_width, "), glue gap ", Lap_clearance, " mm. Each lower part is up to ", lap_L, " mm longer.")
                : str("Lap seam NOT applied: ", lap_why, "."));
if (Split_mode != "Off" && lap_local)
    echo(str("Lap local wall ON: the wall is ", lap_wall, " mm for ", 2*lap_loc_A, " mm around each seam (", wall_eff, " mm elsewhere), fading out over ", Lap_wall_taper, " mm at each end; the inner face moves in by ", lap_wall - wall_eff, " mm."));
if (Split_mode != "Off" && lap_on && Lap_min_finger > 0) {
    fs = lap_Dn; ft = lap_wall - lap_Dt;
    if (fs < Lap_min_finger - 0.001 || ft < Lap_min_finger - 0.001)
        echo(str("WARNING lap seam: skin ", fs, " mm and tab ", ft, " mm, but fingers thinner than Lap_min_finger (", Lap_min_finger, " mm) print as a separate loose bead and can snap off at the root. ",
                 "Use Lap_local_wall (or Wall_thickness) of at least ", 2*Lap_min_finger + Lap_clearance, " mm (now ", lap_wall, ")."));
    else
        echo(str("Lap fingers OK: skin ", fs, " mm and tab ", ft, " mm are both at least Lap_min_finger (", Lap_min_finger, " mm)."));
}
if (Split_mode != "Off" && Lap_end_fillet > 0)
    echo(lap_on ? str("Lap end fillet ON: ", lap_fil, " mm", lap_fil < Lap_end_fillet ? str(" (limited from ", Lap_end_fillet, " by the wall depth under the skin)") : "", ". The skin of the higher part thickens over ", lap_fil, " mm into the wall at the end of the notch.")
                : "Lap end fillet NOT applied: the lap seam is not active.");
if (Split_mode != "Off" && Lap_gusset > 0)
    echo(gus_on ? str("Lap gusset ON: ", gus_t, " mm into the cavity, ", Lap_gusset_length, " mm long plus ", gus_t, " mm chamfers, tab root becomes about ", lap_wall - lap_Dt + gus_t, " mm thick (", (lap_wall - lap_Dt + gus_t)/Line_width, " print lines).")
                      : "Lap gusset NOT applied: the lap seam is not active.");
if (Split_mode != "Off" && Wall_joints)
    echo(str("Seam joint: tongue ", z_jt - z_pf, " mm tall (z ", z_pf, " to ", z_jt, "), ",
             (style_tab != 5 && !cut_cylinders && Joint_check_tabs) ? str("under a label tab ", z_jt_tab - z_pf, " mm, ") : "",
             "key ", key_w, " wide, pocket ", pocket_w, " wide. Bulge reaches ", joint_inward,
             " mm into the interior beyond the wall (", wall_eff, " mm). Play along the seam: ", Joint_clearance/tan(Joint_angle), " mm."));


// A joint is [pocket centre v, bulge v0, bulge v1, chamfer at v0, chamfer at v1, joint top z].
// zc = height to which the pocket is cut: through the scoop where one overhangs it, else just above the joint top.
function wall_joint_lo(L, zj, zc) =
    let(ps = -L/2 + yp0_wall, v1 = ps + pocket_w + Joint_side_wall + Joint_inward_extra)
    [ps + pocket_w/2, -L/2 - Joint_outward, v1, min(Joint_chamfer, max(Joint_outward, 0.001)), Joint_chamfer, zj, zc];
function wall_joint_hi(L, zj, zc) =
    let(ps = L/2 - yp0_wall - pocket_w, v0 = ps - Joint_side_wall - Joint_inward_extra)
    [ps + pocket_w/2, v0, L/2 + Joint_outward, Joint_chamfer, min(Joint_chamfer, max(Joint_outward, 0.001)), zj, zc];
function div_joint(d, zj, zc) =
    let(ps = d - div_eff/2 + max(div_eff, Joint_side_wall), v1 = ps + pocket_w + Joint_side_wall + Joint_inward_extra)
    [ps + pocket_w/2, d - div_eff/2, v1, 0.001, Joint_chamfer, zj, zc];
// Joints for one seam segment (one part's edge). lo/hi = segment bounds along the seam, first/last = it
// contains the bin's low/high outer wall, L = bin size along the seam, divs = divider lines crossing it,
// tab_hit = a label tab overhangs the high wall's joint (only possible on a seam that crosses the back wall).
// All tongues of a part go in together, so every joint on the segment gets the same height: the lower one when a tab overhangs.
// ty = distance of a Y seam from the front face of the compartment it enters (-1 for an X seam): the scoop there
// is the same for every joint on the seam. For an X seam the scoop only matters beside the low wall and dividers.
function seam_joints(lo, hi, first, last, L, divs, tab_hit = false, ty = -1) =
    !Wall_joints ? [] :
    let(zj = (last && tab_hit) ? z_jt_tab : z_jt,
        zc = function(t) max(zj + 2, scoop_top(t) + 1),
        tl = ty >= 0 ? ty : yp0_wall + jc - d_wall,
        td = ty >= 0 ? ty : max(div_eff, Joint_side_wall) - div_eff + jc,
        th = ty >= 0 ? ty : 1e9)
    concat(
    first ? [wall_joint_lo(L, zj, zc(tl))] : [],
    Divider_joints ? [for (d = divs) let(j = div_joint(d, zj, zc(td)))
        if (j[1] >= lo + 3 && j[2] <= hi - 3 && j[2] < L/2 - wall_eff - 3) j] : [],
    last ? [wall_joint_hi(L, zj, zc(th))] : []);
// Joints on the seam at world position s: an X seam (axis 0, plane x = s) for row cj, or a Y seam (axis 1) for column ci.
function joints_x(s, cj) = seam_joints(bnd_y[cj], bnd_y[cj+1], cj == 0, cj == ny-1, bin_ly, divs_y,
                                       tab_in_range(s - 1, s + Joint_depth + jc + 1));
function joints_y(s, ci) = seam_joints(bnd_x[ci], bnd_x[ci+1], ci == 0, ci == nx-1, bin_lx, divs_x, false,
                                       max(s - front_face(s, divs_y, -bin_ly/2 + d_wall), 0));

// Bulge block around a joint (local frame, centred on the seam): chamfered, flat seam faces are made
// by cropping to the part, so a bulge spans both sides of the seam.
module joint_bulge(j) {
    c0 = max(j[3], 0.001); c1 = max(j[4], 0.001); ct = max(min(Joint_chamfer, 1), 0.2);
    z0 = BASE_HEIGHT - 0.5; z_jt = j[5];
    P = [[-pad, j[1]+c0],[-pad+c0, j[1]],[pad-c0, j[1]],[pad, j[1]+c0],
         [pad, j[2]-c1],[pad-c1, j[2]],[-pad+c1, j[2]],[-pad, j[2]-c1]];
    hull() {
        translate([0,0,z0]) linear_extrude(z_jt - ct - z0) polygon(P);
        translate([0,0,z_jt - ct]) linear_extrude(ct) offset(delta=-ct) polygon(P);
    }
}
module dovetail2d(c, nk, tp, depth) {
    offset(delta=c) polygon([[-0.5,-nk/2],[0,-nk/2],[depth,-tp/2],[depth,tp/2],[0,nk/2],[-0.5,nk/2]]);
}
module key2d(c, kw, depth) {
    offset(delta=c) translate([-0.5,-kw/2]) square([depth+0.5, kw]);
}
// Tongue (carried by the lower part), local frame with the pocket centre at v = 0.
module joint_male(z_jt) {
    translate([0,0,z_pf+jc]) linear_extrude(z_jt - Key_height - (z_pf+jc) + 0.01) dovetail2d(0, dt_neck, dt_tip, Joint_depth);
    translate([0,0,z_jt-Key_height]) linear_extrude(Key_height) key2d(0, key_w, Joint_depth);
}
// Pocket (in the neighbouring part): open at the top, closed at the bottom.
module joint_female(z_jt, z_cut) {
    translate([0,0,z_pf]) linear_extrude(z_jt - Key_height - z_pf + 0.01) dovetail2d(jc, dt_neck, dt_tip, Joint_depth);
    // key section: its bottom (the ledge) is Ledge_clearance below the key's underside
    translate([0,0,z_jt-Key_height-Ledge_clearance]) linear_extrude(z_cut - (z_jt - Key_height - Ledge_clearance)) key2d(jc, key_w, Joint_depth);
}
// Floor key: dovetail prism set into the floor, same slide-down direction, flush with the floor top.
fk_tip = Floor_key_width;
fk_neck = Floor_key_width*0.6;
z_fk0 = BASE_HEIGHT - Floor_key_depth;
module floor_key_male() {
    translate([0,0,z_fk0+jc]) linear_extrude(Floor_key_depth - jc) dovetail2d(0, fk_neck, fk_tip, Joint_depth);
}
module floor_key_female(z_cut) {
    translate([0,0,z_fk0]) linear_extrude(z_cut - z_fk0) dovetail2d(jc, fk_neck, fk_tip, Joint_depth);
}
// Height to cut a floor key pocket to: through the scoop that overhangs it, else a little above the floor.
function fk_cut_top(t) = max(z_fk0 + Floor_key_depth + 3, scoop_top(t) + 1);
// Grid-cell centres along a seam segment that are clear of bulges, dividers and crossing seams.
function floor_keys(lo, hi, first, last, L, ncell, divs, joints) =
    let(c0 = -L/2 - 0.25,   // low edge of the cell grid along the seam
        ok = [for (k=[0:ncell-1]) let(c = c0 + (k+0.5)*unit_mm)
            if (c - fk_tip/2 >= lo + fk_edge && c + fk_tip/2 <= hi - fk_edge
                && len([for (j = joints) if (c + fk_tip/2 + 2 > j[1] && c - fk_tip/2 - 2 < j[2]) 1]) == 0
                && len([for (d = divs) if (abs(c - d) < div_eff/2 + fk_tip/2 + 2) 1]) == 0) c],
        m = len(ok), n = min(Floor_key_count, m))
    n == 0 ? [] : [for (k=[0:n-1]) ok[floor((k+0.5)*m/n)]];

// Place children in a seam frame: axis 0 = seam at x = s, axis 1 = seam at y = s (axes swapped).
module at_seam(axis, s, v) {
    if (axis == 0) translate([s, v, 0]) children();
    else translate([0, s, 0]) multmatrix([[0,1,0,0],[1,0,0,0],[0,0,1,0],[0,0,0,1]]) translate([0, v, 0]) children();
}

// Prism along v (the direction across the wall) between va and vb, from a polygon in (u, z).
module lap_prism(pts, va, vb) { translate([0, vb, 0]) rotate([90, 0, 0]) linear_extrude(vb - va) polygon(pts); }
// Region the LOWER part takes from the higher part's territory: the inner half of the wall ends, above a 45 degree ramp.
module lap_tab_region(Lb, first, last) {
    pts = [[-0.02, BASE_HEIGHT + lap_k - 0.02], [lap_L, BASE_HEIGHT + lap_k + lap_L], [lap_L, lap_tt], [-0.02, lap_tt]];
    if (lap_fil > 0) {
        for (w = [[last, true], [first, false]]) if (w[0])
            intersection() { lap_prism(pts, -Lb, Lb); lap_plan_extrude(Lb, w[1]) lap_tab_plan(); }
    } else {
        if (last)  lap_prism(pts, Lb/2 - lap_wall - 0.02, Lb/2 - lap_Dt);
        if (first) lap_prism(pts, -Lb/2 + lap_Dt, -Lb/2 + lap_wall + 0.02);
    }
}
// Region removed from the HIGHER part: the matching notch with the ramp floor, Lap_clearance larger on every face.
module lap_notch_region(Lb, first, last) {
    c = Lap_clearance;
    pts = [[-0.02, BASE_HEIGHT - 0.02], [lap_L + c, BASE_HEIGHT + lap_L + c], [lap_L + c, lap_ztop], [-0.02, lap_ztop]];
    if (lap_fil > 0) {
        for (w = [[last, true], [first, false]]) if (w[0])
            intersection() {
                lap_prism(pts, -Lb, Lb);
                lap_plan_extrude(Lb, w[1]) intersection() { lap_notch_plan(); translate([-0.02, lap_Dn]) square([lap_L + c + 1, lap_wall + 0.02 - lap_Dn]); }
            }
    } else {
        if (last)  lap_prism(pts, Lb/2 - lap_wall - 0.02, Lb/2 - lap_Dn);
        if (first) lap_prism(pts, -Lb/2 + lap_Dn, -Lb/2 + lap_wall + 0.02);
    }
}

// Plan shapes in (u, d): u across the seam, d = depth from the outer face of the wall. Used when the end fillet is on.
// The notch (removed from the higher part) is the inner part of the wall, ending in a 45 degree chamfer next to the skin.
module lap_notch_plan() {
    Le = lap_L + Lap_clearance; f = lap_fil;
    polygon([[-50, lap_Dn], [Le - f, lap_Dn], [Le, lap_Dn + f], [Le, lap_wall + 50], [-50, lap_wall + 50]]);
}
// The tab (added to the lower part) is the notch pulled in by the glue gap on every face.
module lap_tab_plan() {
    intersection() {
        offset(delta = -Lap_clearance) lap_notch_plan();
        translate([-0.02, lap_Dt - 1]) square([lap_L + 0.02 + 1, lap_wall + 0.02 - lap_Dt + 1]);
    }
}
// Put 2D (u, d) children into the wall frame of the high wall (last) or the low wall (first) and extrude them tall.
module lap_plan_extrude(Lb, last) {
    translate([0, last ? Lb/2 : -Lb/2, -1]) linear_extrude(200) { if (last) mirror([0, 1]) children(); else children(); }
}

// Gusset in a local frame: u across the seam, w = distance into the cavity from the wall's inner face, z up.
// c = 0 gives the gusset; c = Lap_clearance gives the matching trim of the neighbouring part.
module lap_gusset_local(c, gz) {
    t = gus_t;
    plan = [[-gus_half - t, -0.05], [-gus_half, t], [gus_half, t], [gus_half + t, -0.05]];
    prof = [[-60, BASE_HEIGHT - 0.02], [-0.02, BASE_HEIGHT - 0.02], [-0.02, BASE_HEIGHT + lap_k - 0.02],
            [60, BASE_HEIGHT + lap_k + 60], [60, gz], [-60, gz]];
    intersection() {
        translate([0, 0, -1]) linear_extrude(200) offset(delta = c) polygon(plan);
        translate([0, t + 2 + c, 0]) rotate([90, 0, 0]) linear_extrude(t + 3 + 2*c) offset(delta = c) polygon(prof);
    }
}
// Both wall ends of one seam; gz_last = top of the gusset on the high wall (lower under a label tab).
module lap_gusset(Lb, first, last, c, gz_last) {
    if (last)  translate([0, Lb/2 - lap_wall, 0]) mirror([0, 1, 0]) lap_gusset_local(c, gz_last);
    if (first) translate([0, -Lb/2 + lap_wall, 0]) lap_gusset_local(c, lap_tt);
}

// Local thickening of the outer walls around a lap seam (see Lap_local_wall). Plan in (u, d): u across the seam, d = depth from
// the outer face. It is added to the unsplit bin, so both parts get their share and the lap, tab and gusset sit on it.
lap_loc_A = lap_L + Lap_clearance + max(3, gus_reach + 1.5);   // half length of the full-thickness stretch: 3 mm of full wall beyond the notch end
module lap_local_plan() {
    A = lap_loc_A; T = Lap_wall_taper;
    polygon([[-A - T, wall_eff - 0.05], [-A - T, wall_eff], [-A, lap_wall], [A, lap_wall], [A + T, wall_eff], [A + T, wall_eff - 0.05]]);
}
module lap_local_walls(Lb) {
    intersection() {
        union() {
            for (last = [true, false]) lap_plan_extrude(Lb, last) lap_local_plan();
        }
        translate([-500, -500, BASE_HEIGHT]) cube([1000, 1000, z_liner_top - BASE_HEIGHT]);
    }
}

// ----- one part of the split bin (ci = column, cj = row) -----
module bin_part(ci, cj) {
    x0 = bnd_x[ci];  x1 = bnd_x[ci+1];
    y0 = bnd_y[cj];  y1 = bnd_y[cj+1];
    jxr = joints_x(x1, cj);  jxl = joints_x(x0, cj);   // joints on the X seams at this part's high / low x side
    jyt = joints_y(y1, ci);  jyb = joints_y(y0, ci);   // joints on the Y seams at this part's high / low y side
    fxr = floor_keys(y0, y1, cj == 0, cj == ny-1, bin_ly, gridy, divs_y, jxr);
    fxl = floor_keys(y0, y1, cj == 0, cj == ny-1, bin_ly, gridy, divs_y, jxl);
    fyt = floor_keys(x0, x1, ci == 0, ci == nx-1, bin_lx, gridx, divs_x, jyt);
    fyb = floor_keys(x0, x1, ci == 0, ci == nx-1, bin_lx, gridx, divs_x, jyb);
    difference() {
        union() {
            intersection() {
                union() {
                    bin_full();
                    // bulges on both sides of each seam; cropped to this part below
                    if (ci < nx-1) for (j=jxr) at_seam(0, x1, 0) joint_bulge(j);
                    if (ci > 0)    for (j=jxl) at_seam(0, x0, 0) joint_bulge(j);
                    if (cj < ny-1) for (j=jyt) at_seam(1, y1, 0) joint_bulge(j);
                    if (cj > 0)    for (j=jyb) at_seam(1, y0, 0) joint_bulge(j);
                }
                union() {
                    translate([x0, y0, -1]) cube([x1-x0, y1-y0, 500]);
                    // lap tabs: this part reaches forward over the next part along the inner half of the walls
                    if (lap_on && ci < nx-1) at_seam(0, x1, 0) lap_tab_region(bin_ly, cj == 0, cj == ny-1);
                    if (lap_on && cj < ny-1) at_seam(1, y1, 0) lap_tab_region(bin_lx, ci == 0, ci == nx-1);
                }
            }
            // gussets: thicken the root of this part's lap tabs on the cavity side
            if (gus_on && ci < nx-1) at_seam(0, x1, 0) lap_gusset(bin_ly, cj == 0, cj == ny-1, 0, gus_top(tab_in_range(x1 - gus_reach, x1 + gus_reach)));
            if (gus_on && cj < ny-1) at_seam(1, y1, 0) lap_gusset(bin_lx, ci == 0, ci == nx-1, 0, lap_tt);
            // tongues reaching into the next part
            if (ci < nx-1) for (j=jxr) at_seam(0, x1, j[0]) joint_male(j[5]);
            if (cj < ny-1) for (j=jyt) at_seam(1, y1, j[0]) joint_male(j[5]);
            if (ci < nx-1) for (v=fxr) at_seam(0, x1, v) floor_key_male();
            if (cj < ny-1) for (v=fyt) at_seam(1, y1, v) floor_key_male();
        }
        // lap notches: the inner half of the wall ends, where the previous part's tab lies
        if (lap_on && ci > 0) at_seam(0, x0, 0) lap_notch_region(bin_ly, cj == 0, cj == ny-1);
        if (lap_on && cj > 0) at_seam(1, y0, 0) lap_notch_region(bin_lx, ci == 0, ci == nx-1);
        // trim for the previous part's gussets
        if (gus_on && ci > 0) at_seam(0, x0, 0) lap_gusset(bin_ly, cj == 0, cj == ny-1, Lap_clearance, gus_top(tab_in_range(x0 - gus_reach, x0 + gus_reach)));
        if (gus_on && cj > 0) at_seam(1, y0, 0) lap_gusset(bin_lx, ci == 0, ci == nx-1, Lap_clearance, lap_tt);
        // pockets for the previous part's tongues
        if (ci > 0) for (j=jxl) at_seam(0, x0, j[0]) joint_female(j[5], j[6]);
        if (cj > 0) for (j=jyb) at_seam(1, y0, j[0]) joint_female(j[5], j[6]);
        if (ci > 0) for (v=fxl) at_seam(0, x0, v) floor_key_female(fk_cut_top(v - fk_tip/2 - front_face(v, divs_y, -bin_ly/2 + d_wall)));
        if (cj > 0) for (v=fyb) at_seam(1, y0, v) floor_key_female(fk_cut_top(max(y0 - front_face(y0, divs_y, -bin_ly/2 + d_wall), 0)));
    }
}

// Boxes around the joints of one part (see Output = "Joint modifier"). Same frames as bin_part.
module part_modifier(ci, cj) {
    x0 = bnd_x[ci];  x1 = bnd_x[ci+1];
    y0 = bnd_y[cj];  y1 = bnd_y[cj+1];
    m = Modifier_margin;
    jxr = joints_x(x1, cj);  jxl = joints_x(x0, cj);
    jyt = joints_y(y1, ci);  jyb = joints_y(y0, ci);
    fxr = floor_keys(y0, y1, cj == 0, cj == ny-1, bin_ly, gridy, divs_y, jxr);
    fxl = floor_keys(y0, y1, cj == 0, cj == ny-1, bin_ly, gridy, divs_y, jxl);
    fyt = floor_keys(x0, x1, ci == 0, ci == nx-1, bin_lx, gridx, divs_x, jyt);
    fyb = floor_keys(x0, x1, ci == 0, ci == nx-1, bin_lx, gridx, divs_x, jyb);
    module wall_box(j) translate([-pad-m, j[1]-m, 0]) cube([2*pad+2*m, j[2]-j[1]+2*m, j[5]+m]);
    module key_box() translate([-pad-m, -fk_tip/2-m, 0]) cube([2*pad+2*m, fk_tip+2*m, BASE_HEIGHT+m]);
    if (ci < nx-1) for (j=jxr) at_seam(0, x1, 0) wall_box(j);
    if (ci > 0)    for (j=jxl) at_seam(0, x0, 0) wall_box(j);
    if (cj < ny-1) for (j=jyt) at_seam(1, y1, 0) wall_box(j);
    if (cj > 0)    for (j=jyb) at_seam(1, y0, 0) wall_box(j);
    if (ci < nx-1) for (v=fxr) at_seam(0, x1, v) key_box();
    if (ci > 0)    for (v=fxl) at_seam(0, x0, v) key_box();
    if (cj < ny-1) for (v=fyt) at_seam(1, y1, v) key_box();
    if (cj > 0)    for (v=fyb) at_seam(1, y0, v) key_box();
}

// Test piece: the two halves at the first seam, cropped to a short stretch along the wall, laid side by side for printing.
module test_half(ci, cj, lo_side) {
    sx = nx > 1;                       // use the first X seam if there is one, else the first Y seam
    seam = sx ? bnd_x[1] : bnd_y[1];
    depth = Test_piece_depth > 0 ? Test_piece_depth : joint_inward + wall_eff + Joint_outward + 6;
    tlen = max(Test_piece_length, lap_ext + 6);
    a = lo_side ? seam - tlen : seam;
    b = lo_side ? seam + max(Joint_depth, lap_ext) + 0.01 : seam + tlen;
    zt = lap_on ? lap_ztop + 2 : max(z_jt, z_jt_tab) + 4;
    intersection() {
        bin_part(ci, cj);
        if (sx) translate([a, -bin_ly/2 - 2, -1]) cube([b-a, depth + 2, zt]);
        else    translate([-bin_lx/2 - 2, a, -1]) cube([depth + 2, b-a, zt]);
    }
}

if (Joint_test_piece) {
    assert(Split_mode != "Off" && (nx > 1 || ny > 1), "Joint_test_piece needs a split: set Split_mode to Auto or Manual and make sure at least one seam exists.");
    // the two halves next to each other, with a gap
    test_half(0, 0, true);
    if (nx > 1) translate([Explode_gap + max(Test_piece_length, lap_ext + 6) + max(Joint_depth, lap_ext), 0, 0]) test_half(1, 0, false);
    else translate([0, Explode_gap + max(Test_piece_length, lap_ext + 6) + max(Joint_depth, lap_ext), 0]) test_half(0, 1, false);
} else if (Output == "Joint modifier") {
    assert(Split_mode != "Off" && Part_to_render > 0 && Part_to_render <= nx*ny, "Output = Joint modifier needs Split_mode Auto/Manual and Part_to_render set to one part (1 to the number of parts).");
    for (j=[0:ny-1], i=[0:nx-1]) if (j*nx+i+1 == Part_to_render) {
        cx = (ext_lo(bnd_x,i,bin_lx) + ext_hi(bnd_x,i,nx,bin_lx))/2;
        cy = (ext_lo(bnd_y,j,bin_ly) + ext_hi(bnd_y,j,ny,bin_ly))/2;
        translate([-cx, -cy, 0]) part_modifier(i, j);
    }
} else if (Split_mode == "Off" || Part_to_render == 0) {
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
