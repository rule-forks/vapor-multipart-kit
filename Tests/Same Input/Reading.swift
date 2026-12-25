import HTTPTypes
import MultipartKit

enum Reading {
    struct Form: Codable {
        struct User: Codable {
            var name: String?
            var tags: [String]?
        }

        var a: String?
        var b: Int?
        var n: Bool?
        var user: User?
        var tags: [String]?
        var file: [UInt8]?
    }

    static func show(_ fields: HTTPFields) -> String {
        fields.map { "\($0.name.rawName.debugDescription)=\($0.value.debugDescription)" }.joined(separator: ", ")
    }

    static func show(_ body: some Sequence<UInt8>) -> String {
        String(decoding: Array(body), as: UTF8.self).debugDescription
    }

    static func whole(_ message: Message) throws -> String {
        let parts = try MultipartParser(boundary: message.boundary).parse(message.bytes)
        return parts.map { "[\(show($0.headerFields))] \(show($0.body))" }.joined(separator: "\n")
    }

    static func form(_ message: Message) throws -> String {
        let form = try FormDataDecoder().decode(Form.self, from: message.bytes, boundary: message.boundary)
        return "\(form)"
    }

    static func dispositions(_ message: Message) throws -> String {
        var out: [String] = []
        for part in message.parts {
            for header in part.headers where header.name.lowercased() == "content-disposition" {
                do {
                    let read = try ContentDisposition(from: header.value)
                    let additional = read.additionalParameters.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }
                    out.append("\(read.dispositionType.rawValue) \(read.name ?? "nil") \(read.filename ?? "nil") \(additional)")
                } catch {
                    out.append("\(error)")
                }
            }
        }
        return out.joined(separator: "\n")
    }

    static func chunks(_ message: Message) -> AsyncStream<ArraySlice<UInt8>> {
        let chunks = message.chunks
        return AsyncStream { continuation in
            for chunk in chunks { continuation.yield(chunk) }
            continuation.finish()
        }
    }

    /// The events of a sequence, with the chunks of one body joined: where a body is cut into chunks is not compared.
    static func events<Events: AsyncSequence>(_ events: Events) async throws -> String
    where Events.Element == MultipartSection<ArraySlice<UInt8>> {
        var out: [String] = []
        var body: [UInt8]?
        func close() {
            if let body { out.append("body \(show(body))") }
            body = nil
        }
        do {
            var iterator = events.makeAsyncIterator()
            while let section = try await iterator.next() {
                switch section {
                case .headerFields(let fields):
                    close()
                    out.append("fields [\(show(fields))]")
                case .bodyChunk(let chunk):
                    body = (body ?? []) + chunk
                case .boundary(let end):
                    close()
                    out.append(end ? "closing boundary" : "boundary")
                }
            }
        } catch {
            close()
            throw Refusal(given: out, error: error)
        }
        close()
        return out.joined(separator: "\n")
    }
}
