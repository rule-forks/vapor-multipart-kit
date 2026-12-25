import HTTPTypes
import MultipartKit

enum Writing {
    static func parts(_ message: Message) throws -> [MultipartPart<[UInt8]>] {
        message.parts.map { part in
            var fields = HTTPFields()
            for header in part.headers.prefix(8) {
                guard let name = HTTPField.Name(header.name) else { continue }
                fields.append(HTTPField(name: name, value: header.value))
            }
            return MultipartPart(headerFields: fields, body: part.body)
        }
    }

    static func memory(_ message: Message) async throws -> String {
        var writer = MemoryMultipartWriter<[UInt8]>(boundary: message.boundary)
        for part in try parts(message) { await writer.writePart(part) }
        await writer.finish()
        return Reading.show(writer.getResult())
    }

    static func streamed(_ message: Message) async throws -> String {
        var sections: [MultipartSection<ArraySlice<UInt8>>] = []
        for part in try parts(message) {
            sections.append(.boundary(end: false))
            sections.append(.headerFields(part.headerFields))
            sections.append(.bodyChunk(part.body[...]))
        }
        sections.append(.boundary(end: true))
        let list = sections
        let stream = AsyncStream<MultipartSection<ArraySlice<UInt8>>> { continuation in
            for section in list { continuation.yield(section) }
            continuation.finish()
        }
        var out: [UInt8] = []
        for try await chunk in StreamingMultipartWriterAsyncSequence(
            backingSequence: stream,
            boundary: message.boundary,
            outboundBody: [UInt8].self
        ) {
            out += chunk
        }
        return Reading.show(out)
    }

    static func values(_ message: Message) throws -> String {
        var form = Reading.Form()
        for (index, part) in message.parts.enumerated() {
            let text = String(decoding: part.body, as: UTF8.self)
            switch index % 5 {
            case 0: form.a = text
            case 1: form.b = part.body.count
            case 2: form.user = .init(name: text, tags: [text, "x"])
            case 3: form.tags = (form.tags ?? []) + [text]
            default: form.file = part.body
            }
        }
        let text = try FormDataEncoder().encode(form, boundary: message.boundary)
        let read = try FormDataDecoder().decode(Reading.Form.self, from: text, boundary: message.boundary)
        return "\(text.debugDescription) then \(read)"
    }
}
