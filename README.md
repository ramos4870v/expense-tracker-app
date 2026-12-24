# Daily Expenses

Daily expense tracker as an Android app. Say or type what you spent: amount, item, category, payment mode and date are filled in for you.

Download the newest version:
https://github.com/ramos4870v/expense-tracker-app/releases/latest/download/daily-expenses.apk

The web app lives in `www/`. Android wrapper: Capacitor. `node tools/build-www.mjs page.html` turns the published web page into `www/index.html`.

## Building a version

GitHub Actions builds the APK, opens it on a test phone and saves it in a draft release with a temporary signature. Before publishing, the APK is signed with the app's permanent key (`apksigner sign`), uploaded as `daily-expenses.apk`, and the draft is published. The permanent key is not stored in this repo.

## Updating the app

From 1.1 on, install the new APK over the old one. Entries stay.

Moving from the older "Expenses" app (1.0.x):
1. In Expenses, open Insights and tap **Back up**. Save the file somewhere safe.
2. Install Daily Expenses. It sits next to the old app.
3. In Daily Expenses, open Insights, tap **Restore** and pick the file.
4. Uninstall Expenses only after checking your entries are there.
