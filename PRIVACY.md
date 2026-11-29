# Privacy

Yukti is designed for young children, so privacy is a product requirement.

## What the app does today
- Works fully offline. It makes no network connections of its own. A grown-up can press and hold the "i" button on a game to see its sources and ask the system to open a source page (for example the NHS website) in the web browser. That is the browser, outside Yukti, and only addresses listed in `data/content/sources.json` can be opened.
- Has no accounts, advertising, analytics, chat, voice recording or location access. Yukti reads her words aloud with the device's own text-to-speech voice (or recordings stored in the app); the app does not record or listen to anything.
- Does not ask for a child's name or any personal information.
- Stores one small file on the device (`progress.json`) recording which activities were finished, how many stars were earned, and the grown-ups' settings (Reduce motion, Read aloud, and the chosen voice and pitch). It is never sent anywhere.

## Rules for future changes
Any of the following needs a written privacy and safeguarding assessment **before** it is built, and an update to this file and the in-app "For grown-ups" page:
accounts, analytics, cloud sync, voice input, generative AI, ads, location, or any network access.

## Release checklist
- Inspect the exported Android app's permissions and confirm that no unnecessary permission (including Internet) is requested. Opening a source page uses the phone's browser and needs no Internet permission in Yukti.
- Test the grown-ups gate (press and hold) with a child; children must not be able to open it unaided.
- Check the device text-to-speech on the target phones: some engines may download voices or use the network. Confirm nothing is sent that you did not intend, or switch to the bundled recordings.
- Confirm the in-app grown-ups text still matches this file.
- Obtain legal advice on children's privacy rules for the launch regions (for example the UK ICO Children's Code, COPPA, India's DPDP Act).
