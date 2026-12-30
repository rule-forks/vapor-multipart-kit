# vapor-multipart-kit

A fork of [vapor/multipart-kit](https://github.com/vapor/multipart-kit) 5.0.0-beta.3: its API over rule.codes' packages. Not affiliated with vapor.

The original is the work of vapor, under the MIT licence, and is available at the link above. Its code in this fork keeps that licence and its notice (`LICENSE-MIT`). rule.codes' own code is under the AGPL 3.0 only, so the package as a whole is under the AGPL 3.0 (`LICENSE`), or under the [commercial licence](https://rule.codes/licence), which is not on sale yet.

The API of [MultipartKit](https://github.com/vapor/multipart-kit) 5.0.0-beta.3, over rule.codes' packages.

Code that is written against MultipartKit builds against this package when its manifest changes the lines below. The module is still `MultipartKit`, and MultipartKit's own tests pass against it.

| MultipartKit's name | What gives it here |
|---|---|
| Reading: `MultipartParser` and its sequences | [ietf-rfc-2046](https://github.com/rule-codes/ietf-rfc-2046), rule.codes' reader of multipart bodies, taking only CR LF as a line break. This package gives its events as MultipartKit's sections and errors |
| `HTTPFields` in the public API | [our fork of swift-http-types](https://github.com/rule-forks/swift-http-types) |
| The order of the keys of a form | [dictionary](https://github.com/rule-codes/dictionary), in place of swift-collections |
| Writing, `MultipartPart`, `ContentDisposition`, `FormDataEncoder` and `FormDataDecoder` | MultipartKit's code |

```swift
// MultipartKit's package
.package(url: "https://github.com/vapor/multipart-kit.git", from: "5.0.0-beta.3")
.product(name: "MultipartKit", package: "multipart-kit")

// This fork
.package(url: "https://github.com/rule-forks/vapor-multipart-kit", branch: "main")
.product(name: "MultipartKit", package: "vapor-multipart-kit")
```

The manifest also takes `HTTPTypes` from our fork of swift-http-types, not from Apple's package, because both declare the module:

```swift
.package(url: "https://github.com/rule-forks/swift-http-types", branch: "main")
.product(name: "HTTPTypes", package: "swift-http-types")
```

On Apple platforms the manifest also declares at least version 27 for each platform it builds for, because this package does:

```swift
platforms: [.macOS("27.0"), .iOS("27.0")]
```

Where another dependency still takes an original, the root package also sets a mirror, with the original's URL exactly as that dependency writes it, `.git` included:

```sh
swift package config set-mirror --original https://github.com/vapor/multipart-kit.git --mirror https://github.com/rule-forks/vapor-multipart-kit
swift package config set-mirror --original https://github.com/apple/swift-http-types.git --mirror https://github.com/rule-forks/swift-http-types
```

On Apple platforms a mirror helps only where the package that takes the original declares version 27 too: SwiftPM refuses a package that depends on one with a higher minimum version than its own. Most libraries declare a lower one, and such a library needs a fork of its own before it can stand beside this one there. Linux has no such limit.

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It builds with Swift 6.4 for Linux and for macOS, iOS, tvOS, watchOS and visionOS 27. No rule.codes package depends on this one.

`rule codes fork input` gives both packages the same messages and values, made from a seed by `Tests/Same Input`, and finds the differences below and no other.

## What differs from MultipartKit 5.0.0-beta.3

- input `a preamble before the first boundary`: skipped here, as RFC 2046 section 5.1.1 says. MultipartKit refuses the message.
- input `white space after a boundary`: skipped here, as RFC 2046 section 5.1.1 says. MultipartKit refuses the message.
- input `text directly after the closing boundary`: a line such as `--boundary--x` is content here, so the message is not closed. MultipartKit closes at the two hyphens.
- input `a boundary line directly after a header block`: it ends the part here, as RFC 2046 section 5.1.1 forbids a boundary line inside a part. MultipartKit reads it as the body.
- input `a boundary followed by text`: such a line is content here; RFC 2046 section 5.1.1 allows only white space after a boundary. MultipartKit refuses the message.
- input `a line that does not end in CR LF`: only CR LF ends a line, as RFC 2046 section 4.1.1 says, so a lone line feed or carriage return is content. A message written so is refused, or read as holding no part; MultipartKit refuses it.
- input `a lone carriage return at the end`: refused here where it follows the closing boundary, as no CR LF ends that line. MultipartKit accepts it.
- input `a message cut inside its last boundary`: the message is refused by both, and the bytes of the broken boundary are given as content before the error.
- input `a header line without one space after its colon`: read here, as RFC 5322 section 2.2 has it. MultipartKit refuses the message.
- input `white space around a header value`: left out here, as RFC 9110 section 5.5 says.
- input `a folded header line`: joined here, as RFC 5322 section 2.2.3 says. MultipartKit refuses the message.
- input `a lone line break in a header value`: refused or split here, never part of a value, as RFC 9110 section 5.5 says. MultipartKit keeps it.
- input `a header block of more than 8192 bytes`: refused here. MultipartKit bounds one header line, so a sender can make it hold any number of them.
- input `another message`: a refusal can have another reason.
- input `another result before a refusal`: a broken message can give one result more, or one fewer, before its error.

- slower `MultipartKit.MultipartParser`: 1.05 times the original's allocations under its parser tests on Linux. Most of the excess is the price of reading through [ietf-rfc-2046](https://github.com/rule-codes/ietf-rfc-2046), which gives typed header fields and bytes that are copied into MultipartKit's types.
- slower `MultipartKit.FormDataDecoder`: 1.17 times the allocations under its tests. About a fifth of the excess is that same price of the reader; about half is rule.codes' [dictionary](https://github.com/rule-codes/dictionary), which allocates where swift-collections does not, a fault to be repaired there.
- slower `MultipartKit.FormDataEncoder`: 1.25 times the allocations under its tests. About a tenth of the excess is the price of the reader, with which the tests read back; about half is the same fault of the dictionary.

## Notice

The tests and the rest of the code are MultipartKit's, under the MIT licence in `LICENSE-MIT`.

## License

- rule.codes' own code: the AGPL 3.0 only (`LICENSE`), or the [commercial licence](https://rule.codes/licence), which is not on sale yet.
- The original's code: the MIT licence (`LICENSE-MIT`).
