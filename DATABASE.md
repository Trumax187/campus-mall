# Database

Owner of this document: **Gabriel Zimba**. Please keep it up to date when the database changes.

All changes to the database are saved as numbered files in `supabase/migrations/`. Never change the live database by hand without also adding a migration file.

| Migration | What it did |
| --- | --- |
| `001_initial_schema.sql` | Created all main tables, security rules and storage buckets |
| `002_service_role_grant.sql` | Gave the service role access to the tables |
| `003_id_hours_taps.sql` | Added ID review fields, opening hours and order taps |

## Tables

| Table | What it holds |
| --- | --- |
| `profiles` | One row per user. `role` is `user` or `super_admin`. |
| `sellers` | One row per shop: owner, name, slug, area, location, WhatsApp, delivery and payment options, status, opening hours |
| `seller_verifications` | ID check for each shop: `id_last4`, when it was reviewed, when the photo was deleted |
| `categories` | Product categories |
| `products` | Each product a shop lists |
| `product_options` | Sizes, colours or variants with their prices |
| `product_images` | Links to product photos in the `listing-images` bucket |
| `order_taps` | A record each time a buyer taps Order on WhatsApp |

**Shop status** (`seller_status`): `pending` (waiting for review), `verified`, `rejected`, `imported` (shops copied in from the old site, with no owner yet).

## Security rules (Row Level Security)

Row Level Security is on for every table. In short:

- Anyone can read verified shops and their products.
- Sellers can create and edit only their own shop and products.
- Only super admins can see pending shops and ID photos, and change a shop's status.
- `set_seller_status(s, new_status)` is the only way to approve or reject a shop.

*Gabriel: please add anything missing, especially the rules on `profiles` and `order_taps`, and the automatic ID clean-up.*

## How to apply a new migration

*Gabriel to fill in: the exact steps you use, so someone else could do it.*

## Open items

- Change the allowed `area` values to On campus / Off campus / Online, matching `seller.html`.
- Let owners of `imported` shops claim them.
- Automatic deletion of ID photos.
