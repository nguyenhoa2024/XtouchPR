# The service (since 0.38)

Scripts, the web control, the network services, the schedule and the volume buttons do not live in the application but in a process of their own. Closing the application ends none of them.

| Process | Started as | Life |
|---|---|---|
| Application | by the user | the screen: shows what the service tells, passes on what the user wants |
| Keeper (`iOS/Service.c`) | `XtouchPR --service <folder>`, by the application | outlives it; starts the service again when it broke (1 s, later 10 s and 60 s), goes over to a new version by itself |
| Service (`iOS/ServiceProcess.swift`) | `XtouchPR --service-run <folder>`, by the keeper | ends with its keeper, and by itself when nobody needs it: no application, remote access off, no task, no script for the volume buttons |
| Windows of scripts (`iOS/ScriptUIHelper.swift`) | `XtouchPR --script-ui`, by the service | dialogs, pages, toasts, touch marks above every application |
| Root helper | by the service | commands that need root |

- Folder: Application Support/<bundle id>: `service.lock` (number and version of the keeper), `service.sock` (0600, this user and root only).
- Line between application and service: `iOS/HostLink.swift`, JSON behind its length. The messages are listed in `ServiceProcess.heard` and `ServiceClient.heard`.
- Settings: one set of preferences for both; what one side changes is told to the other.
- Licence: the service starts nothing without the date the application noted and what the Keychain says.
- No service (a phone that refuses to start processes): the application does everything itself as before 0.38, and the log says why.
- Start-up script: once for each keeper, so not after a crash of the service.
- A new version installed while the application is closed: the keeper waits until the new program file lies still (up to 40 s, `settled()` in iOS/Service.c) and goes over to it. A program that stays away ends the keeper.
- A script that ran when the service ended without a word is named in the log of the next service (`runningScript`, `tellInterrupted`).
- After a respring the service starts over by itself. After switching the phone off, XtouchPR has to be opened once.

What the system gives only to applications, and what is done instead (iPhone 6s, iOS 15.8.8):

| Asked for | In the service | Instead |
|---|---|---|
| name of the application in front (`SBSCopyFrontmostApplicationDisplayIdentifier`) | empty | layout of the display (`FBSDisplayLayoutMonitor`) |
| alert of the system (`CFUserNotification`) | cancelled at once | the application, started or woken behind the one in front, asks |
| state of "mute" | false without a session that plays | silence plays while the sound is off |
| `AVAudioSession.outputVolume` | stands still | `AVSystemController` |
| pages of `xui.show`, camera for codes | no screen | the application is opened |
| question "allow notifications" | nobody could answer it | `app.pop_banner` allows the notifications of the app by itself (provisional request, then BBSettingsGateway); iOS is never made to ask |

Measured on 25 Dec 2026: idle 0.02 % of a processor, 0.1 wake-ups a second, 10 MB; back after `kill -9` in 1.5 s; 2586 answers in 150 s with the screen locked, none missing; an update through TrollStore without
opening the application: a few seconds without an answer. Not tried: respring and restart of the phone.

Without jailbreak (iPhone 6s, iOS 15.8.5, TrollStore, 25 Dec 2026): the same. Service back 1.2 s after it was killed; 1980 answers in 120 s with the screen locked; an update through TrollStore without opening the application.

Tests: `tests/service.c` (keeper, with real processes), `tests/hostlink` (the line), all checks of `tests/device` with the application closed.
