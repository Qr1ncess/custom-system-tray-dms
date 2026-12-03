# Custom System Tray for DMS

A replacement for the **System Tray** widget in Dux Modular Shell on Hyprland. It displays StatusNotifierItem apps on both horizontal and vertical bars.

## Features

- **Icon themes.** Follow the DMS theme or choose an installed pack such as Papirus, Tela, or Breeze. The tray respects theme inheritance and HiDPI icon sizes.
- **Native monochrome variants.** Choose **Icons → Icon variants → Prefer monochrome** to look for artwork such as `-symbolic`, `-mono`, and `_tray_mono` in the selected theme and its parents. Apps use their usual icons when no variant is available.
- **Layout and sizing.** Use square cells or fit the cells to the bar. Set icon size, spacing, and outer padding manually or let them follow the bar. Size normalization fits the visible artwork into a common area while preserving proportions.
- **Color and opacity.** Keep original colors, use the DMS accent, or choose a custom tint. Adjust tint intensity, saturation, and opacity.
- **Per-app overrides.** Under **App overrides**, select an app and browse installed themes with previews, or choose a local image. **Restore default icon** removes the override.
- **Tray behavior.** Toggle tooltips, passive items, and attention markers. An empty tray hides automatically.

The tray looks up app icons in the selected theme even when the app sends a bitmap. It falls back to the app's tray icon when the theme has no match. Manual overrides take priority, and apps that need attention retain their status-specific icon when available.

Left-click activates an app or opens its menu. Right-click opens the context menu, middle-click triggers the secondary action, and scrolling is forwarded to the app. Use Tab to move focus, then Enter, Space, or the Menu key to interact.

## Installation

Requires **DMS 2.1.2 or later** and `python3`. Tested with Quickshell 0.3.2. On Arch Linux, `./install.sh` installs missing `python` and `papirus-icon-theme` packages with Pacman and creates the plugin symlink. On other distributions, install Python and Papirus with your package manager. [Papirus for Arch Linux](https://archlinux.org/packages/extra/any/papirus-icon-theme/)

1. From the repository root, run `./install.sh` or create the symlink yourself.

   ```sh
   plugin_dir="${XDG_CONFIG_HOME:-$HOME/.config}/dms/plugins"
   mkdir -p "$plugin_dir"
   ln -s "$PWD" "$plugin_dir/customSystemTray"
   ```

   Keep the repository at its current path while using the symlink. If `customSystemTray` already exists in the plugins directory, check where it points before replacing it.

2. Open **DMS Settings → Plugins**, scan for plugins, and enable **Custom System Tray**. You can also use these commands.

   ```sh
   dms ipc call plugin-scan scan
   dms ipc call plugins enable customSystemTray
   ```

3. In the bar settings, add **Custom System Tray** to the desired section and remove **System Tray** to avoid duplicate icons.
4. Open the plugin's settings from **Plugins → Custom System Tray**, or run `dms ipc call settings openWith plugin:customSystemTray`.

## Configuration

Expand **Layout**, **Color and opacity**, **App overrides**, or **Tray behavior** to see the controls for that section.

Switching icon size or spacing to **Automatic** keeps your manual values for later. Automatic square size follows the icon size. Cells and padding fit within the bar thickness. Square cells and size normalization are enabled by default.

The plugin searches the user and system XDG icon directories, Flatpak export directories, and `~/.icons`. Reopen the plugin settings after installing another theme.

Run `dms ipc call plugins status customSystemTray` to check the plugin status, or `python3 icon_theme.py list` from the repository root to list available themes.

[DMS plugin documentation](https://duxlabs.dev/docs/dankmaterialshell/plugin-development/) · [freedesktop.org Icon Theme Specification](https://specifications.freedesktop.org/icon-theme/latest/)
