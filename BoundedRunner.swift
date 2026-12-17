import Foundation
import Darwin

func runBounded(_ task: Process, timeout: TimeInterval) -> Data? {
    // A descendant can inherit stdout without keeping a pipe reader waiting for EOF.
    var path = Array(FileManager.default.temporaryDirectory.appendingPathComponent("usage.XXXXXX").path.utf8CString)
    let fd = mkstemp(&path)
    guard fd >= 0 else { return nil }
    defer { close(fd) }
    guard unlink(path) == 0 else { return nil }
    task.standardOutput = FileHandle(fileDescriptor: fd, closeOnDealloc: false)
    task.standardError = FileHandle.nullDevice
    task.standardInput = FileHandle.nullDevice

    let deadline = ContinuousClock.now + .seconds(timeout)
    do { try task.run() } catch { return nil }
    while task.isRunning {
        if ContinuousClock.now >= deadline {
            let pid = task.processIdentifier
            if pid > 0 && task.isRunning { kill(pid, SIGKILL) }
            return nil
        }
        Thread.sleep(forTimeInterval: 0.01)
    }
    guard task.terminationStatus == 0 else { return nil }

    // Read a fixed snapshot without moving the writer's shared file offset.
    var info = stat()
    guard fstat(fd, &info) == 0, info.st_size > 0, info.st_size <= 1_048_576 else { return nil }
    let size = Int(info.st_size)
    var data = Data(count: size)
    let count = data.withUnsafeMutableBytes { pread(fd, $0.baseAddress, size, 0) }
    return count == size ? data : nil
}
