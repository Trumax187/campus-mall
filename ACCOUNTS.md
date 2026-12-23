# Accounts and access

Last updated: 21 December 2026

**Never write passwords, API keys or recovery codes in this file or anywhere in the repository.** This file only says which accounts exist and who looks after them.

| Service | What it is for | Owner | Who else has access | 2FA on? |
| --- | --- | --- | --- | --- |
| GitHub `Trumax187/campus-mall` | Code and website hosting | Amen Z. Nkhowani (Katema) | Gabriel Zimba (collaborator) | ☐ |
| Supabase organisation "Campus Mall" | Database, logins, storage | Amen Z. Nkhowani (Katema) | Gabriel Zimba (Developer role) | ☐ |
| Resend | Sending emails | To be confirmed | To be confirmed | ☐ |
| Gmail campusmall9@gmail.com | Official email; sends the sign-up and reset emails for now | Amen Z. Nkhowani (Katema) | | ☐ |
| Domain name | Campus Mall web address | Not bought yet | | |
| WhatsApp 260779644100 | Report link and support | Amen Z. Nkhowani (Katema) | | |
| Campus Mall super admin login | Approving sellers on `seller.html` | Amen Z. Nkhowani (Katema) | Gabriel Zimba has his own | |

## Rules

- Each person has their own login. We never share passwords.
- To give someone access, invite them with their own email from the service's settings.
- To change a forgotten password, use "Forgot password". Nobody sends passwords by WhatsApp or email.
- If a key or password may have leaked, change it immediately and tell the other person.
- When someone leaves the team, remove their access and update this table the same day.

## Where secrets are kept

- **Supabase secret / service role key:** only in the Supabase dashboard.
- **Resend API key:** only in the Resend dashboard and the Supabase SMTP settings.
- **Passwords:** each person's own password manager.
