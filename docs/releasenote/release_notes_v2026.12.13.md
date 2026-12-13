### 💖 Support Our Work

As an open-source, community-funded project, we operate on a very limited budget. If LTvLauncher helps you daily, please consider supporting us on [GitHub Sponsors](https://github.com/sponsors/LeanBitLab) or [Open Collective](https://opencollective.com/leanbitlab-org). Sharing LTvLauncher with friends and family makes a huge difference!

## LTvLauncher v2026.12.13

### Changed
- **White accent by default (#211)**: new installs use the white accent. If you never picked an accent color, it switches from purple to white.
- **Wallpaper picker (#211)**: it now opens focused on the current wallpaper.

### Fixed
- **Home during a screensaver (#215, #216)**: pressing Home while a screensaver runs now wakes it and shows the launcher.
- **Notification list (#210)**: it refreshes once the notification listener connects.
- **Dismissing notifications (#210)**: dismissing no longer blocks the UI.
- **Blocked Apps (#216)**: removed a misleading line under Applications that claimed every app may show notifications.

### Maintenance
- **Backup logging (#210)**: a failed backup copy is now logged.
