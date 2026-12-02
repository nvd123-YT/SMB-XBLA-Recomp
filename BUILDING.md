# Building Super Meat Boy XBLA Recomp

This is an experimental ReXGlue 0.12.0 project. The repository currently provides a macOS bootstrap and build path. Successful code generation and a successful build are prerequisites to gameplay testing; neither compatibility nor a playable build is claimed yet.

## macOS requirements

- macOS 13.3 or newer.
- Xcode 26 or newer, with the active developer directory selected.
- CMake 3.25 or newer.
- Ninja.
- A working clang++ from Xcode.
- Internet access for the ReXGlue 0.12.0 SDK download on first setup.
- Your own Xbox 360 XBLA Super Meat Boy package (title ID 58410A5A).

The script does not install Homebrew or modify system directories. It downloads the prebuilt SDK into the repository's ignored .tools directory if ReXGlue 0.12.0 is not already installed.

## First-time setup

From the repository root, run:

    bash scripts/bootstrap-macos.sh

The script searches Downloads for a file inside 58410A5A/000D0000. You can pass the package explicitly:

    bash scripts/bootstrap-macos.sh "/absolute/path/to/your/extensionless-package"

The script checks the package signature and title ID, runs rexglue vfs dump into the ignored recomp/game folder, locates default.xex, runs rexglue init, scans for game DLLs, adds macOS application-bundle properties, runs code generation, and then builds the native Mac application.

If extraction has already completed, the script reuses recomp/game when it contains default.xex.

## Rebuilding

After a successful bootstrap:

    bash scripts/build-macos.sh

The build uses mac-arm64 on Apple Silicon and mac-amd64 on Intel Macs. The generated ReXGlue project also contains presets for Windows and Linux; platform-specific release packaging is future work.

## Local files

- recomp/game/: locally extracted game files; do not commit.
- recomp/generated/: ReXGlue-generated translation output; do not commit.
- recomp/out/: CMake build output; do not commit.
- .tools/: locally downloaded ReXGlue SDK; do not commit.
- logs/: code-generation and build logs.

The game package, XEX files, extracted content and generated game translation are intentionally excluded from source control. Share diagnostic logs only after checking that they do not contain personal paths or sensitive information.

## Troubleshooting

- No package found: pass the complete path to the extensionless package file as the first argument.
- Wrong title ID: confirm the package is the Super Meat Boy XBLA package.
- rexglue or CMake not found: check that the SDK archive downloaded and extracted successfully; set REXGLUE_BIN to the full path of the 0.12.0 rexglue executable if installed elsewhere.
- Xcode toolchain error: install/select Xcode 26 or newer and run xcode-select -p.
- Codegen validation error: send logs/codegen.log. Do not use --force to bypass validation as a routine fix.
- Compile or link error: send logs/build-macos.log.

The first successful build may still expose runtime gaps. Those should be fixed in project hooks or the compatibility runtime, then retested with the local game copy.
