# Smart USB Relay

![Exploded view of the case with the board](docs/case.png)

- Switches 5 V USB power for a lamp, fan or charger from Home Assistant
- USB-C in, USB-A out, up to 1.5 A
- Push button on the side for use without Home Assistant
- Talks [Thread](https://www.threadgroup.org/) through [ESPHome](https://esphome.io/) and updates over the air
- Remembers its state after a power cut
- 30.5 x 23.2 mm board and a printed snap-fit case

The output is a charging port. It carries no USB data.

Use a charger that supplies at least 2 A at 5 V. The box does not check what your charger can deliver.

## Board

| Top | Bottom |
|---|---|
| ![Board from above](docs/pcb-top.png) | ![Board from below](docs/pcb-bottom.png) |
| **3D view** | **With the ESP32-H2 SuperMini fitted** |
| ![Board in 3D](docs/pcb-3d.png) | ![Board with the SuperMini on its sockets](docs/pcb-stacked.png) |

The SuperMini in the last image is a simplified model.

## Firmware

`firmware/smart-usb-relay.yaml` is an ESPHome package (ESPHome 2026.10.0 or newer). Each box gets a small device file in the ESPHome dashboard that pulls it from GitHub, so changes pushed to `main` reach a box the next time you press **Install** there.

1. In the dashboard's **Secrets**, add `thread_tlv` and an API key for the box, e.g. `juletrae_api_key` (`openssl rand -base64 32`; it also encrypts OTA). `firmware/secrets.example.yaml` explains how to get the Thread TLV with an Apple border router: send the credentials from the iPhone companion app, then read them with `thread/get_dataset_tlv` in the browser console.
2. Create a new device, skip the Wi-Fi questions, and replace its YAML with:

   ```yaml
   substitutions:
     name: juletrae # unique per box
     friendly_name: Juletræ
     api_key: !secret juletrae_api_key
     thread_tlv: !secret thread_tlv

   packages:
     smart_usb_relay:
       url: https://github.com/tuxuser/smart-usb-relay
       files: [firmware/smart-usb-relay.yaml]
       ref: main
       refresh: 0s # fetch the latest main on every build
   ```

   Anything specific to one box (another default, an extra automation) goes in this file too.
3. Flash the SuperMini over its own USB-C **before** fitting it to the board: **Install → Plug into this computer** (Chrome or Edge). If the port doesn't show up, hold BOOT while plugging it in.
4. It joins your Thread network as a router and Home Assistant discovers it. Later updates: **Install → Wirelessly**.

Entities: Output, Overcurrent tripped. Settings: Power-on behavior.

If the output is overloaded it switches off and stays off. Turn it on again from Home Assistant or with the button. If you set the power-on behavior to "On", plugging the box in again also turns it on.

## Ordering and assembly

1. Download the order files from the [build outputs page](https://tuxuser.github.io/smart-usb-relay/), or build them with `scripts/fab.sh`. You need [KiCad](https://www.kicad.org/) 10 for that.
2. Upload `smart-usb-relay-gerbers.zip` to [JLCPCB](https://jlcpcb.com/), then the BOM and CPL for assembly. Check the orientation of every part in the preview and choose "Remove Order Number".
   To solder the board yourself, order it without assembly and upload `smart-usb-relay-lcsc.csv` to the [LCSC](https://www.lcsc.com/) BOM tool. It lists the parts for five boards, with 5.7 mm sockets. Raise the quantities to LCSC's minimums and add a few spares.
3. Flash the SuperMini.
4. Solder 2.54 mm sockets, 5 mm high, to the board. The lid does not fit over the common 8.5 mm ones unless you change `module_gap` in the case model. For 5.7 mm sockets, print the matching case from the [build outputs page](https://tuxuser.github.io/smart-usb-relay/) instead. Solder pins to the SuperMini only where the board has holes: IO9, GND and 5V on the left, IO8, IO5, IO4, IO3, IO0, RX and TX on the right. The button and the USB-C connector sit under the others. The pins at the four corners hold the module level.
5. Plug in the SuperMini with its USB connector at the edge marked `USB`. From then on, unplug the charger before you connect anything to the SuperMini's own USB. Otherwise the charger can push current into your computer.

## Case

Print `case/case-base.stl` and `case/case-lid.stl` if you use 5 mm sockets. The case for 5.7 mm sockets is on the [build outputs page](https://tuxuser.github.io/smart-usb-relay/). The parts need no supports in the orientation they are saved in. The button on the board reaches through the case, so there is no separate cap to print.

The model is `case/case.scad` for [OpenSCAD](https://openscad.org/). `scripts/render_case.sh` renders the parts and checks that they clear the board.

## Development

The design and the reasons behind it are in [SPEC.md](SPEC.md). `scripts/render_board.sh` renders the board images on this page. Three workflows check the hardware, case and firmware. **Pages** runs them on `main` and puts the results on the [build outputs page](https://tuxuser.github.io/smart-usb-relay/):

- **Hardware** runs the electrical and layout checks, builds the order files, and documents the board with [KiBot](https://github.com/INTI-CMNB/KiBot).
- **Case** renders the case and checks clearance.
- **Firmware** compiles the ESPHome configuration.
