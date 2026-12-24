import Foundation

// InstalledCopy: a program file that was put in place of the one the process started from.
let folder = FileManager.default.temporaryDirectory.appendingPathComponent("cb_copy_\(getpid())"), file = folder.appendingPathComponent("app").path
try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
func check(_ ok: Bool, _ what: String) { if !ok { print("FAIL " + what); exit(1) } }
func write(_ s: String) { try! s.write(toFile: file, atomically: true, encoding: .utf8) }
write("one"); let copy = InstalledCopy(path: file)
check(!copy.replaced, "untouched")
write("one"); check(copy.replaced, "another file with the same content")
check(!InstalledCopy(path: file).replaced, "a new start")
unlink(file); check(copy.replaced, "gone")
write("two"); check(InstalledCopy(path: folder.path + "/none").replaced == false, "never there"); check(!InstalledCopy(path: "").replaced, "no path")
unlink(file); rmdir(folder.path)
print("INSTALLED COPY OK")
