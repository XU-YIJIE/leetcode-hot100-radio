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
            if CommandLine.arguments.contains("设备检查") {
                let t = model.now
                let quiz=model.quiz
                quiz.begin(rate:2,retry:[104])
                await wait(0.2)
                check(model.now-t < 1.5 && quiz.open,"等待设备时仍能操作")
                quiz.toggle()
                check(quiz.paused,"等待设备时可以暂停")
                quiz.toggle()
                for _ in 0..<105 {
                    if quiz.phase == .countdown {break}
                    await wait(0.1)
                }
                check(quiz.phase == .countdown,"进入答题期")
                let fallback=quiz.silentFallback
                print(fallback ? "设备不可用，已自动切到文字答题" : "设备可用，语音播完进入答题")
                shot("设备检查")
                quiz.answer(quiz.current!.answer)
                check(quiz.score == 1 && quiz.graded,"选项可用")
                quiz.advance()
                check(quiz.phase == .summary,"可查看结果")
                model.leaveChallenge()
                model.playPause()
                await wait(3.6)
                check((model.isPlaying && model.position>1) || (model.alert != nil && !model.isPlaying),"电台输出或重试提示")
                print(model.alert ?? "静音输出设备测试通过")
                model.close()
                exit(0)
            }
            await wait(0.5)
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
            window.setContentSize(NSSize(width:1440,height:900))
            model.select(105,play:false)
            model.revealed=true
            await wait(0.4)
            shot("宽窗口")
            window.setContentSize(NSSize(width:1000,height:685))
            model.select(438,play:false)
            await wait(0.35)
            shot("中等窗口")
            // 同时验证普通播放进度和挑战记录互不覆盖。
            let game=model.quiz
            let originalID=model.item.id
            let originalTime=model.position
            check(game.ready,"挑战题库完整性")
            var deck=QuizHistory()
            for _ in 0..<10 {
                let ids=(0..<20).flatMap {_ in deck.draw(ids:model.ids)}
                check(Set(ids).count==100 && ids.count==100,"每二十局覆盖一百道题")
            }
            let clips=try! FileManager.default.contentsOfDirectory(at:game.folder,includingPropertiesForKeys:nil)
                .filter{$0.pathExtension=="m4a"}
            let names=Set(clips.map{$0.deletingPathExtension().lastPathComponent})
            let numbered=model.ids.flatMap {["\($0)-0","\($0)-1"]}
            let cues=["streak","intro","review","endListen","endReview","perfectReview"]
                + (1...5).flatMap {["right\($0)","wrong\($0)"]} + (0...5).map {"end\($0)"}
            check(names == Set(numbered+cues),"挑战音频与题号逐一对应")
            var seconds=0.0
            for url in clips {
                decode(url)
                let audio=try! AVAudioPlayer(contentsOf:url)
                audio.volume=0
                check(audio.duration > 0.48 && audio.duration < 30,"异常时长 \(url.lastPathComponent)")
                seconds += audio.duration
            }
            print("挑战语音",clips.count,"段，共",seconds,"秒")
            model.setRate(1)
            window.setContentSize(NSSize(width:1090,height:744))
            model.startChallenge()
            check(game.active && !model.isPlaying && game.open && game.round.count==5,"启动挑战")
            check(!game.silentFallback,"挑战音频可用")
            await wait(0.25)
            shot("挑战开场")
            let first = game.current!.answer
            @MainActor func press(_ number:UInt16,_ value:String) {
                let event=NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:[],timestamp:model.now,
                    windowNumber:window.windowNumber,context:nil,characters:value,
                    charactersIgnoringModifiers:value,isARepeat:false,keyCode:number)!
                NSApp.sendEvent(event)
            }
            press(first==0 ? 18:19,String(first+1))
            game.answer(1-first)
            check(game.score==1 && game.picks.count==1 && game.graded,"抢答只计一次")
            await wait(0.3)
            shot("挑战答对")
            press(36,"\r")
            check(game.index==1 && game.open,"回车前往下一题")
            game.answer(game.current!.answer)
            check(game.streak==2,"连对")
            game.advance()
            game.answer(1-game.current!.answer)
            check(game.streak==0 && game.score==2,"错误时连对清零")
            await wait(0.25)
            shot("挑战答错")
            game.advance()
            game.answer(-1)
            game.advance()
            game.answer(game.current!.answer)
            game.advance()
            check(game.phase == .summary && game.score==3 && game.skipped==1 && game.unanswered.count==2,"本局统计")
            check(game.history.rounds==1 && game.history.best==2,"历史纪录")
            await wait(0.25)
            shot("挑战成绩")
            let reviewIDs=game.unanswered
            game.begin(rate:1.25,retry:reviewIDs)
            for _ in reviewIDs {
                game.answer(game.current!.answer)
                game.advance()
            }
            check(game.history.review.isEmpty && game.history.rounds==1,"重练只清除已掌握题目")
            press(53,"\u{1B}")
            check(!game.active && originalID==model.item.id && abs(model.position-originalTime)<0.12 && !model.isPlaying,"回到普通播放")
            window.setContentSize(NSSize(width:850,height:588))
            game.begin(rate:1,retry:[64,1,560,142,34])
            await wait(0.24)
            shot("挑战小窗长题干")
            game.answer(game.current!.answer)
            game.advance()
            game.answer(1-game.current!.answer)
            await wait(0.28)
            shot("挑战小窗讲解")
            game.advance()
            for _ in 0..<3 {game.answer(game.current!.answer);game.advance()}
            await wait(0.28)
            shot("挑战小窗成绩")
            model.leaveChallenge()
            window.setContentSize(NSSize(width:1090,height:744))
            model.startChallenge(review:true)
            check(game.round.count==1 && game.current?.id==1,"待练入口")
            game.answer(0)
            game.advance()
            model.leaveChallenge()
            model.setRate(1.25)
            model.startChallenge()
            for _ in 0..<5 {
                game.answer(game.current!.answer)
                game.advance()
            }
            check(game.score == 5 && game.history.best==5 && game.phase == .summary,"满分与最高连对")
            await wait(0.4)
            shot("挑战满分")
            model.leaveChallenge(listenTo:42)
            check(model.item.id==42 && model.stage == .answer && model.isPlaying && !game.active,"从成绩页转到完整解法")
            model.playPause()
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
            let absent = Station(questions:model.questions,directory:directory,defaults:nil,muted:true)
            absent.playPause()
            check(absent.alert != nil && !absent.isPlaying, "损坏资源提示")
            model.setMode(.random)
            model.setRate(1)
            model.setGap(1)
            model.select(1)
            await wait(0.55)
            check(model.position>0.15 && model.isPlaying,"开始播放")
            model.playPause()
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
            model.select(3)
            await wait(0.32)
            let old=model.position
            model.startChallenge()
            check(game.open && !model.isPlaying,"开始挑战暂停电台")
            game.begin(rate:2,retry:[104,53])
            game.setWait(5)
            for _ in 0..<100 {
                if game.phase == .countdown {break}
                await wait(0.1)
            }
            check(game.phase == .countdown && game.seconds>=4 && !game.speaking,"读完选项才计时")
            game.toggle()
            let frozen=game.remaining
            await wait(0.45)
            check(game.paused && game.remaining==frozen,"抢答暂停")
            game.toggle()
            await wait(5.1)
            check(game.graded && game.picks == [-1] && game.score==0,"超时自动揭晓")
            game.toggle()
            check(game.paused && game.speaking,"反馈暂停")
            game.toggle()
            for _ in 0..<150 {
                if game.index == 1 {break}
                await wait(0.1)
            }
            check(game.index==1 && game.open,"讲解后自动换题")
            game.setWait(0)
            for _ in 0..<120 {
                if game.phase == .countdown {break}
                await wait(0.1)
            }
            check(game.phase == .countdown && game.picks.count==1 && game.remaining==0 && !game.canPause,"不限时等候")
            game.answer(game.current!.answer)
            game.replay()
            game.advance()
            check(game.phase == .summary && game.score==1 && !game.silentFallback,"重听不重复计分")
            model.leaveChallenge()
            check(model.item.id==3 && model.isPlaying && abs(old-model.position)<0.16,"正在收听时退出挑战恢复播放")
            model.playPause()
            let savedQuiz=Station(questions:model.questions,directory:model.directory,defaults:saved,muted:true)
            savedQuiz.startChallenge()
            savedQuiz.quiz.setWait(15)
            savedQuiz.quiz.answer(-1)
            let missed=savedQuiz.quiz.current!.id
            savedQuiz.close()
            let nextTime=Station(questions:model.questions,directory:model.directory,defaults:saved,muted:true)
            check(nextTime.quiz.history.review.contains(missed) && nextTime.quiz.history.wait==15 && nextTime.item.id==94,"重启恢复待练记录和上次电台进度")
            print("挑战计时、五题计分、跳过、自动换题、回听、复练、恢复均已通过")

            model.close()
            print("播放、暂停、变速、跳转、思考、自动讲解、换题、历史、循环和本机进度自检通过")
            exit(0)
        }
    }
}
