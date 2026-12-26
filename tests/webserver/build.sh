#!/bin/bash
# build.sh <folder>: builds <folder>/webserver, the real web server of the app on Linux (mock.swift, host.c play the device).
set -e; cd "$(dirname "$0")/../.."; mkdir -p "$1/src"
python3 -I tests/webserver/prepare.py "$1/src" iOS/{TcpLink,PageServer,WebControl,WebConsoleApi,WebControlPanel,WebApiCompat,HttpWire,HttpRequest,WebDav,NetCore,LanSocket,LogStream,WebPathPolicy,PathBytes,AnchoredFS,FileOps,TextDocument,DocumentTools,Localization,ScriptSource,ScriptLog,ScriptPackage,UpdatePackage,RunGate,DraftStore,LiveScreen,StartupPlan}.swift iOS/Web{Console,Control,MatrixDict,Central,Upgrade}Page.swift iOS/WebTheme.swift iOS/WebLang.swift iOS/WebMouse.swift iOS/WebKeyboard.swift iOS/WebActivation.swift iOS/LicensePolicy.swift
cp tests/webserver/{mock,main}.swift iOS/WebScripts.swift "$1/src/"
cc -std=c11 -O1 -Wall -Wextra -c tests/webserver/host.c -o "$1/host.o"
swiftc ${SWIFTFLAGS:--Onone} -swift-version 5 -suppress-warnings -module-name webserver -import-objc-header tests/webserver/host.h "$1"/src/*.swift "$1/host.o" -o "$1/webserver"
