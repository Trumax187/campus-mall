# Changelog

One entry per release, newest first. The version matches `VERSION` in `sw.js`.

## v36 · December 2026
- New `admin.html`: visitors, order taps, shops, products and feedback, for super admins only (needs migration 005)
- "Give feedback" link at the bottom of the mall
- Order taps are counted for every shop

## v35 · December 2026
- Sellers can edit a product: name, prices, options, description and photos
- Sellers can edit their shop details

## v34 · December 2026
- Stronger seller passwords: 8 or more characters with a small letter, a capital letter, a number and a symbol
- Eye button to show or hide the password

## v33 · December 2026
- Approved shops from the database now appear in the mall automatically
- Every shop has its own link (`?shop=...`) and a Share button; links show a preview on WhatsApp
- Sellers can paste a WhatsApp price list and save it as products
- Sell tab: removed the demo forms that did not save anything
- Star ratings removed until they are saved in the database
- Fixed: the password reset link now opens the new-password form
- Fixed: a dropped network no longer blocks a new seller's ID, duplicates a product, or shows "Set up your shop" to an existing seller
- Admin: the ID photo opens on the page, and is deleted after the decision (needs migration 004)

## v25 to v32 · December 2026
- Welcome screen for first-time visitors: choose Buy or Sell
- Seller location is now free text, plus an area (On campus, Off campus, Online)
- Sellers are told if their email is already registered when they sign up
- New `seller.html`: seller sign-up and login, forgot password, create a shop with ID upload, shop dashboard, and admin approvals
- "Seller login or sign up" card in the Sell tab
- Fixed: the phone's Back button now closes the open panel instead of leaving the site
- Fixed: the page behind a panel no longer scrolls
- Fixed: the service worker no longer shows the mall when another page is opened

## Earlier
- Demo shops removed; only real campus sellers are shown
- "Stay safe" note on each product and a Report link
- See the GitHub commit history for older changes
