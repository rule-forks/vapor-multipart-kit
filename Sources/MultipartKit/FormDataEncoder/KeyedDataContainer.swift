import HTTPTypes

final class KeyedDataContainer<Body: MultipartPartBodyElement>: DataContainer {
    var value = OrderedParts<Storage<Body>>()
}

extension KeyedDataContainer {

    var data: MultipartFormData<DeferrableBodyPart<Body>> {
        var parts = MultipartFormData<DeferrableBodyPart<Body>>.Keyed()
        for (name, storage) in value.entries {
            parts[name] = storage.data
        }
        return .keyed(parts)
    }
}
