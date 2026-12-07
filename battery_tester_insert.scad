// Battery tester - CELL-BAY INSERT only, ready to print.
// Right side up: troughs and finger channel face up, so no supports.
// Press F6 to render, then File > Export > Export as STL.
// All the measurements live in battery_tester_enclosure.scad; edit them there.
// (OpenSCAD will warn that `part` was overwritten. That's expected.)

include <battery_tester_enclosure.scad>
part = "insert_print";
