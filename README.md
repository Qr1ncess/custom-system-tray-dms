# Custom System Tray for DMS

![Custom System Tray with the inline tray collapsed](screenshots/custom-system-tray.png)

Custom System Tray is a StatusNotifier widget for Dux Modular Shell (DMS) on Hyprland. It can replace the built-in **System Tray** on horizontal and vertical bars.

## Screenshots

<details>
<summary>View screenshots</summary>

![DankBar with Custom System Tray near the right end of the panel](screenshots/dankbar-overview.png)

| Collapsed inline tray | Expanded inline tray |
| --- | --- |
| ![Collapsed tray with four visible icons and a side arrow](screenshots/inline-collapsed.png) | ![Expanded tray with the Microsoft Teams icon visible beside the arrow](screenshots/inline-expanded.png) |

| Hidden icons popup | App context menu |
| --- | --- |
| ![Tray arrow with two hidden icons displayed in a popup below the panel](screenshots/hidden-icons-popup.png) | ![YouTube Music Desktop context menu opened from its tray icon](screenshots/context-menu.png) |

### Icon settings

![DMS plugin settings showing the icon theme, monochrome variants, and size normalization](screenshots/icon-settings.png)

</details>

## Requirements

- DMS 2.1.2 or newer and Python 3.
- Tested on Arch Linux with Hyprland and Quickshell 0.3.2.
- Papirus is an optional icon theme at runtime. On Arch Linux, the installer checks for `python` and `papirus-icon-theme` and installs any missing packages.

## Installation

1. Run `./install.sh` from the repository directory. On distributions without `pacman`, install Python 3 with your package manager first.
2. Open **DMS Settings → Plugins**, scan for plugins, and enable **Custom System Tray**.
3. Add **Custom System Tray** to the bar layout. Remove the built-in **System Tray** from the layout to avoid duplicate icons.

<details>
<summary>Manual installation</summary>

Run these commands from the repository directory with DMS running.

```sh
plugin_dir="${XDG_CONFIG_HOME:-$HOME/.config}/dms/plugins"
mkdir -p "$plugin_dir"
ln -sT -- "$PWD" "$plugin_dir/customSystemTray"
dms ipc call plugin-scan scan
dms ipc call plugins enable customSystemTray
```

The symlink points to the checkout, which must remain at the same path. If a plugin entry already exists at the destination, check where it points before replacing it. Add the widget to the bar layout after enabling it.

</details>

## Configuration

Open **DMS Settings → Plugins → Custom System Tray**.

- **Icons** — Follow the DMS icon theme or select an installed theme. **Prefer monochrome** uses symbolic or monochrome variants where available. When no theme icon matches, the tray uses the application's icon. **Normalize visible icon size** compensates for transparent margins around icon artwork.
- **Layout** — Set icon size, spacing, and outer padding manually or derive them from the bar dimensions. Choose square cells or fit cells to the bar.
- **Color and opacity** — Use original colors, the DMS accent, or a custom tint. Tint intensity, saturation, and opacity are configurable.
- **Background** — Follow the DMS palette, select a custom color, or turn off the tray background. Background opacity applies to the bar widget and the hidden-icons popup.
- **App overrides** — Assign a local image or select an icon from installed themes in a separate window. **Restore default icon** clears the override. **Tray visibility** sets an app to follow the global setting, stay on the bar, or stay behind the arrow.
- **Tray behavior** — **Always collapsed** keeps eligible icons behind the arrow by default. **Side arrow** reveals them on the bar, and **Down arrow** opens a popup. On horizontal bars, the side arrow can be placed at either end. The context menu follows the DMS palette by default and can be set to **Light** or **Dark**. Tooltips, passive items, and attention markers can also be configured here.

## Controls

Drag icons with the left mouse button to reorder them. Drop an icon on the arrow to move it between the bar and the hidden section. The arrow appears during a drag even if no icons are hidden. DMS saves the order and visibility changes.

Left-click activates an app or opens its menu if the app only supports menu interaction. Right-click opens the context menu. Middle-click and scroll actions depend on the application.

Use **Tab** to move between controls, **Enter** or **Space** to activate the focused icon, and the **Menu** key to open its context menu.

## Troubleshooting

- The widget is hidden when there are no tray items eligible for display. Check the plugin's load status with `dms ipc call plugins status customSystemTray`.
- After installing an icon theme, close and reopen the plugin settings to refresh the theme list. Run `python3 icon_theme.py list` from the repository directory to see which themes the plugin detects.

[DMS plugin development documentation](https://duxlabs.dev/docs/dankmaterialshell/plugin-development/)
