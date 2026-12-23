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
4. Tap **Approve** or **Reject**. If you reject, tell the seller why on WhatsApp.
5. Make sure the ID photo is deleted (section 4).

## 4. Delete ID photos after review

ID photos must be deleted as soon as a seller is approved or rejected, and never kept more than 7 days after the decision.

1. Supabase → **Storage** → `seller-ids`.
2. Open the folder for that seller's user ID and delete the photo.
3. *(Gabriel is setting up an automatic clean-up. When it is ready, write how it works here.)*

## 5. Help a seller who cannot log in

- **Forgot password:** tell them to tap "Forgot password" on `seller.html`. Never ask for or send passwords.
- **"Account created" but no email:** the email may already be registered. Tell them to log in or use "Forgot password". Ask them to check Spam.
- **Reset link opens `localhost`:** the URL settings in Supabase are wrong. See [SETUP.md](SETUP.md), section 2.

## 6. Weekly backup (every Sunday, before the meeting)

1. Supabase → **Database** → **Backups**. On the free plan, export the data instead: Gabriel to write the exact steps here.
2. Save the file in the team's private backup folder, named `campus-mall-backup-YYYY-MM-DD`.
3. Keep the last 4 backups.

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
