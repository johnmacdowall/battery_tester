# 4-Channel AA NiMH Capacity Tester

An ESP32-based tester that measures the real capacity of up to four AA NiMH cells at once. Each cell is discharged at about 0.5 A down to 1.0 V while the tester counts the milliamp-hours it actually delivered. Results show live on a 2.0" colour TFT and stream over USB serial as CSV.

![Screen mock-up](screen_preview_v2.png)

## How it works

1. Drop a fully charged cell into a slot. After it reads above 1.10 V for 3 seconds, the test starts.
2. The ESP32 turns on that slot's MOSFET, and the cell discharges through a 2.2 Ω power resistor (about 0.5 A).
3. Every second, the slot's INA219 measures voltage and current, and the firmware adds current × time to a running mAh total.
4. When the cell drops to 1.00 V under load (three readings in a row), the load switches off and the final mAh stays on screen in green, marked **DONE**.
5. Pull the cell out and the slot resets for the next one.

Each slot is fully independent: cells can be started and finished at different times.

## Features

- Four independent channels
- Counts mAh up from zero, so you see what the cell really holds, not what the label says
- Colour display: one upright column per slot, with a 10-segment battery gauge, big mAh digits, voltage and current
- At-a-glance status colours: cyan running, green done, grey empty, red fault
- CSV logging over USB serial at 115200 baud
- Safety stops: over-current (900 mA) and a 10-hour time limit
- I2C bus scan at startup, to make wiring problems easy to find
- 3D-printed enclosure designed to print without supports, with a reverse-polarity guard on every slot
- AAA cells work too, using AAA-to-AA adapter sleeves

## Hardware

| Qty | Part | Notes |
|---|---|---|
| 1 | ESP32 WROOM dev board (30-pin) | Powered over USB. The cells never power the circuit. |
| 4 | INA219 current sensor breakout | 0.1 Ω shunt. Address pads set per channel (below). |
| 4 | IRLB3034 N-channel MOSFET (TO-220) | Logic-level, fully on at 3.3 V. No heatsink needed at 0.5 A. |
| 4 | 2.2 Ω, 5 W ceramic cement resistor | The discharge load. Runs warm (about 0.6 W each). |
| 4 | 220 Ω resistor | MOSFET gate resistor |
| 4 | 10 kΩ resistor | Gate pull-down, keeps loads off during boot |
| 1 | 2.0" IPS TFT, 240×320, ST7789, 8-pin SPI | 3.3 V |
| 8 | AA contacts, 13 × 12.5 mm plates with a centred solder tab | One + plate and one spring per slot |
| 1 | Perfboard, about 70 × 90 mm | |
| 4 | M2 screws | Hold the cell-bay insert |
| 4 | M3 × 8 countersunk screws | Hold the bottom plate |
| 4 | M2 screws | Hold the display |
| 4 | Stick-on rubber feet, 3 mm or taller | Let the floor vents breathe |

Use 22 AWG or heavier wire for the load path of each channel.

## Wiring

- Schematic: [battery_tester_schematic.png](battery_tester_schematic.png) ([PDF](battery_tester_schematic.pdf))
- Perfboard wiring map: [battery_tester_wiring_map.png](battery_tester_wiring_map.png)

### Each channel (repeat ×4)

```
Cell +  →  INA219 Vin+
INA219 Vin−  →  2.2 Ω resistor  →  MOSFET drain
MOSFET source  →  common GND  ←  Cell −
ESP32 GPIO  →  220 Ω  →  MOSFET gate,  10 kΩ from gate to source
```

Every slot's + and − contacts must be wired on their own. Never join the + contacts of different slots.

IRLB3034 pins, printed side facing you, legs down: **Gate, Drain, Source** from left to right. The metal tab is connected to the drain.

### ESP32 pin assignments

| Function | ESP32 pin |
|---|---|
| I2C SDA (all INA219s) | GPIO 21 |
| I2C SCL (all INA219s) | GPIO 22 |
| Gate, channel 1 | GPIO 25 |
| Gate, channel 2 | GPIO 26 |
| Gate, channel 3 | GPIO 27 |
| Gate, channel 4 | GPIO 32 |
| Display SCL (SPI clock) | GPIO 18 |
| Display SDA (SPI data) | GPIO 23 |
| Display CS | GPIO 5 |
| Display DC | GPIO 16 (RX2) |
| Display RES | GPIO 17 (TX2) |
| Display BLK | GPIO 4 |
| INA219 Vcc, display VCC | 3V3 |

The display's SCL and SDA pins are SPI, not I2C. Keep them off GPIO 21 and 22.

### INA219 addresses

| Channel | Address | Pads to bridge |
|---|---|---|
| 1 | 0x40 | none |
| 2 | 0x41 | A0 |
| 3 | 0x44 | A1 |
| 4 | 0x45 | A0 and A1 |

## Firmware

Built with VS Code and PlatformIO.

1. Open this folder in PlatformIO.
2. Build and upload. PlatformIO installs the Adafruit INA219, ST7789 and GFX libraries automatically.
3. Use **Upload and Monitor** rather than plain Upload, so the serial monitor doesn't hold the COM port.

At startup, the serial monitor lists every I2C device found, then whether each INA219 answered:

```
# 4-channel NiMH capacity tester
# I2C scan: 0x40 0x41 0x44 0x45  (4 devices)
# INA219 slot 1 at 0x40: found
...
```

### Settings

All in `src/main.cpp`:

| Setting | Default | What it does |
|---|---|---|
| `CUTOFF_V` | 1.00 V | End-of-test voltage under load |
| `DETECT_V` | 1.10 V | Voltage that counts as a cell being inserted |
| `SETTLE_MS` | 3000 ms | How long a cell must be present before its test starts |
| `RATED_MAH` | 2800 | Full scale of the battery gauge |
| `MAX_CURRENT_MA` | 900 mA | Over-current safety stop |
| `MAX_TEST_MS` | 10 hours | Time-limit safety stop |

If the screen is upside down, change `tft.setRotation(1)` to `tft.setRotation(3)`.

### Serial log

While a slot is running, it prints one CSV line per second:

```
ms,slot,state,volts,mA,mAh
182000,1,RUN,1.243,511.2,25.8
```

Start and finish events are printed as comments starting with `#`, including the final mAh and the test time.

## Using it

- **Charge first.** The tester only discharges. Charge cells fully in your charger and let them rest about an hour before testing.
- **Expect about 5 to 6 hours** for a healthy 2800 mAh cell at 0.5 A.
- **Read the result** after the column turns green. A cell well below its rating is worn out, or wasn't fully charged.
- **AAA cells:** use AAA-to-AA adapter sleeves. The gauge just won't fill as far.
- **Missing sensors:** a column showing **FAULT** from power-up means that slot's INA219 wasn't found. Check the startup scan in the serial monitor.

## Enclosure

The enclosure is designed in OpenSCAD in three parts, so that none of them needs supports:

| Part | File | Print orientation |
|---|---|---|
| Shell (top cup, display window, vents) | `battery_tester_shell.scad` | Top face down |
| Cell-bay insert (troughs, contact grooves, finger channel) | `battery_tester_insert.scad` | Right side up |
| Bottom plate (perfboard standoffs, resistor cradle, USB opening) | `battery_tester_plate.scad` | Flat side down |

All sizes live in `battery_tester_enclosure.scad`. Open it on its own to see the three parts assembled. To export a part, open its file, press F6, then use File → Export → Export as STL.

**Assembly:**

1. Screw the display to the posts under the shell top (M2).
2. Drop the cell-bay insert into the shell from underneath, with its top flush, and fix it with 4 M2 screws through its flanges.
3. Slide the contact plates into their grooves, with their solder tabs through the slits in the floor.
4. Mount the perfboard on the plate's standoffs and lay the resistors in the cradle.
5. Screw the plate on with 4 M3 countersunk screws from underneath.

**Things to tune after a test print:**

- `cell_space`: the gap between the + plate and the spring. Adjust it until cells seat firmly.
- `guard_t`: the thin wall in front of each + plate that stops a reversed cell making contact. If cells don't connect, try 0.6, or set it to 0 to remove the wall.
- `show_numbers`: engraved slot numbers, off by default.

## Accuracy notes

- Voltage is measured at the INA219, not at the cell. Resistance in wires and contacts makes the reading slightly low under load, so tests can stop a little early and under-report capacity. Keep load wiring short and thick.
- The current isn't perfectly constant: it falls from about 0.55 A to 0.45 A as the cell discharges. That doesn't matter for the result, because the firmware integrates the measured current, not an assumed one.

## Safety

- NiMH cells only (AAA in adapter sleeves is fine). Don't test lithium cells in this tester: the fixed 2.2 Ω load would pull far too much current from them.
- The resistors get warm. Keep the vents clear.
- Always insert cells with + toward the guarded contact.
