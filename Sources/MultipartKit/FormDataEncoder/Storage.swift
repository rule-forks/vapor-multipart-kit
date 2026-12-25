import HTTPTypes

final class Storage<Body: MultipartPartBodyElement> {
    var dataContainer: (any DataContainer<Body>)?
}

extension Storage {

    var data: MultipartFormData<DeferrableBodyPart<Body>>? {
        dataContainer?.data
    }
}
