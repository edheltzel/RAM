import Foundation
import AppKit
import Darwin

enum ProcessSampler {
    static func list() -> [Proc] {
        let pids = allPids()
        let appsByPID = runningApps()
        var result: [Proc] = []
        result.reserveCapacity(pids.count)
        var otherUsers: [Int32: UInt64]?
        for pid in pids {
            if pid <= 0 { continue }
            let bytes: UInt64
            if let own = residentBytes(pid: pid) {
                bytes = own
            } else {
                if otherUsers == nil { otherUsers = residentBytesFromPS() }
                guard let other = otherUsers?[pid] else { continue }
                bytes = other
            }
            if bytes == 0 { continue }
            let bsd = bsdInfo(pid: pid)
            let path = pidPath(pid: pid)
            let comm = bsd?.name ?? pidName(pid: pid)
            let app = appsByPID[pid]
            let display: String
            if let localized = app?.localizedName, !localized.isEmpty {
                display = localized
            } else if !path.isEmpty {
                display = URL(fileURLWithPath: path).lastPathComponent
            } else if !comm.isEmpty {
                display = comm
            } else {
                display = "pid \(pid)"
            }
            result.append(
                Proc(
                    pid: pid,
                    name: display,
                    path: path,
                    bytes: bytes,
                    bundleIdentifier: app?.bundleIdentifier,
                    startSec: bsd?.startSec ?? 0,
                    startUsec: bsd?.startUsec ?? 0
                )
            )
        }
        return result
    }

    private struct BSD {
        var name: String
        var startSec: UInt64
        var startUsec: UInt64
    }

    /// Current kernel start time for a live PID, if readable.
    static func startTime(pid: Int32) -> (sec: UInt64, usec: UInt64)? {
        guard let bsd = bsdInfo(pid: pid) else { return nil }
        return (bsd.startSec, bsd.startUsec)
    }

    private static func allPids() -> [Int32] {
        let bytesNeeded = proc_listpids(UInt32(PROC_ALL_PIDS), 0, nil, 0)
        guard bytesNeeded > 0 else { return [] }
        let count = Int(bytesNeeded) / MemoryLayout<pid_t>.stride
        var pids = [pid_t](repeating: 0, count: count + 32)
        let filled = proc_listpids(
            UInt32(PROC_ALL_PIDS),
            0,
            &pids,
            Int32(pids.count * MemoryLayout<pid_t>.stride)
        )
        guard filled > 0 else { return [] }
        let n = Int(filled) / MemoryLayout<pid_t>.stride
        return Array(pids.prefix(n))
    }

    private static func residentBytes(pid: Int32) -> UInt64? {
        var info = proc_taskinfo()
        let size = MemoryLayout<proc_taskinfo>.size
        let got = withUnsafeMutablePointer(to: &info) { ptr in
            proc_pidinfo(pid, PROC_PIDTASKINFO, 0, ptr, Int32(size))
        }
        guard got == Int32(size) else { return nil }
        return UInt64(info.pti_resident_size)
    }

    /// proc_pidinfo refuses processes owned by other users; setuid /bin/ps can read them.
    private static func residentBytesFromPS() -> [Int32: UInt64] {
        let ps = Process()
        ps.executableURL = URL(fileURLWithPath: "/bin/ps")
        ps.arguments = ["-axo", "pid=,rss="]
        let pipe = Pipe()
        ps.standardOutput = pipe
        ps.standardError = FileHandle.nullDevice
        do {
            try ps.run()
        } catch {
            return [:]
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        ps.waitUntilExit()
        var map: [Int32: UInt64] = [:]
        for line in String(decoding: data, as: UTF8.self).split(separator: "\n") {
            let fields = line.split(separator: " ")
            guard fields.count == 2, let pid = Int32(fields[0]), let kib = UInt64(fields[1]) else { continue }
            map[pid] = kib * 1024
        }
        return map
    }

    private static func bsdInfo(pid: Int32) -> BSD? {
        var info = proc_bsdinfo()
        let size = MemoryLayout<proc_bsdinfo>.size
        let got = withUnsafeMutablePointer(to: &info) { ptr in
            proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, ptr, Int32(size))
        }
        guard got == Int32(size) else { return nil }
        let name = withUnsafeBytes(of: info.pbi_name) { raw in
            String(cString: raw.bindMemory(to: CChar.self).baseAddress!)
        }
        return BSD(name: name, startSec: info.pbi_start_tvsec, startUsec: info.pbi_start_tvusec)
    }

    private static func pidPath(pid: Int32) -> String {
        var buffer = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
        let n = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        guard n > 0 else { return "" }
        return String(decoding: buffer.prefix(Int(n)).map(UInt8.init(bitPattern:)), as: UTF8.self)
    }

    private static func pidName(pid: Int32) -> String {
        var buffer = [CChar](repeating: 0, count: 64)
        let n = proc_name(pid, &buffer, UInt32(buffer.count))
        guard n > 0 else { return "" }
        return String(decoding: buffer.prefix(Int(n)).map(UInt8.init(bitPattern:)), as: UTF8.self)
    }

    private static func runningApps() -> [Int32: NSRunningApplication] {
        var map: [Int32: NSRunningApplication] = [:]
        for app in NSWorkspace.shared.runningApplications {
            map[app.processIdentifier] = app
        }
        return map
    }
}
