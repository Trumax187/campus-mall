# Campus Mall · UNZA

One place to find everything students sell on campus, instead of scrolling through WhatsApp groups.

This is an early clickable prototype. The sellers, products and prices are sample data.

## What it does

- **Shop:** search and filter by category, campus area and free delivery.
- **Compare sellers:** the same product from several sellers in one card, sorted by price or rating.
- **Order on WhatsApp:** one tap opens a chat with the seller, with the order message already typed.
- **Ratings:** buyers who ordered can rate the seller. Sellers can earn a Verified badge.
- **Sell:** sellers paste the price list they already post in WhatsApp groups, and it becomes products with sizes, colours and prices.

## Run it

Open `index.html` in a browser. There is nothing to install.

## Next

A live version with a Supabase backend, seller sign-in by phone number, and real WhatsApp order links. After UNZA, more campuses.

## Install as an app

When the site is on GitHub Pages (https), phones can install it:

- **Android (Chrome):** an "Install app" button shows at the top of the page.
- **iPhone (Safari):** tap Share, then Add to Home Screen.

It then opens full screen with the Campus Mall icon and works offline after the first visit.

When you upload a new `index.html`, change `VERSION` at the top of `sw.js` (for example to `campus-mall-v2`) so phones pick up the update.

## Files

- `index.html` – the app
- `manifest.json` – app name, colours and icons
- `sw.js` – offline support
- `icons/` – app icons
