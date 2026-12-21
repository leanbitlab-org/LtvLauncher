### 💖 Support Our Work

As an open-source, community-funded project, we operate on a very limited budget. If LTvLauncher helps you daily, please consider supporting us on [GitHub Sponsors](https://github.com/sponsors/LeanBitLab) or [Open Collective](https://opencollective.com/leanbitlab-org). Sharing LTvLauncher with friends and family makes a huge difference!

## LTvLauncher v2026.12.22

### Added
- **Status bar clock size (#221, #227)**: set the clock size from 18 to 128; the status bar grows to fit the clock outline.

### Changed
- **Fewer permissions**: the unused brightness scheduler and its settings permission are removed, along with the Wi-Fi change permission.

### Fixed
- **Blocked popups**: apps you block no longer show popups.
- **Sideloaded apps**: newly installed sideloaded apps now go to Non-TV Apps.
- **Disabled apps**: apps disabled on the device are hidden from the launcher.
- **Screensaver clock**: the time now updates at the start of each minute.
- **Restore notifications**: notification settings are reloaded after restoring a backup.
- **Backup list (#228)**: the same backup file is no longer listed twice.
- **Restore limits (#228)**: restoring a backup keeps section columns, row height and spacer height within the ranges the settings offer.
- **Translated dialogs (#228)**: backup and restore dialogs now follow the app language.

### Maintenance
- **Internal cleanup**: card focus styling is shared, and the release workflow pins its Telegram post script.
