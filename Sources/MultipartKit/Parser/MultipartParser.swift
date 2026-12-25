internal import Byte
import HTTPTypes
internal import IETF_RFC_2046

public struct MultipartParser: Sendable {
    private var reader: IETF.RFC.`2046`.Multipart.Reader
    private var queued: [MultipartSection<ArraySlice<UInt8>>] = []
    private var failure: MultipartParserError?
    private var hasBody = false
    private var isFirstPart = true
    private var isClosed = false
    private var isComplete = false

    public init(boundary: String) {
        self.reader = .init(
            boundary: .init(__unchecked: (), rawValue: boundary),
            limits: .init(header: UInt(Self.maximumHeaderSize), parts: .max),
            lineBreaks: .crlf
        )
    }

    static let maximumHeaderSize = 8192

    enum ReadResult {
        case finished
        case success(reading: MultipartSection<ArraySlice<UInt8>>? = nil)
        case error(MultipartParserError)
        case needMoreData
    }

    mutating func append(buffer: ArraySlice<UInt8>) {
        reader.append(buffer.lazy.map(Byte.init(bitPattern:)))
    }

    mutating func finish() {
        isComplete = true
        reader.finish()
    }

    mutating func read() -> ReadResult {
        while true {
            if let section = queued.popLast() { return .success(reading: section) }
            if let failure { return .error(failure) }
            if isClosed { return .finished }
            do throws(MultipartParserError) {
                guard let event = try nextEvent() else {
                    return isComplete ? .finished : .needMoreData
                }
                try take(event)
            } catch {
                failure = error
            }
        }
    }

    private mutating func nextEvent() throws(MultipartParserError) -> IETF.RFC.`2046`.Multipart.Event? {
        do throws(IETF.RFC.`2046`.Multipart.Reader.Error) {
            return try reader.next()
        } catch {
            throw MultipartParserError(error)
        }
    }

    private mutating func take(
        _ event: IETF.RFC.`2046`.Multipart.Event
    ) throws(MultipartParserError) {
        switch event {
        case .fields(let fields):
            var headerFields = HTTPFields()
            for field in fields {
                guard let name = HTTPField.Name(field.name) else {
                    throw .invalidHeader(reason: "Invalid header name")
                }
                headerFields.append(.init(name: name, value: String(decoding: field.value, as: UTF8.self)))
            }
            hasBody = false
            queued.append(.headerFields(headerFields))
            if isFirstPart {
                isFirstPart = false
                queued.append(.boundary(end: false))
            }

        case .content(let bytes):
            hasBody = true
            queued.append(.bodyChunk(ArraySlice(bytes.lazy.map(\.bitPattern))))

        case .partEnd:
            endPart()

        case .end:
            isClosed = true
            queued.append(.boundary(end: true))
        }
    }

    private mutating func endPart() {
        var sections: [MultipartSection<ArraySlice<UInt8>>] = []
        var hasBoundary = false
        if !hasBody {
            sections.append(.bodyChunk([]))
        }

        do throws(MultipartParserError) {
            let next = try nextEvent()
            if case .end = next {
                isClosed = true
                sections.append(.boundary(end: true))
            } else {
                sections.append(.boundary(end: false))
                hasBoundary = true
                if let next { try take(next) }
            }
        } catch {
            if error != .unexpectedEndOfFile, !hasBoundary {
                sections.append(.boundary(end: false))
            }
            failure = error
        }
        queued.append(contentsOf: sections.reversed())
    }
}
