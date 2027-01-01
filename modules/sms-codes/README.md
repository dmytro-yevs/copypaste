# SMS Codes

SMS Codes copies the one-time code from a new SMS, such as a login,
verification or payment code, into CopyPaste, so you can paste it right
away. It runs on Android.

## Platforms

- Android 10 or later

It is not available on macOS, Windows or Linux.

## How it works

Codes arrive in one of two ways:

- **One tap per code (default).** Tap **SMS code** in Quick Settings, or **Wait
  for a code** in **Set up SMS access**, before the code arrives. For five
  minutes Android watches for a message with a code and asks once whether
  CopyPaste may read it. This uses SMS User Consent in Google Play services and
  needs no SMS permission.
- **Automatic (optional).** **CopyPaste SMS**, a separate small app published
  with each CopyPaste release and signed with the same key, reads new messages
  in the background and hands them to this module on your phone. SMS
  permissions belong only to it; CopyPaste itself never asks for SMS access.
  It targets API 36, because Android 17 withholds standard OTP messages for
  three hours from apps that target API 37. Messages in the WebOTP or SMS
  Retriever format reach it only after three hours on Android 17; use the tap
  for those.

Either way the module finds the code and copies only the code.

## Set up

1. Open **Settings → Modules**, install **SMS Codes** and turn it on. The
   one-tap way works from then on.
2. For automatic codes, open its settings and tap **Set up SMS access**.
3. Install **CopyPaste SMS** when asked and give it SMS access.
4. Allow the **SMS notification**. Android needs it to keep SMS Codes working
   in the background.
5. Tap **Apply SMS access**.

## What gets copied

- Codes from messages that arrive after setup. Older messages are never read.
- A code is copied when the message calls it a code or password (in English,
  Ukrainian, Russian, Spanish, German, French, Portuguese, Italian, Polish,
  Turkish, Japanese, Korean and Chinese) and holds exactly one candidate of
  4 to 10 letters or digits near that word.
- Promotions, coupons, parcel and delivery codes, phone numbers, dates,
  amounts and card endings are skipped. A message with two possible codes is
  skipped rather than guessed.
- The code is kept as a secret: masked in History and Quick Paste, left out of
  search, and marked sensitive on the system clipboard.

## Privacy

- Message text is checked on the phone and then discarded. The module stores
  nothing and makes no network requests; only the code enters your encrypted
  history.
- Neither way sends or deletes messages or makes an app the default SMS app.
- To stop SMS access, turn the module off or uninstall CopyPaste SMS.

## Troubleshooting

- **CopyPaste SMS will not install**: in some countries Play Protect blocks
  apps that read SMS when they are installed from a browser, messenger or file
  manager. Install it with `adb install <file>.apk` instead.
- **Codes are not copied**: check that the module is on, CopyPaste SMS is
  installed with SMS access, and the SMS notification is allowed. Then check
  the message: without a code word, or with an advertisement or parcel
  notice, it is skipped on purpose.

## For developers

This is an independent Cargo workspace:
`cargo test --manifest-path modules/sms-codes/Cargo.toml --locked`. The
detector and its tests are in `src/lib.rs`. The module binds to the
application release (`binds_application` in `config/module-platforms.json`),
so it is published with every app release.
