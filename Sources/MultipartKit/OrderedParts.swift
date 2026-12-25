internal import Buffer_Linear
internal import Dictionary
internal import Dictionary_Ordered
internal import Hash_Table_Indexed

struct OrderedParts<Value> {
    private var values = Dictionary<String, Value>.Ordered.Shared()
}

extension OrderedParts {
    subscript(name: String) -> Value? {
        get { values[name] }
        set { values[name] = newValue }
    }

    func contains(_ name: String) -> Bool {
        values.contains(key: name)
    }

    var entries: [(name: String, value: Value)] {
        values.map { (name: $0.key, value: $0.value) }
    }

    var names: [String] {
        values.map(\.key)
    }
}
