# Publishing Zare on Google Play

Everything Google Play asks for is in this repository. Steps 1 and 2 are needed once.

## 1. Make your upload key and the bundle

Google needs each release signed with your own key. In PowerShell, in the project folder, run:

```powershell
powershell -ExecutionPolicy Bypass -File tool\release.ps1
```

The first time, it asks you to choose a password. It then creates your key, saves its settings in `android/key.properties`, builds the bundle, checks that your key signed it and shows the file in File Explorer.

**Back up `zare-upload.jks` from your user folder, and its password.** You need them for every update. Git ignores `key.properties`, which holds the password: never commit or share it.

If you already have a key, write `android/key.properties` yourself before running the script:

```properties
storeFile=C:/Users/YOU/zare-upload.jks
storePassword=your password
keyAlias=upload
keyPassword=your password
```

## 2. The website and privacy policy

These are online already. Use them in Play Console:

- **Website:** https://zareapp.pages.dev
- **Privacy policy:** https://zareapp.pages.dev/privacy

The terms of service are at https://zareapp.pages.dev/terms. Play does not ask for them. To change any page, edit the `website` folder and follow `website/README.md`.

## 3. Later releases

Raise both parts of `version` in `pubspec.yaml`, for example `2.0.2+4`, change the number in `lib/screens/settings_screen.dart` to match, and run the same script again. The file to upload is `build/app/outputs/bundle/release/app-release.aab`.

## 4. Fill in the store listing

In your Software Guy account, create the app in Play Console: name **Zare: Ethiopian Calendar**, type **App**, **Free**, category **Productivity**. The package name `com.softwareguy.zare` can never change after the first upload.

| Play Console field | File in `brand/play_store/english` |
| --- | --- |
| App name | `title.txt` |
| Short description | `short_description.txt` |
| Full description | `full_description.txt` |
| App icon | `icon.png` |
| Feature graphic | `feature_graphic.png` |
| Phone screenshots | `phone_screenshots` |
| Foldable screenshots | `foldable_screenshots` |
| Release notes | `release_notes.txt` |

Add Amharic as a translation and use the same files from the `amharic` folder.

Upload the phone screenshots in number order. They are one long picture cut into eight, and phones continue from one screenshot into the next. To show the Amharic screens to everyone, use the ones from `amharic` in the English listing too.

## 5. Answer the App content questions

These answers match how the app works today. Check them again if you add ads, analytics, accounts or internet access.

| Question | Answer |
| --- | --- |
| Privacy policy | The link from step 2 |
| Ads | No |
| App access | Everything is available without signing in |
| Data safety: does the app collect or share user data? | No |
| Advertising ID | No |
| Government, financial or health app | No |
| News app | No |
| Target audience | 13 and over. Including younger children brings extra rules from Google |
| Content rating | Answer No to violence, sexual content, gambling and the rest. The app has no chat or user content |

**Exact alarms.** The app uses `USE_EXACT_ALARM`, which Google allows for calendar apps that show event reminders. If Play Console asks why, you can write:

> Zare is a calendar app. Users add events and choose when to be reminded. Exact alarms show those reminders at the chosen time, and change the date on home screen widgets at midnight.

If it asks for a video, record adding an event with a reminder and the notification arriving.

## 6. Test, then release

If yours is a personal developer account created after 13 November 2023, Google requires a closed test before release: at least 12 testers, opted in for 14 days in a row. People who already use the old app are good candidates.

1. Create a closed test, upload the bundle and add your testers.
2. After 14 days, apply for production access.
3. Once it is granted, release to production.

Older personal accounts can go straight to production.

## People who use the old app

Zare has a new package name, so Android treats it as a separate app. It will not update Ethio Cal. Ask people to install Zare, add its widgets to their home screen, and then remove the old app.

## Google's own pages

- [Store graphics](https://support.google.com/googleplay/android-developer/answer/9866151)
- [Closed testing for new personal accounts](https://support.google.com/googleplay/android-developer/answer/14151465)
- [Sensitive permissions, including exact alarms](https://support.google.com/googleplay/android-developer/answer/16558241)
- [Target API level](https://developer.android.com/google/play/requirements/target-sdk)
