# DropQuery (EcoForge)

A Chrome extension that estimates how much water your AI queries use, and shows it as a bottle that fills up while you chat.

## What it does

- **Tracks queries** on ChatGPT, Gemini, Claude, Perplexity, Copilot and other AI sites
- **Shows usage on the page** with a draggable water bottle and a query counter
- **Dashboard popup** with today's, this week's and total usage compared to your average
- **Usage summaries** as daily, weekly or yearly notifications
- **Optional cloud sync** to your own Supabase project for a shared total

## Install

1. Clone the repo:
   ```bash
   git clone https://github.com/ithlambelle/EcoForge.git
   ```
2. Open `chrome://extensions/` and turn on **Developer mode**.
3. Click **Load unpacked** and pick the `EcoForge` folder.
4. Click the DropQuery icon, fill in the short survey, then open an AI chat.

Everything is stored in your browser unless you turn on cloud sync.

## How the estimate works

Each query counts as roughly 0.26 to 0.32 ml, depending on the model. These are rough estimates, not measurements. The per-model numbers are in `content.js`.

## Cloud sync (optional)

1. Create a [Supabase](https://supabase.com) project and run `supabase-schema.sql` in its SQL editor.
2. Put your project URL and **publishable** key at the top of `background.js`.

Never put a secret or `service_role` key in an extension, because anyone who installs it can read it. The schema lets clients add rows and read the collective total, but not read or change anyone's answers or queries.

## Project layout

| Path | What it is |
|---|---|
| `manifest.json` | Extension manifest (Manifest V3) |
| `content.js`, `content.css` | Query detection and the on-page bottle and counter |
| `fetch-hook.js` | Network request hook |
| `popup.*` | Survey and dashboard |
| `background.js` | Notifications and optional Supabase sync |
| `supabase-schema.sql` | Tables, trigger and access rules |
| `docs/` | Development notes |

Run `./test-extension.sh` to check the manifest, files and JavaScript syntax.
