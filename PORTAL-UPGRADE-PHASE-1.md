# Portal upgrade — Phase 1
This branch adds an administrator-controlled public media library and a public CMS content route. The work is additive and keeps the existing production branch unchanged until review and merge.

## Included
- `media-library.html`: admin-only image upload, listing, URL copy and deletion. JPEG/PNG/WEBP/GIF only, 10 MB cap.
- `content.html`: public detail and category listing routes for published CMS content.
- Supabase migration creates the public image bucket and metadata table with RLS; storage writes/deletes remain admin-only.
- Additional index coverage for judgment creator/updater foreign keys.

## Apply
The migration is included in this branch. The connected Supabase project may be updated separately; do not deploy unreviewed content or credentials. The public bucket contains only website images, never private client/case documents.
