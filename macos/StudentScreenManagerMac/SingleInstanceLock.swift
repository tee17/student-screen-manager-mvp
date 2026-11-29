import Foundation

final class SingleInstanceLock {
    private let lockURL: URL
    private var lockHandle: FileHandle?
    let isOwner: Bool

    init(name: String) {
        lockURL = AppInfo.runtimeDirectory.appendingPathComponent("\(name).lock")
        if !FileManager.default.fileExists(atPath: lockURL.path) {
            FileManager.default.createFile(atPath: lockURL.path, contents: Data())
        }

        if let handle = try? FileHandle(forWritingTo: lockURL) {
            do {
                try handle.lock()
                lockHandle = handle
                isOwner = true
            } catch {
                try? handle.close()
                isOwner = false
            }
        } else {
            isOwner = false
        }
    }

    deinit {
        try? lockHandle?.unlock()
        try? lockHandle?.close()
    }
}

private extension FileHandle {
    func lock() throws {
        let result = flock(fileDescriptor, LOCK_EX | LOCK_NB)
        if result != 0 {
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
        }
    }

    func unlock() throws {
        _ = flock(fileDescriptor, LOCK_UN)
    }
}
