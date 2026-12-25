extension Message {
    static let causes: [(name: String, without: (Message) -> Message)] = [
        ("a preamble before the first boundary", { $0.changed { $0.preamble = "" } }),
        ("a boundary line directly after a header block", { $0.changed { message in
            let line = Array("--\(message.boundary)".utf8)
            // A body that ends with a boundary line makes one when it is written as a value of a form.
            let last = line + Array("\r\n".utf8)
            for index in message.parts.indices {
                let body = message.parts[index].body
                if body.starts(with: line) { message.parts[index].body.insert(0x78, at: 0) }
                if body.count >= last.count, Array(body.suffix(last.count)) == last {
                    message.parts[index].body[message.parts[index].body.count - last.count] = 0x78
                }
            }
        } }),
        ("a boundary followed by text", { $0.changed { message in
            let line = Array("--\(message.boundary)".utf8)
            for index in message.parts.indices {
                var body = message.parts[index].body
                var at = 0
                while at + line.count < body.count {
                    var after = at + line.count
                    if body[after...].starts(with: Array("--".utf8)) { after += 2 }
                    if body[at...].starts(with: line), after < body.count, !Array(" \t".utf8).contains(body[after]),
                        !body[after...].starts(with: Array("\r\n".utf8))
                    {
                        body[at] = 0x78
                    }
                    at += 1
                }
                message.parts[index].body = body
            }
        } }),
        ("a line that does not end in CR LF", { $0.changed { $0.lineBreak = "\r\n" } }),
        ("a lone carriage return at the end", { $0.changed { message in
            if message.bytes.last == 0x0D {
                message.epilogue = ""
                message.cut = 0
            }
        } }),
        ("a message cut inside its last boundary", { $0.changed { message in
            message.closing = "--"
            message.cut = 0
        } }),
        ("white space after a boundary", { $0.changed { message in
            message.closingPadding = ""
            for index in message.parts.indices { message.parts[index].padding = "" }
        } }),
        ("text directly after the closing boundary", { $0.changed { message in
            if !["--", ""].contains(message.closing) { message.closing = "--" }
            if !message.epilogue.isEmpty, !message.epilogue.hasPrefix("\r\n") { message.epilogue = "" }
        } }),
        ("a header line without one space after its colon", { $0.headers { header in
            if header.separator.hasPrefix(":") { header.separator = ": " }
        } }),
        ("white space around a header value", { $0.headers { header in
            header.value = header.value.trimmingSpaces
        } }),
        ("a folded header line", { $0.headers { header in
            if header.value == "v\r\n w" { header.value = "v w" }
        }.changed { message in
            for index in message.parts.indices {
                message.parts[index].headers.removeAll { $0.name.isEmpty && ($0.separator.hasPrefix(" ") || $0.separator.hasPrefix("\t")) }
            }
        } }),
        ("a lone line break in a header value", { $0.headers { header in
            if header.value == "a\nb" || header.value == "a\rb" { header.value = "a b" }
        } }),
        ("a header block of more than 8192 bytes", { $0.changed { message in
            for index in message.parts.indices {
                message.parts[index].headers.removeAll { $0.value.utf8.count > 8192 }
                if message.parts[index].headers.count > 100 {
                    message.parts[index].headers.removeAll { $0.name.hasPrefix("X-Pad-") }
                }
            }
        } }),
    ]

    private func changed(_ change: (inout Message) -> Void) -> Message {
        var copy = self
        change(&copy)
        return copy
    }

    private func headers(_ change: (inout Header) -> Void) -> Message {
        changed { message in
            for part in message.parts.indices {
                for header in message.parts[part].headers.indices { change(&message.parts[part].headers[header]) }
            }
        }
    }
}

extension String {
    var trimmingSpaces: String {
        var text = Substring(self)
        while text.first == " " || text.first == "\t" { text = text.dropFirst() }
        while text.last == " " || text.last == "\t" { text = text.dropLast() }
        return String(text)
    }
}
