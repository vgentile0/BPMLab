# Installing BPM Lab on iPhone

Step-by-step guide to install the app on your own iPhone with Xcode, without the App Store.

## Requirements

| | Requirement |
|---|---|
| Computer | A Mac with the latest Xcode it supports (16 or later) |
| Phone | An iPhone running iOS 17 or later, plus a cable to connect it to the Mac |
| Account | Any Apple Account (free). The paid developer membership is not needed |

---

## 1. Install Xcode

1. Download **Xcode** from the Mac App Store (it's free, but several GB in size).
2. On first launch Xcode asks which components to install:
   - **macOS**: already included
   - **iOS**: ✅ **select it** (required to install the app on the iPhone)
   - watchOS, tvOS, visionOS: leave them unchecked
3. Click **Install** and wait for the download to finish.

## 2. Download the project

From the repository page: **Code › Download ZIP**, then unzip the archive.
Or from Terminal:

```bash
git clone https://github.com/vgentile0/BPMLab.git
```

## 3. Open the project

Double-click **`BPMLab.xcodeproj`**.

> Don't open the whole folder or `Package.swift`: that one is only used for tests.

## 4. Add your Apple Account to Xcode

**Xcode › Settings… › Accounts**, click **+**, choose **Apple Account** and sign in.

## 5. Set up signing

1. In the left sidebar, click the **BPMLab** project (blue icon at the top).
2. Under **TARGETS** select **BPMLab**, then open the **Signing & Capabilities** tab.
3. Keep **Automatically manage signing** checked.
4. For **Team** choose **"Your Name" (Personal Team)**.
5. If you get an error about the **Bundle Identifier**, replace `it.vincenzo.bpmlab` with an identifier of your own, e.g. `com.yourname.bpmlab`.

## 6. Connect and prepare the iPhone

1. Connect the iPhone to the Mac with the cable and unlock it.
2. When the iPhone asks, tap **Trust** this computer and enter your passcode.
3. On the iPhone, turn on **Developer Mode**: **Settings › Privacy & Security › Developer Mode**.
   The phone restarts; after unlocking, confirm with **Turn On**.

> The *Developer Mode* option only appears after the iPhone has been connected to a Mac running Xcode.

## 7. Build and install

1. At the top centre of the Xcode window, choose **your iPhone** as the run destination.
2. Click **▶** (or press **⌘R**).

The first time, Xcode takes a few minutes to prepare the phone.

## 8. Trust the developer on the iPhone

If you see **"Untrusted Developer"** when opening the app:

**Settings › General › VPN & Device Management** › tap your Apple Account › **Trust**.

## 9. First launch

Open **BPM Lab**, go to the **Listen** tab, tap the microphone and allow access.
Audio is analysed on the fly and is never recorded or stored.

---

## Renewing after 7 days

With a free account the installed app **stops opening after 7 days**. Nothing is lost: reconnect the iPhone, open the project and click **▶** again.

### Installing over Wi-Fi

After the first cable connection:

1. In Xcode open **Window › Devices and Simulators**.
2. Select the iPhone and check **Connect via network**.

From then on, when the Mac and iPhone are on the same network, you can reinstall the app without a cable.

---

## Troubleshooting

| Problem | Solution |
|---|---|
| **Bundle Identifier** error ("failed to register", "not available") | Change it to a unique one (step 5) |
| **"iOS … is not installed"** | **Xcode › Settings… › Components** and install the iOS platform |
| The iPhone **doesn't appear** as a destination | Unlock it, accept "Trust This Computer", try another cable, check Developer Mode |
| The iPhone runs a **newer iOS** than Xcode supports | Update Xcode from the Mac App Store |
| **"Untrusted Developer"** | Step 8 |
| **App limit reached** | A free account allows at most 3 development apps per device: delete one |
| The app **no longer opens** | 7 days have passed: reinstall it with ▶ |
| The microphone **doesn't work** | **Settings › BPM Lab › Microphone**: turn it on |
| **Build errors** | Open the issue list with **⌘5** and copy the error text |

---

## No expiry

With the **Apple Developer Program** (99 USD per year, shown in local currency when enrolling) an app installed from Xcode lasts about a year, can be shared with friends via TestFlight and can be published on the App Store. The installation steps stay the same: in step 5 pick the new Team instead of *Personal Team*.
