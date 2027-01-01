// Case for the Smart USB Relay: base and lid.
// Origin: lower left corner of the PCB in the KiCad top view, z = 0 at its lower face, mm.
// Render one part: openscad -D 'part="base"' -o case-base.stl case.scad

part = "assembly"; // base, lid, assembly, collision
board_stl = "board.stl"; // mesh from scripts/render_case.sh

// Board and connectors
board = [30.5, 23.2];
pcb_t = 1.6;
usb_y = 10.3; // center line of both connectors
usb_c = [8.94, 3.3];
usb_c_front = -0.75;
usb_a = [14.6, 7.1];
tails = 1.5; // socket tails below the PCB

// SuperMini: 5 mm sockets plus the 2.5 mm spacer of the pin header. Measure the gap
// between both boards and change it here if other parts are used.
// The module's USB-C receptacle points towards -y.
module_gap = 7.5;
module_pcb_t = 1;
module_usb_h = 3.3;
module_top = pcb_t + module_gap + module_pcb_t + module_usb_h;
module_y = [-1.6, 23.7];

// SW1 actuator, reaches through the end wall
switch_y = 17.99;
switch_z = pcb_t + 1.7;
switch_d = 2;

// Printing, 0.4 mm nozzle
clearance = 0.3;
end_wall = 1.6;
side_wall = 2.2;
floor_t = 1.6;
roof_t = 1.6;
corner_r = 3;
fit = 0.12;
lip_t = 0.9;
lip_h = 3;
snap = 0.35;
snap_x = [5, 19]; // clear of the lid posts
plug = [12.8, 7]; // pocket for the USB-C plug overmold

cavity_x = [-clearance, board.x + clearance];
cavity_y = [module_y[0] - clearance, module_y[1] + clearance];
outer_x = [cavity_x[0] - end_wall, cavity_x[1] + end_wall];
outer_y = [cavity_y[0] - side_wall, cavity_y[1] + side_wall];
z_floor = -tails - 0.5;
z_bottom = z_floor - floor_t;
z_split = pcb_t + usb_c[1] / 2;
z_roof = module_top + 0.6;
z_top = z_roof + roof_t;
lip_x = [cavity_x[0] + 4, cavity_x[1] - 4];

$fn = 48;
eps = 0.01;

module cuboid(x, y, z) {
    translate([x[0], y[0], z[0]]) cube([x[1] - x[0], y[1] - y[0], z[1] - z[0]]);
}

module shell(z) {
    translate([0, 0, z[0]]) linear_extrude(z[1] - z[0])
        translate([outer_x[0] + corner_r, outer_y[0] + corner_r]) offset(corner_r)
            square([outer_x[1] - outer_x[0] - 2 * corner_r, outer_y[1] - outer_y[0] - 2 * corner_r]);
}

module opening(x, width, z, r) {
    translate([x[0], usb_y, (z[0] + z[1]) / 2]) rotate([90, 0, 90]) linear_extrude(x[1] - x[0])
        offset(r) square([width - 2 * r, z[1] - z[0] - 2 * r], center = true);
}

module connector_openings() {
    opening([outer_x[0] - 1, cavity_x[0] + eps], usb_c.x + 0.4, [pcb_t - 0.2, pcb_t + usb_c[1] + 0.2], 1);
    opening([outer_x[0] - 1, usb_c_front], plug.x, [z_split - plug[1] / 2, z_split + plug[1] / 2], 2.4);
    opening([cavity_x[1] - eps, outer_x[1] + 1], usb_a.x + 0.5, [pcb_t - 0.2, pcb_t + usb_a[1] + 0.2], 0.3);
}

module button_opening() {
    d = switch_d + 2 * clearance;
    translate([outer_x[0] - 1, switch_y, switch_z]) rotate([0, 90, 0])
        cylinder(d = d, h = end_wall + 1 + eps);
    // Joins the USB-C opening, the wall between them would be too thin to print
    cuboid([outer_x[0] - 1, cavity_x[0] + eps], [usb_y, switch_y], [switch_z - d / 2, switch_z + d / 2]);
}

// Triangular ridge along both long sides, grown by gap for the matching groove.
module snap_ridges(gap) {
    for (side = [0, 1]) translate([(snap_x[0] + snap_x[1]) / 2, side ? cavity_y[1] + lip_t : cavity_y[0] - lip_t, z_split + lip_h * 0.55])
        mirror([0, side ? 0 : 1, 0]) rotate([90, 0, 90])
            linear_extrude(snap_x[1] - snap_x[0] + 2 * gap, center = true)
                polygon([[-0.1, -0.5 - gap], [snap + gap / 2, 0], [-0.1, 1 + gap]]);
}

module lip(gap) {
    for (y = [[cavity_y[0] - lip_t - gap, cavity_y[0] + eps], [cavity_y[1] - eps, cavity_y[1] + lip_t + gap]])
        cuboid([lip_x[0] - gap, lip_x[1] + gap], y, [z_split - eps, z_split + lip_h + gap]);
}

// Ledges carry the board edge, the fence behind them locates it.
module board_supports() {
    for (x = [[6, 15], [20.5, 28.5]]) {
        cuboid(x, [cavity_y[0] - eps, 0.9], [z_floor - eps, 0]);
        cuboid(x, [cavity_y[0] - eps, -0.15], [-eps, pcb_t]);
        cuboid(x, [board.y - 0.9, cavity_y[1] + eps], [z_floor - eps, 0]);
        cuboid(x, [board.y + 0.15, cavity_y[1] + eps], [-eps, pcb_t]);
    }
}

module base() {
    difference() {
        union() {
            difference() {
                shell([z_bottom, z_split]);
                cuboid(cavity_x, cavity_y, [z_floor, z_split + 1]);
            }
            lip(0);
            snap_ridges(0);
            board_supports();
        }
        connector_openings();
        button_opening();
    }
}

// Posts hold the board down beside the USB-A connector. The USB-C opening holds the other end.
module hold_down_posts() {
    x = [20.5, 28.5];
    z_wall = z_split + lip_h + 0.5; // joined to the lid wall above the base lip
    for (gap = [[0.5, pcb_t + 0.1], [-eps, z_wall]]) {
        cuboid(x, [cavity_y[0] + gap[0], 0.7], [gap[1], z_roof + eps]);
        cuboid(x, [board.y - 0.9, cavity_y[1] - gap[0]], [gap[1], z_roof + eps]);
    }
}

module lid() {
    difference() {
        union() {
            difference() {
                shell([z_split, z_top]);
                cuboid(cavity_x, cavity_y, [z_split - 1, z_roof]);
            }
            hold_down_posts();
        }
        lip(fit);
        snap_ridges(fit);
        connector_openings();
        button_opening();
    }
}

// SuperMini and its sockets, which are not part of the board mesh
module supermini() {
    translate([10.28, 11.68, 0]) {
        cuboid([-9.2, 9.2], [-12, 12], [pcb_t + module_gap, pcb_t + module_gap + module_pcb_t]);
        cuboid([-4.5, 4.5], [-13, -5.6], [pcb_t + module_gap, module_top]);
        for (y = [[-11.4, -3.8], [1.3, 11.4]]) cuboid([6.4, 8.9], y, [pcb_t, pcb_t + module_gap]);
        for (y = [[-11.4, -6.4], [8.9, 11.4]]) cuboid([-8.9, -6.4], y, [pcb_t, pcb_t + module_gap]);
    }
}

module electronics() {
    import(board_stl);
    supermini();
}

if (part == "base") base();
if (part == "lid") translate([0, 0, z_top]) rotate([180, 0, 0]) lid();
if (part == "collision") {
    intersection() {
        electronics();
        union() { base(); lid(); }
    }
    intersection() {
        base();
        lid();
    }
}
if (part == "assembly") {
    color("dimgray") base();
    color("seagreen") electronics();
    color("gainsboro") translate([0, 0, 18]) lid();
}
