import MultipartKit

Same(
    make: Message.init,
    show: \.text,
    causes: Message.causes,
    operations: [
        ("read the whole message", { try Reading.whole($0) }),
        ("read it chunk by chunk", { message in
            try waited {
                try await Reading.events(
                    StreamingMultipartParserAsyncSequence(boundary: message.boundary, buffer: Reading.chunks(message))
                )
            }
        }),
        ("read it part by part", { message in
            try waited {
                try await Reading.events(
                    MultipartParserAsyncSequence(boundary: message.boundary, buffer: Reading.chunks(message))
                )
            }
        }),
        ("read it into a Codable value", { try Reading.form($0) }),
        ("read each Content-Disposition", { try Reading.dispositions($0) }),
        ("write the parts", { message in try waited { try await Writing.memory(message) } }),
        ("write the parts as a stream", { message in try waited { try await Writing.streamed(message) } }),
        ("write a Codable value, and read it again", { try Writing.values($0) }),
    ]
).run()
