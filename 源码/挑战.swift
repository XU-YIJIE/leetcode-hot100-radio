import AppKit
import AVFoundation
import Observation

struct QuizCard: Identifiable, Codable {
    let id: Int
    let challenge: String
    let options: [String]
    let answer: Int
    let why: String
}

struct QuizHistory: Codable {
    var best = 0
    var rounds = 0
    var wait = 8
    var pending: [Int] = []
    var review: Set<Int> = []
    var introduced = false

    mutating func draw(ids: [Int]) -> [Int] {
        var result: [Int] = []
        let valid = Set(ids)
        pending.removeAll { !valid.contains($0) }
        while result.count < min(5, ids.count) {
            if pending.isEmpty { pending = ids.shuffled() }
            if let n = pending.popLast(), !result.contains(n) { result.append(n) }
        }
        return result
    }
}

enum QuizPhase { case idle, prompt, countdown, feedback, interlude, summary }

/// 挑战和电台分开记进度，切换时总是先停止另一边的声音。
@MainActor @Observable
final class Quiz: NSObject {
    private let store: UserDefaults?
    private let key = "热题电台.五题挑战.一"
    let folder: URL
    private let quiet: Bool
    private let cards: [Int:QuizCard]
    let allIDs: [Int]
    let titles: [Int:String]
    private(set) var history: QuizHistory
    private(set) var round: [QuizCard] = []
    private(set) var picks: [Int] = []
    private(set) var index = 0
    private(set) var phase: QuizPhase = .idle
    private(set) var remaining: Double = 0
    private(set) var paused = false
    private(set) var isReview = false
    private(set) var rate: Double = 1
    private(set) var silentFallback = false
    private(set) var speaking = false
    @ObservationIgnored private var player: VoiceTrack?
    @ObservationIgnored private var playlist: [String] = []
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var deadline: TimeInterval = 0
    @ObservationIgnored private var activity: NSObjectProtocol?
    var active: Bool {phase != .idle}
    var ready: Bool {allIDs.count == cards.count && allIDs.allSatisfy {cards[$0] != nil}}
    var current: QuizCard? {round.indices.contains(index) ? round[index] : nil}
    var open: Bool {phase == .prompt || phase == .countdown}
    var graded: Bool {phase == .feedback || phase == .interlude}
    var pick: Int? {picks.indices.contains(index) ? picks[index] : nil}
    var score: Int {picks.indices.filter {correct($0)}.count}
    var skipped: Int {picks.filter {$0 == -1}.count}
    var streak: Int {picks.indices.reversed().prefix {correct($0)}.count}
    var unanswered: [Int] {picks.indices.filter {!correct($0)}.map {round[$0].id}}
    var seconds: Int {max(1,Int(remaining.rounded(.up)))}
    var canPause: Bool {speaking || phase == .interlude || (phase == .countdown && history.wait > 0)}
    var summaryTitle: String {
        if skipped == picks.count {return "这一轮听完了"}
        if score == round.count {return isReview ? "这次全都拿下了" : "五题全中！"}
        if isReview {return "复习完成"}
        return ["再来一局试试","答对了一题","再多一题就过半了","答对了三题","差一点就满分！"][min(4,score)]
    }

    init(questions: [Question], folder: URL, defaults: UserDefaults?, muted: Bool) {
        self.store = defaults
        self.folder = folder
        self.quiet = muted
        self.titles = Dictionary(uniqueKeysWithValues:questions.map {($0.id,$0.title)})
        self.allIDs = questions.map(\.id)
        self.history = defaults?.data(forKey:key).flatMap {try? JSONDecoder().decode(QuizHistory.self,from:$0)} ?? QuizHistory()
        var map: [Int:QuizCard] = [:]
        if let data = try? Data(contentsOf:folder.appendingPathComponent("挑战.json")),
           let rows = try? JSONDecoder().decode([QuizCard].self,from:data) {
            for r in rows where r.options.count == 2 && r.options.indices.contains(r.answer)
                && !r.challenge.isEmpty && !r.why.isEmpty && r.options.allSatisfy({!$0.isEmpty})
                && r.options[0] != r.options[1] {
                map[r.id] = r
            }
        }
        self.cards = map
        super.init()
        history.review.formIntersection(allIDs)
    }
    func correct(_ i:Int) -> Bool {picks.indices.contains(i) && round.indices.contains(i) && round[i].answer == picks[i]}
    private func save() {
        if let data = try? JSONEncoder().encode(history) {store?.set(data,forKey:key)}
    }
    func begin(rate:Double, retry:[Int]? = nil) {
        guard ready else {return}
        let ids = retry ?? history.draw(ids:allIDs)
        let batch = ids.compactMap {cards[$0]}
        guard !batch.isEmpty else {return}
        stop()
        round = batch
        isReview = retry != nil
        index = 0
        picks = []
        self.rate = rate
        silentFallback = false
        activity = ProcessInfo.processInfo.beginActivity(options:[.userInitiatedAllowingIdleSystemSleep],reason:"正在进行听题挑战")
        let intro = isReview ? ["review"] : (history.introduced ? [] : ["intro"])
        history.introduced = true
        save()
        ask(prefix:intro)
    }
    private func ask(prefix:[String] = []) {
        guard let card = current else { return }
        phase = .prompt
        play(prefix + ["\(card.id)-0"])
    }
    func answer(_ selection:Int) {
        guard open, let card=current, index == picks.count, (-1...1).contains(selection) else {return}
        picks.append(selection)
        var clips: [String] = []
        if selection == card.answer {
            history.review.remove(card.id)
            if !isReview {history.best = max(history.best,streak)}
            clips.append(streak == 3 ? "streak" : "right\(index+1)")
        } else {
            history.review.insert(card.id)
            if selection >= 0 { clips.append("wrong\(index+1)") }
        }
        if picks.count == round.count && !isReview {history.rounds += 1}
        save()
        phase = .feedback
        play(clips + ["\(card.id)-1"])
    }
    func advance() {
        guard graded else {return}
        if index + 1 == round.count {
            phase = .summary
            let cue = skipped == picks.count ? "endListen" : (isReview ? (score==round.count ? "perfectReview" : "endReview") : "end\(score)")
            play([cue])
        } else {
            index += 1
            ask()
        }
    }
    func replay() {
        guard let card=current else {return}
        if open { ask() }
        else if graded {
            phase = .feedback
            play(["\(card.id)-1"])
        }
    }
    func setWait(_ seconds:Int) {
        guard [0,5,8,15,30].contains(seconds) else {return}
        history.wait = seconds
        save()
        if phase == .countdown {
            if seconds==0 { paused=false }
            startTimer(seconds:Double(seconds))
        }
    }
    func setRate(_ value:Double) { rate=value; player?.rate=Float(rate) }
    func toggle() {
        guard canPause else { return }
        if !paused {
            paused=true
            if let player {player.pause()}
            else {
                remaining = max(0.01, deadline-ProcessInfo.processInfo.systemUptime)
                clearTimer()
            }
        } else {
            paused=false
            if let player {
                player.play()
            } else {startTimer(seconds:remaining)}
        }
    }
    func stop() {
        cancelPlayback()
        phase = .idle
        paused = false
        if let token=activity {ProcessInfo.processInfo.endActivity(token);activity=nil}
    }
    private func clearTimer() {
        timer?.invalidate()
        timer = nil
    }
    private func cancelPlayback() {
        clearTimer()
        player?.stop()
        player=nil
        speaking=false
        remaining=0
        playlist=[]
    }
    private func play(_ keys:[String]) {
        cancelPlayback()
        playlist=keys
        paused=false
        playNext()
    }
    private func playNext() {
        player=nil
        speaking=false
        while !playlist.isEmpty {
            let url=folder.appendingPathComponent(playlist.removeFirst()+".m4a")
            do {
                let audio = try VoiceTrack(url:url,muted:quiet,rate:rate) { [weak self] track,ok in
                    guard let self, self.player === track else {return}
                    if !ok {self.silentFallback=true; self.playlist=[]}
                    self.playNext()
                }
                player=audio
                speaking=true
                audio.play()
                return
            } catch {}
            silentFallback=true
        }
        switch phase {
        case .prompt:
            phase = .countdown
            startTimer(seconds:Double(history.wait))
        case .feedback:
            phase = .interlude
            startTimer(seconds:silentFallback ? 6 : 2)
        case .summary:
            if let token=activity {ProcessInfo.processInfo.endActivity(token);activity=nil}
        default: break
        }
    }
    private func startTimer(seconds:Double) {
        clearTimer()
        remaining=seconds
        guard seconds>0, !paused else {return}
        deadline = ProcessInfo.processInfo.systemUptime + seconds
        let t=Timer(timeInterval:0.07,repeats:true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.paused else {return}
                self.remaining=max(0,self.deadline-ProcessInfo.processInfo.systemUptime)
                guard self.remaining <= 0 else {return}
                self.clearTimer()
                if self.phase == .countdown {self.answer(-1)}
                else if self.phase == .interlude {self.advance()}
            }
        }
        timer=t
        RunLoop.main.add(t,forMode:.common)
    }
}
