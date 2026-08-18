# Changelog

## 1.2.1

- Pinned the imagineit.online footer outside the scroll area using the same
  layout pattern as imagineit KLM.
- Switched footer colors to the popup palette so the link stays visible on
  transparent bars.
- Restored panel IPC summon/toggle handlers on the bar widget and moved
  service-only IPC to `imagineit.ram-manager.service`.
- Fixed stale error text after successful brief status reads.
- Rolled back optimistic auto/profile UI changes when config writes fail.
- Show the last reclaim action in the panel.
- Removed the unused keepLoaded manifest flag and aligned version metadata.

## 1.2.0

- Reworked the plugin into one shared Omarchy service plus one bar widget.
- Prevented duplicate monitoring/auto-reclaim loops on multi-monitor setups.
- Added live RAM percentage next to the bar icon with compact spacing.
- Added the large Free Unused RAM action.
- Added safe maximum inactive-cache reclaim for the manual action.
- Added the Imagine it website card for imagineit.online.
- Removed custom installer/uninstaller scripts; the public package now uses
  Omarchy's native plugin add/update/remove flow.
- Removed service-lifecycle inspection from the public package.
- Made configuration writes lazy; status monitoring no longer creates config
  files unless the user changes a setting.
- Added marketplace-ready README, MIT license, preview, and submission notes.
