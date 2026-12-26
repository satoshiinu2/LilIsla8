# LilIsla8

Dynamic Island for home-button iPhones (e.g. iPhone 8). Enables the
island itself through a simple MobileGestalt editor in Settings (no
VisibleIsland needed), caps the expanded corner radius so it stays a
rounded rectangle instead of a capsule, and hides the square compact
curtain.

Formerly IslandRadiusFix8; renamed when it grew from a radius fix
into a full island tweak.

| Before | After |
| --- | --- |
| ![Before](docs/before.png) | ![After](docs/after.png) |

## Why

SpringBoard's SystemAperture sets the expanded presentation's corner
radius to half its height. On island hardware that is capped at about
44 pt, but on an iPhone 8 (iOS 16.7.11) the expanded presentation is
352x203.5 pt with a corner radius of 101.75 pt — a capsule.

The compact presentation has the opposite problem: the curtain view
behind the pill gets a corner radius of -11.33 pt (the negative of
its y origin), which renders as square corners whenever nothing is
playing.

This tweak hooks `-[CALayer setCornerRadius:]` in SpringBoard and
clamps the radius for the views that make up the aperture
presentation (the container, its content view, the backdrop/keyline
views, the gain map views and the curtain, plus plain UIViews under
the aperture window): capped at the configured maximum when
expanded, and raised to half the view height when negative.
Clamping at set time, inside the layout flow, is essential:
rewriting the radius from outside afterwards crashes SpringBoard
(verified with Frida).

## Settings

Settings → LilIsla8:

- **Fix Expanded Island** — cap the expanded corner radius.
- **Fix Square Compact Island** — hide the curtain view behind the
  compact pill, whose negative corner radius renders as square
  corners on non-notch devices. On by default.
- **Expanded Corner Radius Cap** — 0–80 pt, default 44. Changes apply the next
  time the island expands; no respring needed. Values below about 18
  also affect the compact pill.

## Install

Download the `.deb` for your jailbreak from
[Releases](https://github.com/satoshiinu2/LilIsla8/releases)
(`iphoneos-arm64` for rootless, `iphoneos-arm` for rootful) and
install it with your package manager. To enable the Dynamic Island
itself, use the MobileGestalt section in Settings (below), or a
tweak such as VisibleIsland.

## MobileGestalt editor

Settings → LilIsla8 → MobileGestalt is a simple MobileGestalt
editor: it only writes `ArtworkDeviceSubType` in the MobileGestalt
cache plist. For full MobileGestalt editing, use a dedicated tweak.

- **2556** (iPhone 14 Pro) makes iOS itself show the Dynamic Island.
- **2436** enables iPhone X gestures without the island.
- **2796** is the iPhone 14 Pro Max island layout.

The original value is backed up the first time you apply, and
**Restore Original Subtype** puts it back. Applying resprings.

## Build

```sh
./build.sh
```

Builds rootless (`iphoneos-arm64`) and rootful (`iphoneos-arm`)
packages into `packages/`. Requires [Theos](https://theos.dev).

## Development

Developed with AI assistance (Muse). The root cause was found by
inspecting SpringBoard's view hierarchy with Frida on a real iPhone 8:
the expanded island's corner radius was set to half its height,
turning it into a capsule. Implementation and packaging were done in
collaboration with the AI, and the result was tested on-device.

## License

MIT
