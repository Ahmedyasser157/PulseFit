# PulseFit

Native iPhone app written in Swift 6 with SwiftUI, SwiftData, and Swift Charts. The app targets iOS 17 or later and stores its food, workout, and body check-in data on-device.

## Repository layout

```text
PulseFit/
├── .github/workflows/ios-unsigned-ipa.yml
├── Assets.xcassets/
├── PulseFit.xcodeproj/
├── *.swift
├── Info.plist
└── README.md
```

The workflow needs no Apple signing certificate, provisioning profile, secrets, CocoaPods, or Swift Package dependencies. It runs on GitHub's `macos-15` hosted runner, compiles the iPhoneOS Release app with code signing disabled, wraps the `.app` in the standard `Payload/PulseFit.app` IPA layout, validates the archive, and uploads `PulseFit-unsigned-ipa` as a 14-day Actions artifact. A failed build uploads the Xcode log instead.

## Put this project on GitHub from Windows

Install Git for Windows if `git --version` is not recognized. Create a new GitHub repository named `PulseFit`; leave it empty (do not initialize it with a README or license). For free standard GitHub-hosted macOS Actions, choose **Public**; GitHub currently lists standard hosted runners as free and unlimited for public repositories ([runner documentation](https://docs.github.com/en/actions/reference/runners/github-hosted-runners)). Private repositories use the plan's included minutes and any applicable billing. This GitHub runner policy is separate from Apple Developer membership. Then open PowerShell and run:

```powershell
Set-Location "C:\Users\ahmed yasser\Documents\Codex\2026-12-05\start-from-scratch-build-a-complete\outputs\PulseFit"
git init
git add .
git commit -m "Prepare PulseFit iOS app and unsigned IPA workflow"
git branch -M main
git remote add origin https://github.com/YOUR-GITHUB-NAME/PulseFit.git
git push -u origin main
```

Replace `YOUR-GITHUB-NAME` with your GitHub username. GitHub starts the workflow after the push. Follow **Actions → Build unsigned iOS IPA**. Wait for a green run. In that run, download the **PulseFit-unsigned-ipa** artifact. GitHub delivers it as a ZIP download; extract that download to get `PulseFit-unsigned.ipa`.

The project in this workspace has **not** been built by Xcode yet. Do not treat the IPA as verified or installable until a GitHub Actions run completes successfully and AltStore accepts the resulting IPA on your iPhone. The workflow's archive checks confirm packaging structure; they are not a substitute for testing on a device.

## Install with a free Apple ID using AltStore Classic

No paid Apple Developer membership is required. AltStore/Apple applies free-account limits: sideloaded apps need refreshing every 7 days and a free account can have at most 3 sideloaded apps active at once. Keep AltServer available on the Windows PC to refresh PulseFit.

1. On Windows, install the current **64-bit iTunes** and **iCloud** installers downloaded directly from Apple (not their Microsoft Store versions), following [AltStore's Windows setup](https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows).
2. Download and install AltServer for Windows from [AltStore's official site](https://altstore.io/). Run AltServer as administrator. Connect the iPhone by USB, unlock it, and tap **Trust** if prompted. In iTunes, enable Wi-Fi sync if you want to refresh over Wi-Fi.
3. From the AltServer tray menu choose **Install AltStore** and select your iPhone. Enter your free Apple ID when requested. AltServer uses it to request the free signing needed for AltStore. Trust the developer profile on iPhone if iOS asks. On iOS 16 and later, enable **Settings → Privacy & Security → Developer Mode** if prompted.
4. Download and extract the `PulseFit-unsigned-ipa` Actions artifact on Windows.
5. Leave AltServer running. Hold **Shift** while clicking its notification-area icon and choose **Sideload .ipa…** (the option may be hidden until Shift is held). Select `PulseFit-unsigned.ipa`, enter the same Apple ID in AltStore if asked, and wait for signing and installation to finish.
6. Open PulseFit on the iPhone. Reconnect the phone to AltServer or keep both on the same Wi-Fi network and use AltStore's **Refresh All** before the 7-day signing period ends. See [AltStore's app refresh and free-account limits](https://faq.altstore.io/altstore-classic/your-altstore).

AltStore re-signs the unsigned app locally for your free Apple ID. The IPA produced by GitHub Actions is not itself signed for distribution and cannot be installed by tapping it in Files. Keep the same free Apple ID and AltServer PC available for refreshes.

## What this workflow does not do

- It does not sign or publish an App Store build and does not use a paid Apple Developer account.
- It does not install the app automatically on your phone. AltStore performs device-specific signing and installation from Windows.
- GitHub Actions build success is not yet known for this project. The first workflow run is the compile gate; device installation is the final compatibility check.

## Notes

There are no third-party code dependencies. Food search calls Open Food Facts and USDA FoodData Central when online; manual food and workout logging remains local. The Insights tab uses on-device rules over saved records rather than a generative AI service.
