import HTTPTypes

struct SingleValueDataContainer<Body: MultipartPartBodyElement>: DataContainer {
    let data: MultipartFormData<DeferrableBodyPart<Body>>

    init(part: MultipartPart<Body>) {
        self.data = .single(.init(headerFields: part.headerFields, body: .owned(part.body)))
    }

    init(headerFields: HTTPFields, body: some MultipartPartEncodable) {
        self.data = .single(.init(headerFields: headerFields, body: .deferred(body)))
    }
}
