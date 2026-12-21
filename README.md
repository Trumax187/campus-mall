# Campus Mall

Campus Mall is an online marketplace for the University of Zambia (UNZA). Students find goods and services from campus sellers (phones, food, hair, laundry, printing and more) and order directly on WhatsApp.

Built by NAZON · Backend by Gabriel Zimba

- **Live site:** https://trumax187.github.io/campus-mall/
- **Seller login:** https://trumax187.github.io/campus-mall/seller.html
- **Repository:** https://github.com/Trumax187/campus-mall

## Start here

If you are new to the project, read these in order:

1. [docs/SETUP.md](docs/SETUP.md): how the system is put together
2. [docs/ACCOUNTS.md](docs/ACCOUNTS.md): which accounts exist and who owns them
3. [docs/RUNBOOK.md](docs/RUNBOOK.md): step-by-step instructions for regular jobs and emergencies
4. [docs/DATABASE.md](docs/DATABASE.md): the database tables and rules
5. [docs/DECISIONS.md](docs/DECISIONS.md): decisions we have made, and why
6. [CHANGELOG.md](CHANGELOG.md): what changed in each release

## Files

| File | What it is |
| --- | --- |
| `index.html` | The mall that buyers see: shops, products, search, welcome screen |
| `seller.html` | Seller login, sign-up, shop dashboard and the admin page |
| `sw.js` | Service worker: offline support and app updates |
| `manifest.json` | App name, colours and icons, so phones can install it |
| `icon-*.png`, `maskable-*.png`, `apple-touch-icon.png` | App icons |
| `p-*.jpg`, `gp-*.jpg`, `rsh-*.jpg`, `ccs-*.jpg` | Product photos for the shops currently listed in `index.html` |
| `supabase/migrations/` | Database changes, numbered in the order they were applied |
| `docs/` | Project documentation |

## Golden rules

- Never put a secret key, service role key, password or API key in this repository.
- Test before you release. Nothing goes to the live site without review.
- Every release: change `VERSION` in `sw.js` and add a line to `CHANGELOG.md`.
- If you had to ask someone how to do something, write it down in the docs.
