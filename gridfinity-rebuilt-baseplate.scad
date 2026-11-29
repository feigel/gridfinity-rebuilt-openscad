include <gridfinity-rebuilt-utility.scad>
include <standard.scad>

// ===== MODIFICATIONS ===== //
/*
 Modified 2026-09-17 to 2026-09-19 by Jeff Feige + claude-sonnet-5-5 (dates taken from the snapshot file timestamps).
 Based on kennetek's gridfinity-rebuilt-openscad (original comments and attribution below are kept).
 The earliest snapshot is gridfinity-rebuilt-baseplate.scad.before-split-edit; each edit below has a before-/after- pair in this folder.

 Features added:
 - Build Plate / Splitting (enable_split, build_plate_x/y, split_gap, part_to_render): splits a baseplate that is too big
   for one print into parts on the grid lines. part_to_render: 0 = assembled, -1 = exploded preview, 1..n = one part at the origin.
   [split-edit]
 - Screw-together seams: with the screw-together styles (3 and 4), screw holes are added along every internal seam, centred on
   the cut line, so neighbouring parts bolt together like two standalone plates. [screwtogether-seam-edit]
 - Dovetail seam joint (seam_joint, joint_neck_width, joint_tip_width, joint_depth): the cut between parts is a dovetail/puzzle
   shape for alignment and shear resistance; the tabs land in the corner webbing, clear of the magnet/screw holes.
   [dovetail-joint-edit]
 - Thin Plate Reinforcement (thin_extra_height, thin_reinforcement_style, thin_foot_margin): extra slab thickness below the
   official 5 mm profile for the thin style only, as a full slab or a grid-pattern lattice, with an optional flared foot.
   The bin-facing profile stays exactly to spec. [thin-reinforcement-edit, percell-pad-edit, gridpattern-fix-edit]
 - Fit-to-drawer filler support: when distancex/distancey makes the plate larger than the grid, the overhang is filled solid
   at rib thickness so it is not an unsupported cantilever. [fillersupport-edit]

 Bug fixes along the way:
 - Reinforcement was being subtracted instead of added (difference() only treats its first child as positive); now inside the union. [padbugfix-edit]
 - The reinforcement style setting bled into the weighted/skeletonized/screw-together styles; they now always use a solid slab. [stylebleed-fix-edit]
 - Outer boundary ribs stuck out past the plate edge by half their width; now clipped flush. [ribclip-fix-edit]

 Snapshot pairs in this folder: split, screwtogether-seam, dovetail-joint, thin-reinforcement, percell-pad, padbugfix,
 gridpattern-fix, stylebleed-fix, ribclip-fix, fillersupport, attribution.
*/

// ===== INFORMATION ===== //
/*
 IMPORTANT: rendering will be better for analyzing the model if fast-csg is enabled. As of writing, this feature is only available in the development builds and not the official release of OpenSCAD, but it makes rendering only take a couple seconds, even for comically large bins. Enable it in Edit > Preferences > Features > fast-csg

https://github.com/kennetek/gridfinity-rebuilt-openscad

*/

// ===== PARAMETERS ===== //

/* [Setup Parameters] */
$fa = 8;
$fs = 0.25;

/* [General Settings] */
// number of bases along x-axis
gridx = 5;
// number of bases along y-axis
gridy = 5;

/* [Screw Together Settings - Defaults work for M3 and 4-40] */
// screw diameter
d_screw = 3.35;
// screw head diameter
d_screw_head = 5;
// screw spacing distance
screw_spacing = .5;
// number of screws per grid block
n_screws = 1; // [1:3]


/* [Fit to Drawer] */
// minimum length of baseplate along x (leave zero to ignore, will automatically fill area if gridx is zero)
distancex = 0;
// minimum length of baseplate along y (leave zero to ignore, will automatically fill area if gridy is zero)
distancey = 0;

// where to align extra space along x
fitx = 0; // [-1:0.1:1]
// where to align extra space along y
fity = 0; // [-1:0.1:1]


/* [Build Plate / Splitting] */
// automatically split the baseplate into multiple parts if it doesn't fit on one build plate
enable_split = false;
// usable build plate size along x (mm) - leave margin from your actual bed size
build_plate_x = 250;
// usable build plate size along y (mm) - leave margin from your actual bed size
build_plate_y = 250;
// gap between parts when previewing the exploded/laid-out view (mm)
split_gap = 10;
// which part to output: 0 = full assembled plate (ignores splitting), -1 = exploded preview of all parts laid out for build plate check, 1..n = a single part, ready to sit at the origin for that print
part_to_render = -1;

// seam joint between split parts: 0 = flat butt joint, 1 = dovetail/puzzle tabs for self-alignment and seam shear resistance (works with any plate style; especially useful combined with screw-together)
seam_joint = 1; // [0: none, 1: dovetail]
// dovetail neck width at the seam line (mm)
joint_neck_width = 6;
// dovetail tip width at full protrusion depth (mm) - must be greater than neck width to actually interlock
joint_tip_width = 10;
// how far each tab protrudes into the neighboring part (mm). Tabs land in the flat corner webbing between grid units (~4-5mm clear of the nearest magnet/screw hole with default hole spacing) - keep this small, larger values risk cutting into the neighboring unit's hole pattern
joint_depth = 3;


/* [Thin Plate Reinforcement] */
// extra flat thickness added below the official 5mm gridfinity base profile (mm). Only applies when style_plate = 0 (thin) - the bin-facing coupling profile on top stays exactly spec, this just bulks up the slab underneath it. 0 = official spec thin baseplate, unchanged
thin_extra_height = 0;
// shape of the added reinforcement: 0 = full slab under the whole plate (bridges every cell together, most rigid); 1 = a uniform lattice under the grid tracery only - the row/column dividing lines between cells - leaving each cell's open center alone (lighter/faster to print, similar idea to skeletonized but a plain uniform rib instead of an organic cutout)
thin_reinforcement_style = 0; // [0: full slab, 1: grid pattern only]
// widen the extra-thickness reinforcement, per side (mm). Only has an effect when thin_extra_height > 0. In "full slab" mode this flares the whole plate's bottom footprint; in "grid pattern" mode this thickens each grid rib instead (large enough values merge neighboring ribs into a full slab)
thin_foot_margin = 0;


/* [Styles] */

// baseplate styles
style_plate = 0; // [0: thin, 1:weighted, 2:skeletonized, 3: screw together, 4: screw together minimal]

// enable magnet hole
enable_magnet = true;

// hole styles
style_hole = 2; // [0:none, 1:countersink, 2:counterbore]


// ===== IMPLEMENTATION ===== //
screw_together = (style_plate == 3 || style_plate == 4);

if (enable_split)
    gridfinityBaseplateSplit(gridx, gridy, l_grid, distancex, distancey, style_plate, enable_magnet, style_hole, fitx, fity, build_plate_x, build_plate_y, split_gap, part_to_render, seam_joint, joint_neck_width, joint_tip_width, joint_depth, thin_extra_height, thin_foot_margin, thin_reinforcement_style);
else
    color("tomato")
    gridfinityBaseplate(gridx, gridy, l_grid, distancex, distancey, style_plate, enable_magnet, style_hole, fitx, fity, thin_extra_height, thin_foot_margin, thin_reinforcement_style);


// ===== CONSTRUCTION ===== //

// ----- Build plate splitting helpers -----
// (kept as plain functions so both gridfinityBaseplate and
// gridfinityBaseplateSplit agree on the exact same geometry)

function bp_calc_gx(gridx, dix, length) = gridx == 0 ? floor(dix/length) : gridx;
function bp_calc_gy(gridy, diy, length) = gridy == 0 ? floor(diy/length) : gridy;
function bp_calc_dx(gx, length, dix) = max(gx*length-bp_xy_clearance, dix);
function bp_calc_dy(gy, length, diy) = max(gy*length-bp_xy_clearance, diy);
function bp_calc_offsetx(dix, dx, gx, length, fitx) = dix < dx ? 0 : (gx*length-bp_xy_clearance-dix)/2*fitx*-1;
function bp_calc_offsety(diy, dy, gy, length, fity) = diy < dy ? 0 : (gy*length-bp_xy_clearance-diy)/2*fity*-1;

module gridfinityBaseplateSplit(gridx, gridy, length, dix, diy, sp, sm, sh, fitx, fity, bpx, bpy, gap, part, joint = 0, joint_nw = 6, joint_tw = 10, joint_d = 3, extra_h = 0, foot_margin = 0, reinf_style = 0) {

    gx = bp_calc_gx(gridx, dix, length);
    gy = bp_calc_gy(gridy, diy, length);
    dx = bp_calc_dx(gx, length, dix);
    dy = bp_calc_dy(gy, length, diy);
    offsetx = bp_calc_offsetx(dix, dx, gx, length, fitx);
    offsety = bp_calc_offsety(diy, dy, gy, length, fity);

    // whole grid units that fit on one build plate (at least 1, even if that
    // technically overflows a tiny build plate - avoids divide-by-zero /
    // an infinite number of parts)
    upx = max(1, floor(bpx/length));
    upy = max(1, floor(bpy/length));

    nx = ceil(gx/upx);
    ny = ceil(gy/upy);

    // column/row boundaries in mm, in the same coordinate space as the
    // full baseplate solid. Interior cuts land exactly on unit boundaries
    // (the small gap between adjacent bases); the outer edges absorb
    // whatever extra plate size comes from distancex/distancey fitting.
    function col_x0(cx) = cx == 0 ? -dx/2+offsetx-1 : -gx*length/2 + cx*upx*length;
    function col_x1(cx) = cx == nx-1 ? dx/2+offsetx+1 : -gx*length/2 + (cx+1)*upx*length;
    function row_y0(cy) = cy == 0 ? -dy/2+offsety-1 : -gy*length/2 + cy*upy*length;
    function row_y1(cy) = cy == ny-1 ? dy/2+offsety+1 : -gy*length/2 + (cy+1)*upy*length;

    echo(str("Baseplate: ", gx, "x", gy, " units (", dx, "mm x ", dy, "mm)"));
    echo(str("Build plate: ", bpx, "mm x ", bpy, "mm -> fits ", upx, "x", upy, " units per plate"));
    echo(str("Split into ", nx, " x ", ny, " = ", nx*ny, " part(s)"));
    if (joint == 1)
        echo(str("Dovetail seam joints enabled: neck ", joint_nw, "mm / tip ", joint_tw, "mm / depth ", joint_d, "mm"));

    // ----- Fit-together (dovetail) seam joint geometry -----
    // A dovetail is just a non-straight cut between the two neighboring
    // parts: instead of a flat line, the boundary bulges into a trapezoid
    // (narrow neck, wide tip) that belongs to one part, leaving a matching
    // notch in the other. Since both parts are cropped from the very same
    // continuous solid, this requires no extra material - only reshaping
    // the crop boundary. Tabs sit at the boundary between grid rows/columns
    // (offset from the row/column-center screw holes) which lands them in
    // the flat webbing at each 4-unit corner intersection, clear of the
    // magnet/screw hole pattern on each unit.
    joint_active = (joint == 1);
    CONST_BIG = 5000;
    function tabdir(i) = (i % 2 == 0) ? 1 : -1;
    nvt = max(0, gy-1); // tabs per vertical (column) seam
    nht = max(0, gx-1); // tabs per horizontal (row) seam
    function seam_v_tab_y(i) = -gy*length/2 + (i+1)*length;
    function seam_h_tab_x(j) = -gx*length/2 + (j+1)*length;

    module tab_prism(px, py, nw, tw, d, axis, dir) {
        translate([px, py, 0])
        rotate([0, 0, axis == "x" ? (dir > 0 ? 0 : 180) : (dir > 0 ? 90 : -90)])
        linear_extrude(height = CONST_BIG, center = true)
        polygon([[0,-nw/2],[0,nw/2],[d,tw/2],[d,-tw/2]]);
    }

    module column_box(cx) {
        x0 = col_x0(cx); x1 = col_x1(cx);
        if (!joint_active) {
            translate([x0, -CONST_BIG/2, -CONST_BIG/2])
            cube([x1-x0, CONST_BIG, CONST_BIG]);
        } else {
            difference() {
                union() {
                    translate([x0, -CONST_BIG/2, -CONST_BIG/2])
                    cube([x1-x0, CONST_BIG, CONST_BIG]);
                    if (cx > 0)
                        for (i=[0:nvt-1])
                            if (tabdir(i) == -1)
                                tab_prism(x0, seam_v_tab_y(i), joint_nw, joint_tw, joint_d, "x", -1);
                    if (cx < nx-1)
                        for (i=[0:nvt-1])
                            if (tabdir(i) == 1)
                                tab_prism(x1, seam_v_tab_y(i), joint_nw, joint_tw, joint_d, "x", 1);
                }
                if (cx > 0)
                    for (i=[0:nvt-1])
                        if (tabdir(i) == 1)
                            tab_prism(x0, seam_v_tab_y(i), joint_nw, joint_tw, joint_d, "x", 1);
                if (cx < nx-1)
                    for (i=[0:nvt-1])
                        if (tabdir(i) == -1)
                            tab_prism(x1, seam_v_tab_y(i), joint_nw, joint_tw, joint_d, "x", -1);
            }
        }
    }

    module row_box(cy) {
        y0 = row_y0(cy); y1 = row_y1(cy);
        if (!joint_active) {
            translate([-CONST_BIG/2, y0, -CONST_BIG/2])
            cube([CONST_BIG, y1-y0, CONST_BIG]);
        } else {
            difference() {
                union() {
                    translate([-CONST_BIG/2, y0, -CONST_BIG/2])
                    cube([CONST_BIG, y1-y0, CONST_BIG]);
                    if (cy > 0)
                        for (j=[0:nht-1])
                            if (tabdir(j) == -1)
                                tab_prism(seam_h_tab_x(j), y0, joint_nw, joint_tw, joint_d, "y", -1);
                    if (cy < ny-1)
                        for (j=[0:nht-1])
                            if (tabdir(j) == 1)
                                tab_prism(seam_h_tab_x(j), y1, joint_nw, joint_tw, joint_d, "y", 1);
                }
                if (cy > 0)
                    for (j=[0:nht-1])
                        if (tabdir(j) == 1)
                            tab_prism(seam_h_tab_x(j), y0, joint_nw, joint_tw, joint_d, "y", 1);
                if (cy < ny-1)
                    for (j=[0:nht-1])
                        if (tabdir(j) == -1)
                            tab_prism(seam_h_tab_x(j), y1, joint_nw, joint_tw, joint_d, "y", -1);
            }
        }
    }

    off = calculate_off(sp, sm, sh);
    screw_together_split = (sp == 3 || sp == 4) && (nx > 1 || ny > 1);
    if (screw_together_split)
        echo("Screw-together style + split: adding screw holes along every internal seam so adjacent parts bolt to each other.");

    // Full plate, plus extra screw-together holes along every INTERNAL
    // split seam (not just the outer perimeter, which gridfinityBaseplate()
    // already handles on its own). Each seam hole is centered exactly on
    // the cut line, using the same half-length-per-side convention as the
    // built-in edge screw holes - so once cropped, each part ends up with
    // a half-depth hole at the seam that lines up with its neighbor's half,
    // exactly like two standalone screw-together baseplates pushed edge to
    // edge.
    module full_plate_with_seam_screws() {
        difference() {
            gridfinityBaseplate(gridx, gridy, length, dix, diy, sp, sm, sh, fitx, fity, extra_h, foot_margin, reinf_style);
            if (screw_together_split) {
                // internal vertical seams (screws running along x)
                for (k = [1:nx-1]) {
                    xc = -gx*length/2 + k*upx*length;
                    translate([xc, 0, -off/2])
                    pattern_linear(1, gy, 1, length)
                    pattern_linear(1, n_screws, 1, d_screw_head+screw_spacing)
                    rotate([0,90,0])
                    cylinder(h=length/2, d=d_screw, center = true);
                }
                // internal horizontal seams (screws running along y)
                for (k = [1:ny-1]) {
                    yc = -gy*length/2 + k*upy*length;
                    translate([0, yc, -off/2])
                    rotate([0,0,90])
                    pattern_linear(1, gx, 1, length)
                    pattern_linear(1, n_screws, 1, d_screw_head+screw_spacing)
                    rotate([0,90,0])
                    cylinder(h=length/2, d=d_screw, center = true);
                }
            }
        }
    }

    module crop(cx, cy) {
        intersection() {
            full_plate_with_seam_screws();
            column_box(cx);
            row_box(cy);
        }
    }

    if (part == 0) {
        // full assembled plate, ignoring the split (sanity check / preview)
        color("tomato")
        gridfinityBaseplate(gridx, gridy, length, dix, diy, sp, sm, sh, fitx, fity, extra_h, foot_margin, reinf_style);

    } else if (part == -1) {
        // exploded layout: every part laid out with gaps, for a visual
        // check that everything fits before printing part by part
        for (cy = [0:ny-1])
        for (cx = [0:nx-1]) {
            x0 = col_x0(cx); y0 = row_y0(cy);
            tx = cx*(upx*length+gap) - x0;
            ty = cy*(upy*length+gap) - y0;
            echo(str("Part ", cy*nx+cx+1, ": grid col ", cx, " row ", cy));
            color((cx+cy) % 2 == 0 ? "tomato" : "steelblue")
            translate([tx, ty, 0])
            crop(cx, cy);
        }

    } else {
        // a single part, translated so it sits at the origin (ready to
        // export/slice on its own)
        assert(part >= 1 && part <= nx*ny, str("part_to_render must be between 1 and ", nx*ny, " (or 0 / -1)"));
        idx = part-1;
        cx = idx % nx;
        cy = floor(idx/nx);
        x0 = col_x0(cx); y0 = row_y0(cy);
        color("tomato")
        translate([-x0, -y0, 0])
        crop(cx, cy);
    }
}

module gridfinityBaseplate(gridx, gridy, length, dix, diy, sp, sm, sh, fitx, fity, extra_h = 0, foot_margin = 0, reinf_style = 0) {

    assert(gridx > 0 || dix > 0, "Must have positive x grid amount!");
    assert(gridy > 0 || diy > 0, "Must have positive y grid amount!");

    gx = bp_calc_gx(gridx, dix, length);
    gy = bp_calc_gy(gridy, diy, length);
    dx = bp_calc_dx(gx, length, dix);
    dy = bp_calc_dy(gy, length, diy);

    // extra_h/foot_margin (the "Thin Plate Reinforcement" feature) only
    // apply to style_plate 0 (thin) - every other style already has its own
    // "off" thickness below the official h_base profile.
    thin_extra_h = sp == 0 ? extra_h : 0;
    thin_foot_margin = sp == 0 ? foot_margin : 0;

    off = calculate_off(sp, sm, sh, thin_extra_h);

    offsetx = bp_calc_offsetx(dix, dx, gx, length, fitx);
    offsety = bp_calc_offsety(diy, dy, gy, length, fity);

    difference() {
        // IMPORTANT: difference() only treats its FIRST child as positive
        // material - every subsequent sibling (gridfinityBase, the trim
        // cutter, the hole patterns, etc. below) gets subtracted. So both
        // reinforcement shapes below must live INSIDE this one union(),
        // not as separate top-level siblings, or they'd silently be cut
        // away instead of added.
        union() {
            translate([offsetx,offsety,0]) {
                // official gridfinity coupling profile - always exactly
                // h_base tall, at the official (dx,dy) outline, regardless
                // of any extra reinforcement thickness below it
                translate([0,0,h_base])
                mirror([0,0,1])
                rounded_rectangle(dx, dy, h_base, r_base);

                // "full slab": one continuous slab under the whole plate.
                // Widening it (foot_margin) flares the whole bottom
                // footprint without touching the bin-facing profile above.
                // This is the ONLY reinforcement shape for every style
                // other than thin (sp==0) - weighted/skeletonized/
                // screw-together all depend on a solid slab here for
                // their own cutters (cutter_weight, profile_skeleton,
                // cutter_screw_together) to carve into, regardless of
                // whatever thin_reinforcement_style happens to be set to.
                if (off > 0 && !(sp == 0 && reinf_style == 1))
                    translate([0,0,0])
                    mirror([0,0,1])
                    rounded_rectangle(dx+2*thin_foot_margin, dy+2*thin_foot_margin, off, thin_foot_margin > 0 ? r_base+thin_foot_margin : r_base);
            }

            // "grid pattern": reinforcement only under the grid tracery
            // itself - the lines that run along every row/column boundary
            // (where the plate's own dividing walls already are) - leaving
            // each cell's open center alone, since that's just a socket
            // recess with nothing to reinforce. Forms a uniform waffle
            // lattice under the grid rather than a solid block per cell.
            // grid_rib_w is the nominal rib width; foot_margin widens it
            // symmetrically (large values merge ribs toward a full slab).
            // Positioned on the grid's own centered coordinates (like
            // gridfinityBase itself), not the fit-to-drawer
            // offsetx/offsety, so it stays aligned with the grid lines.
            if (off > 0 && sp == 0 && reinf_style == 1) {
                grid_rib_w = 4 + 2*thin_foot_margin;
                grid_w = gx*length;
                grid_h = gy*length;
                mirror([0,0,1])
                union() {
                    linear_extrude(off)
                    intersection() {
                        union() {
                            for (i = [0:gx])
                                translate([-grid_w/2 + i*length, 0])
                                square([grid_rib_w, grid_h], center = true);
                            for (j = [0:gy])
                                translate([0, -grid_h/2 + j*length])
                                square([grid_w, grid_rib_w], center = true);
                        }
                        // clip the outer boundary ribs flush with the
                        // grid's own footprint - without this, the
                        // perimeter ribs (centered on the boundary line)
                        // stick out past the edge of the whole plate by
                        // half their width
                        square([grid_w, grid_h], center = true);
                    }

                    // fit-to-drawer filler support: if distancex/distancey
                    // made the outer plate bigger than the grid itself,
                    // that overhang has no rows/columns to trace and would
                    // otherwise be left as an unsupported floating
                    // cantilever off the reinforced grid. Fill it solid,
                    // at the same thickness as the grid ribs, using the
                    // plate's actual fitted outline (dx/dy/offsetx/offsety)
                    // minus the grid footprint. Resolves to nothing when
                    // there's no fit-to-drawer overhang (plain dx <= grid).
                    difference() {
                        translate([offsetx, offsety, 0])
                        rounded_rectangle(dx, dy, off, r_base);

                        linear_extrude(off*3, center = true)
                        square([grid_w, grid_h], center = true);
                    }
                }
            }
        }

        gridfinityBase(gx, gy, length, 1, 1, 0, 0.5, false);

        translate([offsetx,offsety,h_base-0.6])
        rounded_rectangle(dx*2, dy*2, h_base*2, r_base);

        pattern_linear(gx, gy, length) {
            render(convexity = 6) {

                if (sp == 1)
                    translate([0,0,-off])
                    cutter_weight();
                else if (sp == 2 || sp == 3)
                    linear_extrude(10*(h_base+off), center = true)
                    profile_skeleton();
                else if (sp == 4)
                    translate([0,0,-5*(h_base+off)])
                    rounded_square(length-2*r_c2-2*r_c1, 10*(h_base+off), r_fo3);


                hole_pattern(){
                    if (sm) block_base_hole(1);

                    // keep the magnet pocket reaching all the way to the
                    // true bottom face when reinforcement thickness has
                    // been added below it, otherwise it'd become a blind
                    // pocket you can no longer press a magnet into
                    if (sm && thin_extra_h > 0)
                        translate([0,0,-thin_extra_h/2])
                        cylinder(h = thin_extra_h+2, r = r_hole2, center = true);

                    translate([0,0,-off])
                    if (sh == 1) cutter_countersink();
                    else if (sh == 2) cutter_counterbore();
                }
            }
        }
        if (sp == 3 || sp ==4) cutter_screw_together(gx, gy, off);
    }

}

function calculate_off(sp, sm, sh, thin_extra_h = 0) =
    screw_together
        ? 6.75
        :sp==0
            ?thin_extra_h
            : sp==1
                ?bp_h_bot
                :h_skel + (sm
                    ?h_hole
                    : 0)+(sh==0
                        ? d_screw
                        : sh==1
                            ?d_cs
                            :h_cb);

module cutter_weight() {
    union() {
        linear_extrude(bp_cut_depth*2,center=true)
        square(bp_cut_size, center=true);
        pattern_circular(4)
        translate([0,10,0])
        linear_extrude(bp_rcut_depth*2,center=true)
        union() {
            square([bp_rcut_width, bp_rcut_length], center=true);
            translate([0,bp_rcut_length/2,0])
            circle(d=bp_rcut_width);
        }
    }
}
module hole_pattern(){
    pattern_circular(4)
    translate([l_grid/2-d_hole_from_side, l_grid/2-d_hole_from_side, 0]) {
        render();
        children();
    }
}

module cutter_countersink(){
    cylinder(r = r_hole1+d_clear, h = 100*h_base, center = true);
    translate([0,0,d_cs])
    mirror([0,0,1])
    hull() {
        cylinder(h = d_cs+10, r=r_hole1+d_clear);
        translate([0,0,d_cs])
        cylinder(h=d_cs+10, r=r_hole1+d_clear+d_cs);
    }
}

module cutter_counterbore(){
    cylinder(h=100*h_base, r=r_hole1+d_clear, center=true);
    difference() {
        cylinder(h = 2*(h_cb+0.2), r=r_cb, center=true);
        copy_mirror([0,1,0])
        translate([-1.5*r_cb,r_hole1+d_clear+0.1,h_cb-h_slit])
        cube([r_cb*3,r_cb*3, 10]);
    }
}

module profile_skeleton() {
    l = l_grid-2*r_c2-2*r_c1;
    minkowski() {
        difference() {
            square([l-2*r_skel+2*d_clear,l-2*r_skel+2*d_clear], center = true);
            pattern_circular(4)
            translate([l_grid/2-d_hole_from_side,l_grid/2-d_hole_from_side,0])
            minkowski() {
                square([l,l]);
                circle(r_hole2+r_skel+2);
           }
        }
        circle(r_skel);
    }
}

module cutter_screw_together(gx, gy, off) {

    screw(gx, gy);
    rotate([0,0,90])
    screw(gy, gx);

    module screw(a, b) {
        copy_mirror([1,0,0])
        translate([a*l_grid/2, 0, -off/2])
        pattern_linear(1, b, 1, l_grid)
        pattern_linear(1, n_screws, 1, d_screw_head + screw_spacing)
        rotate([0,90,0])
        cylinder(h=l_grid/2, d=d_screw, center = true);
    }
}
