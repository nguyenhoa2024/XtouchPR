# What is missing against the original (25 Dec 2026, iPhone 6s, iOS 15.8.8)

How it was looked for, on the phone, both applications side by side:

1. Every name the original's engine has (3162 with the constants) was asked for in ours, including names that are only loaded when used.
2. 286 plausible module names were given to `require` in both; the content of each module was compared.
3. The registry of the original names 46 kinds of objects; objects of each kind were made in ours and asked for the original's methods.
4. The 62 documented HTTP commands were looked up in our routes; settings of both were read.
5. The interface list of the original (docs/UI-FEATURE-MATRIX.md) was gone through again.

## Result

| Part | Original | Missing in 0.38 | 0.39 |
|---|---|---|---|
| Modules for `require` | 147 | none | |
| Inside the modules | | `unix`: 76 functions without content, 220 constants; `openssl`: 117 functions | done: lunix and lua-openssl themselves |
| Objects | 46 kinds | `sys.task`: getpid, set_args, set_exe_path | done |
| HTTP commands | 62 | the recorder options were refused; `script_on_daemon` had no effect; `no_idle` worked only with the application open | done |
| Interface | | recorder, root folder, rights and owner of files, opening .ipa/.tipa/.deb/.mobileconfig, check for updates | done |

## Not offered, on purpose

- Scripts encrypted in the original's own format (.xxt, `/encript`).
- Commands that reach into other applications: `app.inject`, `app.eval` (removed in the original too), `app.mem_*`, `app.set_tcc`, `alerthelper`.
- Alerts of iOS 12 and older (`no_nosim_alert`, `no_low_power_alert`, `no_need_pushid_alert`, `no_nosim_statusbar`, `use_classic_control_alert`): they need a tweak inside SpringBoard.
- `app.reinstall`, the script market, purchase and trial of the original.

## Needs something from the owner

- Address of a home page, terms, feedback mail, community group.
- `com.apple.idle-timer-services` in Entitlements.plist would allow a cleaner way to keep the display on; without it the auto-lock time is started again every 20 seconds.

## Not looked at

iPad, large text, respring and restart, `device.turn_off_vpn`, installing with `app.install`. A phone without jailbreak was tried on 25 Dec 2026 (iPhone 6s, iOS 15.8.5): docs/NHAT-KY-FIX.md, NJ-01.
