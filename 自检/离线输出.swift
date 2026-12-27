#if OFFLINE
import AVFoundation

/// 仅供离线自检。沿用系统的文件解析，模拟设备时钟与播放完成通知。
final class OfflineOutput: AVAudioPlayer, @unchecked Sendable {
    private var timer: DispatchWorkItem?
    private var anchor: Double?
    private var cursor = 0.0
    private var speed: Float = 1
    override var isPlaying: Bool {anchor != nil && currentTime < duration}
    override var rate: Float {
        get {speed}
        set {
            cursor = currentTime
            speed=newValue
            if anchor != nil { _=play() }
        }
    }
    override var currentTime: TimeInterval {
        get { min(duration, cursor + (anchor.map{(ProcessInfo.processInfo.systemUptime-$0)*Double(speed)} ?? 0)) }
        set { cursor=newValue }
    }
    override func prepareToPlay() -> Bool {true}
    override func play() -> Bool {
        timer?.cancel()
        anchor=ProcessInfo.processInfo.systemUptime
        let work=DispatchWorkItem { [weak self] in
            guard let self else {return}
            self.delegate?.audioPlayerDidFinishPlaying?(self,successfully:true)
        }
        timer=work
        DispatchQueue.main.asyncAfter(deadline:.now()+(duration-cursor)/Double(speed),execute:work)
        return true
    }
    override func stop() {
        timer?.cancel()
        timer=nil
        anchor=nil
    }
}
#endif
