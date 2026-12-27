import HTTPTypes

extension MultipartParser {
    @_specialize(where Body == ArraySlice<UInt8>)
    public func parse<Body: MultipartPartBodyElement>(_ data: Body) throws(MultipartParserError) -> [MultipartPart<Body>] {
        try self.parts(in: Self.bytes(of: data))
    }

    static func bytes(of data: some MultipartPartBodyElement) -> ArraySlice<UInt8> {
        switch data {
        case let slice as ArraySlice<UInt8>: slice
        case let array as [UInt8]: array[...]
        default: ArraySlice(data)
        }
    }

    public func parse<Body: MultipartPartBodyElement>(
        _ data: Span<UInt8>,
        as: Body.Type = Body.self
    ) throws(MultipartParserError) -> [MultipartPart<Body>] {
        try self.parts(in: data.withUnsafeBufferPointer { unsafe ArraySlice($0) })
    }

    func parts<Body: MultipartPartBodyElement>(
        in bytes: some Swift.Collection<UInt8>,
        as: Body.Type = Body.self
    ) throws(MultipartParserError) -> [MultipartPart<Body>] {
        var output: [MultipartPart<Body>] = []
        var parser = self

        var currentHeaders = HTTPFields()
        var currentBody = ArraySlice<UInt8>()
        var isInPart = false

        parser.append(buffer: bytes)
        parser.finish()

        while true {
            switch parser.read() {
            case .success(let section?):
                switch section {
                case .headerFields(let newFields):
                    currentHeaders.append(contentsOf: newFields)

                case .bodyChunk(let chunk):
                    if currentBody.isEmpty {
                        currentBody = chunk
                    } else {
                        currentBody.append(contentsOf: chunk)
                    }

                case .boundary(let end):
                    if isInPart {
                        let body = currentBody as? Body ?? Body(currentBody)
                        output.append(MultipartPart(headerFields: currentHeaders, body: body))
                        currentHeaders = HTTPFields()
                        currentBody = ArraySlice()
                    }
                    isInPart = !end
                }

            case .success(nil):
                continue

            case .needMoreData:
                throw .unexpectedEndOfFile

            case .error(let error):
                throw error

            case .finished:
                return output
            }
        }
    }
}
