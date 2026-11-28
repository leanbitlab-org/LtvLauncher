### 💖 Support Our Work

As an open-source, community-funded project, we operate on a very limited budget. If LTvLauncher helps you daily, please consider supporting us on [GitHub Sponsors](https://github.com/sponsors/LeanBitLab) or [Open Collective](https://opencollective.com/leanbitlab-org). Sharing LTvLauncher with friends and family makes a huge difference!

## LTvLauncher v2026.11.28

### Changed
- **Faster app updates (#194)**: apps are looked up by package name and each category is sorted once per bulk update, so large app lists refresh quicker.

### Fixed
- **Last Used category (#192, #190)**: the last launch time is now loaded from the database, and Last Used categories re-sort right after you launch an app.
- **Remote freezes (#193)**: the remaining slow system calls now run off the main thread, so D-pad keys stay responsive. Stream handlers are released when the app closes.
