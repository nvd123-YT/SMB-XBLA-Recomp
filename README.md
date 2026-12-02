# Super Meat Boy - XBLA Recompilation

An experimental native recompilation project for the Xbox 360 / Xbox Live Arcade release of **Super Meat Boy** (title ID **58410A5A**), using [ReXGlue](https://github.com/rexglue/rexglue-sdk).

**Status: early bring-up. This repository does not yet contain a playable build.** The first milestone is to extract the user's own XBLA package, generate the PowerPC-to-C++ project locally, and build a native macOS test application. Windows and Linux builds are planned on the same ReXGlue project.

## Targets

| Platform | Intended package | ReXGlue CMake preset |
| --- | --- | --- |
| macOS Apple Silicon | .app | mac-arm64 |
| macOS Intel | .app | mac-amd64 |
| Windows x64 | .exe | win-amd64 |
| Linux x64 | AppImage / portable package | linux-amd64 |

The current bootstrap and build scripts target macOS first. Windows/Linux packaging and runtime validation are not complete.

## First build on macOS

1. Clone this repository.
2. Keep your own Super Meat Boy XBLA package in Downloads. The expected Vimm-style folder layout is Super Meat Boy (World) (XBLA)/58410A5A/000D0000/package.
3. From the repository root, run:

   bash scripts/bootstrap-macos.sh

   The script can also take the full package path as its first argument.
4. After code generation succeeds, the bootstrap starts the macOS build. To rebuild later, run:

   bash scripts/build-macos.sh

The bootstrap uses the ReXGlue 0.12.0 macOS SDK package. It checks for Xcode, CMake and Ninja, downloads the matching SDK into .tools when needed, verifies the STFS package signature and title ID, extracts the game locally, and runs ReXGlue init and codegen.

See BUILDING.md for prerequisites, local paths, and troubleshooting.

## What belongs in GitHub

This repository contains project scaffolding, build scripts, original host-side code, documentation, and permitted fixes.

The following stay on your machine and are excluded by .gitignore:

- The XBLA package and extracted default.xex / game assets in recomp/game/.
- ReXGlue-generated game translation output in recomp/generated/.
- Local build output and SDK downloads.

ReXGlue-generated C++ is derived from the game's executable. Do not publish that translation output, original game assets, or the XBLA package unless you have the rights and permission to redistribute them. A private GitHub repository does not change those rights. The build scripts regenerate the code locally from the user's own copy.

## Technical approach

- ReXGlue 0.12.0 recompiles the Xbox 360 PowerPC executable into native C++.
- The ReXGlue runtime supplies Xbox 360 system, graphics, audio and input compatibility layers.
- ReXGlue's CMake presets target Windows, Linux and macOS. macOS uses the SDK's Vulkan/MoltenVK path.
- The first macOS build is a compatibility test, not a promise that all game features already work. Analysis errors or runtime gaps will need game-specific investigation.

## Credits and licensing

This repository began as a fork of [Adventure Pants Recomp](https://github.com/elripalda/adventure-pants-recomp) by elripalda. The original project was distributed under GPL-3.0; this fork retains the repository's GPL-3.0 license and attribution for that starting point.

[ReXGlue](https://github.com/rexglue/rexglue-sdk) is a separate project with its own licenses. Super Meat Boy, its code, artwork, audio and other game content remain the property of their respective rights holders. This repository is unofficial and is not affiliated with Team Meat, Microsoft or Nintendo.
