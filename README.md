# Orbit

Orbit is a macOS launcher for your local games and emulators. Browse by platform and start directly in your preferred emulator or Mac native games.

![Orbit on Wii, Switch, GameCube and PSP with four Candyglass themes](docs/orbit.png)

*Top row — Atomic Purple and Bondi. Bottom row — Tangerine and Ice.*

[Download Orbit for macOS](https://github.com/astraygunpla/orbit/releases/latest) · macOS 14 or later · Apple silicon and Intel

## Getting started

1. Open the downloaded disk image, drag `Orbit.app` to Applications, then eject the disk image. The build is signed locally and is not notarized by Apple.
2. In **Settings → Files**, add the folders that contain your games.
3. In **Settings → Platforms**, choose an installed emulator for each platform.
4. Select a platform, open **View games**, and choose **Play**.

Orbit starts in English. Select **Settings → General → Language** to switch to Portuguese. 

> [!IMPORTANT] 
> Games, emulators and firmware are not included. Use only legally obtained copies.
Orbit is not affiliated with any company or platform. All trademarks and registered trademarks are the property of their respective owners.

## Features

- Scan folders recursively, search your library, sort by name or recent play, and filter by favorites.
- Create custom platforms, configure file extensions and set launch arguments.
- Navigate by keyboard or game controller with remappable shortcuts and optional interface sounds.
- Choose a Candyglass theme and customize artwork for each platform or game.
- Browse the Daijishō Gallery by pack or artist. Orbit downloads images as you browse and saves the selected cover and its credits for offline use.
- Archive games to hide them from the library without moving their files.

## Stack

SwiftUI and AppKit handle the interface and native windows. WebKit renders the bundled Candyglass components. Apple’s Game Controller framework handles gamepad input, and Foundation stores library settings locally.

## Build from source

Install the Xcode command line tools and run the following command from the repository root.

```sh
./build.sh
```

The script builds and signs `build/Orbit.app` for the current Mac. Use `UNIVERSAL=1 ./build.sh` to include both Apple silicon and Intel.

## Special Thanks & Credits

- **Interface** — [Candyglass UI](https://github.com/charlie5188/candyglass) by charlie5188 (Jin Zhaoli) supplies the components, materials and themes. [MIT license](Art/Candyglass-LICENSE.txt)
- **Covers** — Orbit shows [Daijishō Gallery](https://daijishou.github.io/Gallery/) wallpapers for platform cover selection. Community artists created the downloadable [wallpaper packs](https://github.com/TapiocaFox/Daijishou/tree/main/themes/platform_wallpapers_packs), credits to each pack’s author are present in the cover selector.
- **Inspiration** — [Daijishō](https://github.com/TapiocaFox/Daijishou) by TapiocaFox inspired Orbit’s platform browser and emulator workflow.
- **Web components** — [UI SDK](https://www.npmjs.com/package/@ui-sdk/web) by Vercel. [Apache License 2.0](Art/UI-SDK-LICENSE.txt)
- **Typography** — [Host Grotesk](https://github.com/Element-Type/HostGrotesk) by the Host Grotesk Project Authors. [SIL Open Font License](Art/HostGrotesk-OFL.txt)

### Covers in the screenshot

| Platform | Theme | Gallery pack | Artists |
| --- | --- | --- | --- |
| Wii | Atomic Purple | [BB-1 Light](https://github.com/TapiocaFox/Daijishou/blob/main/themes/platform_wallpapers_packs/BB1-Light/wii.png) | BrunoBelmonte |
| Switch | Bondi | [Alekfull-SOLO](https://github.com/TapiocaFox/Daijishou/blob/main/themes/platform_wallpapers_packs/alekfull-solo/switch.jpg) | fagnerpc |
| GameCube | Tangerine | [Vivid Extended](https://github.com/TapiocaFox/Daijishou/blob/main/themes/platform_wallpapers_packs/Vivid%20Extended/gamecube.png) | jimgray, UnbelievableFlavour, Richard_75, RowdyRomero |
| PSP | Ice | [Minimal Controllers](https://github.com/TapiocaFox/Daijishou/blob/main/themes/platform_wallpapers_packs/MinimalControllers/psp.png) | NikkitaFTW |
