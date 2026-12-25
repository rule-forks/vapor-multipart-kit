extension FormDataDecoder {
    struct KeyedContainer<K: CodingKey, Body: MultipartPartBodyElement> {
        let data: MultipartFormData<MultipartPart<Body>>.Keyed
        let decoder: FormDataDecoder.Decoder<Body>
    }
}

extension FormDataDecoder.KeyedContainer: KeyedDecodingContainerProtocol {
    var allKeys: [K] {
        data.names.compactMap(K.init(stringValue:))
    }

    var codingPath: [any CodingKey] {
        decoder.codingPath
    }

    func contains(_ key: K) -> Bool {
        data.contains(key.stringValue)
    }

    func getValue(forKey key: any CodingKey) throws -> MultipartFormData<MultipartPart<Body>> {
        guard let value = data[key.stringValue] else {
            throw DecodingError.keyNotFound(
                key,
                .init(
                    codingPath: codingPath,
                    debugDescription: "No value associated with key \"\(key.stringValue)\"."
                )
            )
        }
        return value
    }

    func decodeNil(forKey key: K) throws -> Bool {
        !contains(key)
    }

    func decodeIfPresent<T: Decodable>(_ type: T.Type, forKey key: K) throws -> T? {
        guard contains(key) else { return nil }
        do {
            return try decode(type, forKey: key)
        } catch {
            return nil
        }
    }

    func decode<T: Decodable>(_ type: T.Type, forKey key: K) throws -> T {
        try decoderForKey(key).decode()
    }

    func nestedContainer<NestedKey: CodingKey>(keyedBy keyType: NestedKey.Type, forKey key: K) throws -> KeyedDecodingContainer<NestedKey> {
        try decoderForKey(key).container(keyedBy: keyType)
    }

    func nestedUnkeyedContainer(forKey key: K) throws -> any UnkeyedDecodingContainer {
        try decoderForKey(key).unkeyedContainer()
    }

    func superDecoder() throws -> any Decoder {
        try decoderForKey(BasicCodingKey.super)
    }

    func superDecoder(forKey key: K) throws -> any Decoder {
        try decoderForKey(key)
    }

    func decoderForKey(_ key: any CodingKey) throws -> FormDataDecoder.Decoder<Body> {
        decoder.nested(at: key, with: try getValue(forKey: key))
    }
}
