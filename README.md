# Windows Automation Utilities

Standalone Windows `.exe` launchers compiled from batch scripts and custom `.ico` files.

## Folder Structure

- `*.exe` — Compiled standalone executables ready to run or pin.
- `sources/` — Staging directory containing the source `.bat` scripts and matching `.ico` icons.
- `build-exes.ps1` — PowerShell build script that compiles every `.bat` + `.ico` pair in `sources/` into an `.exe` in this folder using the built-in .NET Framework C# compiler (`csc.exe`).

## Utilities

- **Better Discord Updater** (`Better Discord Updater.exe` / `sources/Better Discord Updater.bat`)
  - Installs or updates BetterDiscord CLI via WinGet, detects installed Discord channels (`Stable`, `PTB`, `Canary`), closes any running instances to avoid file locks, and runs `bdcli install` for each installed channel.
  - Requests Administrator privileges (`requireAdministrator`).
- **DISM Update Cleanup** (`DISM Update Cleanup.exe` / `sources/DISM Update Cleanup.bat`)
  - Cleans superseded Windows Update components via `Dism.exe /online /Cleanup-Image /StartComponentCleanup`.
  - Requests Administrator privileges (`requireAdministrator`).
- **Screen Snip Cleanup** (`Screen Snip Cleanup.exe` / `sources/Screen Snip Cleanup.bat`)
  - Sends all files in `C:\Users\Michael\Pictures\Screenshots` to the Windows Recycle Bin.
  - Supports `/preview` to list target files without deleting them.
- **Spicetify Manager** (`Spicetify Manager.exe` / `sources/Spicetify Manager.bat`)
  - Checks for and applies Spotify client updates via WinGet first, then updates Spicetify CLI and Spicetify Marketplace in place and applies them to Spotify (or installs Spicetify + Marketplace if missing).

## Rebuilding Executables

After adding or editing `.bat` / `.ico` files in `sources/`, run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\build-exes.ps1"
```

## Credits & Upstream Sources

- **BetterDiscord** — [betterdiscord.app](https://betterdiscord.app/) · [github.com/BetterDiscord](https://github.com/BetterDiscord)
- **BetterDiscord CLI (`bdcli`)** — [github.com/BetterDiscord/cli](https://github.com/BetterDiscord/cli) (Apache-2.0)
- **Spicetify CLI** — [spicetify.app](https://spicetify.app/) · [github.com/spicetify/cli](https://github.com/spicetify/cli)
- **Spicetify Marketplace** — [github.com/spicetify/marketplace](https://github.com/spicetify/marketplace)
- **Windows Package Manager (`winget`)** — [github.com/microsoft/winget-cli](https://github.com/microsoft/winget-cli)
- **DISM & .NET Framework (`csc.exe` / `Microsoft.VisualBasic.FileIO`)** — Built-in Microsoft Windows components
