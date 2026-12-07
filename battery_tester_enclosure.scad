// =====================================================================
//  4-channel AA NiMH capacity tester - enclosure, draft 2
//  Three parts:
//    SHELL  - upside-down cup: top face, walls, display window and posts,
//             with an opening for the cell bay. Prints top face down.
//    INSERT - the cell bay: troughs, contact grooves, finger channel.
//             Prints right side up, so nothing needs supports. Drops into
//             the shell from underneath and is held by 4 x M2 screws.
//    PLATE  - flat bottom: perfboard, resistors, and a short wall section
//             (with the USB hole) that fills the shell's right wall under
//             the channel exit. 4 x M3 screws from underneath.
//  All sizes in millimetres. Change `part` below to pick what renders.
//
//  Looking down on the top (front edge at the bottom):
//
//     +--------------------------------------------------+
//     |  [ 2.0" display ]           1    2    3    4     |  back
//     |  [   window     ]         [ 4 AA slots, + at  ]  |
//     |                           [==== finger channel ====>  out the
//     |                           [ back, springs at  ]  |    right side
//     |  [|||| vents over ]         [ the front         ]  |
//     |  [  the resistors ]                              |  front
//     +--------------------------------------------------+
//                                     USB hole in the right wall
//
//  AAA cells: use AAA-to-AA adapter sleeves in the AA slots.
//  Vents: top face and front wall over the resistors, plus floor vents under
//  the resistors and MOSFETs (use stick-on rubber feet, 3 mm or taller).
//
//  Print: shell top face DOWN, insert right side up, plate flat side down.
// =====================================================================

part = "assembled";     // "assembled", "shell", "shell_print", "insert", "insert_print", "plate", "print"
show_numbers = false;   // engraved slot numbers 1-4 on the top; off for cleaner prints

$fn = 48;

// ---------------- Case ----------------
W        = 150;   // outer width  (x)
D        = 110;   // outer depth  (y)
H        = 38;    // outer height (z), plate + shell
plate_t  = 2.5;   // bottom plate thickness
top_t    = 2;     // shell top thickness
wall     = 2.5;   // shell wall thickness
corner_r = 4;
shell_h  = H - plate_t;

// ---------------- Bottom plate screws (4 x M3 from underneath) ----------------
post_d      = 7;
post_inset  = 7;      // post centre from the outside edges
post_pilot  = 2.5;    // M3 self-tapping pilot hole in the shell posts
plate_hole  = 3.4;    // clearance hole in the plate
plate_csink = 6.5;    // countersink on the underside
rim_h       = 2;      // locating rim on the plate, sits just inside the walls
rim_t       = 1.5;
rim_gap     = 0.3;

// ---------------- AA cell bay (right side) ----------------
cell_d      = 14.5;   // AA diameter
slot_w      = 15.5;   // trough width
divider     = 1.5;
cell_space  = 56;     // gap between + plate and spring plate (cell + spring)
                      // >> adjust after a test print with real contacts <<
groove_t    = 1.2;    // contact plate slot thickness
guard_t     = 0.8;    // thin wall in front of each + plate: only the cell's
                      // + button reaches the plate through its hole, so a cell
                      // put in backwards can't connect. Set 0 to remove.
                      // If cells don't make contact, try 0.6.
guard_hole  = 7.5;    // hole for the + button (AA button is about 5.5 wide)
groove_w    = 14;     // contact plates are 13 wide
plate_h     = 12.5;   // contact plate height
tab_w       = 5;      // slit for the solder tab under each plate
end_wall    = 2;
bay_wall    = 2;
cell_top_gap = -1;    // negative = cell top stands this far above the top face
bay_x1      = W - 8;  // right edge of the slots' outer wall
bay_y0      = 24;     // front of the bay (spring end)
chan_w      = cell_space + 2*groove_t + guard_t; // top edges line up with the ends of the cell openings (incl. grooves)
chan_extra  = 4;      // channel starts this far left of the left-most slot
chan_floor_frac = 0.55; // channel floor width as a fraction of its top width

// ---------------- Display (2.0" ST7789, 62 x 37 board), back left ----------------
disp_bw     = 62;
disp_bh     = 37;
disp_cx     = 35;     // board centre
disp_cy     = 80;
disp_hole_x = 59;     // holes centre to centre
disp_hole_y = 28;
// visible image offsets from the board edges (solder pads on the RIGHT end)
win_pad     = 8;      // pad end (right, toward the perfboard)
win_far     = 12;     // far end (left)
win_topedge = 2.5;    // board's "top" edge, facing the FRONT of the case
win_botedge = 3.5;    // board's "bottom" edge, facing the back
glass_h     = 2.1;    // glass stands this far above the board
win_chamfer = 1.5;
disp_post_d = 5;
disp_pilot  = 1.7;    // M2 self-tapping

// ---------------- Perfboard (on the plate, mostly under the cell bay) ----------------
pb_x0       = 54;     // front-left corner
pb_y0       = 20;
pb_w        = 90;     // along x
pb_d        = 70;     // along y
pb_hole_in  = 2.5;
standoff_h  = 4;
standoff_d  = 6;
standoff_pilot = 2.5;
// MOSFETs (about 20 mm standing) go in the strip of perfboard left of the
// cell bay, x = 54 to 66. Keep everything under the bay below about 12 mm.

// ---------------- Resistors (front left, 21.5 x 9.2 x 9) ----------------
res_l       = 21.5;
res_w       = 9.2;
res_gap     = 2;
res_x0      = 6;
res_y0      = 13;
cradle_h    = 4;

// ---------------- USB opening (right wall, below the channel) ----------------
usb_y       = 55;     // match where the ESP32's USB ends up
usb_z       = 13;     // centre height above the bottom of the plate
usb_w       = 12;
usb_h       = 8;

// ---------------- Cell-bay insert ----------------
ins_cl      = 0.25;   // clearance around the insert in the shell opening
fl_w        = 6;      // mounting flange width, front and back
fl_t        = 2.5;    // flange thickness
boss_h      = 4;      // M2 bosses hang this far under the shell top
boss_d      = 6;
boss_pilot  = 1.7;    // M2 self-tapping
fl_hole     = 2.4;    // M2 clearance in the flange

// ---------------- Derived ----------------
pitch      = slot_w + divider;
bay_w      = 2*bay_wall + 4*slot_w + 3*divider;
bay_x0     = bay_x1 - bay_w;
bay_len    = cell_space + 2*(groove_t + end_wall) + guard_t;
bay_cy     = bay_y0 + end_wall + groove_t + cell_space/2;   // centre of the troughs
chan_cy    = bay_cy + guard_t/2;                              // centre of the full openings
cell_cz    = H - cell_top_gap - cell_d/2;
trough_bot = cell_cz - slot_w/2;
groove_bot = cell_cz - plate_h/2;
bay_bot    = trough_bot - 2;
function slot_cx(i) = bay_x0 + bay_wall + slot_w/2 + i*pitch;

win_x0 = disp_cx - disp_bw/2 + win_far;
win_x1 = disp_cx + disp_bw/2 - win_pad;
win_y0 = disp_cy - disp_bh/2 + win_topedge;
win_y1 = disp_cy + disp_bh/2 - win_botedge;

// top and front-wall vents: 10 slots spread to line up with the display
// window's left and right edges
vent_w = 2;
function vent_x(i) = win_x0 + i * (win_x1 - win_x0 - vent_w) / 9;

// insert footprint (same as the old bay block)
ox0 = bay_x0 - chan_extra;
oy0 = bay_y0;
oy1 = bay_y0 + bay_len;
fl_z1 = H - top_t - boss_h;   // flange top
boss_xy = [[ox0 + 8, oy0 - fl_w/2], [W - wall - 8, oy0 - fl_w/2],
           [ox0 + 8, oy1 + fl_w/2], [W - wall - 8, oy1 + fl_w/2]];

post_xy = [[post_inset, post_inset], [W-post_inset, post_inset],
           [post_inset, D-post_inset], [W-post_inset, D-post_inset]];

module rbox(w, d, h, r) {
    hull() for (x = [r, w-r], y = [r, d-r]) translate([x, y, 0]) cylinder(r=r, h=h);
}

// =====================================================================
//  SHELL (modelled in place: sits on the plate, top face at z = H)
// =====================================================================
module cell_bay_cuts() {
    for (i = [0:3]) {
        cx = slot_cx(i);
        // trough: straight sides down to the cell centre, round bottom
        translate([cx - slot_w/2, bay_cy - cell_space/2, cell_cz])
            cube([slot_w, cell_space, H]);
        translate([cx, bay_cy - cell_space/2, cell_cz])
            rotate([-90, 0, 0]) cylinder(d=slot_w, h=cell_space);
        // contact plate grooves and solder-tab slits at both ends
        for (s = [-1, 1]) {
            gy = (s < 0) ? bay_cy - cell_space/2 - groove_t : bay_cy + cell_space/2 + guard_t;
            translate([cx - groove_w/2, gy, groove_bot]) cube([groove_w, groove_t, H]);
            translate([cx - tab_w/2, gy, bay_bot - 1]) cube([tab_w, groove_t, H]);
        }
        // hole in the + guard wall for the cell's button
        translate([cx, bay_cy + cell_space/2 - 0.1, cell_cz])
            rotate([-90, 0, 0]) cylinder(d=guard_hole, h=guard_t + 0.2);
    }
    // finger channel across the middle of the slots, out through the right wall.
    // Sloped sides: full chan_w wide at the top face, narrowed to
    // chan_floor_frac of that at the floor.
    chan_x0 = bay_x0 + bay_wall - chan_extra;
    chan_len = W + 10 - chan_x0;
    hull() {
        translate([chan_x0, chan_cy - chan_w*chan_floor_frac/2, trough_bot])
            rbox(chan_len, chan_w*chan_floor_frac, 0.01, 4);
        translate([chan_x0, chan_cy - chan_w/2, H])
            rbox(chan_len, chan_w, 10, 4);
    }
}

module labels() {
    // slot number behind each slot
    for (i = [0:3]) {
        translate([slot_cx(i), bay_y0 + bay_len + 5, H - 0.6])
            linear_extrude(1) text(str(i+1), size=5, halign="center", valign="center");
    }
}

module shell() {
    difference() {
        union() {
            difference() {
                translate([0, 0, plate_t]) rbox(W, D, shell_h, corner_r);
                translate([wall, wall, plate_t - 1])
                    rbox(W - 2*wall, D - 2*wall, shell_h - top_t + 1, max(corner_r - wall, 0.5));
            }
            // M2 bosses that hold the cell-bay insert
            for (p = boss_xy) translate([p[0], p[1], fl_z1]) cylinder(d=boss_d, h=boss_h + 0.01);
            // display posts
            for (sx = [-1, 1], sy = [-1, 1])
                translate([disp_cx + sx*disp_hole_x/2, disp_cy + sy*disp_hole_y/2, H - top_t - glass_h])
                    cylinder(d=disp_post_d, h=glass_h + 0.01);
            // screw posts for the bottom plate
            for (p = post_xy) translate([p[0], p[1], plate_t]) cylinder(d=post_d, h=shell_h);
        }
        // opening for the cell-bay insert, and the slot in the right wall
        translate([ox0 - ins_cl, oy0 - ins_cl, H - top_t - 1])
            cube([W - ox0 + ins_cl + 1, oy1 - oy0 + 2*ins_cl, top_t + 2]);
        translate([W - wall - 1, oy0 - ins_cl, plate_t - 1])
            cube([wall + 2, oy1 - oy0 + 2*ins_cl, H]);
        for (p = boss_xy) translate([p[0], p[1], fl_z1 - 1]) cylinder(d=boss_pilot, h=boss_h + 1);
        if (show_numbers) labels();
        // display window, bevelled on top
        hull() {
            translate([win_x0, win_y0, H - top_t - 1]) cube([win_x1-win_x0, win_y1-win_y0, 0.01]);
            translate([win_x0, win_y0, H - win_chamfer]) cube([win_x1-win_x0, win_y1-win_y0, 0.01]);
            translate([win_x0 - win_chamfer, win_y0 - win_chamfer, H + 0.01])
                cube([win_x1-win_x0 + 2*win_chamfer, win_y1-win_y0 + 2*win_chamfer, 0.01]);
        }
        // display post pilot holes (stop 0.5 mm short of the top face)
        for (sx = [-1, 1], sy = [-1, 1])
            translate([disp_cx + sx*disp_hole_x/2, disp_cy + sy*disp_hole_y/2, H - top_t - glass_h - 1])
                cylinder(d=disp_pilot, h=glass_h + top_t + 0.5);
        // pilot holes for the plate screws, from underneath
        for (p = post_xy) translate([p[0], p[1], plate_t - 1]) cylinder(d=post_pilot, h=13);
        // vents in the top face over the resistors
        for (i = [0:9])
            translate([vent_x(i), res_y0 + 1, H - top_t - 1]) cube([vent_w, res_l - 2, top_t + 2]);
        // vents in the front wall beside the resistors
        for (i = [0:9])
            translate([vent_x(i), -1, plate_t + 4]) cube([vent_w, wall + 2, 18]);
    }
}

// =====================================================================
//  CELL-BAY INSERT (modelled in place)
// =====================================================================
module insert() {
    fx1 = W - wall - 0.3;   // flanges stop just inside the right wall
    difference() {
        union() {
            translate([ox0, oy0, bay_bot]) cube([W - ox0, oy1 - oy0, H - bay_bot]);
            // front and back flanges, with a 45-degree underside so they
            // print without supports
            hull() {
                translate([ox0, oy0 - fl_w, fl_z1 - fl_t]) cube([fx1 - ox0, fl_w, fl_t]);
                translate([ox0, oy0 - 0.01, fl_z1 - fl_t - fl_w]) cube([fx1 - ox0, 0.01, fl_w + fl_t]);
            }
            hull() {
                translate([ox0, oy1, fl_z1 - fl_t]) cube([fx1 - ox0, fl_w, fl_t]);
                translate([ox0, oy1, fl_z1 - fl_t - fl_w]) cube([fx1 - ox0, 0.01, fl_w + fl_t]);
            }
        }
        cell_bay_cuts();
        for (p = boss_xy) translate([p[0], p[1], bay_bot - 1]) cylinder(d=fl_hole, h=H);
    }
}

// =====================================================================
//  BOTTOM PLATE (z = 0 is the underside)
// =====================================================================
module plate() {
    iw = wall + rim_gap;
    difference() {
        union() {
            rbox(W, D, plate_t, corner_r);
            // locating rim along the middle of each side, just inside the walls
            translate([30, iw, plate_t]) cube([W - 60, rim_t, rim_h]);
            translate([30, D - iw - rim_t, plate_t]) cube([W - 60, rim_t, rim_h]);
            translate([iw, 30, plate_t]) cube([rim_t, D - 60, rim_h]);
            translate([W - iw - rim_t, 30, plate_t]) cube([rim_t, D - 60, rim_h]);
            // perfboard standoffs
            for (x = [pb_x0 + pb_hole_in, pb_x0 + pb_w - pb_hole_in],
                 y = [pb_y0 + pb_hole_in, pb_y0 + pb_d - pb_hole_in])
                translate([x, y, 0]) cylinder(d=standoff_d, h=plate_t + standoff_h);
            // wall section that fills the shell's right wall under the insert
            translate([W - wall, oy0, plate_t - 0.01])
                cube([wall, oy1 - oy0, bay_bot - plate_t - 0.3]);
            // resistor cradle ribs
            for (i = [0:4])
                translate([res_x0 - res_gap + i*(res_w + res_gap), res_y0, 0])
                    cube([res_gap, res_l, plate_t + cradle_h]);
        }
        // countersunk screw holes from underneath
        for (p = post_xy) {
            translate([p[0], p[1], -1]) cylinder(d=plate_hole, h=plate_t + 2);
            translate([p[0], p[1], -0.01])
                cylinder(d1=plate_csink, d2=plate_hole, h=(plate_csink - plate_hole)/2);
        }
        // standoff pilot holes
        for (x = [pb_x0 + pb_hole_in, pb_x0 + pb_w - pb_hole_in],
             y = [pb_y0 + pb_hole_in, pb_y0 + pb_d - pb_hole_in])
            translate([x, y, 1]) cylinder(d=standoff_pilot, h=plate_t + standoff_h);
        // USB opening in the wall section
        translate([W - wall - 1, usb_y - usb_w/2, usb_z - usb_h/2])
            hull() for (y = [1.5, usb_w-1.5], z = [1.5, usb_h-1.5])
                translate([0, y, z]) rotate([0, 90, 0]) cylinder(r=1.5, h=wall + 2);
        // floor vents under the resistors
        for (i = [0:3])
            translate([res_x0 + i*(res_w + res_gap) + 2, res_y0 + 3, -1])
                cube([res_w - 4, res_l - 6, plate_t + 2]);
        // floor vents under the MOSFET strip
        for (i = [0:4])
            translate([pb_x0 + 1.5 + i*2.2, pb_y0 + 8, -1])
                cube([1.2, pb_d - 16, plate_t + 2]);
    }
}

// =====================================================================
//  Output
// =====================================================================
if (part == "shell") shell();
else if (part == "shell_print") {
    // shell alone, flipped top face down, sitting on z = 0
    translate([0, D, H]) rotate([180, 0, 0]) shell();
}
else if (part == "insert") insert();
else if (part == "insert_print") {
    // insert right side up, flat bottom on z = 0
    translate([-ox0, -oy0 + fl_w, -bay_bot]) insert();
}
else if (part == "plate") plate();
else if (part == "print") {
    plate();
    translate([0, 2*D + 10, H]) rotate([180, 0, 0]) shell();
    translate([W + 10 - ox0, -oy0 + fl_w, -bay_bot]) insert();
}
else {
    color("Gainsboro", 0.9) shell();
    color("LightSteelBlue") insert();
    color("SlateGray") plate();
}
