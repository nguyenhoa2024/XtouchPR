// Runs one Lua file in the engine with the real Swift HTTP hosts (iOS/HttpHost.swift, iOS/CompatNet.swift).
import Foundation
setvbuf(stdout, nil, _IOLBF, 0)
var out = [CChar](repeating: 0, count: 8192)
let code = try! String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
if CommandLine.arguments.count > 2, let ms = UInt32(CommandLine.arguments[2]) { Thread.detachNewThread { usleep(ms * 1000); print("STOP asked"); net_stop(1) } }
let from = DispatchTime.now(), rc = moc_auto_run(code, &out, 8192)
print("rc=\(rc) ms=\((DispatchTime.now().uptimeNanoseconds - from.uptimeNanoseconds) / 1_000_000) \(String(cString: out))")
print("sessions made: \(HttpPool.standard.made), kept: \(HttpPool.standard.kept)")
if let most = ProcessInfo.processInfo.environment["NET_SESSIONS"].flatMap(Int.init), HttpPool.standard.made > most || HttpPool.standard.kept > 1 { print("FAIL too many sessions"); exit(1) }
exit(rc == 0 ? 0 : 1)
