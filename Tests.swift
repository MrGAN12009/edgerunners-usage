import Foundation
@main struct Tests {
    static func main() throws {
        let sample = #"{"provider":"openai-codex","windows":[{"label":"Weekly","used_percent":100},{"label":"Session","used_percent":8,"resets_at":"2030-01-01T12:00:00+00:00"}]}"#
        let q = try Limits(Data(sample.utf8))
        precondition(q.title == "ϟ 92%  ◇ 0%" && q.session.reset != nil)
        for bad in ["{}", sample.replacingOccurrences(of:"100",with:"111"),sample.replacingOccurrences(of:"Weekly",with:"Other")] {
            precondition((try? Limits(Data(bad.utf8))) == nil)
        }
        var failed = false
        for (script, expected) in [
            ("trap '' TERM; exec 1>&-; exec /bin/sleep 2", nil),
            ("/bin/sleep 2 & printf ok", Data("ok".utf8))
        ] {
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/bin/sh")
            task.arguments = ["-c", script]
            let start = ContinuousClock.now
            let output = runBounded(task, timeout: 0.3)
            let elapsed = start.duration(to: .now)
            if elapsed >= .seconds(1) || output != expected {
                print("FAIL: \(script) returned \(String(describing: output)) after \(elapsed)")
                failed = true
            }
        }
        if failed { exit(1) }
        print("OK")
    }
}
