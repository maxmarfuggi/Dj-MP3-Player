// Wall player, flat club-style shell.
//
// A rectangular box that hangs on the wall, in the proportion of an XDJ:
// no slope. The face is parallel to the wall. A 7" display sits in the upper
// half, and a flat jog platter below it. The keys follow a CDJ-3000:
// round cue and play stacked in the bottom-left, smaller round track-search
// keys above them, and the tempo fader in the bottom-right corner. The jog
// fills the space between those columns.
//
// The shell is meant to be printed clear, so the boards stay visible.
// Nothing on it is labeled. Each key carries a sunk mark instead.
//
//   Platter:     turn to scroll. The encoder's own switch is unused.
//   Volume:      output level. A short fluted knob, with a lit ring.
//   Select:      enter. The round cue key, above play.
//   Play:        play or pause. The round key under cue.
//   Back / next: track search. Two smaller rounds. Hold seeks, in software.
//   Lights:      lamps on or off. The left small round, loop-in shape.
//   Theme:       display theme. The round beside lights, loop-out shape.
//   Fader:       tempo fader in the bottom-right corner. Nothing assigned.
//
// Units are millimetres. +x is right, +y is up when the player is on the
// wall, +z comes out of the wall toward the room. Open this file in OpenSCAD,
// leave `part` on "assembly", and press F5. To export a part, set `part` and
// press F6, then File > Export > STL:
//
//   openscad -o body_lower.stl  -D 'part="body_lower"'  shell.scad
//   openscad -o body_upper.stl  -D 'part="body_upper"'  shell.scad
//   openscad -o face_lower.stl  -D 'part="face_lower"'  shell.scad
//   openscad -o face_upper.stl  -D 'part="face_upper"'  shell.scad
//   openscad -o jog.stl         -D 'part="jog"'         shell.scad
//   openscad -o select.stl      -D 'part="select"'      shell.scad
//   openscad -o play.stl        -D 'part="play"'        shell.scad
//   openscad -o search_back.stl -D 'part="search_back"' shell.scad
//   openscad -o search_next.stl -D 'part="search_next"' shell.scad
//   openscad -o lights.stl      -D 'part="lights"'      shell.scad
//   openscad -o theme.stl       -D 'part="theme"'       shell.scad
//   openscad -o volume.stl      -D 'part="volume"'      shell.scad
//   openscad -o fader.stl       -D 'part="fader"'       shell.scad
//   openscad -o splice.stl      -D 'part="splice"'      shell.scad   (print 2)
//   openscad -o pin.stl         -D 'part="pin"'         shell.scad   (print 2)
//
// Every exported part already sits on the bed. None of them need supports.
// The halves are split so each one fits a 250 × 210 mm bed. The icon on a
// key is a small bridge on the first layers.
//
// Previews, from this directory:
//   openscad -o preview.png --imgsize=1500,1000 --colorscheme=Tomorrow --autocenter --viewall --projection=perspective --camera=0,0,0,55,0,25,0 shell.scad
//   openscad -o preview-top.png --imgsize=1200,1500 --colorscheme=Tomorrow --autocenter --viewall --projection=ortho --camera=0,0,0,0,0,0,0 shell.scad
//   openscad -o preview-side.png --imgsize=700,1200 --colorscheme=Tomorrow --autocenter --viewall --projection=ortho --camera=0,0,0,0,90,0,0 shell.scad

part = "assembly"; // [assembly, exploded, section, body_lower, body_upper, face_lower, face_upper, jog, select, play, search_back, search_next, lights, theme, volume, fader, splice, pin]

/* [Shell] */
case_w = 236;     // width
case_h = 402;     // height on the wall
case_z = 52;      // depth off the wall, constant
wall = 3.4;
rim_t = 1.6;      // lip that wraps the face
floor_t = 4.8;    // skin against the wall; thick enough for the keyholes
deck_t = 4.0;     // face thickness
corner_r = 0;     // outside corners; 0 is a hard corner
fit = 0.45;
split_y = 200;    // seam just above the platter ring
seam = 0.25;

/* [Display: Raspberry Pi Touch Display 2, 7 inch] */
disp_w = 189.5;
disp_h = 120.2;
disp_t = 8.6;
disp_r = 0;       // screen corners; 0 is a hard corner
window_lip = 3.5;
screen_y0 = 248;  // bottom edge of the display, measured up from the floor

/* [Jog platter] */
jog_d = 146;
jog_x = 124;
jog_y = 112;
jog_h = 6.6;      // overall, and the top face is flat
well_drop = 2.2;  // recess the platter sits in
center_d = 32;    // flat center pad
center_raise = 0.55;

// EC11 / KY-040: M7 bushing, 6 mm D-shaft. Shared by the platter and volume.
enc_hole_d = 7.6;
panel_t = 1.6;    // plastic left under the encoder nut
shaft_d = 6;
shaft_flat = 4.5;
shaft_depth = 5.2;
nut_d = 14;

/* [Keys] */
// Round caps over 12 mm tactile switches, in the CDJ-3000 arrangement:
// cue over play in the bottom-left, track search stacked above them,
// lights and theme side by side over the platter's left shoulder.
// Centers, not corners. A LED hole sits beside the stem.
transport_d = 36;
col_x = 24;
play_y = 28;
cue_y = 74;
search_d = 20;
search_x = 24;
next_y = 112;
back_y = 138;
loop_d = 22;
loop_y = 224;
lights_x = 28;
theme_x = 56;
key_t = 4.6;
key_well = 1.05;
key_stem_d = 5.2;
key_stem_l = 7.2;
key_hole_d = 7.0;
led_d = 5.2;
led_d_sm = 3.2;

/* [Volume knob] */
vol_d = 26;
vol_x = 202;
vol_y = 224;
vol_h = 10;
vol_well = 1.15;
vol_led_r = 10.2;

/* [Tempo fader] */
// A 60 mm slide pot. Measure the real one and set the span and the tab.
// The slot is only the travel; the cap overhangs it.
fader_x = 218;
fader_y = 56;       // low, so the slot sits in the bottom-right corner
fader_travel = 60;
fader_slot_l = 68;
fader_slot_w = 4.6;
fader_chan_w = 14;
fader_chan_l = 96;  // y from 8 to 104
fader_screw_span = 84;
fader_recess = 1.4;
fader_cap_w = 12;   // across the slot
fader_cap_l = 10;   // along the travel
fader_cap_h = 11;
fader_tab_w = 5.2;
fader_tab_t = 2.3;
fader_tab_d = 5.0;

/* [USB pocket, top left, above the display] */
usb_x = 14;
usb_y = 378;
usb_w = 100;
usb_h = 14;
// [center along the pocket, cutout width, cutout height, screw spacing]
usb_a = [28, 15.5, 7.6, 30];
usb_c = [70, 10.5, 4.4, 0];

/* [Bottom edge] */
audio_jack_d = 6.4; // set to 0 to leave the jack out
audio_jack_x = 188;

/* [Screws] */
pilot_d = 2.5;
clear_d = 3.4;
boss_d = 12;

$fn = 64;

// ----------------------------------------------------------------- derived

inset = rim_t + fit;
face_w = case_w - 2 * inset;
face_h = case_h - 2 * inset;
// A sharp outside stays sharp through the wall, the rim, and the face.
// A rounded outside keeps a small fillet after each inset.
function inset_r(outer, cut) = outer <= 0 ? 0 : max(0.8, outer - cut);
r_wall = inset_r(corner_r, wall);
r_rim = inset_r(corner_r, rim_t);
r_face = inset_r(corner_r, inset);
screen_r = disp_r <= 0 ? 0 : disp_r;
well_r = jog_d / 2 + 2.2;
screen_cx = case_w / 2;
screen_cy = screen_y0 + disp_h / 2;

// Center x, center y, diameter, led offset from the center.
// The LED sits beside the stem, still under the cap.
key_row = [
  [col_x, cue_y, transport_d, 0, 7.5],
  [col_x, play_y, transport_d, 0, 7.5],
  [lights_x, loop_y, loop_d, 0, 6.2],
  [theme_x, loop_y, loop_d, 0, 6.2],
  [search_x, back_y, search_d, -6.2, 0],
  [search_x, next_y, search_d, 6.2, 0],
];

// Posts the face screws into. Lower half is y < split_y.
bosses = [
  [72, 22],
  [56, 188],
  [200, 156],
  [168, 20],
  [14, 298],
  [222, 298],
  [14, 346],
  [222, 346],
];

// Big hole below, narrow slot above. The case slides down onto the screws.
keyholes = [
  [case_w / 2 - 60, case_h - 30],
  [case_w / 2 + 60, case_h - 30],
];

splices = [
  [76, split_y],
  [150, split_y],
];
splice_w = 18;
splice_l = 32;
splice_t = 4;
pad_h = 5;

function face_x(x) = x - inset;
function face_y(y) = y - inset;

echo("screen top", screen_y0 + disp_h);
echo("jog bottom", jog_y - jog_d / 2);
echo("play center", col_x, play_y);
echo("cue center", col_x, cue_y);
echo("ring top", jog_y + jog_d / 2 + 5.4);
echo("seam", split_y);
echo("vol span", vol_y - (vol_d + 4) / 2, vol_y + (vol_d + 4) / 2);
echo("fader span", fader_y - fader_chan_l / 2, fader_y + fader_chan_l / 2);
echo("usb top", usb_y + usb_h);
echo("lower piece", split_y);
echo("upper piece", case_h - split_y - seam);
echo("face size", face_w, face_h);

// ----------------------------------------------------------------- primitives

module rounded_rect(w, h, r) {
  if (r <= 0.05)
    square([w, h]);
  else {
    rr = min(r, min(w, h) / 2 - 0.05);
    offset(r = rr) offset(delta = -rr) square([w, h]);
  }
}

module rounded_rect_c(w, h, r) {
  translate([-w / 2, -h / 2]) rounded_rect(w, h, r);
}

module d_hole(depth) {
  intersection() {
    cylinder(d = shaft_d + 0.25, h = depth + 2);
    translate([-shaft_d, -shaft_d, -1])
      cube([shaft_d / 2 + shaft_flat + 0.15, 2 * shaft_d, depth + 4]);
  }
}

module wall_ring(thickness, radius) {
  difference() {
    linear_extrude(case_z + 2) rounded_rect(case_w, case_h, corner_r);
    translate([thickness, thickness, -1])
      linear_extrude(case_z + 4)
        rounded_rect(case_w - 2 * thickness, case_h - 2 * thickness, radius);
  }
}

// A slot with round ends. `length` is the overall length.
module slot(length, width, h) {
  span = max(0, length - width);
  hull() {
    translate([0, -span / 2, 0]) cylinder(d = width, h = h);
    translate([0, span / 2, 0]) cylinder(d = width, h = h);
  }
}

// ----------------------------------------------------------------- icons
// Each mark is centered on its own origin and sunk into the cap.

module icon_play() {
  linear_extrude(3)
    polygon([[-4.2, -7.4], [-4.2, 7.4], [10.2, 0]]);
}

module icon_cue() {
  translate([-8.2, -7.0, 0]) cube([3.2, 14.0, 3]);
  linear_extrude(3)
    polygon([[-2.6, -6.2], [-2.6, 6.2], [8.6, 0]]);
}

module chevron() {
  linear_extrude(3) polygon([
    [0, 4.6],
    [1.7, 4.6],
    [6.4, 0],
    [1.7, -4.6],
    [0, -4.6],
    [4.7, 0],
  ]);
}

// sign = 1 is next (>>|), sign = -1 is back (|<<).
module icon_skip(sign) {
  scale([sign, 1, 1]) {
    translate([-6.6, 0, 0]) chevron();
    translate([-1.2, 0, 0]) chevron();
    translate([5.6, -4.8, 0]) cube([1.7, 9.6, 3]);
  }
}

module icon_lights() {
  difference() {
    cylinder(d = 10.4, h = 3);
    translate([0, 0, -0.2]) cylinder(d = 6.2, h = 3.4);
  }
  for (i = [0:3])
    rotate(i * 90)
      translate([5.6, -0.55, 0])
        cube([2.0, 1.1, 3]);
}

module icon_theme() {
  difference() {
    linear_extrude(3) rounded_rect_c(12.2, 8.4, 1.2);
    translate([0, 0, -0.2])
      linear_extrude(3.4) rounded_rect_c(8.4, 5.0, 0.7);
  }
}

// ----------------------------------------------------------------- face
// Outer face at z = deck_t. This is also the print orientation.

module face_flat() {
  difference() {
    linear_extrude(deck_t) rounded_rect(face_w, face_h, r_face);
    screen_cut();
    jog_cuts();
    key_cuts();
    volume_cuts();
    fader_cuts();
    usb_cuts();
    face_screw_holes();
    pin_holes();
  }
}

module screen_cut() {
  ow = disp_w - 2 * window_lip;
  oh = disp_h - 2 * window_lip;
  translate([face_x(screen_cx), face_y(screen_cy), 0]) {
    translate([0, 0, -2])
      linear_extrude(deck_t + 4) rounded_rect_c(ow, oh, screen_r);
    hull() {
      translate([0, 0, deck_t - 1.4])
        linear_extrude(0.2) rounded_rect_c(ow, oh, screen_r);
      translate([0, 0, deck_t - 0.15])
        linear_extrude(0.2) rounded_rect_c(ow + 2.2, oh + 2.2, screen_r);
    }
  }
}

module jog_cuts() {
  translate([face_x(jog_x), face_y(jog_y), 0]) {
    translate([0, 0, deck_t - well_drop])
      cylinder(d = well_r * 2, h = well_drop + 1);
    translate([0, 0, panel_t]) cylinder(d = nut_d, h = deck_t);
    translate([0, 0, -1]) cylinder(d = enc_hole_d, h = deck_t + 2);
    // One machined ring just outside the well.
    gr = well_r + 2.6;
    translate([0, 0, deck_t - 0.4])
      difference() {
        cylinder(d = gr * 2 + 1.2, h = 1);
        translate([0, 0, -0.2]) cylinder(d = gr * 2 - 1.2, h = 1.4);
      }
  }
}

module key_cuts() {
  for (k = key_row)
    translate([face_x(k[0]), face_y(k[1]), 0]) {
      translate([0, 0, deck_t - key_well])
        cylinder(d = k[2] + 2.2, h = key_well + 1);
      // A machined ring around the big cue and play keys.
      if (k[2] > 30)
        translate([0, 0, deck_t - 0.4])
          difference() {
            cylinder(d = k[2] + 5.4, h = 0.6);
            translate([0, 0, -0.2]) cylinder(d = k[2] + 3.2, h = 1);
          }
      translate([0, 0, -1]) cylinder(d = key_hole_d, h = deck_t + 2);
      translate([k[3], k[4], -1])
        cylinder(d = k[2] > 30 ? led_d : led_d_sm, h = deck_t + 2);
    }
}

module volume_cuts() {
  translate([face_x(vol_x), face_y(vol_y), 0]) {
    translate([0, 0, deck_t - vol_well])
      cylinder(d = vol_d + 4, h = vol_well + 1);
    // A shallow ring in the well floor. The LEDs shine into it.
    translate([0, 0, deck_t - vol_well - 0.7])
      difference() {
        cylinder(d = vol_d - 2, h = 1);
        translate([0, 0, -0.2]) cylinder(d = vol_d - 8, h = 1.4);
      }
    translate([0, 0, panel_t]) cylinder(d = nut_d, h = deck_t);
    translate([0, 0, -1]) cylinder(d = enc_hole_d, h = deck_t + 2);
    for (i = [0:5])
      rotate(i * 60)
        translate([vol_led_r, 0, -1])
          cylinder(d = 3.2, h = deck_t + 2);
  }
}

module fader_cuts() {
  translate([face_x(fader_x), face_y(fader_y), 0]) {
    translate([0, 0, deck_t - fader_recess])
      linear_extrude(fader_recess + 1)
        rounded_rect_c(fader_chan_w, fader_chan_l, 3);
    translate([0, 0, -1]) slot(fader_slot_l, fader_slot_w, deck_t + 2);
    // One center tick on each side of the slot. No scale, no numbers.
    for (side = [-1, 1])
      translate([
        side * (fader_slot_w / 2 + 1.4) - 0.45,
        -2.2,
        deck_t - fader_recess - 0.4
      ])
        cube([0.9, 4.4, 0.6]);
    for (dy = [-1, 1])
      translate([0, dy * fader_screw_span / 2, 0]) {
        translate([0, 0, -1]) cylinder(d = clear_d, h = deck_t + 2);
        translate([0, 0, deck_t - fader_recess - 1.35])
          cylinder(d1 = clear_d, d2 = 6.2, h = 1.6);
      }
  }
}

module usb_cuts() {
  translate([face_x(usb_x), face_y(usb_y), deck_t - 1.6])
    linear_extrude(2) rounded_rect(usb_w, usb_h, 2);
  for (p = [usb_a, usb_c]) {
    translate([
      face_x(usb_x + p[0] - p[1] / 2),
      face_y(usb_y + usb_h / 2 - p[2] / 2),
      -1
    ]) linear_extrude(deck_t + 2) rounded_rect(p[1], p[2], 0.8);
    if (p[3] > 0)
      for (s = [-1, 1])
        translate([
          face_x(usb_x + p[0] + s * p[3] / 2),
          face_y(usb_y + usb_h / 2),
          -1
        ]) cylinder(d = clear_d, h = deck_t + 2);
  }
}

module face_screw_holes() {
  for (b = bosses)
    translate([face_x(b[0]), face_y(b[1]), 0]) {
      translate([0, 0, -1]) cylinder(d = clear_d, h = deck_t + 2);
      translate([0, 0, deck_t - 1.6])
        cylinder(d1 = clear_d, d2 = 6.6, h = 1.7);
    }
}

module pin_holes() {
  s = face_y(split_y);
  for (x = [72, face_w - 72])
    translate([x, s, deck_t / 2])
      rotate([-90, 0, 0])
        cylinder(d = 2.2, h = 14, center = true);
}

module face_lower() {
  s = face_y(split_y);
  intersection() {
    face_flat();
    translate([-2, -2, -1]) cube([face_w + 4, s + 2, deck_t + 2]);
  }
}

module face_upper() {
  s = face_y(split_y);
  intersection() {
    face_flat();
    translate([-2, s, -1]) cube([face_w + 4, face_h + 4, deck_t + 2]);
  }
}

// ----------------------------------------------------------------- body
// z = 0 is the wall side. Printed wall-side down.

module keyhole(x, y) {
  translate([x, y, -1]) cylinder(d = 9.2, h = floor_t + 2);
  translate([x - 2.2, y, -1]) cube([4.4, 11, floor_t + 2]);
  translate([x, y + 11, -1]) cylinder(d = 4.4, h = floor_t + 2);
  // Head pocket open to the inside, leaving 2 mm against the wall.
  translate([x - 5.5, y - 5, 2]) cube([11, 22, floor_t]);
}

module body_shell() {
  difference() {
    linear_extrude(case_z) rounded_rect(case_w, case_h, corner_r);
    // Interior, above the floor.
    translate([wall, wall, floor_t])
      linear_extrude(case_z)
        rounded_rect(case_w - 2 * wall, case_h - 2 * wall, r_wall);
    // The face drops into this opening and lands on the shelf.
    translate([rim_t, rim_t, case_z - deck_t])
      linear_extrude(deck_t + 2)
        rounded_rect(case_w - 2 * rim_t, case_h - 2 * rim_t, r_rim);
  }
}

module boss_at(x, y) {
  translate([x, y, floor_t - 0.2])
    cylinder(d = boss_d, h = case_z - deck_t - floor_t + 0.2);
}

module display_posts() {
  x0 = (case_w - disp_w) / 2;
  y0 = screen_y0;
  pts = [
    [x0 + 14, y0 + 14],
    [x0 + disp_w - 14, y0 + 14],
    [x0 + 14, y0 + disp_h - 14],
    [x0 + disp_w - 14, y0 + disp_h - 14],
  ];
  h = case_z - deck_t - disp_t - 0.7;
  for (p = pts)
    translate([p[0], p[1], floor_t - 0.2])
      cylinder(d = 8, h = h - floor_t + 0.2);
}

module splice_pads() {
  for (s = splices)
    translate([s[0] - splice_w / 2, s[1] - splice_l / 2, floor_t])
      cube([splice_w, splice_l, pad_h]);
}

module edge_features() {
  // Power lead, out the bottom edge.
  translate([case_w / 2 - 7, -1, 14])
    cube([14, wall + 2, 8]);
  for (dx = [-18, 18])
    translate([case_w / 2 + dx, -1, 18])
      rotate([-90, 0, 0])
        cylinder(d = 4.2, h = wall + 2);
  if (audio_jack_d > 0)
    translate([audio_jack_x, -1, 24])
      rotate([-90, 0, 0])
        cylinder(d = audio_jack_d + 0.3, h = wall + 2);
  // Intake along the bottom, exhaust up the sides near the Pi.
  for (i = [0:4])
    translate([36 + i * 28, -1, 30])
      cube([14, wall + 2, 2.4]);
  for (side = [0, 1]) {
    x0 = side == 0 ? -1 : case_w - wall - 0.2;
    for (i = [0:3])
      translate([x0, 294 + i * 18, 20 + (i % 2) * 8])
        cube([wall + 2, 12, 2.4]);
  }
}

module body_full() {
  difference() {
    union() {
      body_shell();
      for (b = bosses) boss_at(b[0], b[1]);
      display_posts();
      splice_pads();
    }
    for (b = bosses)
      translate([b[0], b[1], case_z - deck_t - 10])
        cylinder(d = pilot_d, h = 12);
    for (s = splices)
      for (dy = [-8, 8])
        translate([s[0], s[1] + dy, floor_t - 1])
          cylinder(d = pilot_d, h = pad_h + 2);
    for (k = keyholes) keyhole(k[0], k[1]);
    edge_features();
  }
}

module body_lower() {
  intersection() {
    body_full();
    translate([-4, -4, -4]) cube([case_w + 8, split_y + 4, case_z + 8]);
  }
}

module body_upper() {
  intersection() {
    body_full();
    translate([-4, split_y + seam, -4])
      cube([case_w + 8, case_h, case_z + 8]);
  }
}

// ----------------------------------------------------------------- small parts

// Flat platter. The top is one plane; the grip is only on the outer edge,
// and a hairline ring separates that edge from the playing surface.
module jog() {
  difference() {
    union() {
      cylinder(d = jog_d - 0.4, h = jog_h);
      cylinder(d = center_d, h = jog_h + center_raise);
      for (i = [0:95])
        rotate(i * 360 / 96)
          translate([jog_d / 2 - 0.55, 0, 0])
            cylinder(d = 1.15, h = jog_h, $fn = 6);
    }
    translate([0, 0, -1]) d_hole(shaft_depth);
    // Channel between the grip band and the flat playing surface.
    translate([0, 0, jog_h - 0.75])
      difference() {
        cylinder(d = jog_d - 13, h = 1.2);
        translate([0, 0, -0.2]) cylinder(d = jog_d - 18.2, h = 1.6);
      }
    // Short radial ticks on the grip band, sunk into the flat top.
    for (i = [0:79])
      rotate(i * 4.5)
        translate([jog_d / 2 - 9.2, -0.35, jog_h - 0.5])
          cube([7.6, 0.7, 0.8]);
    // Spindle dimple. Does not break through the top.
    translate([0, 0, jog_h + center_raise - 0.4])
      cylinder(d = 3.4, h = 1);
  }
}

// A round key cap. Origin is the center of the cap.
// The underside is hollow so an LED behind the mark can light it.
// The icon is a child, centered on the cap.
module round_cap(d) {
  inset = d < 28 ? 1.3 : 2.4;
  difference() {
    union() {
      cylinder(d = d, h = key_t);
      translate([0, 0, -key_stem_l])
        cylinder(d = key_stem_d, h = key_stem_l + 0.2);
    }
    translate([0, 0, key_t - 1.9]) children();
    if (d > 30)
      translate([0, 0, key_t - 0.45])
        difference() {
          cylinder(d = d - 1.4, h = 0.7);
          translate([0, 0, -0.2]) cylinder(d = d - 3.6, h = 1.1);
        }
    translate([0, 0, -0.2])
      difference() {
        cylinder(d = d - 2 * inset, h = key_t - 2.15);
        translate([0, 0, -0.2])
          cylinder(d = key_stem_d + 1.8, h = key_t);
      }
  }
}

module select_key() {
  round_cap(transport_d) icon_cue();
}

module play_key() {
  round_cap(transport_d) icon_play();
}

module lights_key() {
  round_cap(loop_d) scale(0.82) icon_lights();
}

module theme_key() {
  round_cap(loop_d) scale(0.82) icon_theme();
}

module back_key() {
  round_cap(search_d) scale(0.52) icon_skip(-1);
}

module next_key() {
  round_cap(search_d) scale(0.52) icon_skip(1);
}

// Short fluted knob, the vinyl-speed shape. The skirt clears the nut.
module volume_knob() {
  difference() {
    union() {
      cylinder(d = vol_d - 0.8, h = vol_h);
      cylinder(d = vol_d - 3.6, h = 1.45);
      for (i = [0:27])
        rotate(i * 360 / 28)
          translate([vol_d / 2 - 0.4, 0, 1.7])
            cylinder(d = 1.2, h = vol_h - 1.7, $fn = 6);
    }
    translate([0, 0, -1]) cylinder(d = nut_d + 0.8, h = 2.8);
    translate([0, 0, -1]) d_hole(6.4);
    // Indicator, pointing up the wall.
    translate([-0.55, 3.4, vol_h - 0.55])
      cube([1.1, vol_d / 2 - 5.2, 0.8]);
  }
}

// Tempo cap. Grooves run across the travel. The pocket takes the pot tab.
module fader_cap() {
  difference() {
    linear_extrude(fader_cap_h)
      rounded_rect_c(fader_cap_w, fader_cap_l, 1.8);
    translate([-fader_tab_w / 2, -fader_tab_t / 2, -1])
      cube([fader_tab_w, fader_tab_t, fader_tab_d + 1]);
    for (i = [-1:1])
      translate([-fader_cap_w / 2 - 0.4, i * 2.15 - 0.32, fader_cap_h - 0.7])
        cube([fader_cap_w + 0.8, 0.64, 0.9]);
  }
}

module splice() {
  difference() {
    linear_extrude(splice_t) rounded_rect(splice_w, splice_l, 2);
    for (dy = [-8, 8])
      translate([splice_w / 2, splice_l / 2 + dy, -1])
        cylinder(d = clear_d, h = splice_t + 2);
  }
}

module pin() {
  cylinder(d = 1.85, h = 12, $fn = 16);
}

// Icon face on the bed, stem up. `d` keeps the cap in the positive quadrant.
module on_bed(d) {
  translate([d / 2, d / 2, key_t]) rotate([180, 0, 0]) children();
}

// ------------------------------------------------------- preview internals

module switch_at(x, y) {
  translate([face_x(x), face_y(y), -8])
    color([0.16, 0.16, 0.17])
      cube([12, 12, 7.2], center = true);
}

module led_at(x, y, d) {
  color([1, 0.62, 0.22])
    translate([face_x(x), face_y(y), -1.2])
      cylinder(d = d, h = 2.6);
}

module guts() {
  color([0.015, 0.016, 0.02])
    translate([face_x(screen_cx), face_y(screen_cy), -disp_t])
      linear_extrude(disp_t)
        rounded_rect_c(disp_w, disp_h, screen_r);
  translate([face_x(screen_cx), face_y(screen_cy) - 2, -(disp_t + 8)]) {
    color([0.07, 0.32, 0.14]) cube([85, 56, 1.6], center = true);
    color([0.55, 0.58, 0.6]) translate([0, 0, -6]) cube([36, 36, 8], center = true);
  }
  translate([face_x(jog_x), face_y(jog_y), -14]) {
    color([0.08, 0.34, 0.16]) cube([19, 19, 12], center = true);
    color([0.72, 0.74, 0.76]) translate([0, 0, 6]) cylinder(d = 7, h = 14);
  }
  translate([face_x(vol_x), face_y(vol_y), -14]) {
    color([0.08, 0.34, 0.16]) cube([19, 19, 12], center = true);
    color([0.72, 0.74, 0.76]) translate([0, 0, 6]) cylinder(d = 7, h = 14);
  }
  translate([face_x(fader_x), face_y(fader_y), -7]) {
    color([0.12, 0.12, 0.13]) cube([14, 90, 8], center = true);
    color([0.7, 0.72, 0.74]) cube([1.6, 2.2, 10], center = true);
  }
  for (k = key_row) {
    switch_at(k[0], k[1]);
    led_at(k[0] + k[3], k[1] + k[4], k[2] > 30 ? 5 : 3);
  }
  translate([face_x(vol_x), face_y(vol_y), -1.2])
    for (i = [0:5])
      rotate(i * 60)
        translate([vol_led_r, 0, 0])
          color([1, 0.62, 0.22])
            cylinder(d = 3, h = 2.6);
}

module screen_glass() {
  ow = disp_w - 2 * window_lip - 0.8;
  oh = disp_h - 2 * window_lip - 0.8;
  translate([face_x(screen_cx) - ow / 2, face_y(screen_cy) - oh / 2, deck_t - 0.5])
    linear_extrude(0.4) rounded_rect(ow, oh, screen_r);
}

// ----------------------------------------------------------------- views

shell_c = [0.80, 0.86, 0.90, 0.24];
jog_c = [0.90, 0.93, 0.95, 0.45];
key_c = [0.16, 0.165, 0.17, 0.94];
vol_c = [0.88, 0.91, 0.93, 0.55];
fader_c = [0.10, 0.105, 0.11, 1];
metal_c = [0.62, 0.64, 0.66, 1];

module place_face() {
  translate([inset, inset, case_z - deck_t]) children();
}

module place_caps(zlift = 0) {
  z = case_z - key_well + 0.2 + zlift;
  color(key_c) {
    translate([col_x, cue_y, z]) select_key();
    translate([col_x, play_y, z]) play_key();
    translate([lights_x, loop_y, z]) lights_key();
    translate([theme_x, loop_y, z]) theme_key();
    translate([search_x, back_y, z]) back_key();
    translate([search_x, next_y, z]) next_key();
  }
  color(vol_c)
    translate([vol_x, vol_y, case_z - vol_well + 0.15 + zlift])
      volume_knob();
  color(fader_c)
    translate([fader_x, fader_y, case_z - fader_recess + 0.2 + zlift])
      fader_cap();
}

module assembly() {
  color(shell_c) body_full();
  color(shell_c) place_face() face_flat();
  if ($preview) {
    color([0.01, 0.012, 0.016]) place_face() screen_glass();
    place_face() guts();
  }
  // Platter nested in the well, top parallel to the wall.
  color(jog_c)
    translate([jog_x, jog_y, case_z - well_drop + 0.35])
      jog();
  place_caps();
  color(metal_c)
    for (s = splices)
      translate([s[0] - splice_w / 2, s[1] - splice_l / 2, floor_t + pad_h])
        splice();
}

module exploded() {
  color(shell_c) body_full();
  translate([0, 0, 36]) {
    color(shell_c) place_face() face_flat();
    if ($preview) color([0.01, 0.012, 0.016]) place_face() screen_glass();
    color(jog_c)
      translate([jog_x, jog_y, case_z - well_drop + 18])
        jog();
    place_caps(16);
  }
}

module section_view() {
  difference() {
    assembly();
    translate([jog_x, -20, -20]) cube([400, case_h + 40, case_z + 40]);
  }
}

// ----------------------------------------------------------------- dispatch

if (part == "assembly") assembly();
else if (part == "exploded") exploded();
else if (part == "section") section_view();
else if (part == "body_lower") body_lower();
else if (part == "body_upper")
  translate([0, -(split_y + seam), 0]) body_upper();
else if (part == "face_lower") face_lower();
else if (part == "face_upper")
  translate([0, -face_y(split_y), 0]) face_upper();
else if (part == "jog") jog();
else if (part == "select") on_bed(transport_d) select_key();
else if (part == "play") on_bed(transport_d) play_key();
else if (part == "search_back") on_bed(search_d) back_key();
else if (part == "search_next") on_bed(search_d) next_key();
else if (part == "lights") on_bed(loop_d) lights_key();
else if (part == "theme") on_bed(loop_d) theme_key();
else if (part == "volume") volume_knob();
else if (part == "fader") fader_cap();
else if (part == "splice") splice();
else if (part == "pin") pin();
