# SMS Codes

SMS Codes is an optional Android module that recognizes verification and login
codes in new incoming messages. It copies only the recognized code into the
encrypted clipboard history and never imports older messages. The code is kept
as a secret: masked in History and Quick Paste, left out of search, and marked
sensitive on the system clipboard.

Install it from **Settings → Modules** and enable the module. Codes then arrive
in one of two ways:

- **One tap per code (default).** Tap **SMS code** in Quick Settings, or **Wait
  for a code** in **Set up SMS access**, before the code arrives. For five
  minutes Android watches for a message with a code and asks once whether
  CopyPaste may read it. This uses SMS User Consent in Google Play services and
  needs no SMS permission.
- **Automatic (optional).** **CopyPaste SMS**, a separate Android app published
  with each release and signed with the same key, reads new messages in the
  background. SMS permissions belong only to it; CopyPaste itself requests none.
  It targets API 36, because Android 17 withholds standard OTP messages for three
  hours from apps that target API 37. Messages in the WebOTP or SMS Retriever
  format reach it only after three hours on Android 17; use the tap for those.

Neither way sends or deletes messages or makes an app the default SMS app.
Disable the module, or uninstall CopyPaste SMS, to stop SMS access.
