# Anne Pro 2

QMK keymap for the C18 (ANSI) revision, tuned for macOS. It lives in `dot_config/qmk/annepro2/`.

## Changing the layout

1. Edit `keymap.c`. Key names are in the [QMK keycode list](https://docs.qmk.fm/keycodes).
2. Run `chezmoi apply ~/.config/qmk`.
3. Quit ObinsKit. Unplug the keyboard, then hold the top-left key while plugging it back in. It can't type in this mode, so use another keyboard.
4. Run `~/.config/qmk/annepro2/firmware.sh flash`.

The first run downloads the sources and the compiler to `~/.cache/annepro2` (about 2.5 GB). It is safe to delete.

## Lighting

The lights have their own chip and firmware. Flash it with `firmware.sh flash-lighting`, only after stock firmware has been restored or `LED_BAUD` has changed.

Both chips run at a non-default baud rate, so a main firmware built elsewhere (QMK Configurator, Vial) needs the same `LED_UART_BAUD_RATE`, or the lights stop working.

## Shortcuts

- `FN2+1` to `FN2+4`: Bluetooth slots. Press once to pair, again to connect
- `FN2+5`: back to USB
- `FN2+7`: forget the current Bluetooth pairing
- `FN2+9`: next light effect
- `FN2+0`: lights on or off
