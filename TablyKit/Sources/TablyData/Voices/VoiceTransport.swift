import Foundation
import Synchronization
import TablyDomain

protocol VoiceTransport: Sendable {
    func data(from url: URL) async throws -> Data
    func download(_ url: URL, to file: URL, progress: @escaping @Sendable (Int) -> Void)
        async throws
}

struct URLSessionVoiceTransport: VoiceTransport {
    func data(from url: URL) async throws -> Data {
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw TablyError.onFetch
            }
            return data
        } catch let error as URLError {
            throw Self.translate(error)
        }
    }

    func download(_ url: URL, to file: URL, progress: @escaping @Sendable (Int) -> Void)
        async throws
    {
        let existing =
            (try? FileManager.default.attributesOfItem(atPath: file.path(percentEncoded: false))[
                .size] as? Int) ?? 0
        var request = URLRequest(url: url)
        if existing > 0 { request.setValue("bytes=\(existing)-", forHTTPHeaderField: "Range") }
        let receiver = FileReceiver(file: file, existing: existing, progress: progress)
        let session = URLSession(configuration: .default, delegate: receiver, delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let task = session.dataTask(with: request)
        do {
            try await withTaskCancellationHandler {
                try await withCheckedThrowingContinuation { continuation in
                    receiver.start(continuation)
                    task.resume()
                }
            } onCancel: {
                task.cancel()
            }
        } catch let error as URLError {
            throw Self.translate(error)
        }
    }

    static func translate(_ error: URLError) -> any Error {
        switch error.code {
        case .cancelled: CancellationError()
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed: TablyError.offline
        default: TablyError.onFetch
        }
    }
}

private final class FileReceiver: NSObject, URLSessionDataDelegate, Sendable {
    private struct State {
        var handle: FileHandle?
        var written: Int
        var continuation: CheckedContinuation<Void, any Error>?
        var failure: (any Error)?
    }

    private let file: URL
    private let progress: @Sendable (Int) -> Void
    private let state: Mutex<State>

    init(file: URL, existing: Int, progress: @escaping @Sendable (Int) -> Void) {
        self.file = file
        self.progress = progress
        state = Mutex(State(written: existing))
    }

    func start(_ continuation: CheckedContinuation<Void, any Error>) {
        state.withLock { $0.continuation = continuation }
    }

    func urlSession(
        _ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
        completionHandler: @escaping @Sendable (URLSession.ResponseDisposition) -> Void
    ) {
        let status = (response as? HTTPURLResponse)?.statusCode ?? 200
        let opened = state.withLock { state -> Bool in
            do {
                let manager = FileManager.default
                if status == 206, manager.fileExists(atPath: file.path(percentEncoded: false)) {
                    let handle = try FileHandle(forWritingTo: file)
                    try handle.seekToEnd()
                    state.handle = handle
                } else if (200..<300).contains(status) {
                    try manager.createDirectory(
                        at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
                    manager.createFile(atPath: file.path(percentEncoded: false), contents: nil)
                    state.handle = try FileHandle(forWritingTo: file)
                    state.written = 0
                } else {
                    if status == 416 { try? manager.removeItem(at: file) }
                    state.failure = TablyError.onFetch
                    return false
                }
                return true
            } catch {
                state.failure = error
                return false
            }
        }
        completionHandler(opened ? .allow : .cancel)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        let written = state.withLock { state -> Int? in
            do {
                try state.handle?.write(contentsOf: data)
                state.written += data.count
                return state.written
            } catch {
                state.failure = error
                dataTask.cancel()
                return nil
            }
        }
        if let written { progress(written) }
    }

    func urlSession(
        _ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?
    ) {
        let (continuation, failure) = state.withLock { state in
            try? state.handle?.close()
            state.handle = nil
            let continuation = state.continuation
            state.continuation = nil
            return (continuation, state.failure ?? error)
        }
        if let failure {
            continuation?.resume(throwing: failure)
        } else {
            continuation?.resume()
        }
    }
}
