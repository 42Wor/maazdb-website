# MaazDB Website

Source for `https://maazdb.vercel.app`. Static Astro site for the MaazDB Rust relational database.

## Stack

- **Astro** `^7.5.1` — `output: 'static'`, strict TypeScript
- **Hosting** — Vercel (static, no adapter)
- **Fonts** — self-hosted via `@fontsource-variable/geist` + `@fontsource/ibm-plex-mono`
- **Sitemap** — `@astrojs/sitemap`

## Prerequisites

- Node.js 22 (see `.nvmrc`)
- Python 3.10+ with Pillow (only for regenerating placeholder images)

## Commands

```sh
npm install
npm run dev      # http://localhost:4321
npm run check    # astro check
npm run build    # astro check && astro build  → dist/
npm run preview  # serve dist/ locally
```

## Project layout

```
src/
  data/         # single source of truth — version, releases, SDKs, protocol
    site.ts
    releases.ts
    sdks.ts
    protocol-v2.ts
  layouts/      # BaseLayout, MarketingLayout, DocsLayout (Batch 5)
  components/   # nav, footer, primitives, interactive, marketing, docs
  pages/        # routes
  content/      # docs markdown (Batch 5)
  styles/       # tokens.css, base.css, prose.css
public/
  images/       # PNGs only — no inline SVG anywhere in the repo
  install.sh    # served as text/plain via vercel.json
  install.ps1
scripts/
  make_placeholders.py
```

## Content rules (non-negotiable)

- **Version** — `v13.6.0` only. No `v12.4.1` references anywhere.
- **SDKs** — exactly four: `maazdb-rs`, `maazdb-py`, `maazdb-go/v2`, `maazdb-js`. All `2.0.0`.
- **No REST API** — the only interface is the v2.1 wire protocol over TLS 1.3.
- **No inline `<svg>`** — every visual is an `<img>` pointing at `public/images/*.png`.
- **Security wording** — on-disk encryption is in-place ChaCha20 with a 12-byte per-page nonce. Not authenticated encryption. No KMS.
- **No fabricated claims** — no benchmarks, no fake languages, no "coming soon".

## Asset workflow

1. `scripts/make_placeholders.py` generates correctly-sized dark placeholder PNGs for the technical diagrams.
2. `IMAGE_ASSETS.md` (separate file) carries the image-generation prompts.
3. Replace each placeholder 1-for-1 with final artwork at the same filename and dimensions.

| File | Size | Background |
|---|---|---|
| `maazdb-dragon.png` | 1024×1024 | transparent |
| `maazdb-og.png` | 1200×630 | `#101110` |
| `storage-engine.png` | 1800×1100 | `#101110` |
| `encryption-flow.png` | 1600×1000 | `#101110` |
| `protocol-v2-frame.png` | 1800×900 | transparent |

Existing brand assets (`maazdb-logo.png`, `maazdb-ican.png`, `maazdb.ico`, `hf-logo.svg`) were carried over from the legacy Flask tree and must not be replaced by placeholders.

## Deployment

Vercel builds from `main` with `npm run build`. `vercel.json` serves `/install.sh` and `/install.ps1` as `text/plain; charset=utf-8` and sets immutable cache headers on `/images/*` and `/_astro/*`.

## Responsive targets

Verified at `390px`, `768px`, `1024px`, `1200px+`. Zero page-level horizontal overflow — scroll containers are limited to `<pre>` and `<table>` wrappers.
## Known audit findings

`npm audit` reports 4 moderate advisories, all transitive through `svgo` → `css-select` → `css-what`, reachable only via Astro's internal SVG optimizer. Not exploitable in a static site with zero user-supplied SVG. The only suggested fix is downgrading Astro to `5.15.9`; we intentionally stay on `^7.5.1`. Re-evaluate when Astro updates `svgo`.
