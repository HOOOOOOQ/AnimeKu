# AnimeKu visual identity

AnimeKu uses an original geometric A/K energy mark with a violet-to-blue gradient, refined white wordmark, and subtle glass highlights. The banner character is an original vector illustration created for AnimeKu, not a character from an existing franchise. Manga Berwarna is a visual influence only; AnimeKu remains an anime streaming app and includes no manga-reading feature.

## Palette

| Token | Hex | Use |
|---|---|---|
| Deep black | `#090914` | Main dark canvas |
| Midnight purple | `#17112F` | Glass surfaces and banner depth |
| Electric violet | `#8B5CF6` | Primary brand accent |
| Neon blue | `#38BDF8` | Secondary energy accent |
| Soft pink | `#F472B6` | Warm accent and manga color |
| White | `#FFFFFF` | Wordmark and high-contrast text |

## Typography

Use Manrope for product UI and brand headlines. Recommended fallbacks: Inter, then a system sans-serif. Keep the wordmark case exactly `AnimeKu`; use `Your Anime Universe` as the tagline.

## Assets

All assets are in `apps/flutter_app/assets/branding/` with SVG sources and PNG exports:

- `animeku-logo.png` / `.svg` — primary transparent logo + tagline, 1024 × 1024.
- `animeku-icon.png` / `.svg` — app icon mark on a transparent background, 1024 × 1024.
- `animeku-logo-white.png` — monochrome white transparent logo.
- `animeku-logo-black.png` — monochrome black transparent logo.
- `animeku-banner.png` / `.svg` — 1920 × 640 horizontal banner with original character artwork.

The Flutter app loads its icon and brand artwork through `pubspec.yaml`; CI generates the Android launcher icon from the icon PNG. Keep safe margins around the primary logo and use monochrome versions only over backgrounds with sufficient contrast. Do not add glow behind small text or use the full banner as an app icon.
