# Production Go-Live Setup — The Legal Choice

The application code and database are connected to the active Supabase project. The remaining steps below require owner-controlled dashboard settings, verified firm details, or private credentials. They must not be guessed or committed to Git.

## 1. Supabase Auth URL configuration

Open the active Supabase project → Authentication → URL Configuration. Add this exact URL to Redirect URLs:

`https://thelegalchoicelawyerportal.github.io/The-Leagal-Choice-Lawyer-Portal/reset-password.html`

Set the production Site URL to:

`https://thelegalchoicelawyerportal.github.io/The-Leagal-Choice-Lawyer-Portal/`

Save and test password recovery using an account you control.

## 2. Password security

In Authentication → Security and Protection (the dashboard label may vary), enable Leaked Password Protection. Supabase currently reports this as a security warning while disabled. Re-run the Supabase security advisor after enabling.

## 3. Email delivery

Configure a verified SMTP provider under Authentication → SMTP Settings. You will need the provider's SMTP host, port, username, password, sender name, and verified sender address. Never put SMTP credentials in this repository or browser code. Test invite, confirmation, and password recovery emails.

## 4. Backups and recovery

Enable or confirm the database backup schedule available for the Supabase plan. Keep a separate encrypted backup outside this GitHub repository. Perform a restore test in a separate staging project before relying on the backup. A backup that has not been restore-tested is not a verified recovery plan.

## 5. Verify public firm details before launch

Review the public pages and CMS profile. Confirm the real office address and map pin, public telephone/WhatsApp number, public contact email, office hours and branch locations, lawyer names/credentials/photos, and practice areas. Do not publish placeholder or unverified details. Update both the CMS profile and any remaining static public-page content so they agree.

## 6. Production acceptance tests

Use separate test accounts for each role. Never share passwords.

- Admin: sign in, open every App Launcher module, and create/update test cases, clients, appointments, tasks, invoices, leads, and staff records.
- Lawyer: sign in, verify only assigned matters are visible, update a hearing outcome, submit leave, and view own attendance/payroll.
- Client: sign in, verify only own cases/documents/invoices are visible, and submit a payment receipt.
- Public site: submit a test consultation/contact enquiry and confirm it appears in Lead Management.
- Storage: verify private documents require authorized access and signed URLs expire.
- Recovery: request a reset email, open its link, set a new password, and sign in again.

Delete test records/accounts after acceptance testing, where appropriate.

## Current technical verification

GitHub Actions quality checks validate repository JavaScript syntax and local references; they do not replace real browser tests. The Supabase project currently has a leaked-password protection warning. Owner-side Auth settings above are required to clear it.
