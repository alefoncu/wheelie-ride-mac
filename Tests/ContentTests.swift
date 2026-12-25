import Foundation

@main
struct ContentTests {
    static func check(_ c: Bool, _ m: String) { if !c { FileHandle.standardError.write(Data("FAIL: \(m)\n".utf8)); exit(1) } }
    static func main() {
        let all = RideSecrets.all()
        check(all.count == 15 && Set(all.map(\.id)).count == 15, "15 unique secrets")
        check((0..<5).allSatisfy { RideSecrets.forRoute($0).count == 3 }, "three per route")
        check(all.allSatisfy { $0.x > 200 && $0.x < 1100 }, "secrets inside the 1.200 m route")
        let s = all[0]
        check(RideSecrets.isCollected(s, bikeX: s.x + 1, bikeHeight: 0.6, airborne: true), "caught in the air")
        check(!RideSecrets.isCollected(s, bikeX: s.x + 1, bikeHeight: 0.6, airborne: false), "not on the ground")
        check(!RideSecrets.isCollected(s, bikeX: s.x + 9, bikeHeight: 0.6, airborne: true), "not far away")
        check(!RideSecrets.isCollected(s, bikeX: s.x, bikeHeight: 0.1, airborne: true), "not a tiny hop")

        check(RidePuzzle.all.count == 6 && Set(RidePuzzle.all.map(\.id)).count == 6, "six puzzles")
        check(RidePuzzle.all.allSatisfy { (0.65...1.45).contains($0.stiffness) && (0..<5).contains($0.route) && $0.reward > 0 }, "puzzle set-ups are valid")

        print("Content tests passed.")
    }
}
