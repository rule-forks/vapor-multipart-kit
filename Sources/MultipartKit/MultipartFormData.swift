import HTTPTypes

protocol FormDataSinglePart {
    var headerFields: HTTPFields { get set }
}
extension MultipartPart: FormDataSinglePart {}
extension DeferrableBodyPart: FormDataSinglePart {}

enum MultipartFormData<SinglePart: FormDataSinglePart> {

    case single(SinglePart)

    case array([MultipartFormData])

    case keyed(Keyed)

    case nestingDepthExceeded

    init(parts: [SinglePart], nestingDepth: Int) throws {
        self = .empty
        for part in parts {
            let name = try part.headerFields[.contentDisposition].flatMap(ContentDisposition.init(from:))?.name
            let path = name.map(makePath) ?? []
            insert(part, at: path, remainingNestingDepth: nestingDepth)
        }
    }
}

private func makePath(from string: String) -> ArraySlice<String> {

    if string.isEmpty { return [""] }

    var result: ArraySlice = [""]
    var writeIndex = 0
    var currentIndex = string.startIndex

    while currentIndex < string.endIndex {
        if string[currentIndex] == "[" {
            writeIndex += 1
            result.append("")
            currentIndex = string.index(after: currentIndex)

            while currentIndex < string.endIndex
                && !(string[currentIndex] == "]"
                    && (currentIndex == string.index(before: string.endIndex) || string[string.index(after: currentIndex)] == "["))
            {
                result[writeIndex].append(string[currentIndex])
                currentIndex = string.index(after: currentIndex)
            }

            if currentIndex < string.endIndex { currentIndex = string.index(after: currentIndex) }
        } else {
            result[writeIndex].append(string[currentIndex])
            currentIndex = string.index(after: currentIndex)
        }
    }

    return result
}

extension MultipartFormData {
    func namedParts() -> [SinglePart] {
        Self.namedParts(from: self)
    }

    private static func namedParts(from data: MultipartFormData, path: String? = nil) -> [SinglePart] {
        switch data {
        case .single(let part):
            [createPartWithName(part, name: path)]

        case .array(let array):
            array.enumerated().flatMap { offset, element in
                namedParts(from: element, path: path.map { "\($0)[\(offset)]" })
            }

        case .keyed(let dictionary):
            dictionary.entries.flatMap { key, value in
                namedParts(from: value, path: path.map { "\($0)[\(key)]" } ?? key)
            }

        case .nestingDepthExceeded:
            []
        }
    }

    private static func createPartWithName(_ part: SinglePart, name: String?) -> SinglePart {
        var part = part
        part.headerFields.setParameter(.contentDisposition, "name", to: name)
        return part
    }
}

extension MultipartFormData {
    fileprivate mutating func insert(
        _ part: SinglePart,
        at path: ArraySlice<String>,
        remainingNestingDepth: Int
    ) {
        guard let head = path.first else {
            self = .single(part)
            return
        }

        guard remainingNestingDepth > 1 else {
            self = .nestingDepthExceeded
            return
        }

        let tail = path.dropFirst()
        let nextDepth = remainingNestingDepth - 1

        if head.isEmpty {
            insert(part, at: nil, tail: tail, depth: nextDepth)
        } else if let index = Int(head) {
            insert(part, at: index, tail: tail, depth: nextDepth)
        } else {
            var dictionary = Keyed()
            if case .keyed(let existing) = self {
                self = .nestingDepthExceeded
                dictionary = existing
            }
            let name = String(head)
            var value = dictionary[name] ?? .empty
            value.insert(part, at: tail, remainingNestingDepth: nextDepth)
            dictionary[name] = value
            self = .keyed(dictionary)
        }
    }

    private mutating func insert(_ part: SinglePart, at index: Int?, tail: ArraySlice<String>, depth: Int) {
        var array: [MultipartFormData] = []
        if case .array(let existing) = self {
            self = .nestingDepthExceeded
            array = existing
        }

        let count = array.count
        let idx = index ?? count
        switch idx {
        case count: array.append(.empty)
        case 0..<count: break

        default:
            self = .array(array)
            return
        }

        array[idx].insert(part, at: tail, remainingNestingDepth: depth)
        self = .array(array)
    }
}

extension MultipartFormData {
    typealias Keyed = OrderedParts<MultipartFormData>

    static var empty: Self {
        MultipartFormData.keyed(Keyed())
    }

    var array: [MultipartFormData]? {
        guard case .array(let array) = self else { return nil }
        return array
    }

    var dictionary: Keyed? {
        guard case .keyed(let dict) = self else { return nil }
        return dict
    }

    var part: SinglePart? {
        guard case .single(let part) = self else { return nil }
        return part
    }

    var hasExceededNestingDepth: Bool {
        guard case .nestingDepthExceeded = self else {
            return false
        }
        return true
    }
}
