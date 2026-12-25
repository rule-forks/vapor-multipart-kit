/// One multipart message as the pieces it is written from, so that a cause can take one of them out.
struct Message {
    struct Header {
        var name: String
        var separator: String
        var value: String
    }

    struct Part {
        var padding: String
        var headers: [Header]
        var body: [UInt8]
    }

    var boundary: String
    var preamble: String
    var parts: [Part]
    var closingPadding: String
    /// What follows the boundary that closes the message: `--`, or something broken.
    var closing: String
    var epilogue: String
    var lineBreak: String
    /// How many bytes are cut off the end.
    var cut: Int
    var chunk: Int

    var bytes: [UInt8] {
        var out = Array(preamble.utf8)
        let end = Array(lineBreak.utf8)
        for (index, part) in parts.enumerated() {
            if index > 0 { out += end }
            out += Array("--\(boundary)\(part.padding)".utf8) + end
            for header in part.headers {
                out += Array("\(header.name)\(header.separator)\(header.value)".utf8) + end
            }
            out += end + part.body
        }
        if !parts.isEmpty { out += end }
        out += Array("--\(boundary)\(closing)\(closingPadding)\(epilogue)".utf8)
        return Array(out.dropLast(cut))
    }

    var chunks: [ArraySlice<UInt8>] {
        let all = bytes
        return stride(from: 0, to: all.count, by: chunk).map { all[$0..<min($0 + chunk, all.count)] }
    }

    var text: String {
        "boundary \(boundary.debugDescription), chunks of \(chunk): \(String(decoding: bytes, as: UTF8.self).debugDescription)"
    }

    init(_ random: inout Random) {
        boundary = random.pick(["b", "boundary123", "----WebKitFormBoundaryPVOZ", "a b", "x--y", "'()+_,./:=?"])
        preamble = random.chance(6) ? random.pick(["preamble\r\n", "\r\n", "text\r\nmore\r\n", "junk"]) : ""
        var list: [Part] = []
        for _ in 0..<random.pick([0, 1, 1, 1, 2, 2, 3, 4]) {
            list.append(Self.part(&random, boundary: boundary))
        }
        parts = list
        closing = random.chance(92) ? "--" : random.pick(["", "-", "--x", "x"])
        closingPadding = random.chance(5) ? random.pick([" ", "\t", "  "]) : ""
        epilogue = random.chance(50) ? random.pick(["\r\n", "\r\n", "\r\nepilogue", "\r\n--\(boundary)"]) : ""
        lineBreak = random.chance(95) ? "\r\n" : random.pick(["\n", "\r"])
        cut = random.chance(10) ? random.number(1...30) : 0
        chunk = random.pick([1, 2, 3, 5, 16, 64, 4096, 1 << 20])
    }

    static func part(_ random: inout Random, boundary: String) -> Part {
        var headers: [Header] = []
        if random.chance(90) {
            let name = random.pick(["a", "b", "user[name]", "user[tags][]", "n", "tags[0]", "file", "a%22b", "é"])
            let filename = random.chance(25) ? "; filename=\"\(random.pick(["a.txt", "é.png", "a\\\"b", "a%22b", "", "a;b"]))\"" : ""
            let value = random.chance(92)
                ? "form-data; name=\"\(name)\"\(filename)"
                : random.pick(["form-data", "attachment; filename=x", "inline", "file; name=a", "form-data; name", "form-data; name=a; name=b", ""])
            headers.append(Header(name: random.pick(["Content-Disposition", "content-disposition"]), separator: ": ", value: value))
        }
        if random.chance(40) {
            headers.append(Header(name: "Content-Type", separator: ": ", value: random.pick(["text/plain", "image/png", "application/json"])))
        }
        if random.chance(6) {
            headers.append(Header(
                name: random.pick(["X-A", "X A", "X-€", "X-B(c)", ""]),
                separator: random.pick([": ", ":", " : ", "", ":  ", ":\t"]),
                value: random.pick(["v", " v ", "v\r\n w", "a\nb", "a\rb", "", String(repeating: "a", count: 9000)])
            ))
        }
        if random.chance(1) {
            for index in 0..<300 {
                headers.append(Header(name: "X-Pad-\(index)", separator: ": ", value: "0123456789012345678901234567890123456789"))
            }
        }
        let pieces = [
            "a", "hello world", "1", "42", "true", "", "\r\n", "\r", "\n", "--", "-", "\r\n--", "\r\n--\(boundary.dropLast())",
            "--\(boundary)", "\n--\(boundary)--", "é", "\u{1F600}", "\u{0}", "=", "; name=\"a\"",
        ]
        var body = ""
        for _ in 0..<random.pick([0, 1, 1, 1, 2, 3, 8]) { body += random.pick(pieces) }
        let padding = random.chance(4) ? random.pick([" ", "\t", "  "]) : ""
        return Part(padding: padding, headers: headers, body: Array(body.utf8))
    }
}
