import Foundation
import SwiftUI
import AppKit
import AVFoundation

private final class TestRecords: UserDefaults {
    private var memory = [String: Data]()
    override func set(_ value: Any?, forKey key: String) { memory[key] = value as? Data }
    override func data(forKey key:String) -> Data? {memory[key]}
}
extension RadioApp {
    func runChecks() {
        let directory = URL(fileURLWithPath: CommandLine.arguments[1],isDirectory:true)
        func check(_ condition: Bool, _ what:String) {
            guard condition else {
                print("失败",what,model.stage,model.position,model.isPlaying,model.alert ?? "")
                exit(3)
            }
        }
        func wait(_ seconds: Double) async {
            try? await Task.sleep(nanoseconds:UInt64(seconds*1_000_000_000))
        }
        func decode(_ url:URL) {
            do {
                let f=try AVAudioFile(forReading:url)
                let buffer=AVAudioPCMBuffer(pcmFormat:f.processingFormat,frameCapacity:32768)!
                var frames:Int64=0
                var peak:Float=0
                repeat {
                    try f.read(into:buffer,frameCount:AVAudioFrameCount(min(32768,f.length-frames)))
                    frames += Int64(buffer.frameLength)
                    if let data=buffer.floatChannelData?[0] {
                        for i in stride(from:0,to:Int(buffer.frameLength),by:64) { peak=max(peak,abs(data[i])) }
                    }
                } while frames < f.length && buffer.frameLength>0
                check(abs(frames-f.length)<2048 && peak>0.018,"解码异常 " + url.lastPathComponent)
            } catch { check(false,"无法解码 " + url.lastPathComponent + String(describing:error)) }
        }
        func shot(_ name:String) {
            window.displayIfNeeded()
            let view = window.contentView!
            let b = view.bounds
            let bitmap = view.bitmapImageRepForCachingDisplay(in:b)!
            view.cacheDisplay(in:b,to:bitmap)
            let png = bitmap.representation(using:.png,properties:[:])!
            try! png.write(to:directory.appendingPathComponent(name + ".png"))
        }
        Task { @MainActor in
            window.orderBack(nil)
            model.select(42,play:false)
            window.makeFirstResponder(window)
            let menu=NSApp.mainMenu?.item(withTitle:"播放")?.submenu
            check(menu?.items.map(\.keyEquivalent) == ["p","[","]","r","j","d"],"电台播放菜单")
            check(model.record.mode == .random && model.record.pauseSeconds == 5,"默认随机连播与五秒思考")
            if CommandLine.arguments.contains("设备检查") {
                let began = model.now
                model.playPause()
                await wait(0.25)
                check(model.now-began < 1.5,"等待音频输出时界面仍能响应")
                model.playPause()
                check(!model.isPlaying,"等待输出时允许暂停")
                model.playPause()
                await wait(3.6)
                check((model.isPlaying && model.position>1) || (model.alert != nil && !model.isPlaying),"能播放或有重试提示")
                print(model.alert ?? "设备静音输出正常")
                model.close()
                exit(0)
            }
            await wait(0.5)
            check(model.item.sample.input.contains("[3, 0, 1, 3]") && model.item.sample.output == "5","接雨水题例")
            shot("默认")
            model.select(34,play:false)
            await wait(0.3)
            shot("长标题")
            model.jumpToAnswer()
            await wait(0.4)
            shot("解法")
            model.playPause()
            window.setContentSize(NSSize(width:850,height:588))
            model.select(34,play:false)
            model.setRate(1.25)
            model.setGap(15)
            await wait(0.35)
            shot("小窗口")
            model.select(4,play:false)
            model.jumpToAnswer()
            await wait(0.4)
            model.playPause()
            shot("小窗口解法")
            model.select(51,play:false)
            await wait(0.3)
            shot("多行题例")
            model.revealed = true
            await wait(0.3)
            shot("多行解法")
            model.revealed = false
            await wait(0.3)
            shot("多行题例返回")
            window.setContentSize(NSSize(width:1440,height:900))
            model.select(105,play:false)
            model.revealed=true
            await wait(0.4)
            shot("宽窗口")
            window.setContentSize(NSSize(width:1000,height:685))
            model.select(438,play:false)
            await wait(0.35)
            shot("中等窗口")
            window.orderOut(nil)
            print("窗口截图完成")
            if CommandLine.arguments.contains("只截图") { exit(0) }
            var record=ListeningRecord()
            for _ in 0..<10 {
                var picks=Set<Int>()
                let before = record.current
                for i in 0..<100 {
                    record.next(model.ids)
                    if i==0 {check(record.current != before,"换轮紧邻重复")}
                    picks.insert(record.current)
                }
                check(picks.count==100,"一轮无重复")
            }
            let current = record.current
            record.back()
            check(record.current != current,"返回上一题")
            record.next(model.ids)
            check(record.current == current,"恢复历史")
            print("一千次随机抽题和历史记录通过")
            var total:Double=0
            let regular = try! NSRegularExpression(pattern:"[A-Za-z]")
            for q in model.questions {
                check([q.sample.input,q.sample.output,q.sample.explanation].allSatisfy { !$0.isEmpty }, "题例完整 \(q.id)")
                let text=[q.title,q.topic,q.level,q.prompt,q.example,q.solution,q.cost].joined()
                check(regular.numberOfMatches(in:text,range:NSRange(text.startIndex...,in:text))==0,"中文检查")
                for part in 0...1 {
                    decode(model.directory.appendingPathComponent("\(q.id)-\(part).m4a"))
                    let a = try! AVAudioPlayer(contentsOf:model.directory.appendingPathComponent("\(q.id)-\(part).m4a"))
                    a.volume = 0
                    check(a.duration>5 && abs(a.duration-q.clips[part].seconds)<0.15,"音频长度异常 \(q.id)")
                    check(q.clips[part].wave.max() ?? 0 > 65,"波形异常")
                    total+=a.duration
                }
            }
            print("全部两百段音频匹配，总时长",total,"秒")
            print("开始本机记录回读")
            let saved=TestRecords()
            let copy=Station(questions:model.questions,directory:model.directory,defaults:saved,muted:true)
            copy.select(94,play:false)
            copy.favorite(94)
            copy.setRate(1.5)
            copy.setGap(30)
            copy.seek(to:15.5)
            copy.close()
            let restored=Station(questions:model.questions,directory:model.directory,defaults:saved,muted:true)
            check(restored.item.id==94 && restored.isFavorite && restored.record.pauseSeconds==30 && restored.position==15.5 && restored.rate==1.5,"进度与偏好恢复")
            let legacyStore = TestRecords()
            var legacy = ListeningRecord()
            legacy.current = 94
            legacy.favorites = [94]
            legacy.completed = [42]
            legacy.rate = 1.25
            let q = restored.item
            let old = q.originalSeconds
            for (phase, before, after) in [(Stage.prompt, old[0]/2, q.promptTime/2),
                                          (.thinking, old[0], q.promptTime),
                                          (.answer, old[0]+old[1]/2, q.promptTime+q.clips[1].seconds/2),
                                          (.finished, old[0]+old[1], q.length)] {
                legacy.playhead = before
                legacy.savedStage = phase
                legacy.remaining = phase == .thinking ? 2.5 : 0
                legacyStore.set(try! JSONEncoder().encode(legacy), forKey:"热题电台.播放记录.一")
                let updated = Station(questions:model.questions,directory:model.directory,defaults:legacyStore,muted:true)
                check(updated.stage == phase && abs(updated.position-after)<0.001 && updated.remaining == legacy.remaining, "换录音后保留原段落进度")
                check(updated.item.id == 94 && updated.isFavorite && updated.record.completed.contains(42) && updated.rate == 1.25, "继承旧版收藏和偏好")
                updated.close()
                let reopened = Station(questions:model.questions,directory:model.directory,defaults:legacyStore,muted:true)
                check(reopened.position == updated.position, "再次启动不重复换算")
            }
            print("换录音后，旧版四种播放状态、收藏和偏好恢复通过")
            let absent = Station(questions:model.questions,directory:directory,defaults:nil,muted:true)
            absent.playPause()
            check(absent.alert != nil && !absent.isPlaying, "损坏资源提示")
            model.setMode(.random)
            model.setRate(1)
            model.setGap(1)
            model.select(1,play:false)
            @MainActor func space() {
                let event=NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:[],timestamp:model.now,
                    windowNumber:window.windowNumber,context:nil,characters:" ",
                    charactersIgnoringModifiers:" ",isARepeat:false,keyCode:49)!
                NSApp.sendEvent(event)
            }
            space()
            await wait(0.55)
            check(model.position>0.15 && model.isPlaying,"开始播放")
            space()
            let head=model.position
            await wait(0.22)
            check(!model.isPlaying && abs(head-model.position)<0.1,"暂停")
            model.playPause()
            await wait(0.45)
            check(model.isPlaying && model.position>head+0.08,"继续播放")
            model.seek(to:model.item.promptTime-0.35)
            await wait(0.78)
            check(model.stage == .thinking,"题干转入思考")
            model.playPause()
            let t=model.remaining
            await wait(0.35)
            check(model.remaining == t,"思考暂停")
            model.playPause()
            await wait(1.15)
            check(model.stage == .answer && model.revealed && model.isPlaying,"自动开始解法")
            model.seek(to:model.item.length-0.45)
            await wait(1)
            check(model.item.id != 1 && model.isPlaying && model.stage == .prompt && model.record.completed.contains(1),"听完自动换题")
            model.previous()
            check(model.item.id==1,"上一题")
            model.setGap(0)
            model.replay()
            model.seek(to:model.item.promptTime-0.35)
            await wait(0.88)
            check(model.stage == .answer && model.isPlaying,"零秒直接听讲解")
            model.setMode(.once)
            model.seek(to:model.item.length-0.32)
            await wait(0.85)
            check(model.hasEnded && !model.isPlaying,"播完停止")
            model.setMode(.ordered)
            model.next()
            check(model.item.id==49,"按顺序下一题")
            model.setMode(.repeatOne)
            model.jumpToAnswer()
            model.seek(to:model.item.length-0.32)
            await wait(0.85)
            check(model.isPlaying && model.item.id==49 && model.stage == .prompt,"单题循环")
            model.setMode(.random)
            for _ in 0..<12 {model.next()}
            let id = model.item.id
            await wait(0.6)
            check(model.item.id==id && model.position>0.1 && model.alert == nil,"快速切换")
            model.close()
            print("播放、暂停、变速、跳转、思考、自动讲解、换题、历史、循环和本机进度自检通过")
            exit(0)
        }
    }
}
