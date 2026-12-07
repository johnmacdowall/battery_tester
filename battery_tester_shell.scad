// Battery tester - SHELL (the top cup) only, ready to print.
// Already flipped top face down on the bed.
// Press F6 to render, then File > Export > Export as STL.
// All the measurements live in battery_tester_enclosure.scad; edit them there.
// (OpenSCAD will warn that `part` was overwritten. That's expected.)

include <battery_tester_enclosure.scad>
part = "shell_print";
