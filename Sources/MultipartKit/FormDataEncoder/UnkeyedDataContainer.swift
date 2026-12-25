import HTTPTypes

final class UnkeyedDataContainer<Body: MultipartPartBodyElement>: DataContainer {
    var value: [Storage<Body>] = []
}

extension UnkeyedDataContainer {

    var data: MultipartFormData<DeferrableBodyPart<Body>> {
        .array(value.compactMap(\.data))
    }
}
