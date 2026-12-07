// 4-channel AA NiMH capacity tester
// ESP32 WROOM + 4x INA219 (I2C) + 2.0" ST7789 240x320 (SPI) + 4x IRLB3034 load switches
//
// How it works
//  - Put a fully charged cell in a slot. When the tester sees a cell (> 1.10 V)
//    for 3 seconds it turns that slot's MOSFET on and starts counting mAh from 0.
//  - The cell discharges through its 2.2 ohm resistor (about 0.5 A).
//  - When the cell voltage under load falls to 1.00 V, the load switches off and
//    the final mAh stays on screen marked DONE.
//  - Pull the cell out and the slot resets, ready for the next one.
//  - Every second a CSV line goes out over USB serial (115200) for logging.

#include <Arduino.h>
#include <Wire.h>
#include <SPI.h>
#include <Adafruit_INA219.h>
#include <Adafruit_GFX.h>
#include <Adafruit_ST7789.h>

// ---------------- Pins (match the schematic) ----------------
#define I2C_SDA   21
#define I2C_SCL   22

#define TFT_SCLK  18   // display pin "SCL"
#define TFT_MOSI  23   // display pin "SDA"
#define TFT_CS     5
#define TFT_DC    16
#define TFT_RST   17
#define TFT_BLK    4

const uint8_t GATE_PIN[4] = {25, 26, 27, 32};
const uint8_t INA_ADDR[4] = {0x40, 0x41, 0x44, 0x45};

// ---------------- Test settings ----------------
const float RATED_MAH       = 2800.0;  // progress bar full scale
const float CUTOFF_V        = 1.00;    // stop when the cell drops to this under load
const float DETECT_V        = 1.10;    // a cell above this counts as inserted
const float REMOVED_V       = 0.50;    // below this the slot is treated as empty
const uint32_t SETTLE_MS    = 3000;    // cell must be present this long before starting
const uint8_t  CUTOFF_COUNT = 3;       // readings below cutoff in a row before stopping
const float MAX_CURRENT_MA  = 900.0;   // safety: stop if current is ever higher
const uint32_t MAX_TEST_MS  = 10UL * 3600UL * 1000UL;  // safety: 10 hour limit
const uint32_t SAMPLE_MS    = 1000;    // read + redraw once a second

// ---------------- Objects ----------------
Adafruit_INA219 ina[4] = {
  Adafruit_INA219(0x40), Adafruit_INA219(0x41),
  Adafruit_INA219(0x44), Adafruit_INA219(0x45)
};
Adafruit_ST7789 tft = Adafruit_ST7789(TFT_CS, TFT_DC, TFT_RST);

enum SlotState { EMPTY, SETTLING, RUNNING, DONE, FAULT };

struct Slot {
  bool      sensorOk   = false;
  SlotState state      = EMPTY;
  float     volts      = 0;     // cell voltage (bus + shunt)
  float     mA         = 0;
  double    mAh        = 0;
  uint32_t  stateSince = 0;     // millis() when the state began
  uint32_t  lastSample = 0;
  uint8_t   lowCount   = 0;
  SlotState drawnState = FAULT; // forces a full redraw the first time
  int8_t    drawnSegs  = -1;    // gauge segments currently lit
  bool      blinkOn    = false; // "filling" segment flash
};
Slot slot[4];

// One cool cyan accent; green only for DONE, red only for FAULT
const uint16_t ACCENT    = 0x05FF;
const uint16_t DIM       = 0x2945;   // dark grey-blue for unlit segments
const uint16_t GRID      = 0x2104;   // column dividers
const uint16_t GREY      = 0x8410;

// ---------------- Screen layout (landscape 320 x 240) ----------------
// Four upright columns, one per cell, left to right like the slots.
// Each column: slot number, a battery gauge with 10 segments that fill
// toward RATED_MAH, then big mAh, voltage, and current or status.
const int HEADER_H = 28;
const int COL_W    = 80;
// battery gauge geometry, relative to the column's left edge
const int BAT_X    = 18, BAT_W = 44;       // body
const int BAT_Y    = 62, BAT_H = 108;
const int NUB_X    = 32, NUB_W = 16, NUB_H = 6;
const int SEG_X    = 22, SEG_W = 36;
const int SEG_H    = 8,  SEG_PITCH = 10;
const int SEGS     = 10;
const int SEG_BOTTOM = BAT_Y + BAT_H - 4;  // bottom edge of the lowest segment
// text rows
const int Y_NUM    = 33;    // slot number
const int Y_MAH    = 176;   // size 3, 24 px tall
const int Y_VOLT   = 203;   // size 2, 16 px tall
const int Y_LINE   = 222;   // size 2

void setLoad(int i, bool on) { digitalWrite(GATE_PIN[i], on ? HIGH : LOW); }

const char* stateText(SlotState s) {
  switch (s) {
    case EMPTY:    return "EMPTY";
    case SETTLING: return "WAIT";
    case RUNNING:  return "RUN";
    case DONE:     return "DONE";
    default:       return "FAULT";
  }
}

uint16_t frameColor(SlotState s) {
  switch (s) {
    case RUNNING:
    case SETTLING: return ACCENT;
    case DONE:     return ST77XX_GREEN;
    case FAULT:    return ST77XX_RED;
    default:       return 0x4208;  // empty: quiet grey
  }
}

void drawHeader() {
  tft.fillRect(0, 0, 320, HEADER_H, ST77XX_BLACK);
  tft.setTextSize(2);
  tft.setTextColor(ST77XX_WHITE, ST77XX_BLACK);
  // centre the title on the full 320 px width using its real pixel bounds
  const char* title = "NiMH CAPACITY TESTER";
  int16_t bx, by; uint16_t bw, bh;
  tft.getTextBounds(title, 0, 0, &bx, &by, &bw, &bh);
  tft.setCursor((320 - (int)bw) / 2 - bx, 7);
  tft.print(title);
  tft.drawFastHLine(0, HEADER_H - 2, 320, ACCENT);
  for (int c = 1; c < 4; c++) tft.drawFastVLine(c * COL_W, HEADER_H + 4, 240 - HEADER_H - 8, GRID);
}

// print text centred in a column at a given size, clearing that line first
void centred(int x0, int y, int size, const char* txt, uint16_t fg) {
  int w = strlen(txt) * 6 * size;
  tft.fillRect(x0 + 2, y, COL_W - 3, 8 * size, ST77XX_BLACK);
  tft.setTextSize(size);
  tft.setTextColor(fg, ST77XX_BLACK);
  tft.setCursor(x0 + (COL_W - w) / 2, y);
  tft.print(txt);
}

void drawSegment(int x0, int k, uint16_t color) {
  int y = SEG_BOTTOM - (k + 1) * SEG_PITCH + (SEG_PITCH - SEG_H);
  tft.fillRect(x0 + SEG_X, y, SEG_W, SEG_H, color);
}

// Static parts of a column; redrawn whenever the slot changes state
void drawColumnFrame(int i) {
  Slot &s = slot[i];
  int x0 = i * COL_W;
  uint16_t fc = frameColor(s.state);
  tft.fillRect(x0 + 2, HEADER_H + 2, COL_W - 3, 240 - HEADER_H - 2, ST77XX_BLACK);

  // slot number in an outlined tag
  tft.drawRoundRect(x0 + 26, Y_NUM - 3, 28, 22, 4, fc);
  char n[2] = { char('1' + i), 0 };
  centred(x0, Y_NUM, 2, n, fc);

  // battery body and + nub; doubled outline while running
  tft.fillRect(x0 + NUB_X, BAT_Y - NUB_H, NUB_W, NUB_H, fc);
  tft.drawRoundRect(x0 + BAT_X, BAT_Y, BAT_W, BAT_H, 5, fc);
  if (s.state == RUNNING) tft.drawRoundRect(x0 + BAT_X + 1, BAT_Y + 1, BAT_W - 2, BAT_H - 2, 4, fc);

  for (int k = 0; k < SEGS; k++) drawSegment(x0, k, DIM);
  s.drawnSegs = 0;
}

void drawColumn(int i) {
  Slot &s = slot[i];
  int x0 = i * COL_W;
  char buf[12];

  if (s.drawnState != s.state) {
    drawColumnFrame(i);
    s.drawnState = s.state;
  }

  // ---- gauge segments ----
  int lit = 0;
  if (s.state == RUNNING || s.state == DONE) {
    lit = (int)(SEGS * s.mAh / RATED_MAH);
    if (lit > SEGS) lit = SEGS;
  }
  uint16_t on = (s.state == DONE) ? ST77XX_GREEN : ACCENT;
  if (lit != s.drawnSegs) {
    for (int k = 0; k < SEGS; k++) drawSegment(x0, k, k < lit ? on : DIM);
    s.drawnSegs = lit;
  }
  // while running, the segment being filled flashes once a second
  if (s.state == RUNNING && lit < SEGS) {
    s.blinkOn = !s.blinkOn;
    drawSegment(x0, lit, s.blinkOn ? 0x0333 : DIM);   // dim cyan / off
  }

  // ---- big mAh ----
  if (s.state == RUNNING || s.state == DONE) snprintf(buf, sizeof(buf), "%d", (int)(s.mAh + 0.5));
  else snprintf(buf, sizeof(buf), "--");
  centred(x0, Y_MAH, 3, buf, s.state == DONE ? ST77XX_GREEN : ST77XX_WHITE);

  // ---- voltage ----
  if (s.state == EMPTY || s.state == FAULT) snprintf(buf, sizeof(buf), "---");
  else snprintf(buf, sizeof(buf), "%4.2fV", s.volts);
  centred(x0, Y_VOLT, 2, buf, ACCENT);

  // ---- current while running, otherwise the status ----
  if (s.state == RUNNING) {
    snprintf(buf, sizeof(buf), "%dmA", (int)(s.mA + 0.5));
    centred(x0, Y_LINE, 2, buf, GREY);
  } else {
    centred(x0, Y_LINE, 2, stateText(s.state), frameColor(s.state) == 0x4208 ? GREY : frameColor(s.state));
  }
}

void readSlot(int i) {
  Slot &s = slot[i];
  if (!s.sensorOk) return;
  float busV   = ina[i].getBusVoltage_V();
  float shuntV = ina[i].getShuntVoltage_mV() / 1000.0;
  s.volts = busV + shuntV;          // voltage at the cell's + terminal
  s.mA    = ina[i].getCurrent_mA();
  if (s.mA < 0) s.mA = 0;
}

void startTest(int i) {
  Slot &s = slot[i];
  s.mAh = 0;
  s.lowCount = 0;
  s.lastSample = millis();
  s.state = RUNNING;
  s.stateSince = millis();
  setLoad(i, true);
  Serial.printf("# slot %d START  %.3f V open circuit\n", i + 1, s.volts);
}

void finishTest(int i, SlotState endState, const char* why) {
  Slot &s = slot[i];
  setLoad(i, false);
  uint32_t mins = (millis() - s.stateSince) / 60000UL;   // test length
  s.state = endState;
  s.stateSince = millis();
  Serial.printf("# slot %d %s  %.0f mAh in %lu min  (%s)\n", i + 1,
                endState == DONE ? "DONE" : "FAULT", s.mAh, (unsigned long)mins, why);
}

void updateSlot(int i) {
  Slot &s = slot[i];
  uint32_t now = millis();

  if (!s.sensorOk) { s.state = FAULT; return; }

  switch (s.state) {
    case EMPTY:
      if (s.volts > DETECT_V) { s.state = SETTLING; s.stateSince = now; }
      break;

    case SETTLING:
      if (s.volts < DETECT_V) { s.state = EMPTY; s.stateSince = now; }
      else if (now - s.stateSince >= SETTLE_MS) startTest(i);
      break;

    case RUNNING: {
      // add up charge since the last sample
      double hours = (now - s.lastSample) / 3600000.0;
      s.lastSample = now;
      s.mAh += s.mA * hours;

      if (s.volts < REMOVED_V) {             // cell pulled out mid-test
        setLoad(i, false);
        Serial.printf("# slot %d removed during test at %.0f mAh\n", i + 1, s.mAh);
        s.state = EMPTY; s.stateSince = now;
        break;
      }
      if (s.mA > MAX_CURRENT_MA) { finishTest(i, FAULT, "over current"); break; }
      if (now - s.stateSince > MAX_TEST_MS) { finishTest(i, DONE, "time limit"); break; }

      if (s.volts <= CUTOFF_V) {
        if (++s.lowCount >= CUTOFF_COUNT) finishTest(i, DONE, "reached cutoff");
      } else {
        s.lowCount = 0;
      }
      break;
    }

    case DONE:
    case FAULT:
      // hold the result until the cell is taken out
      if (s.volts < REMOVED_V) { s.state = EMPTY; s.stateSince = now; }
      break;
  }
}

void setup() {
  // Loads off first thing (the 10K pull-downs also hold them off during boot)
  for (int i = 0; i < 4; i++) { pinMode(GATE_PIN[i], OUTPUT); setLoad(i, false); }

  Serial.begin(115200);
  delay(200);
  Serial.println("# 4-channel NiMH capacity tester");

  pinMode(TFT_BLK, OUTPUT);
  digitalWrite(TFT_BLK, HIGH);
  SPI.begin(TFT_SCLK, -1, TFT_MOSI, TFT_CS);
  tft.init(240, 320);
  tft.setRotation(1);           // landscape, right way up in the enclosure; use 3 to flip 180 degrees
  tft.fillScreen(ST77XX_BLACK);
  drawHeader();

  Wire.begin(I2C_SDA, I2C_SCL);

  // Scan the whole I2C bus and list every device that answers
  Serial.print("# I2C scan:");
  int nFound = 0;
  for (uint8_t addr = 0x08; addr < 0x78; addr++) {
    Wire.beginTransmission(addr);
    if (Wire.endTransmission() == 0) { Serial.printf(" 0x%02X", addr); nFound++; }
  }
  Serial.printf("  (%d device%s)\n", nFound, nFound == 1 ? "" : "s");
  for (int i = 0; i < 4; i++) {
    slot[i].sensorOk = ina[i].begin();
    if (slot[i].sensorOk) ina[i].setCalibration_32V_1A();   // finer steps below 1 A
    Serial.printf("# INA219 slot %d at 0x%02X: %s\n", i + 1, INA_ADDR[i],
                  slot[i].sensorOk ? "found" : "NOT FOUND");
    if (!slot[i].sensorOk) slot[i].state = FAULT;
  }

  Serial.println("ms,slot,state,volts,mA,mAh");
  for (int i = 0; i < 4; i++) drawColumn(i);
}

void loop() {
  static uint32_t lastTick = 0;
  uint32_t now = millis();
  if (now - lastTick < SAMPLE_MS) return;
  lastTick = now;

  for (int i = 0; i < 4; i++) {
    readSlot(i);
    updateSlot(i);
    drawColumn(i);
    if (slot[i].state == RUNNING)
      Serial.printf("%lu,%d,%s,%.3f,%.1f,%.1f\n", (unsigned long)now, i + 1,
                    stateText(slot[i].state), slot[i].volts, slot[i].mA, slot[i].mAh);
  }
}
