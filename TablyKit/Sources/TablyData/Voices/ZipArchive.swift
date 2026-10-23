import Compression
import Foundation

struct ZipArchive {
    struct Entry: Equatable {
        let path: String
        let method: UInt16
        let compressedSize: Int
        let size: Int
        let headerOffset: Int

        var isFolder: Bool { path.hasSuffix("/") }
    }

    enum Failure: Error, Equatable {
        case notAnArchive
        case unsupportedMethod(String)
        case unsafePath(String)
        case damaged(String)
    }

    let entries: [Entry]
    private let data: Data

    init(url: URL) throws {
        try self.init(data: Data(contentsOf: url, options: .mappedIfSafe))
    }

    init(data: Data) throws {
        self.data = data
        entries = try Self.entries(in: data)
    }

    func extract(to folder: URL) throws {
        let manager = FileManager.default
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)
        for entry in entries {
            let target = try Self.destination(of: entry.path, in: folder)
            if entry.isFolder {
                try manager.createDirectory(at: target, withIntermediateDirectories: true)
                continue
            }
            try manager.createDirectory(
                at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
            try contents(of: entry).write(to: target)
        }
    }

    func contents(of entry: Entry) throws -> Data {
        guard data.count >= entry.headerOffset + 30,
            Self.read(UInt32.self, in: data, at: entry.headerOffset) == 0x0403_4b50
        else { throw Failure.damaged(entry.path) }
        let nameLength = Int(Self.read(UInt16.self, in: data, at: entry.headerOffset + 26))
        let extraLength = Int(Self.read(UInt16.self, in: data, at: entry.headerOffset + 28))
        let start = entry.headerOffset + 30 + nameLength + extraLength
        guard start + entry.compressedSize <= data.count else { throw Failure.damaged(entry.path) }
        let packed = data.subdata(in: start..<(start + entry.compressedSize))
        switch entry.method {
        case 0:
            return packed
        case 8:
            return try Self.inflate(packed, size: entry.size, path: entry.path)
        default:
            throw Failure.unsupportedMethod(entry.path)
        }
    }

    private static func entries(in data: Data) throws -> [Entry] {
        guard let end = endRecord(in: data) else { throw Failure.notAnArchive }
        let count = Int(read(UInt16.self, in: data, at: end + 10))
        var offset = Int(read(UInt32.self, in: data, at: end + 16))
        var entries: [Entry] = []
        for _ in 0..<count {
            guard offset + 46 <= data.count, read(UInt32.self, in: data, at: offset) == 0x0201_4b50
            else { throw Failure.notAnArchive }
            let nameLength = Int(read(UInt16.self, in: data, at: offset + 28))
            let extraLength = Int(read(UInt16.self, in: data, at: offset + 30))
            let commentLength = Int(read(UInt16.self, in: data, at: offset + 32))
            guard offset + 46 + nameLength <= data.count else { throw Failure.notAnArchive }
            let name = data.subdata(in: (offset + 46)..<(offset + 46 + nameLength))
            entries.append(
                Entry(
                    path: String(decoding: name, as: UTF8.self),
                    method: read(UInt16.self, in: data, at: offset + 10),
                    compressedSize: Int(read(UInt32.self, in: data, at: offset + 20)),
                    size: Int(read(UInt32.self, in: data, at: offset + 24)),
                    headerOffset: Int(read(UInt32.self, in: data, at: offset + 42))))
            offset += 46 + nameLength + extraLength + commentLength
        }
        return entries
    }

    private static func endRecord(in data: Data) -> Int? {
        guard data.count >= 22 else { return nil }
        let lowest = max(0, data.count - 22 - Int(UInt16.max))
        var offset = data.count - 22
        while offset >= lowest {
            if read(UInt32.self, in: data, at: offset) == 0x0605_4b50 { return offset }
            offset -= 1
        }
        return nil
    }

    private static func destination(of path: String, in folder: URL) throws -> URL {
        let parts = path.split(separator: "/", omittingEmptySubsequences: true)
        guard !path.hasPrefix("/"), !parts.isEmpty, !parts.contains(where: { $0 == ".." })
        else { throw Failure.unsafePath(path) }
        return parts.reduce(folder) { url, part in url.appending(path: String(part)) }
    }

    private static func inflate(_ packed: Data, size: Int, path: String) throws -> Data {
        guard size > 0 else { return Data() }
        guard !packed.isEmpty else { throw Failure.damaged(path) }
        var output = Data(count: size)
        let written = output.withUnsafeMutableBytes { target in
            packed.withUnsafeBytes { source in
                guard let target = target.bindMemory(to: UInt8.self).baseAddress,
                    let source = source.bindMemory(to: UInt8.self).baseAddress
                else { return 0 }
                return compression_decode_buffer(
                    target, size, source, packed.count, nil, COMPRESSION_ZLIB)
            }
        }
        guard written == size else { throw Failure.damaged(path) }
        return output
    }

    private static func read<Value: FixedWidthInteger>(_: Value.Type, in data: Data, at offset: Int)
        -> Value
    {
        data.withUnsafeBytes { bytes in
            Value(littleEndian: bytes.loadUnaligned(fromByteOffset: offset, as: Value.self))
        }
    }
}
