import Foundation
import Testing

@testable import TablyData

struct ZipArchiveTests {
    private func fixture(_ name: String) throws -> URL {
        try #require(
            Bundle.module.url(forResource: name, withExtension: "zip", subdirectory: "Fixtures"))
    }

    private func folder() -> URL {
        FileManager.default.temporaryDirectory.appending(
            path: UUID().uuidString, directoryHint: .isDirectory)
    }

    @Test func extractsStoredAndCompressedFilesInFolders() throws {
        let target = folder()
        let archive = try ZipArchive(url: fixture("voice-phonemizer"))
        try archive.extract(to: target)
        let data = target.appending(path: "espeak-ng-data")
        let table = try Data(contentsOf: data.appending(path: "phontab"))
        #expect(table == Data(String(repeating: "phoneme table ", count: 200).utf8))
        let voice = try String(contentsOf: data.appending(path: "voices/pt"), encoding: .utf8)
        #expect(voice == "name portuguese\n")
        #expect(try Data(contentsOf: data.appending(path: "empty")).isEmpty)
        #expect(archive.entries.filter(\.isFolder).count == 1)
    }

    @Test func refusesPathsThatLeaveTheFolder() throws {
        let archive = try ZipArchive(url: fixture("voice-unsafe"))
        #expect(throws: ZipArchive.Failure.unsafePath("../evil.txt")) {
            try archive.extract(to: folder())
        }
    }

    @Test func refusesDataThatIsNotAnArchive() {
        #expect(throws: ZipArchive.Failure.notAnArchive) {
            try ZipArchive(data: Data("not a zip at all, just some text".utf8))
        }
    }
}
