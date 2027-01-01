# Smart USB Relay v2.0 - design

Inline box: USB-C charger -> box -> USB-A device. Switches 5 V power, controlled from Home Assistant via ESPHome over Thread or with a push button.

## Electrical

- 5 V only, no USB PD, no data. Rated 1.5 A continuous.
- **Input (J1)**: 6-pin USB-C receptacle, 5.1 kOhm Rd on CC1/CC2, TVS, 5 A fast fuse, 10 uF and 100 nF. The TVS is ahead of the fuse, so the charger's own limit applies if it fails short. The charger's advertised current is not measured.
- **Switch (U2)**: TPS2557, 22 mOhm, soft start, thermal shutdown, open-drain FAULT. R8 = 62 kOhm sets the limit to 1.54 A min / 1.78 A typ / 1.99 A max (datasheet equations, nominal resistor). EN has a 100 kOhm pull-down, so the output is off while the ESP boots.
- **Output (J2)**: USB-A receptacle, 10 uF, 10 kOhm bleed resistor. D+ and D- are joined: USB BC 1.2 dedicated charging port.
- **Controller (U1)**: ESP32-H2 SuperMini on 5 mm sockets, so J1 and the low parts fit underneath. Fed from VBUS_IN through a Schottky diode (D3), which blocks current from the SuperMini's own USB into J1. It does not block the reverse: J1 can feed a computer on the SuperMini's USB.

### U1 pin map

| Header pin | GPIO | Signal | Notes |
|---|---|---|---|
| 8, 9 | - | GND, 5V | |
| 17 | 0 | SWITCH_FAULT | internal pull-up, active low |
| 14 | 3 | SWITCH_ENABLE | 100 kOhm pull-down, no internal pull at reset |
| 13 | 4 | BUTTON | internal pull-up, active low |
| 1, 11, 12, 18, 19 | 9, 8, 5, 23, 24 | not connected | mechanical support, one at each corner |

The other header pins have no pad. GPIO13 drives the SuperMini's blue status LED.

### Parts (JLC)

| Ref | Part | LCSC | Notes |
|---|---|---|---|
| J1 | HRO TYPE-C-31-M-17 | C283540 | Origin is 1.25 mm from JLC's, `scripts/fab.sh` shifts the CPL position |
| J2 | SHOU HAN 10.0 QTJ6.3 | C404966 | SMD, 10 mm deep, locating pegs |
| U2 | TPS2557DRBR | C130056 | FAULT deglitch 6-13 ms |
| SW1 | TS36XL-6.0 | C2859427 | Side-actuated, actuator reaches through the case wall. Pegs locate it on the board |
| F1 | JFC1206-1500FS, 5 A fast | C136351 | |
| D1 | SMF6.0A | C19077499 | |
| D3 | B5819W | C8598 | |

Footprints of JLC-placed parts other than J1 and the passives are converted from LCSC/EasyEDA (`hardware/lcsc/`), so rotation and origin match JLC's.

## Behaviour

- OpenThread FTD (router), native API, OTA over Thread. The Thread dataset is compiled in.
- The button toggles the output. The box does not reboot while Home Assistant is unreachable, so the output stays as it is.
- A FAULT from the TPS2557 latches the output off and sets *Overcurrent tripped*. The next turn-on clears it.
- Power-on behavior: Off / On / Previous, default **Previous**. The state is written to flash within a second of a change.

## PCB

- 2 layers, 1 oz, 30.5 x 23.2 mm. J1 and J2 face each other on one center line. SW1 and J1 sit between the left header pins.
- The antenna end of the SuperMini overhangs the top edge by about 0.5 mm. No copper or parts below the antenna on either layer.
- VBUS runs in copper areas on the top layer. J1's second VBUS contact joins through a 1 mm track on the bottom layer. GND fills the rest of both layers.
- No mounting holes: the case holds the board by its edges.

## Case

- OpenSCAD, two parts: base and lid. Outside 34.3 x 30.3 x 19.2 mm without the button, which stands out about 0.9 mm.
- Ledges in the base carry the board edges. Lid posts beside J2 and the lid's USB-C opening hold it down.
- `part="collision"` is the volume where case parts overlap the electronics or each other. It must be empty.
- The SuperMini is modelled from nominal dimensions: 5 mm socket, 2.5 mm header spacer, 1 mm board, 3.3 mm USB-C receptacle.
