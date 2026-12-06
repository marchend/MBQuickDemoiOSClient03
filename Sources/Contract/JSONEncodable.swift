import Foundation

/// The one piece of openapi-generator *Infrastructure* the generated
/// contract models depend on, supplied by hand so that tree can compile.
///
/// Why this file exists: `Generated/acme-mock-backend-api-v1/` is generated
/// models-only — `.openapi-generator/FILES` lists the seven
/// `Models/*.swift` files and none of the generator's supporting files
/// (`Extensions.swift`, `CodableHelper.swift`, `JSONEncodableEncoding.swift`).
/// Every generated model declares `: Codable, JSONEncodable, Hashable`, so
/// without a `JSONEncodable` definition the tree cannot compile at all —
/// which is why it was previously in no target's `sources` and sat in the
/// repo as dead weight that CI never type-checked. It is now compiled into
/// the app target (see `project.yml`), so a contract change that breaks the
/// models goes red here rather than tempting the next author to hand-write
/// a shadow DTO.
///
/// Why it lives OUTSIDE `Generated/`: that tree is regenerated wholesale and
/// must never be hand-edited.
///
/// Removal condition: when codegen is re-run with the generator's
/// Infrastructure files included, delete this file in the same change — the
/// vendored `JSONEncodable` would otherwise be a duplicate declaration.
public protocol JSONEncodable {
    func encodeToJSON() -> Any
}

public extension JSONEncodable where Self: Encodable {
    /// Mirrors openapi-generator's own default implementation: encode the
    /// value with `JSONEncoder` and hand back a Foundation JSON object
    /// graph (dictionary / array / scalar).
    func encodeToJSON() -> Any {
        guard let data = try? JSONEncoder().encode(self),
              let json = try? JSONSerialization.jsonObject(
                  with: data,
                  options: [.fragmentsAllowed]
              )
        else {
            return [:] as [String: Any]
        }
        return json
    }
}
