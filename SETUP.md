# How Campus Mall is set up

Last updated: 21 December 2026

## The big picture

```
Buyer's phone ──> GitHub Pages (index.html, seller.html, photos)
                        │
                        └──> Supabase (logins, database, photo storage)
                                  │
                                  └──> Resend (sends login and reset emails)  [being set up]

Buyer taps "Order" ──> WhatsApp chat with the seller (no payment goes through Campus Mall)
```

## 1. Front end: GitHub Pages

- The site is plain HTML, CSS and JavaScript. There is no build step.
- GitHub Pages publishes the `main` branch of `Trumax187/campus-mall` to https://trumax187.github.io/campus-mall/.
- A change goes live a minute or two after it reaches `main`.

**Mall data.** The shops buyers see come from two places. New sellers come from the database: `loadLive()` in `index.html` asks Supabase for approved shops. The first shops are still written directly inside `index.html`:

- `SELLERS`: one entry per shop (name, area, WhatsApp number, badges)
- `P`: the list of products; `opts` holds `[label, price]` pairs for sizes and variants

Sellers that have no WhatsApp number (`wa`) are filtered out automatically, along with their products.

**Planned:** move the first shops into the database too, so their owners can manage them.

**Shop links.** `?shop=` plus the shop's slug opens one shop directly, for example `?shop=g-products`.

**Service worker (`sw.js`).** Phones keep a copy of the site for offline use. The `VERSION` constant at the top (for example `campus-mall-v32`) tells phones there is a new version. **If you do not change it, phones keep showing the old site.**

**Welcome screen.** First-time visitors see a "Buy or Sell" screen. It is remembered in the browser under the key `cm_welcome_done`. To see it again, open the site with `?welcome` at the end of the address.

## 2. Back end: Supabase

- **Project:** `campus-mall` (reference `zpmwnopgeyhflhxtaqcq`), in the **Campus Mall** organisation.
- **Project URL:** `https://zpmwnopgeyhflhxtaqcq.supabase.co`
- **Region and plan:** Free plan.

**Keys.** `seller.html` uses the **publishable** key (near the top of the file, in `SB_KEY`). This key is safe to be public, because Row Level Security decides what each user can see. The **secret / service role** key bypasses all security. It must never be put in the code, WhatsApp or email.

**Authentication.** Sellers sign up with email and password.

Authentication → URL Configuration must be:

| Setting | Value |
| --- | --- |
| Site URL | `https://trumax187.github.io/campus-mall/` |
| Redirect URLs | `https://trumax187.github.io/campus-mall/seller.html` |

If these are wrong, confirmation and reset emails link to `localhost` and do not work.

**Storage buckets.**

| Bucket | Public? | What goes in it |
| --- | --- | --- |
| `listing-images` | Yes | Product photos, saved as `{user id}/{product id}/{n}.jpg` |
| `seller-ids` | **No** | Seller ID photos for verification, saved as `{user id}/id-{time}.jpg`. Deleted after review. |
| `campus-mall` | Yes | Older product photos (`p-` files) |

**Database.** See [DATABASE.md](DATABASE.md).

## 3. Email

**Now:** Supabase sends email through the Campus Mall Gmail (host `smtp.gmail.com`, port `465`, username `campusmall9@gmail.com`, password = a Google app password kept in Supabase only).

**Once we own a domain:** switch to Resend, as below.

Supabase's built-in email is limited and shows Supabase branding. Campus Mall will send email through Resend instead.

Supabase → Authentication → Emails → SMTP Settings:

| Setting | Value |
| --- | --- |
| Host | `smtp.resend.com` |
| Port | `465` |
| Username | `resend` |
| Password | the Resend API key (kept in Supabase only, never in code or chat) |
| Sender name | `Campus Mall` |

The free plan allows 100 emails a day and 3,000 a month. Resend needs a verified domain to send to everyone.

Email templates (confirm sign-up, reset password) are edited in Supabase → Authentication → Emails → Templates. They use `{{ .ConfirmationURL }}` for the link.

## 4. Seller verification flow

1. A seller signs up on `seller.html` and confirms their email.
2. They create a shop: name, where buyers can find them, area, WhatsApp number, and a photo of their ID.
3. The shop starts as **pending** and is not visible to buyers.
4. A super admin opens `seller.html`, views the ID and approves or rejects the shop.
5. The ID photo is then deleted (automatic once migration 004 is applied; until then, by hand in Supabase Storage).

## 5. Ordering

Campus Mall does not handle payments. The "Order on WhatsApp" button opens a chat with the seller with the order already typed. Buyers are told to pay only when they receive the item and to meet in a public place.
