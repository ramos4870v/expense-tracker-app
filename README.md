# Expenses

Daily expense tracker as an Android app. Say or type what you spent: amount, item, category, payment mode and date are filled in for you.

Every push to `main` builds a signed APK with GitHub Actions and attaches it to the newest release:
https://github.com/ramos4870v/expense-tracker-app/releases/latest/download/expenses.apk

The web app lives in `www/`. Android wrapper: Capacitor.

## Updating the app

Each build is signed with a fresh key (no key is stored in this repo). To install a newer version over an old one:
1. In the old app, open Insights and tap **Back up**. Save the file somewhere safe.
2. Uninstall the old app, install the new APK.
3. In the new app, open Insights, tap **Restore** and pick the backup file.
