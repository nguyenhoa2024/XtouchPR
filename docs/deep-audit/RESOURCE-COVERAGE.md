# Resources and UI · device-tested=0

[Static inventory at 49720f3](../RESOURCE-PARITY.md) records 110 web files, five models,
one traineddata and 12 bundle files. Its 23 local inputs include the icon catalog,
three localizations and two privacy manifests. Counts describe inputs only.
The reference tree is absent here. Compiled resources remain EV?.

|Area|Source observation|Remaining check or gap|
|---|---|---|
|Screens and settings|Moc.swift provides Explorer, Studio, journal search, theme and settings with license-state gating|Verify inactive, offline and empty journal states in three locales|
|Menus and editor|Studio.swift sample replacement, syntax check and 32 KiB preview limit, EditorPanel.swift line endings|Check dirty-buffer recovery, large text and Dynamic Type|
|Scheduler|SchedulerPanel.swift displays storageError and disables controls on unreadable data|Exercise corrupt storage and background expiration|
|Widget|MocWidget.swift distinguishes missing group from missing data internally|Verify fallback and refresh after group configuration|
|Web|WebControlPanel.swift gates start on admin configuration and locks controls during startup|WebControlPage.swift covers a subset. Full browser editor and WebRTC parity M|
|OCR|Vision uses OS models|Reference model loading M. No dedicated structured-result overlay identified in Studio|

UI observations are static. Test localized errors, keyboard overlap and VoiceOver on device.
