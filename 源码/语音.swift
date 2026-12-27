import Foundation
@preconcurrency import AVFoundation

/// 有些音频设备在合盖后会等十几秒才返回失败。只在后台队列启动输出。
/// 启动过程中用户可随时暂停或换题，过期的请求保持静音，不能抢回播放器。
@MainActor final class VoiceTrack: NSObject, AVAudioPlayerDelegate {
    private static let queue = DispatchQueue(label:"local.radio.output",qos:.userInitiated)
    #if CHECK && OFFLINE
    private typealias Output = OfflineOutput
    #else
    private typealias Output = AVAudioPlayer
    #endif
    private let url: URL
    private let muted: Bool
    private var output: Output?
    private var launch: DispatchWorkItem?
    private var endCheck: Timer?
    private var generation = 0
    private var startTime: TimeInterval
    var rate: Float {didSet {output?.rate = rate}}
    var currentTime: TimeInterval {output?.currentTime ?? startTime}
    private let completion: (VoiceTrack,Bool) -> Void

    init(url:URL, muted:Bool, rate:Double, offset:Double = 0,
         completion:@escaping (VoiceTrack,Bool) -> Void) throws {
        guard FileManager.default.isReadableFile(atPath:url.path) else {throw CocoaError(.fileReadNoSuchFile)}
        self.url=url
        self.muted=muted
        self.rate=Float(rate)
        self.startTime=offset
        self.completion=completion
        super.init()
    }

    func play() {
        guard launch == nil && output == nil else {return}
        generation += 1
        let token = generation
        let speed = rate, offset = startTime, source = url
        let task = DispatchWorkItem { [weak self] in
            do {
                let audio = try Output(contentsOf:source)
                audio.enableRate = true
                audio.rate = speed
                audio.volume = 0
                if offset > 0 {audio.currentTime = offset}
                audio.delegate = self
                guard audio.prepareToPlay(), audio.play() else {throw CocoaError(.fileReadUnknown)}
                DispatchQueue.main.async { [weak self] in
                    guard let self, self.generation == token else {audio.stop(); return}
                    self.launch=nil
                    self.output=audio
                    if speed != self.rate {audio.rate=self.rate}
                    if !self.muted {audio.volume=1}
                    self.watchEnd(token)
                }
            } catch {
                DispatchQueue.main.async { [weak self] in self?.unableToStart(token) }
            }
        }
        launch=task
        Self.queue.async(execute:task)
        DispatchQueue.main.asyncAfter(deadline:.now()+3) { [weak self] in self?.unableToStart(token) }
    }
    // 部分设备关闭输出时不会发送结束通知，避免连播或答题一直卡在朗读阶段。
    private func watchEnd(_ token:Int) {
        let timer=Timer(timeInterval:0.35,repeats:true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.generation==token, let audio=self.output, !audio.isPlaying else {return}
                let ended=audio.currentTime < 0.05 || audio.duration-audio.currentTime < 0.15
                self.stop()
                self.completion(self,ended)
            }
        }
        endCheck=timer
        RunLoop.main.add(timer,forMode:.common)
    }
    private func unableToStart(_ token:Int) {
        guard generation==token, launch != nil else {return}
        stop()
        completion(self,false)
    }
    func pause() {
        startTime = currentTime
        stop()
    }
    func stop() {
        generation += 1
        endCheck?.invalidate()
        endCheck=nil
        launch?.cancel()
        launch=nil
        output?.delegate=nil
        output?.stop()
        output=nil
    }
    nonisolated func audioPlayerDidFinishPlaying(_ player:AVAudioPlayer,successfully ok:Bool) {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.output === player else {return}
            self.stop()
            self.completion(self,ok)
        }
    }
    nonisolated func audioPlayerDecodeErrorDidOccur(_ player:AVAudioPlayer,error:Error?) {
        audioPlayerDidFinishPlaying(player,successfully:false)
    }
}
