# Omarchy Plugins Marketplace submission

Recommended submission values for https://omarchyplugins.com/

- **Title:** `[Plugin]: RAM Manager`
- **Category:** `System`
- **Tags:** `Bar`, `Quickshell`, `System`

## Maintainer notes

RAM Manager is a source-only Omarchy Quattro plugin with one service entry
point and one bar-widget entry point. It has no package-manager dependency and
uses Omarchy's native plugin installation flow.

Monitoring reads `/proc/meminfo` and `/proc/pressure/memory`. Safe reclaim is
optional and uses the current user's cgroup v2 `app.slice/memory.reclaim` only
when that file is writable. The plugin never kills applications. If the
reclaim interface is unavailable, the UI remains usable in monitoring-only
mode.

The repository includes a root `README.md`, `LICENSE`, `manifest.json`, and
`preview.png`, and contains exactly one plugin manifest.
