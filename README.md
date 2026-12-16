<p align="center">
  <img src="Resources/banner.png" alt="YTMusicPro Banner" width="100%" />
</p>

<h1 align="center">YTMusicPro</h1>

<p align="center">
  Ad-free YouTube Music tweak for iOS with <strong>Background Playback</strong>, <strong>SponsorBlock</strong>, and a custom <strong>Dark Crimson</strong> player theme enabled by default.
</p>

<p align="center">
  <img src="Resources/divider_pentagram.png" alt="Divider" width="85%" />
</p>

## Features (Enabled by Default)
- **Ad-Free Playback** — Blocks audio/video ads, promos, and Premium upsells.
- **Background Playback** — Keep listening with the screen off or in other apps.
- **SponsorBlock** — Automatically skips non-music segments (`music_offtopic`).
- **Dark Crimson Player Theme** — Custom dark grunge background texture and bone/crimson player control icons (`Source/PlayerTheme.x`), toggleable under **Settings → Theme Settings**.
- **Audio & Cover Art Downloader** — Save `.m4a` audio and cover artwork locally.
- **Custom App Icon** — Automatically injects `Resources/app_icon.png` into sideloaded IPAs.

<p align="center">
  <img src="Resources/divider_line.png" alt="Divider" width="85%" />
</p>

## Theme Preview
| App Icon | Player Controls | Background Texture |
| :---: | :---: | :---: |
| <img src="Resources/app_icon.png" width="120" /> | <img src="layout/Library/Application%20Support/YTMusicPro.bundle/icons/player/shuffle.png" width="44" /> <img src="layout/Library/Application%20Support/YTMusicPro.bundle/icons/player/prev.png" width="44" /> <img src="layout/Library/Application%20Support/YTMusicPro.bundle/icons/player/pause.png" width="44" /> <img src="layout/Library/Application%20Support/YTMusicPro.bundle/icons/player/next.png" width="44" /> <img src="layout/Library/Application%20Support/YTMusicPro.bundle/icons/player/repeat.png" width="44" /> <img src="layout/Library/Application%20Support/YTMusicPro.bundle/icons/player/like.png" width="44" /> | <img src="Resources/bg_texture.jpg" width="90" /> |

## Screenshots
| Account | Settings | Theme Modes | Dark Crimson | Custom AMOLED |
| :---: | :---: | :---: | :---: | :---: |
| <img src="Resources/scrn1.png" width="150" /> | <img src="Resources/scrn2.png" width="150" /> | <img src="Resources/scrn3.png" width="150" /> | <img src="Resources/scrn4.png" width="150" /> | <img src="Resources/scrn5.png" width="150" /> |

<p align="center">
  <img src="Resources/divider_line.png" alt="Divider" width="85%" />
</p>

## Building via GitHub Actions
1. Go to **Settings → Actions → General** and enable **Read and write permissions**.
2. Open the **Actions** tab, select **Build and Release YTMusicPro**, and click **Run workflow**.
3. Provide a direct download URL to a decrypted YouTube Music `.ipa` file (and optionally `display_name`, `bundle_id`, or `icon_url`).
4. Download `YTMusicPro.ipa` from the **Releases** page once the workflow finishes.

## Building Locally (macOS + Theos)
```bash
# Build sideloading .deb
make clean package DEBUG=0 FINALPACKAGE=1 SIDELOADING=1

# Build jailbreak .deb (rootful / rootless)
make clean package
make clean package ROOTLESS=1
```

To inject the `.deb` and custom icon into a local decrypted `.ipa` with `cyan`:
```bash
cyan -i ytm.ipa -o YTMusicPro.ipa -uwsf packages/*.deb -n "YTMusicPro" -b com.manuamarnath.ytmusicpro -k Resources/app_icon.png
```

<p align="center">
  <img src="Resources/banner_smoke.jpg" alt="YTMusicPro" width="100%" />
</p>

## Links
- **Website:** [manuamarnath.co.in](https://manuamarnath.co.in/)
- **Instagram:** [@m__a__n_.u](https://www.instagram.com/m__a__n_.u)
- **X (Twitter):** [@mcrazymanu](https://x.com/mcrazymanu)

## Credits
Based on [YTMusicUltimate](https://github.com/dayanch96/YTMusicUltimate) by Ginsu and Dayanch96, licensed under GPL-3.0.
