### 💖 Support Our Work

As an open-source, community-funded project, we operate on a very limited budget. If LTvLauncher helps you daily, please consider supporting us on [GitHub Sponsors](https://github.com/sponsors/LeanBitLab) or [Open Collective](https://opencollective.com/leanbitlab-org). Sharing LTvLauncher with friends and family makes a huge difference!

## LTvLauncher v2026.12.06

### Added
- **Community links (#196)**: the About screen now links to Discord, X and YouTube.

### Changed
- **Safer inputs from other apps (#204)**: oversized or malformed weather broadcasts are ignored, and Watch Next links can no longer grant access to the launcher's files.

### Fixed
- **Notifications panel focus (#202, #201)**: pressing Left on a persistent notification no longer moves focus out of the panel, and the hint shows what OK does there.
- **Update popup (#203)**: the focused button is now clearly visible.
- **Categories (#204)**: settings of new categories are saved, and apps of a deleted category, including hidden ones, are moved to another one.
- **Backup restore (#204)**: the whole file is checked before anything is restored.
- **Wallpaper (#204)**: picking a gradient now shows it while day/night wallpapers are on, by turning that mode off. Your day and night pictures are kept.
- **Listeners (#204)**: fixed notification permission checks cancelling each other on resume, and leftover network and animation listeners.

### Maintenance
- **Release checks (#204)**: the release build now runs the tests and refuses to publish without a signing key.
- **Cleanup (#204)**: unused code was removed.
- **Docs (#199, #200)**: new screenshots in the README and store listing.
