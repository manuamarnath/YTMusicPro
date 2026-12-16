# YTMusicPro

Ad-free YouTube Music tweak for iOS with Background Playback and SponsorBlock enabled by default, plus custom app icon support for sideloaded IPAs.

## Features (Enabled by Default)
- **Ad-Free Playback**: Blocks audio/video ads and upsells.
- **Background Playback**: Listen with the screen off or while using other apps.
- **SponsorBlock**: Automatically skips non-music segments (`music_offtopic`).
- **Audio & Cover Art Downloader**: Save `.m4a` audio and cover artwork locally.
- **Custom App Icon**: Replace the YouTube Music icon when building your sideloaded IPA.

## Custom App Icon
You can customize the sideloaded IPA icon in either of two ways:
1. Place a `1024x1024` PNG at `Resources/app_icon.png` in the repo before running the build.
2. Pass a direct image URL to the `icon_url` input when running the GitHub Actions workflow.

## Building via GitHub Actions
1. Push this repo to your GitHub account (`manuamarnath/YTMusicPro`).
2. Go to **Settings > Actions > General** and enable **Read and write permissions**.
3. Open the **Actions** tab, select **Build and Release YTMusicPro**, and click **Run workflow**.
4. Provide a direct download URL to a decrypted YouTube Music `.ipa` file (and optionally `display_name`, `bundle_id`, or `icon_url`).
5. Download `YTMusicPro.ipa` from the **Releases** page once the workflow finishes.

## Building Locally (macOS + Theos)
```bash
# Build sideloading .deb
make clean package SIDELOADING=1

# Build jailbreak .deb (rootful / rootless)
make clean package
make clean package ROOTLESS=1
```

To inject the `.deb` into a local decrypted `.ipa` with `cyan`:
```bash
cyan -i ytm.ipa -o YTMusicPro.ipa -uwsf packages/*.deb -n "YTMusicPro" -b com.manuamarnath.ytmusicpro
# Add -k Resources/app_icon.png if using a custom icon
```

## Credits
Based on [YTMusicUltimate](https://github.com/dayanch96/YTMusicUltimate) by Ginsu and Dayanch96, licensed under GPL-3.0.
