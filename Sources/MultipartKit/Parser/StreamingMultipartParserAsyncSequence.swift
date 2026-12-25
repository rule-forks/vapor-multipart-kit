import HTTPTypes

public struct StreamingMultipartParserAsyncSequence<BackingSequence: AsyncSequence & Sendable>: AsyncSequence, Sendable
where BackingSequence.Element: MultipartPartBodyElement {
    let parser: MultipartParser
    let buffer: BackingSequence

    public init(boundary: String, buffer: BackingSequence) {
        self.parser = .init(boundary: boundary)
        self.buffer = buffer
    }

    public struct AsyncIterator: AsyncIteratorProtocol {
        public typealias Element = MultipartSection<BackingSequence.Element>

        var parser: MultipartParser
        var backingIterator: BackingSequence.AsyncIterator

        var pendingBodyChunk: BackingSequence.Element?

        var currentCollatedBody = BackingSequence.Element()
        var hasPendingCollatedBody = false

        public mutating func next() async throws(MultipartParserError) -> MultipartSection<BackingSequence.Element>? {
            if let pendingBodyChunk {
                defer { self.pendingBodyChunk = nil }
                return .bodyChunk(pendingBodyChunk)
            }

            var headerFields = HTTPFields()

            while true {
                switch parser.read() {
                case .success(let optionalPart):
                    switch optionalPart {
                    case .none: continue

                    case .some(let part):
                        switch part {
                        case .headerFields(let fields):
                            headerFields.append(contentsOf: fields)
                            continue

                        case .bodyChunk(let chunk):
                            if !headerFields.isEmpty {
                                pendingBodyChunk = chunk as? BackingSequence.Element ?? .init(chunk)
                                let returningFields = headerFields
                                headerFields = .init()
                                return .headerFields(returningFields)
                            }
                            return .bodyChunk(chunk as? BackingSequence.Element ?? .init(chunk))

                        case .boundary(let end):
                            return .boundary(end: end)
                        }
                    }

                case .needMoreData:
                    let next: BackingSequence.Element?
                    do {
                        #if canImport(Darwin)
                            if #available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) {
                                next = try await backingIterator.next(isolation: #isolation)
                            } else {
                                nonisolated(unsafe) var iterator = backingIterator
                                defer { backingIterator = iterator }
                                next = try await iterator.next()
                            }
                        #else
                            next = try await backingIterator.next(isolation: #isolation)
                        #endif
                    } catch {
                        throw MultipartParserError.backingSequenceError(reason: "\(error)")
                    }

                    if let next {
                        parser.append(buffer: next as? ArraySlice<UInt8> ?? .init(next))
                    } else {
                        parser.finish()
                    }

                case .error(let error):
                    throw error

                case .finished:
                    return nil
                }
            }
        }

        public mutating func nextCollatedPart() async throws(MultipartParserError) -> MultipartSection<BackingSequence.Element>? {
            var headerFields = HTTPFields()

            while let part = try await self.next() {
                switch part {
                case .headerFields(let fields):
                    headerFields.append(contentsOf: fields)

                case .bodyChunk(let chunk):
                    self.currentCollatedBody.append(contentsOf: chunk)
                    if !hasPendingCollatedBody {
                        hasPendingCollatedBody = true
                        return .headerFields(headerFields)
                    }

                case .boundary:
                    if hasPendingCollatedBody {
                        defer {
                            currentCollatedBody = .init()
                            hasPendingCollatedBody = false
                        }
                        return .bodyChunk(currentCollatedBody)
                    }
                }
            }
            return nil
        }
    }

    public func makeAsyncIterator() -> AsyncIterator {
        .init(parser: parser, backingIterator: buffer.makeAsyncIterator())
    }
}
