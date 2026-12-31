# LilIsla8

Dynamic Island for home-button iPhones (e.g. iPhone 8).

![Expanded Dynamic Island on iPhone 8](docs/expanded.jpg)

| Compact (music) | Compact (timer) |
| --- | --- |
| ![Compact music](docs/compact-music.jpg) | ![Compact timer](docs/compact-timer.jpg) |

Enables the island itself through a simple MobileGestalt editor in
Settings — no VisibleIsland needed — and fixes the two shape problems
that show up on non-notch hardware: the expanded island turning into
a capsule, and the compact pill rendering with square corners.

Formerly IslandRadiusFix8; renamed when it grew from a radius fix
into a full island tweak.

| Before | After |
| --- | --- |
| ![Before](docs/before.jpg) | ![After](docs/after.jpg) |

## Install

Download the `.deb` for your jailbreak from
[Releases](https://github.com/satoshiinu2/LilIsla8/releases)
(`iphoneos-arm64` for rootless, `iphoneos-arm` for rootful) and
install it with your package manager. Replaces IslandRadiusFix8.

Then open Settings → LilIsla8 → Dynamic Island, pick a subtype, and
tap **Apply Subtype & Respring**.

## Settings

Settings → LilIsla8:

### Dynamic Island

This is a simple MobileGestalt editor: it only writes
`ArtworkDeviceSubType` in the MobileGestalt cache plist. For full
MobileGestalt editing, use a dedicated tweak.

- **2556** (iPhone 14 Pro) makes iOS itself show the Dynamic Island.
- **2436** enables iPhone X gestures without the island.
- **2796** is the iPhone 14 Pro Max island layout.

The original value is backed up the first time you apply, and
**Restore Original Subtype** puts it back. Applying resprings.

### Fixes

- **Enabled** — master switch for both fixes.
- **Fix Expanded Island** — cap the expanded corner radius so the
  island stays a rounded rectangle instead of a capsule.
- **Fix Square Compact Island** — hide the curtain view behind the
  compact pill, whose negative corner radius renders as square
  corners on non-notch devices.
- **Expanded Corner Radius Cap** — 0–80 pt, default 44. Changes apply
  the next time the island expands; no respring needed.

## Why

SpringBoard's SystemAperture sets the expanded presentation's corner
radius to half its height. On island hardware that is capped at about
44 pt, but on an iPhone 8 (iOS 16.7.16) the expanded presentation is
352x203.5 pt with a corner radius of 101.75 pt — a capsule.

The compact presentation has the opposite problem: the curtain view
behind the pill gets a corner radius of -11.33 pt (the negative of
its y origin), which renders as square corners. Hiding the curtain
while the island is compact removes the square backdrop; the pill
itself already has the right radius.

The radius cap hooks `-[CALayer setCornerRadius:]` in SpringBoard and
clamps the radius for the views that make up the aperture
presentation. Clamping at set time, inside the layout flow, is
essential: rewriting the radius or hiding views from outside
afterwards freezes SpringBoard (verified with Frida).

The MobileGestalt write is done by a small setuid helper
(`ligestalt`) so the Settings pane can edit the cache plist; it only
touches `ArtworkDeviceSubType` and preserves the plist's owner and
permissions.

## Build

```sh
./build.sh
```

Builds rootless (`iphoneos-arm64`) and rootful (`iphoneos-arm`)
packages into `packages/`. Requires [Theos](https://theos.dev).

## Development

Developed with AI assistance (Muse). The root causes were found by
inspecting SpringBoard's view hierarchy with Frida on a real iPhone 8.
Implementation and packaging were done in collaboration with the AI,
and the result was tested on-device.

## License

MIT
