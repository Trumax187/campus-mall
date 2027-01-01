# Runbook: how to do the regular jobs

Step-by-step instructions, written so anyone on the team can follow them. If you do something new, add the steps here.

---

## 1. Release an update to the website

1. Make the change and test it on your phone before uploading (open the file or use a preview).
2. Open `sw.js` and raise the number in `VERSION`, for example `campus-mall-v32` → `campus-mall-v33`.
3. Add one line to `CHANGELOG.md` saying what changed.
4. On GitHub, open the repository → **Add file** → **Upload files**, and drag in the changed files.
5. Write a clear commit message, for example "v33: hide ratings until v2", then **Commit changes**.
6. Wait two minutes, then open the live site. Close and reopen it once so the phone picks up the new version.
7. Check the main things still work: open a shop, tap Order on WhatsApp, open the Sell tab.

**If something broke:** on GitHub, open the file → **History** → open the previous version → copy it back, then raise `VERSION` again.

## 2. Add or edit a shop or product (current method)

New sellers add their own products on `seller.html`. Only the first shops, which are written inside `index.html`, are edited this way:

1. Find the shop in `SELLERS`, or add a new entry with its WhatsApp number in the format `260XXXXXXXXX`.
2. Add products to `P`. Prices and sizes go in `opts` as `["label", price]`.
3. Upload the product photos to the repository root, using the shop's prefix (for example `gp-` for G-Products).
4. Release as in section 1.

## 3. Approve or reject a new seller

1. Open https://trumax187.github.io/campus-mall/seller.html and log in with your super admin account.
2. The admin section lists **pending** shops.
3. Tap **View ID**. Check the name matches and the photo is a real ID.
4. Tap **Approve** or **Reject**. If you reject, send the seller the reason on WhatsApp **the same day** (see section 12). Once migration `006` is live, also type the reason in the box, so the seller sees it when they log in.
5. Make sure the ID photo is deleted (section 4).

## 4. Delete ID photos after review

ID photos must be deleted as soon as a seller is approved or rejected, and never kept more than 7 days after the decision.

1. Supabase → **Storage** → `seller-ids`.
2. Open the folder for that seller's user ID and delete the photo.
3. The clean-up is **not automatic yet**. Until it is, delete each photo by hand as above. The database keeps a list of documents that are past 7 days (`id_documents_due`, visible only to the backend).

## 5. Help a seller who cannot log in

- **Forgot password:** tell them to tap "Forgot password" on `seller.html`. Never ask for or send passwords.
- **"Account created" but no email:** the email may already be registered. Tell them to log in or use "Forgot password". Ask them to check Spam.
- **Reset link opens `localhost`:** the URL settings in Supabase are wrong. See [SETUP.md](SETUP.md), section 2.

## 6. Weekly backup (every Sunday, before the meeting)

The free Supabase plan has **no automatic backups**, so this job matters.

1. Supabase → **Table Editor**. For each of `sellers`, `products`, `product_options` and `product_images`, open the table and use **Export → CSV**.
2. Save the files in the team's private backup folder, named `campus-mall-backup-YYYY-MM-DD`. Never put them on GitHub (the CSV files are blocked by `.gitignore` for this reason).
3. Keep the last 4 backups.
4. *This method still needs to be tested, and it does not back up photos. The first shops' photos are also on GitHub. Write the tested steps here, and a method for the `listing-images` bucket, once they exist.*

## 7. Emergencies

**The site is down or blank**
1. Check https://www.githubstatus.com and https://status.supabase.com.
2. If the last upload caused it, roll back (section 1).
3. Tell the other team member.

**A secret key or password may have leaked**
1. Change it straight away: Supabase → Project Settings → API keys, or the service's own settings.
2. Update wherever it is used (Supabase SMTP settings for the Resend key).
3. Tell the other team member and write what happened in `DECISIONS.md`.

**A seller is reported for scamming**
1. Hide the shop (remove it from `index.html`, or set it to rejected in Supabase).
2. Contact the seller and give them a chance to respond.
3. Keep a short note of what happened and what was decided.

## 8. Admin dashboard

1. Open https://trumax187.github.io/campus-mall/admin.html and log in with your own super admin account.
2. The top shows shops waiting for approval. Tap **Review shops** to check them.
3. Read new feedback, act on it, then tap **Mark as done**.

A "visitor" is one phone or browser, counted once a day with a random number, never a name. The dashboard needs migration 004.

## 9. Give one of the first shops to its owner

1. Ask the seller to sign up on `seller.html` and confirm their email, but **not** to create a new shop.
2. Ask them to send you that email **from the shop's own WhatsApp number**.
3. On the dashboard, under "Shops without an owner", type the email next to the shop and tap **Give shop**.
4. The seller logs in again and finds their shop and products waiting.
5. **If you gave the shop to the wrong account,** use **Undo** (`unassign_shop`). First delete that person's ID photo (section 4), then undo. The shop returns to its original name, number and details. Check its products afterwards.

*Needs migration `005`.*

## 10. The database: what is where

- **Project:** Supabase project `campus-mall` (the official one). Never test in it. Try risky changes on a separate test project first.
- **Tables:** `profiles`, `sellers`, `seller_verifications`, `categories`, `products`, `product_options`, `product_images`, `order_taps`, `visits`, `feedback` and `shop_assignments`.
- **Storage buckets:** `listing-images` (public product photos) and `seller-ids` (private, ID photos only).
- **Roles:** visitors browse without an account. Sellers log in and manage only their own shop. Super admins (two of us) approve, reject and see the dashboard. The rules are enforced inside the database (Row Level Security), not only on the website.
- **The record of every change** is the files in `supabase/migrations`. If the database is ever lost, running them in order rebuilds the structure.

## 11. Make a database change (migrations)

1. Write the change as a new numbered file in `supabase/migrations`, for example `007_something.sql`. **Never edit a file that has already been run.** Make a new one.
2. Read it through. Look for `drop`, `delete` and `truncate`, and check that it starts with `begin;` and ends with `commit;`.
3. Supabase → **SQL Editor** → paste the **contents of the saved file** → **Run**. Check the project name at the top first.
4. A red error means nothing was applied (the file is one transaction). Fix the file and run it again.
5. Run a quick check (row counts, or try the new function) to make sure it did what it should.
6. Commit and push the file: `git add supabase`, `git commit`, `git pull --rebase`, `git push`.
7. Tick it off in the history table at the end of this file.

Always copy from the saved file, not from a chat or message, so the file in the repo is exactly what was run.

## 12. Rejected applications and the 7-day clean-up

*Needs migration `006`.*

**When a seller is rejected**
1. The shop disappears from the site, but its details, products and photos are kept. Only the seller and the admins can see the reason.
2. **Send the reason to the seller on WhatsApp the same day**, and by email if you like. Say what to fix and that they have 7 days.
3. The seller logs in, unlocks the application (`reopen_my_application`), fixes their details, uploads their ID again and resubmits (`resubmit_application`). They do not start again. The shop returns to pending.
4. Delete the ID photo after every decision (section 4).

**After 7 days without a fix**
1. Preview: in `campus-mall-backend`, run `node --env-file=.env purge.mjs --dry`. It prints the applications past 7 days. Read the list.
2. If the list is right, run `node --env-file=.env purge.mjs` without `--dry`. It deletes the files from storage first, then the database rows.
3. It never touches imported shops or the `migrated/` photos. The seller's login is kept, so they can apply again from the start.
4. Deleting is permanent. Do not skip the preview.

*Who runs it, and how often: agree this together and write it here. It does not run by itself yet.*

## 13. Password emails (SMTP)

- The forgot-password flow works. Until custom SMTP is set up it uses Supabase's own email sending.
- **Before launch:** switch to a Campus Mall Gmail with an **app password** (Supabase → Authentication → Emails → SMTP Settings), and raise the hourly email limit. Gmail has a low daily cap, so this is temporary.
- **After we buy the domain:** add the domain in Resend, put its DNS records in Cloudflare, and replace the Gmail SMTP details with Resend's. The website code does not change.
- Test with an email address that is not on the Supabase team.
- *Write here once it is done: which provider is live, the sender address, and who made the app password.*

## 14. Keys and secrets

- **Publishable key:** safe inside the website code.
- **Secret key (`sb_secret_...` or `service_role`):** never in the website, in GitHub, or in a message. It goes only in a `.env` file on your own computer. `.gitignore` blocks `.env`, `.env.*`, `node_modules/` and `migrate.mjs`.
- Each of us creates our own secret key in Supabase → Project Settings → API Keys. Do not share one.
- The Gmail app password and the Resend key live only in Supabase's SMTP settings and a password manager.
- If a key may have leaked, follow section 7.

## 15. Check the security rules after a database change

1. **Visitor (not logged in):** can see verified and imported shops and their products, and cannot see pending or rejected shops, IDs, taps, visits or feedback.
2. **Seller:** can change only their own shop and products. Changing the name or WhatsApp number of an approved shop sends it back to pending. Cannot change their own status or anyone else's data.
3. **Admin:** the dashboard works, and a non-admin gets "not allowed".
4. **ID photos:** a seller cannot read anyone else's.
5. After a test, delete the test accounts and rows.

## Database history

| Migration | What it does | Run on |
|---|---|---|
| `001_initial_schema.sql` | Tables, roles, security rules, storage buckets | 17 Dec 2026 |
| `002_service_role_grant.sql` | Lets the backend scripts write to the tables | 17 Dec 2026 |
| Data import script | Moved the first shops, products and images into the database (one time, not kept in the repo) | 17 Dec 2026 |
| `003_id_hours_taps.sql` | ID last 4, review date, opening hours, order taps | 21 Dec 2026 |
| `004_launch_safety_and_dashboard.sql` | Shop goes to pending after a name or number change, ID records locked, admin deletes ID photos, visits, feedback, dashboard numbers | 23 Dec 2026 |
| `005_shop_owners.sql` | Give first shops to their owners, with undo and a record | 25 Dec 2026 |
| `006_rejected_applications.sql` | Keep rejected applications for 7 days, fix and resubmit, clean-up | 01 Jan 2027 |

Other work: forgot-password tested end to end; `.gitignore` added; purge script written (`purge.mjs`).