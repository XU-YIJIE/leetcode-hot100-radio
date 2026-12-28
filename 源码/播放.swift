import SwiftUI
import AppKit
import AVFoundation
import Observation

struct AudioClip: Decodable {
    let seconds: Double
    let marks: [Double]
    let wave: [Int]
}

struct Question: Identifiable, Decodable {
    struct Sample: Decodable {
        let input, output, explanation: String
    }
    let sample: Sample
    let id: Int
    let title, topic, level, prompt, example, solution, cost: String
    let clips: [AudioClip]
    let originalSeconds: [Double]
    var promptTime: Double { clips[0].seconds }
    var length: Double { promptTime + clips[1].seconds }
    var link: URL? {
        guard let path = links[id] else { return nil }
        return URL(string: "https://leetcode.cn/problems/\(path)/description/")
    }
    static func load(from url: URL) throws -> [Question] {
        let list = try JSONDecoder().decode([Question].self, from: Data(contentsOf: url))
        guard list.count == 100, Set(list.map(\.id)).count == 100,
              list.allSatisfy({ item in
                  item.link != nil && item.clips.count == 2 &&
                  item.originalSeconds.count == 2 && item.originalSeconds.allSatisfy { $0 > 0 } &&
                  item.clips[0].marks.count == 3 && item.clips[1].marks.count == 2 &&
                  item.clips.allSatisfy { $0.seconds > 0 && !$0.wave.isEmpty }
              }) else { throw CocoaError(.fileReadCorruptFile) }
        return list
    }
}

enum PlayMode: String, Codable, CaseIterable {
    case random = "随机连播", ordered = "顺序连播", repeatOne = "单题循环", once = "单题播放"
    var icon: String {
        switch self { case .random: return "shuffle"
        case .ordered: return "text.line.first.and.arrowtriangle.forward"
        case .repeatOne: return "repeat.1"
        case .once: return "stop.circle" }
    }
}

struct ListeningRecord: Codable {
    var mode: PlayMode = .random
    var pauseSeconds = 5
    var rate: Double = 1
    var favorites: Set<Int> = []
    var completed: Set<Int> = []
    var current = 0
    var pending: [Int] = []
    var past: [Int] = []
    var future: [Int] = []
    var playhead: Double = 0
    var clipSeconds: [Double]?
    var savedStage: Stage = .prompt
    var remaining: Double = 0

    // 老版只记整题秒数。更换录音时按题干和解法各自的进度换算，避免跨段。
    func position(in question: Question) -> Double {
        let old = clipSeconds ?? question.originalSeconds
        switch savedStage {
        case .thinking: return question.promptTime
        case .finished: return question.length
        case .prompt, .answer:
            let index = savedStage == .prompt ? 0 : 1
            let start = index == 0 ? 0 : question.promptTime
            let length = question.clips[index].seconds
            guard old.count == 2, old.allSatisfy({ $0 > 0 }) else { return start }
            if old == question.clips.map(\.seconds) {
                return min(max(start, playhead), start + length)
            }
            let offset = playhead - (index == 0 ? 0 : old[0])
            return start + min(1, max(0, offset / old[index])) * length
        }
    }

    mutating func resetBag(_ ids: [Int]) {
        pending = ids.filter { $0 != current }.shuffled()
    }
    mutating func pick(_ id: Int) {
        if id != current {
            if current > 0 { past.append(current) }
            if past.count > 250 { past.removeFirst() }
            current = id
            pending.removeAll { $0 == id }
            future.removeAll()
        }
    }
    mutating func next(_ ids: [Int]) {
        if let upcoming = future.popLast() {
            past.append(current)
            current = upcoming
            return
        }
        if mode == .ordered {
            let position = ids.firstIndex(of: current) ?? -1
            pick(ids[(position + 1) % ids.count])
        } else {
            if pending.isEmpty {
                pending = ids.shuffled()
                if pending.last == current, pending.count > 1 {
                    pending.swapAt(0, pending.count - 1)
                }
            }
            if let selected = pending.popLast() { pick(selected) }
        }
    }
    mutating func back() {
        if let previous = past.popLast() {
            future.append(current)
            current = previous
        }
    }
}
enum Stage: String, Codable {
    case prompt, thinking, answer, finished
}

@MainActor @Observable final class Station: NSObject {
    let questions: [Question]
    let ids: [Int]
    let directory: URL
    private let store: UserDefaults?
    private let saveKey = "热题电台.播放记录.一"
    private(set) var record: ListeningRecord
    private(set) var stage: Stage = .prompt
    private(set) var isPlaying = false
    private(set) var remaining = 0.0
    private(set) var position = 0.0
    private(set) var revision = 0
    var revealed = false
    var alert: String?
    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private var deadline: TimeInterval = 0
    @ObservationIgnored private var player: VoiceTrack?
    @ObservationIgnored private var lastSave = 0.0
    @ObservationIgnored private var activity: NSObjectProtocol?
    @ObservationIgnored private let quiet: Bool
    private let index: [Int:Question]
    var item: Question { index[record.current] ?? questions[0] }
    var rate: Double { record.rate }
    var isFavorite: Bool { record.favorites.contains(item.id) }
    var countdown: Int { max(1, Int(remaining.rounded(.up))) }
    var isThinking: Bool { stage == .thinking }
    var hasEnded: Bool { stage == .finished }
    var canGoBack: Bool { !record.past.isEmpty }
    var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    init(questions: [Question], directory: URL, defaults: UserDefaults? = .standard, muted: Bool = false) {
        self.questions = questions
        self.directory = directory
        self.index = Dictionary(uniqueKeysWithValues: questions.map { ($0.id, $0) })
        let all = questions.map(\.id)
        self.ids = all
        self.store = defaults
        self.quiet = muted
        var record = defaults?.data(forKey: saveKey).flatMap { try? JSONDecoder().decode(ListeningRecord.self, from: $0) } ?? ListeningRecord()
        let valid = Set(all)
        if !valid.contains(record.current) {
            record = ListeningRecord()
            record.current = all.randomElement()!
            record.resetBag(all)
        }
        record.past.removeAll { !valid.contains($0) }
        record.future.removeAll { !valid.contains($0) }
        record.pending.removeAll { !valid.contains($0) }
        self.record = record
        super.init()
        self.stage = record.savedStage
        self.position = record.position(in: item)
        self.remaining = record.remaining
        self.revealed = stage == .answer || stage == .finished
    }
    func persist() {
        guard let store else { return }
        var snap = record
        snap.playhead = position
        snap.clipSeconds = item.clips.map(\.seconds)
        snap.savedStage = stage
        snap.remaining = remaining
        if let bytes = try? JSONEncoder().encode(snap) { store.set(bytes, forKey: saveKey) }
        lastSave = now
    }
    private func ticking(_ on: Bool) {
        ticker?.invalidate()
        ticker = nil
        if !on {
            if let token = activity { ProcessInfo.processInfo.endActivity(token); activity = nil }
            return
        }
        if activity == nil {
            activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiatedAllowingIdleSystemSleep], reason: "正在播放中文题目")
        }
        let t = Timer(timeInterval: 0.08, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        ticker = t
    }
    private func tick() {
        guard isPlaying else { return }
        if stage == .thinking {
            remaining = max(0,deadline-now)
            if remaining <= 0 { jumpToAnswer() }
        } else if let audio = player {
            position = (stage == .answer ? item.promptTime : 0) + min(audio.currentTime,item.clips[stage == .answer ? 1 : 0].seconds)
        }
        if now - lastSave > 5, store != nil { persist() }
    }
    private func detach() {
        player?.stop()
        player = nil
        isPlaying = false
        ticking(false)
    }
    private func startClip(_ part: Int, at seconds: Double, playing: Bool) {
        detach()
        alert = nil
        stage = part == 0 ? .prompt : .answer
        remaining = 0
        if part == 1 { revealed = true }
        let offset = max(0,min(seconds,item.clips[part].seconds - 0.025))
        position = (part == 1 ? item.promptTime : 0) + offset
        if playing {
            do {
                let url = directory.appendingPathComponent("\(item.id)-\(part).m4a")
                let audio = try VoiceTrack(url:url,muted:quiet,rate:rate,offset:offset) { [weak self] track,ok in
                    self?.finish(track,ok:ok)
                }
                player = audio
                audio.play()
                isPlaying = true
                ticking(true)
            } catch { failed() }
        }
        persist()
    }
    private func failed() {
        detach()
        alert = "这段音频暂时无法播放。请检查音频输出和应用内的题库文件，再点播放重试。"
        persist()
    }
    func playPause() {
        if isPlaying {
            if stage == .thinking { remaining = max(0,deadline-now) }
            else if let p = player {
                p.pause()
                position = (stage == .answer ? item.promptTime : 0) + p.currentTime
            }
            isPlaying = false
            ticking(false)
            persist()
        } else if stage == .thinking {
            deadline = now + remaining
            isPlaying = true
            ticking(true)
        } else if hasEnded {
            replay()
        } else if let p = player {
            p.play()
            isPlaying = true
            ticking(true)
        } else {
            let answer = stage == .answer
            startClip(answer ? 1 : 0, at: position - (answer ? item.promptTime : 0), playing: true)
        }
    }
    func seek(to requested: Double) {
        let target = max(0,min(item.length - 0.05,requested))
        let answer = target >= item.promptTime
        if !answer { revealed = false }
        startClip(answer ? 1 : 0, at: target - (answer ? item.promptTime : 0), playing: isPlaying)
    }
    func rewind(_ seconds: Double) { seek(to: position+seconds) }
    func jumpToAnswer() { startClip(1, at: 0, playing: true) }
    func replay(playing: Bool = true) {
        revision += 1
        revealed = false
        startClip(0, at: 0, playing: playing)
    }
    func select(_ id: Int, play: Bool = true) {
        guard index[id] != nil else { return }
        record.pick(id)
        replay(playing: play)
    }
    func previous() {
        guard canGoBack else { return }
        record.back()
        replay()
    }
    func next() { record.next(ids); replay() }
    func favorite(_ id: Int) {
        if record.favorites.contains(id) { record.favorites.remove(id) }
        else { record.favorites.insert(id) }
        persist()
    }
    func setMode(_ mode: PlayMode) {
        guard mode != record.mode else { return }
        record.mode = mode
        record.future.removeAll()
        if mode == .random { record.resetBag(ids) }
        persist()
    }
    func setRate(_ value: Double) {
        record.rate = value
        player?.rate = Float(value)
        persist()
    }
    func setGap(_ seconds: Int) {
        if isThinking {
            let elapsed = Double(record.pauseSeconds) - remaining
            remaining = max(0,Double(seconds)-elapsed)
            deadline = now+remaining
        }
        record.pauseSeconds = seconds
        if isThinking && remaining <= 0 { startClip(1,at:0,playing:isPlaying) }
        persist()
    }
    private func finish(_ audio: VoiceTrack, ok: Bool) {
        guard player === audio, isPlaying else { return }
        guard ok else { failed(); return }
        detach()
        if stage == .prompt {
            position = item.promptTime
            if record.pauseSeconds > 0 {
                stage = .thinking
                remaining = Double(record.pauseSeconds)
                deadline = now + remaining
                isPlaying = true
                ticking(true)
            } else { jumpToAnswer() }
        } else if stage == .answer {
            record.completed.insert(item.id)
            switch record.mode {
            case .once:
                stage = .finished
                position = item.length
            case .repeatOne: replay()
            case .random, .ordered: next()
            }
        }
        persist()
    }
    func close() { persist(); detach() }
}
