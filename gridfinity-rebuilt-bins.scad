include <gridfinity-rebuilt-utility.scad>

// ===== MODIFICATIONS ===== //
/*
 Modified 2026-11-28 / 2026-11-29 by Jeff Feige + claude-sonnet-5-5.
 Based on kennetek's gridfinity-rebuilt-openscad (original comments and attribution below are kept).
 The unmodified file is kept as gridfinity-rebuilt-bins.scad.before-split-joint-edit.
 With splitting off and default wall/divider settings, the output matches the original.

 Features added:
 - Wall_thickness / Divider_thickness: thicker outer walls and (divx/divy) dividers. Growth is inward only, so the
   external Gridfinity footprint is unchanged; the wall liner stops 5 mm below the stacking lip.
 - Splitting for build plate (Split_mode Off/Auto/Manual, Build_plate_x/y, Plate_margin): auto-split on grid lines
   into the fewest even parts, or manual cut positions in grid units (fractions allowed) or mm, up to 3 per axis.
 - Part_to_render: 0 = assembled, -1 = coloured preview with Explode_gap separation, 1..n = one part ready to print.
   Console reports each part's size and warns if it does not fit the plate.
 - Slide-together seam joint: dovetail with a rectangular key at the top (ledge/hard stop), built as a small chamfered
   bulge on each wall end (Joint_outward uses the 0.25 mm per-side gap, Joint_inward intrudes into the interior,
   Joint_chamfer). The cavity stays open across the seam and the overall length is unchanged. Also placed at dividers
   that cross a seam. Fit controlled by Joint_clearance, Joint_taper, Key_height, Key_overhang, Joint_side_wall.
 - Optional floor keys (Floor_key_count, Floor_key_bottom, Floor_key_width): dovetail tongues set flush into the floor.

 Change history (snapshot files in this folder): split-joint, open-seam, floor-key, wall-joint, chamfer-bulge, attribution.
*/

// ===== INFORMATION ===== //
/*
 IMPORTANT: rendering will be better for analyzing the model if fast-csg is enabled. As of writing, this feature is only available in the development builds and not the official release of OpenSCAD, but it makes rendering only take a couple seconds, even for comically large bins. Enable it in Edit > Preferences > Features > fast-csg
 the magnet holes can have an extra cut in them to make it easier to print without supports
 tabs will automatically be disabled when gridz is less than 3, as the tabs take up too much space
 base functions can be found in "gridfinity-rebuilt-utility.scad"
 examples at end of file

 BIN HEIGHT
 the original gridfinity bins had the overall height defined by 7mm increments
 a bin would be 7*u millimeters tall
 the lip at the top of the bin (3.8mm) added onto this height
 The stock bins have unit heights of 2, 3, and 6:
 Z unit 2 -> 7*2 + 3.8 -> 17.8mm
 Z unit 3 -> 7*3 + 3.8 -> 24.8mm
 Z unit 6 -> 7*6 + 3.8 -> 45.8mm

https://github.com/kennetek/gridfinity-rebuilt-openscad

*/

// ===== PARAMETERS ===== //

/* [Setup Parameters] */
$fa = 8;
$fs = 0.25;

/* [General Settings] */
// number of bases along x-axis
gridx = 3;
// number of bases along y-axis
gridy = 2;
// bin height. See bin height information and "gridz_define" below.
gridz = 6;

/* [Linear Compartments] */
// number of X Divisions (set to zero to have solid bin)
divx = 0;
// number of Y Divisions (set to zero to have solid bin)
divy = 0;

/* [Cylindrical Compartments] */
// number of cylindrical X Divisions (mutually exclusive to Linear Compartments)
cdivx = 0;
// number of cylindrical Y Divisions (mutually exclusive to Linear Compartments)
cdivy = 0;
// orientation
c_orientation = 2; // [0: x direction, 1: y direction, 2: z direction]
// diameter of cylindrical cut outs
cd = 10;
// cylinder height
ch = 1;
// spacing to lid
c_depth = 1;

/* [Height] */
// determine what the variable "gridz" applies to based on your use case
gridz_define = 0; // [0:gridz is the height of bins in units of 7mm increments - Zack's method,1:gridz is the internal height in millimeters, 2:gridz is the overall external height of the bin in millimeters]
// overrides internal block height of bin (for solid containers). Leave zero for default height. Units: mm
height_internal = 0;
// snap gridz height to nearest 7mm increment
enable_zsnap = false;

/* [Features] */
// the type of tabs
style_tab = 1; //[0:Full,1:Auto,2:Left,3:Center,4:Right,5:None]
// how should the top lip act
style_lip = 0; //[0: Regular lip, 1:remove lip subtractively, 2: remove lip and retain height]
// scoop weight percentage. 0 disables scoop, 1 is regular scoop. Any real number will scale the scoop.
scoop = 1; //[0:0.1:1]
// only cut magnet/screw holes at the corners of the bin to save uneccesary print time
only_corners = false;

/* [Base] */
style_hole = 4; // [0:no holes, 1:magnet holes only, 2: magnet and screw holes - no printable slit, 3: magnet and screw holes - printable slit, 4: Gridfinity Refined hole - no glue needed]
// number of divisions per 1 unit of base along the X axis. (default 1, only use integers. 0 means automatically guess the right division)
div_base_x = 0;
// number of divisions per 1 unit of base along the Y axis. (default 1, only use integers. 0 means automatically guess the right division)
div_base_y = 0;



/* [Wall thickness] */
// Extra outer wall thickness in mm (total thickness, 0 = stock wall of ~0.95 mm). Grows INWARD only, so the outside stays on the Gridfinity grid. Stops below the stacking lip so stacking is unaffected.
Wall_thickness = 0; // [0:0.1:6]
// Divider thickness in mm for the Linear Compartments (divx/divy) layout (0 = stock 1.2 mm). Grows equally to both sides of each divider.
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
// -1 = preview of all parts, slightly separated and coloured per part (default); 0 = assembled bin, 100 % closed; 1..n = one part centred on the origin, ready to print (parts are numbered left to right, then front to back).
Part_to_render = -1; // [-1:1:40]
// Gap between parts in the preview (mm).
Explode_gap = 6; // [0:1:50]

/* [Seam joint (slide-together dovetail with key)] */
// The cavity stays fully open across a seam. Each joint is a small bulge on the wall end: it uses the free gap outside the bin and adds a little inside. Everything else is unchanged and the overall length is not changed.
// How far the joint bulge sticks out beyond the outer wall into the 0.25 mm per-side gap Gridfinity leaves (mm). Keep at or below 0.25 so bins still fit side by side.
Joint_outward = 0.2; // [0:0.05:0.25]
// How far the joint bulge intrudes into the interior (mm).
Joint_inward = 2; // [0.5:0.1:4]
// Chamfer on the protruding edges of the bulge, inside and outside (mm; limited to the bulge size).
Joint_chamfer = 1; // [0:0.1:2]
// Material left beside the female pocket on each side (mm).
Joint_side_wall = 0.6; // [0.4:0.1:2]
// How far the dovetail tongue protrudes into the neighbouring part (mm).
Joint_depth = 3; // [1.5:0.1:8]
// How much narrower the dovetail neck is than its tip, per side (mm). This is what locks the joint.
Joint_taper = 0.25; // [0.1:0.05:2]
// Height of the rectangular key at the top (mm). It sits on a ledge for a hard stop and a flush top.
Key_height = 4; // [2:0.5:10]
// How much wider the key is than the dovetail tip, per side (mm). This is the ledge width.
Key_overhang = 0.3; // [0.1:0.05:3]
// Clearance between male and female (mm). Tune to your printer; 0.15 to 0.3 is typical.
Joint_clearance = 0.2; // [0:0.05:0.6]
// Material kept behind the female pocket (mm).
Joint_back_wall = 1.2; // [0.8:0.1:4]
// Floor keys per seam segment (0 = off). Dovetail tongues set into the floor, same slide-down direction as the wall joints, top flush with the floor. They sit at grid-cell centres, clear of the magnet holes, and add no height inside the bin.
Floor_key_count = 0; // [0:1:6]
// Bottom of the floor key (mm above the bin's underside). Must stay above the base profile; raise it if the floor key breaks through the underside.
Floor_key_bottom = 1.5; // [0.8:0.1:4]
// Width of the floor key at its tip (mm).
Floor_key_width = 8; // [4:0.5:20]

// ===== IMPLEMENTATION ===== //
// 2026-11-28 (Jeff Feige + claude-sonnet-5-5): build-plate splitting with slide-together
// dovetail joints, inward wall/divider thickening, floor keys. See MODIFICATIONS at the top. Original: .scad.before-split-joint-edit

bin_dh = height(gridz, gridz_define, style_lip, enable_zsnap); // $dh of the bin
z_top = h_base + bin_dh;          // top of the dividers (stock behaviour)
z_liner_top = z_top - 5;          // wall liner stops below the stacking lip
bin_lx = gridx*l_grid - 0.5;      // outer size of the bin
bin_ly = gridy*l_grid - 0.5;
jc = Joint_clearance;
wall_eff = max(Wall_thickness, d_wall);          // actual outer wall thickness
Tw = Joint_outward + wall_eff + Joint_inward;   // total thickness of the joint bulge at an outer wall
// Dovetail dimensions for a bulge of thickness T (pocket across the bulge, key inside it, dovetail inside the key).
function pocket_of(T) = T - 2*Joint_side_wall;
function key_of(T) = pocket_of(T) - 2*jc;
function tip_of(T) = key_of(T) - 2*Key_overhang;
function neck_of(T) = tip_of(T) - 2*Joint_taper;
z_jt = z_liner_top;                            // top of joints: just below the stacking lip
pad_half = Joint_depth + jc + Joint_back_wall; // half thickness of a joint pad

// ----- split positions (mm from the low edge) -----
function to_mm(v) = Split_units == "mm" ? v : v*l_grid;
function used(a) = [for (v=a) if (v > 0) to_mm(v)];
function auto_cuts(n_units, plate) =
    let(per = max(1, floor((plate - Plate_margin - Joint_depth)/l_grid)),
        n = ceil(n_units/per))
    n < 2 ? [] : [for (i=[1:n-1]) round(i*n_units/n)*l_grid];
cuts_x = Split_mode == "Off" ? [] : Split_mode == "Auto" ? auto_cuts(gridx, Build_plate_x)
         : used([Split_x1,Split_x2,Split_x3]);
cuts_y = Split_mode == "Off" ? [] : Split_mode == "Auto" ? auto_cuts(gridy, Build_plate_y)
         : used([Split_y1,Split_y2,Split_y3]);
x_edge = -gridx*l_grid/2;
y_edge = -gridy*l_grid/2;
// region boundaries in world coordinates (outer entries reach past the bin)
bnd_x = concat([x_edge-10], [for (c=cuts_x) x_edge+c], [-x_edge+10]);
bnd_y = concat([y_edge-10], [for (c=cuts_y) y_edge+c], [-y_edge+10]);
nx = len(bnd_x)-1;
ny = len(bnd_y)-1;
// printed extent of a part along one axis, including the protruding tongue
function ext_lo(b, i, e, lx) = i == 0 ? -lx/2 : b[i];
function ext_hi(b, i, n, lx) = i == n-1 ? lx/2 : b[i+1] + Joint_depth;

assert(len([for (i=[0:len(cuts_x)-2]) if (cuts_x[i+1] <= cuts_x[i]) 1]) == 0, "Split_x positions must be ascending.");
assert(len([for (i=[0:len(cuts_y)-2]) if (cuts_y[i+1] <= cuts_y[i]) 1]) == 0, "Split_y positions must be ascending.");
assert(len([for (c=cuts_x) if (c >= gridx*l_grid - 1) 1]) == 0, "A Split_x position is outside the bin.");
assert(len([for (c=cuts_y) if (c >= gridy*l_grid - 1) 1]) == 0, "A Split_y position is outside the bin.");
assert(neck_of(Tw) >= 0.4, "Joint too thin: increase Joint_inward or reduce Joint_side_wall / Key_overhang / Joint_taper / Joint_clearance.");
assert(Joint_outward <= 0.25, "Joint_outward must be at most 0.25 mm.");

if (Split_mode != "Off") {
    echo(str("Split into ", nx, " x ", ny, " = ", nx*ny, " part(s); X cuts at ", cuts_x, " mm, Y cuts at ", cuts_y, " mm"));
    for (j=[0:ny-1], i=[0:nx-1]) {
        w = ext_hi(bnd_x,i,nx,bin_lx) - ext_lo(bnd_x,i,0,bin_lx);
        d = ext_hi(bnd_y,j,ny,bin_ly) - ext_lo(bnd_y,j,0,bin_ly);
        echo(str("Part ", j*nx+i+1, ": ", w, " x ", d, " mm", (w > Build_plate_x - Plate_margin || d > Build_plate_y - Plate_margin) ? "  <-- DOES NOT FIT the build plate with margin" : ""));
    }
}

// ----- joint geometry in a local frame: u = across the seam (towards the higher part), v = along it -----
module dovetail2d(c, nk, tp) {
    offset(delta=c) polygon([[-0.5,-nk/2],[Joint_depth,-tp/2],
                             [Joint_depth,tp/2],[-0.5,nk/2]]);
}
module key2d(c, kw) {
    offset(delta=c) translate([-0.5,-kw/2]) square([Joint_depth+0.5, kw]);
}
z_j0 = h_base + 1;   // bottom of the dovetail channel
// T = thickness of the bulge this joint sits in; the joint is centred at v = 0 of the current frame.
module joint_male(T) {
    translate([0,0,z_j0+jc]) linear_extrude(z_jt - Key_height - (z_j0+jc) + 0.01) dovetail2d(0, neck_of(T), tip_of(T));
    translate([0,0,z_jt-Key_height]) linear_extrude(Key_height) key2d(0, key_of(T));
}
module joint_female(T) {
    translate([0,0,z_j0]) linear_extrude(z_jt - Key_height - z_j0 + 0.01) dovetail2d(jc, neck_of(T), tip_of(T));
    translate([0,0,z_jt-Key_height]) linear_extrude(Key_height+2) key2d(jc, key_of(T));
}
// ----- floor keys: dovetail prisms set into the floor, flush with the floor top -----
z_floor_top = h_base + h_bot;
module floor_key_male() {
    translate([0,0,Floor_key_bottom+jc]) linear_extrude(z_floor_top - Floor_key_bottom - jc) dovetail2d(0, Floor_key_width*0.6, Floor_key_width);
}
module floor_key_female() {
    translate([0,0,Floor_key_bottom]) linear_extrude(z_floor_top - Floor_key_bottom + 2) dovetail2d(jc, Floor_key_width*0.6, Floor_key_width);
}
// grid-cell centres along a seam segment, keeping clear of the wall joints and crossing seams
function floor_keys(b, i, n, lbin, cells) =
    let(lo = i == 0 ? -lbin/2 + Tw + 3 : b[i] + Floor_key_width/2 + 4,
        hi = i == n-1 ? lbin/2 - Tw - 3 : b[i+1] - Floor_key_width/2 - 4,
        valid = [for (k=[0:cells-1]) let(c = -lbin/2 - 0.25 + (k+0.5)*l_grid) if (c >= lo && c <= hi) c],
        m = len(valid), cnt = min(Floor_key_count, m))
    cnt == 0 ? [] : [for (k=[0:cnt-1]) valid[floor((k+0.5)*m/cnt)]];
// seam centred on world position s; v = position along the seam in the other axis
// Frame at a seam: u (x) points across the seam towards the higher part, v (y) is the world coordinate along the seam.
module at_seam(axis, s, v) {
    if (axis == 0) translate([s,v,0]) children();
    else translate([0,s,0]) multmatrix([[0,1,0,0],[1,0,0,0],[0,0,1,0],[0,0,0,1]]) translate([0,v,0]) children();
}
// Joint positions along one seam segment (one part's edge), as world coordinates along the seam.
// 1) in the outer wall at either end of the segment (i == 0 or last), centred in the thickened wall;
// 2) at each divider that crosses the seam inside this segment (divx/divy layout only).
// Dividers: positions as in cut_move_unsafe (see thick_dividers).
function divider_pos(axis) =
    !(divx > 0 && divy > 0) ? [] :
    axis == 0 ? [for (j=[1:divy-1]) -(gridy*l_grid+d_magic)/2 + j*(gridy*l_grid+d_magic)/divy]
              : [for (i=[1:divx-1]) -(gridx*l_grid+d_magic)/2 + i*(gridx*l_grid+d_magic)/divx];
// Each joint is [v_low, v_high, chamfer_low, chamfer_high]: the extent of its bulge across the wall (world coordinates).
function seg_joints(b, i, n, lbin, axis) =
    let(lo = i == 0 ? -lbin/2 : b[i], hi = i == n-1 ? lbin/2 : b[i+1],
        m = Tw/2 + 6,   // keep dividers clear of the wall joints and crossing seams
        ci = min(Joint_chamfer, Joint_inward), co = min(Joint_chamfer, Joint_outward),
        dth = max(Divider_thickness, d_div))
    concat(
        i == 0 ? [[-lbin/2 - Joint_outward, -lbin/2 + wall_eff + Joint_inward, co, ci]] : [],
        [for (d = divider_pos(axis)) if (d > lo + m && d < hi - m) [d - dth/2 - Joint_inward, d + dth/2 + Joint_inward, ci, ci]],
        i == n-1 ? [[lbin/2 - wall_eff - Joint_inward, lbin/2 + Joint_outward, ci, co]] : []);
function jv(j) = (j[0]+j[1])/2;
function jT(j) = j[1]-j[0];

// The bulge itself: a chamfered block, local frame as at_seam (v = world coordinate along the seam).
module joint_block(j) {
    ph = pad_half; ct = 0.5;
    c0 = max(j[2], 0.001); c1 = max(j[3], 0.001);
    P = [[-ph, j[0]+c0],[-ph+c0, j[0]],[ph-c0, j[0]],[ph, j[0]+c0],
         [ph, j[1]-c1],[ph-c1, j[1]],[-ph+c1, j[1]],[-ph, j[1]-c1]];
    translate([0,0,h_base]) hull() {
        linear_extrude(z_jt - h_base - ct) polygon(P);
        translate([0,0,z_jt - h_base - ct]) linear_extrude(ct) offset(delta=-ct) polygon(P);
    }
}
module envelope(inset=0.01) {
    translate([0,0,h_base]) rounded_rectangle(bin_lx-2*inset, bin_ly-2*inset, bin_dh, r_base);
}

// ----- the full (unsplit) bin: stock bin + liner + thick dividers + seam fill -----
module bin_core() {
    color("tomato") {
    gridfinityInit(gridx, gridy, bin_dh, height_internal) {

        if (divx > 0 && divy > 0) {

            cutEqual(n_divx = divx, n_divy = divy, style_tab = style_tab, scoop_weight = scoop);

        } else if (cdivx > 0 && cdivy > 0) {

            cutCylinders(n_divx=cdivx, n_divy=cdivy, cylinder_diameter=cd, cylinder_height=ch, coutout_depth=c_depth, orientation=c_orientation);
        }
    }
    gridfinityBase(gridx, gridy, l_grid, div_base_x, div_base_y, style_hole, only_corners=only_corners);
    }
}
// Extra wall thickness: a ring just inside the stock wall (inward growth only).
module wall_liner() {
    if (Wall_thickness > d_wall + 0.01)
        translate([0,0,h_base]) linear_extrude(z_liner_top - h_base)
        difference() {
            offset(r=r_base) offset(delta=-r_base) square([bin_lx-0.02, bin_ly-0.02], center=true);
            offset(r=max(r_base-Wall_thickness,1)) offset(delta=-max(r_base-Wall_thickness,1))
                square([bin_lx-2*Wall_thickness, bin_ly-2*Wall_thickness], center=true);
        }
}
// Thicker dividers for the divx/divy layout (dividers sit at -xx/2 + i*xx/divx, as in cut_move_unsafe).
module thick_dividers() {
    if (Divider_thickness > d_div + 0.01 && divx > 0 && divy > 0) {
        xx = gridx*l_grid + d_magic;
        yy = gridy*l_grid + d_magic;
        intersection() {
            envelope(Wall_thickness > d_wall ? Wall_thickness-0.01 : 0.01);
            union() {
                for (i=[1:divx-1]) translate([-xx/2 + i*xx/divx - Divider_thickness/2, -yy, h_base]) cube([Divider_thickness, 2*yy, bin_dh]);
                for (j=[1:divy-1]) translate([-xx, -yy/2 + j*yy/divy - Divider_thickness/2, h_base]) cube([2*xx, Divider_thickness, bin_dh]);
            }
        }
    }
}
module bin_full() {
    union() {
        bin_core();
        wall_liner();
        thick_dividers();
    }
}

// ----- one part of the split bin (ci = column, cj = row) -----
module bin_part(ci, cj) {
    x0 = bnd_x[ci];  x1 = bnd_x[ci+1];
    y0 = bnd_y[cj];  y1 = bnd_y[cj+1];
    jx = seg_joints(bnd_y, cj, ny, bin_ly, 0);   // joints on the X seams (run along y)
    jy = seg_joints(bnd_x, ci, nx, bin_lx, 1);   // joints on the Y seams (run along x)
    difference() {
        union() {
            intersection() {
                union() {
                    bin_full();
                    // joint bulges on this part's side of each seam
                    if (ci < nx-1) for (j=jx) at_seam(0, x1, 0) joint_block(j);
                    if (ci > 0)    for (j=jx) at_seam(0, x0, 0) joint_block(j);
                    if (cj < ny-1) for (j=jy) at_seam(1, y1, 0) joint_block(j);
                    if (cj > 0)    for (j=jy) at_seam(1, y0, 0) joint_block(j);
                }
                translate([x0,y0,-1]) cube([x1-x0, y1-y0, 500]);
            }
            // tongues protruding into the next part
            if (ci < nx-1) for (j=jx) at_seam(0, x1, jv(j)) joint_male(jT(j));
            if (cj < ny-1) for (j=jy) at_seam(1, y1, jv(j)) joint_male(jT(j));
            if (ci < nx-1) for (v=floor_keys(bnd_y, cj, ny, bin_ly, gridy)) at_seam(0, x1, v) floor_key_male();
            if (cj < ny-1) for (v=floor_keys(bnd_x, ci, nx, bin_lx, gridx)) at_seam(1, y1, v) floor_key_male();
        }
        // pockets for the previous part's tongues
        if (ci > 0) for (j=jx) at_seam(0, x0, jv(j)) joint_female(jT(j));
        if (cj > 0) for (j=jy) at_seam(1, y0, jv(j)) joint_female(jT(j));
        if (ci > 0) for (v=floor_keys(bnd_y, cj, ny, bin_ly, gridy)) at_seam(0, x0, v) floor_key_female();
        if (cj > 0) for (v=floor_keys(bnd_x, ci, nx, bin_lx, gridx)) at_seam(1, y0, v) floor_key_female();
    }
}

if (Split_mode == "Off" || Part_to_render == 0) {
    bin_full();
} else if (Part_to_render < 0) {
    for (j=[0:ny-1], i=[0:nx-1]) translate([i*Explode_gap, j*Explode_gap, 0]) color(((i+j)%2==0) ? "tomato" : "steelblue") bin_part(i, j);
} else {
    assert(Part_to_render <= nx*ny, str("Part_to_render must be 1 to ", nx*ny));
    for (j=[0:ny-1], i=[0:nx-1]) if (j*nx+i+1 == Part_to_render) {
        cx = (ext_lo(bnd_x,i,0,bin_lx) + ext_hi(bnd_x,i,nx,bin_lx))/2;
        cy = (ext_lo(bnd_y,j,0,bin_ly) + ext_hi(bnd_y,j,ny,bin_ly))/2;
        translate([-cx,-cy,0]) bin_part(i, j);
    }
}


// ===== EXAMPLES ===== //

// 3x3 even spaced grid
/*
gridfinityInit(3, 3, height(6), 0, 42) {
	cutEqual(n_divx = 3, n_divy = 3, style_tab = 0, scoop_weight = 0);
}
gridfinityBase(3, 3, 42, 0, 0, 1);
*/

// Compartments can be placed anywhere (this includes non-integer positions like 1/2 or 1/3). The grid is defined as (0,0) being the bottom left corner of the bin, with each unit being 1 base long. Each cut() module is a compartment, with the first four values defining the area that should be made into a compartment (X coord, Y coord, width, and height). These values should all be positive. t is the tab style of the compartment (0:full, 1:auto, 2:left, 3:center, 4:right, 5:none). s is a toggle for the bottom scoop.
/*
gridfinityInit(3, 3, height(6), 0, 42) {
    cut(x=0, y=0, w=1.5, h=0.5, t=5, s=0);
    cut(0, 0.5, 1.5, 0.5, 5, 0);
    cut(0, 1, 1.5, 0.5, 5, 0);

    cut(0,1.5,0.5,1.5,5,0);
    cut(0.5,1.5,0.5,1.5,5,0);
    cut(1,1.5,0.5,1.5,5,0);

    cut(1.5, 0, 1.5, 5/3, 2);
    cut(1.5, 5/3, 1.5, 4/3, 4);
}
gridfinityBase(3, 3, 42, 0, 0, 1);
*/

// Compartments can overlap! This allows for weirdly shaped compartments, such as this "2" bin.
/*
gridfinityInit(3, 3, height(6), 0, 42)  {
    cut(0,2,2,1,5,0);
    cut(1,0,1,3,5);
    cut(1,0,2,1,5);
    cut(0,0,1,2);
    cut(2,1,1,2);
}
gridfinityBase(3, 3, 42, 0, 0, 1);
*/

// Areas without a compartment are solid material, where you can put your own cutout shapes. using the cut_move() function, you can select an area, and any child shapes will be moved from the origin to the center of that area, and subtracted from the block. For example, a pattern of three cylinderical holes.
/*
gridfinityInit(3, 3, height(6), 0, 42) {
    cut(x=0, y=0, w=2, h=3);
    cut(x=0, y=0, w=3, h=1, t=5);
    cut_move(x=2, y=1, w=1, h=2)
        pattern_linear(x=1, y=3, sx=42/2)
            cylinder(r=5, h=1000, center=true);
}
gridfinityBase(3, 3, 42, 0, 0, 1);
*/

// You can use loops as well as the bin dimensions to make different parametric functions, such as this one, which divides the box into columns, with a small 1x1 top compartment and a long vertical compartment below
/*
gx = 3;
gy = 3;
gridfinityInit(gx, gy, height(6), 0, 42) {
    for(i=[0:gx-1]) {
        cut(i,0,1,gx-1);
        cut(i,gx-1,1,1);
    }
}
gridfinityBase(gx, gy, 42, 0, 0, 1);
*/

// Pyramid scheme bin
/*
gx = 4.5;
gy = 4;
gridfinityInit(gx, gy, height(6), 0, 42) {
    for (i = [0:gx-1])
    for (j = [0:i])
    cut(j*gx/(i+1),gy-i-1,gx/(i+1),1,0);
}
gridfinityBase(gx, gy, 42, 0, 0, 1);
*/
