public struct StreamingMultipartWriterAsyncSequence<
    OutboundBody: MultipartPartBodyElement,
    BackingSequence: AsyncSequence & Sendable,
    BackingBody: MultipartPartBodyElement
>: AsyncSequence, Sendable
where
    BackingSequence.Element == MultipartSection<BackingBody>,
    BackingBody: MultipartPartBodyElement
{
    @usableFromInline
    let backingSequence: BackingSequence
    @usableFromInline
    let boundary: String

    @inlinable
    public init(
        backingSequence: BackingSequence,
        boundary: String,
        outboundBody: OutboundBody.Type = OutboundBody.self
    ) {
        self.backingSequence = backingSequence
        self.boundary = boundary
    }

    @inlinable
    public func makeAsyncIterator() -> AsyncIterator {
        AsyncIterator(
            backingIterator: backingSequence.makeAsyncIterator(),
            boundary: boundary
        )
    }

    public struct AsyncIterator: AsyncIteratorProtocol {
        @usableFromInline
        struct EmbeddedWriter: MultipartWriter {
            @usableFromInline
            let boundary: String
            @usableFromInline
            var buffer: OutboundBody

            @inlinable
            init(boundary: String) {
                self.boundary = boundary
                self.buffer = .init()
            }

            @inlinable
            mutating func write(bytes: some Swift.Collection<UInt8> & Sendable) {
                buffer.append(contentsOf: bytes)
            }
        }

        @usableFromInline
        var needsCRLFBeforeBoundary: Bool
        @usableFromInline
        var needsEndOfHeaders: Bool
        @usableFromInline
        var backingIterator: BackingSequence.AsyncIterator
        @usableFromInline
        var writer: EmbeddedWriter

        @inlinable
        init(
            backingIterator: BackingSequence.AsyncIterator,
            boundary: String
        ) {
            self.backingIterator = backingIterator
            self.writer = .init(boundary: boundary)
            self.needsCRLFBeforeBoundary = false
            self.needsEndOfHeaders = false
        }

        @inlinable
        mutating func serialize(_ section: MultipartSection<BackingBody>) -> OutboundBody {
            writer.buffer.removeAll(keepingCapacity: true)

            switch section {
            case .boundary(let end):
                if needsEndOfHeaders {
                    writer.buffer.append(contentsOf: Array.crlf)
                }
                if needsCRLFBeforeBoundary {
                    writer.buffer.append(contentsOf: Array.crlf)
                }
                writer.buffer.appendBoundary(writer.boundary, end: end)
                needsCRLFBeforeBoundary = true
                needsEndOfHeaders = !end

            case .headerFields(let fields):
                writer.buffer.appendHeaders(fields)
                needsEndOfHeaders = false

            case .bodyChunk(let chunk):
                if needsEndOfHeaders {
                    needsEndOfHeaders = false
                    writer.buffer.append(contentsOf: Array.crlf)
                }
                writer.buffer.append(contentsOf: chunk)
            }

            return writer.buffer
        }

        @inlinable
        public mutating func next() async throws -> OutboundBody? {
            let section: MultipartSection<BackingBody>?

            nonisolated(unsafe) var iterator = backingIterator
            defer { backingIterator = unsafe iterator }

            #if canImport(Darwin)
                if #available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) {
                    section = try await unsafe iterator.next(isolation: #isolation)
                } else {
                    section = try await unsafe iterator.next()
                }
            #else
                section = try await unsafe iterator.next(isolation: #isolation)
            #endif

            guard let section else { return nil }

            if case .bodyChunk(let chunk) = section, !needsEndOfHeaders, let chunk = chunk as? OutboundBody {
                return chunk
            }

            return serialize(section)
        }
    }
}
