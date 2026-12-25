import HTTPTypes

protocol DataContainer<Body> {
    associatedtype Body: MultipartPartBodyElement
    var data: MultipartFormData<DeferrableBodyPart<Body>> { get }
}
