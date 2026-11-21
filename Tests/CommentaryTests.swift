import Foundation

@main struct CommentaryTests {
    static var failures = 0
    static func check(_ ok: Bool, _ message: String) { if !ok { failures += 1; print("FALLO: \(message)") } }
    static func main() {

let events: [RideCommentary.Event] = [.obstacleHit, .bankedBig(800), .wheelieMilestone(100), .crash(distance: 50, wasWheelie: false),
    .crash(distance: 50, wasWheelie: true), .crash(distance: 600, wasWheelie: false), .finish(newBest: true), .finish(newBest: false), .retryStreak(3)]
for event in events {
    let all = RideCommentary.lines(for: event)
    check(all.count >= 2, "\(event): hay al menos dos frases")
    check(Set(all).count == all.count, "\(event): sin frases repetidas")
    check(all.allSatisfy { !$0.isEmpty && $0.count < 70 }, "\(event): frases cortas")
    for seed in -3...12 {
        let first = RideCommentary.line(for: event, seed: seed)
        let next = RideCommentary.line(for: event, seed: seed, avoiding: first)
        check(first != next, "\(event) seed \(seed): no repite la última frase")
        check(all.contains(first), "\(event): la frase pertenece al evento")
    }
}
check(RideCommentary.lines(for: .wheelieMilestone(125)).allSatisfy { $0.contains("125") }, "el hito menciona los metros")
if failures == 0 { print("CommentaryTests: todo correcto") } else { print("CommentaryTests: \(failures) fallos"); exit(1) }
    }
}
