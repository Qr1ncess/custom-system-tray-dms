# Custom System Tray for DMS

Want your tray icons to fit the rest of your bar? **Custom System Tray** replaces the built-in **System Tray** in Dux Modular Shell on Hyprland. It works on both horizontal and vertical bars.

## Install it

You'll need **DMS 2.1.2 or newer** and **Python 3**. The plugin was tested with Quickshell 0.3.2.

1. Run `./install.sh` from this folder. It links the plugin into DMS. On Arch, it also installs Python and Papirus if they're missing. On other distros, install Python with your package manager first. Papirus is an optional icon theme there.
2. In **DMS Settings → Plugins**, scan for plugins and turn on **Custom System Tray**.
3. In your bar settings, add **Custom System Tray** where you want it and remove the built-in **System Tray** so the icons only show up once.

<details>
<summary>Install and enable it by hand</summary>

Run these commands from the repository folder.

```sh
plugin_dir="${XDG_CONFIG_HOME:-$HOME/.config}/dms/plugins"
mkdir -p "$plugin_dir"
ln -s "$PWD" "$plugin_dir/customSystemTray"
dms ipc call plugin-scan scan
dms ipc call plugins enable customSystemTray
```

The link points back to this folder, so keep it in place while the plugin is in use. If the link already exists, check where it points before replacing it. Then add the widget to your bar in DMS.

</details>

## Make it yours

Open **DMS Settings → Plugins → Custom System Tray**. Here's where to find things.

- **Icons** — Use the DMS icon theme or pick an installed theme like Papirus, Tela, or Breeze. Turn on **Prefer monochrome** to use a theme's monochrome icons where available. **Normalize visible icon size** helps icons with extra blank space look closer in size.
- **Layout** — Pick square cells or let them fit the bar. Set the icon size, spacing, and padding yourself or switch to **Automatic**. Your manual values are saved for when you switch back.
- **Color and opacity** — Keep the original colors, use the DMS accent, or pick a tint. You can also adjust saturation and opacity.
- **App overrides** — Pick an app and click **Choose from themes** to browse icons in a separate window, or choose an image file. **Restore default icon** goes back to automatic matching. If the theme has no match, the tray uses the icon the app provides.
- **Tray behavior** — Turn on **Always collapsed** to keep icons behind an arrow. Pick **Side arrow** to slide the icons out on the bar, or **Down arrow** to open them in a popup. Use **Side arrow position** to put the arrow on the left or right of a horizontal tray. Use **Tray visibility** under **App overrides** to keep individual apps on the bar or behind the arrow. You can also toggle tooltips, passive items, and attention markers. The context menu follows DMS by default. Pick **Light** or **Dark** here if you want to set it yourself.

Left-click an icon to activate the app, or right-click for its menu. Some apps open their menu with a left click. Apps can also respond to middle-click and scrolling. With the keyboard, use Tab to move between icons, Enter or Space to activate one, and the Menu key to open its menu.

## Quick fixes

- Just installed an icon theme? Close and reopen the plugin settings to refresh the list.
- Can't find the tray? It hides when there are no icons to show. Check whether DMS loaded it with `dms ipc call plugins status customSystemTray`.
- Want to see which themes the plugin found? Run `python3 icon_theme.py list` from this folder.

[DMS plugin docs](https://duxlabs.dev/docs/dankmaterialshell/plugin-development/)
