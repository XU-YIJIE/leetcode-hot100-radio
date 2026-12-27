import SwiftUI

private let winGreen = Color(0x087457)
private let missRed = Color(0xBB3E52)

private struct AnswerStyle: ButtonStyle {
    let fill: Color
    let line: Color
    let enabled: Bool
    @State private var hover = false
    @Environment(\.accessibilityReduceMotion) private var reduce
    func makeBody(configuration:Configuration) -> some View {
        let shape=RoundedRectangle(cornerRadius:17,style:.continuous)
        return configuration.label.background(shape.fill(fill))
            .overlay(shape.stroke(hover && enabled ? Color.blueInk : line,lineWidth:1.6))
            .contentShape(shape)
            .scaleEffect(!reduce && configuration.isPressed ? 0.986 : 1)
            .onHover {hover=$0}
    }
}

/// 只在一局全对时播放一次，开启减弱动态效果时保留静态奖章。
private struct GoldenMic: View {
    let small: Bool
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var start=Date()
    @State private var finished=false
    var body: some View {
        Image(systemName:"mic.fill").font(.cn(small ? 32:42,.bold))
            .foregroundStyle(Color(0x8D4A03))
            .frame(width:small ? 67:84,height:small ? 67:84)
            .background(LinearGradient(colors:[Color(0xFFF2B6),Color(0xFFBD35)],
                startPoint:.topLeading,endPoint:.bottomTrailing),in:Circle())
            .overlay(Circle().stroke(Color(0xE39C21),lineWidth:2))
            .overlay {
                if !reduce && !finished {
                    TimelineView(.animation(minimumInterval:1.0/30)) { frame in
                        Canvas { context, size in
                            let t=max(0,frame.date.timeIntervalSince(start))
                            let colors=[Color(0xF1AA13),.blueInk,winGreen,Color(0xFF7946)]
                            for i in 0..<24 {
                                var c=context
                                let a=Double(i)*Double.pi/12
                                let speed=Double(44+(i*19)%60)
                                let distance=36+speed*t
                                c.translateBy(x:size.width/2+min(small ? 46:54,distance*cos(a)),
                                              y:size.height/2+distance*sin(a)-70*t+115*t*t)
                                c.opacity=min(1,max(0,(1.15-t)*2))
                                c.rotate(by:.radians(a+5*t))
                                let chip=Path(roundedRect:CGRect(x:-2,y:-4,width:4,height:8),cornerRadius:1.5)
                                c.fill(chip,with:.color(colors[i%colors.count]))
                            }
                        }
                    }
                    .frame(width:275,height:330).allowsHitTesting(false)
                    .task {
                        try? await Task.sleep(for:.milliseconds(1200))
                        finished=true
                    }
                }
            }.accessibilityLabel("金话筒")
    }
}

struct ChallengeView: View {
    let station: Station
    let size: CGSize
    private var quiz: Quiz {station.quiz}
    private var small: Bool {size.height < 686 || size.width < 920}
    private var side: CGFloat {max(small ? 37 : 61, (size.width-976)/2)}
    private var isSummary: Bool {quiz.phase == .summary}
    @Environment(\.accessibilityReduceMotion) private var reduce

    private func tally(_ index:Int) -> some View {
        let completed = quiz.picks.indices.contains(index)
        let live = !completed && index == quiz.index
        let ok = quiz.correct(index)
        let skipped = completed && quiz.picks[index] == -1
        let color:Color = completed ? (ok ? winGreen : (skipped ? .secondaryInk : missRed)) : .blueInk
        return ZStack {
            Circle().fill(completed || live ? color : Color.white.opacity(0.74))
            if completed {
                Image(systemName:ok ? "checkmark" : (skipped ? "minus" : "xmark"))
                    .font(.cn(13,.bold)).foregroundStyle(.white)
            } else {
                Text("\(index+1)").font(.cn(14,.bold)).foregroundStyle(live ? Color.white : .secondaryInk)
            }
        }
        .frame(width:30,height:30)
        .overlay(Circle().stroke(live ? color.opacity(0.24) : .clear,lineWidth:5))
        .accessibilityElement(children:.ignore)
        .accessibilityLabel("第 \(index+1) 题，" + (completed ? (ok ? "正确" : (skipped ? "未答":"错误")) : (live ? "当前题目":"待答")))
    }
    private var top: some View {
        ZStack {
            HStack(spacing:10) {
                BrandMark().frame(width:32,height:32)
                Text(quiz.isReview ? "挑战复习" : "五题挑战").font(.cn(19,.bold))
                Spacer()
                Button { station.leaveChallenge() } label: {
                    HStack(spacing:6) {
                        Image(systemName:"arrow.left").font(.cn(12,.semibold))
                        Text("回到电台").font(.cn(14,.medium))
                    }.padding(.horizontal,12).frame(height:32).foregroundStyle(Color(0x3C4874))
                        .background(.white.opacity(0.72),in:Capsule())
                }.buttonStyle(TouchStyle(radius:16)).help("退出挑战，返回原来的电台进度")
            }
            if !isSummary {
                HStack(spacing:10) {
                    ForEach(quiz.round.indices,id:\.self) { i in
                        if i>0 { Capsule().fill(Color(0xBDC7ED)).frame(width:small ? 10 : 18,height:2.5) }
                        tally(i)
                    }
                }
            }
        }
        .padding(.top,small ? 32 : 37).padding(.bottom,small ? 4 : 12)
    }
    private func label(_ icon:String,_ title:String,_ color: Color = .blueInk) -> some View {
        HStack(spacing:6) {
            Image(systemName:icon).font(.cn(14,.semibold)).accessibilityHidden(true)
            Text(title).font(.cn(14,.semibold)).monospacedDigit()
        }.foregroundStyle(color).fixedSize()
    }
    private func masthead(_ card:QuizCard) -> some View {
        HStack(alignment:.center,spacing:10) {
            VStack(alignment:.leading,spacing:small ? 10 : 15) {
                HStack(spacing:11) {
                    Text("第 \(card.id) 题").foregroundStyle(Color.blueInk)
                    Rectangle().fill(Color(0xA6B2DE)).frame(width:1,height:13)
                    Text(quiz.titles[card.id] ?? "").foregroundStyle(Color(0x505E88))
                        .lineLimit(1).minimumScaleFactor(0.85)
                }.font(.cn(15,.semibold))
                Text(card.challenge).font(.cn(small ? 23 : 27,.semibold)).lineSpacing(6)
                    .lineLimit(4).minimumScaleFactor(0.75)
                    .fixedSize(horizontal:false,vertical:true)
                    .frame(maxWidth:.infinity,alignment:.leading)
                    .accessibilityAddTraits(.isHeader)
            }.frame(maxWidth:.infinity,alignment:.leading)
            RadioArt().frame(width:small ? 181 : 242)
                .rotationEffect(.degrees(reduce ? 0 : (quiz.graded ? (quiz.correct(quiz.index) ? 8 : -4) : 0)))
                .animation(reduce ? nil : .spring(duration:0.44,bounce:0.3),value:quiz.graded)
        }
        .frame(height:small ? 149 : 191)
    }
    private func option(_ card:QuizCard,_ i:Int) -> some View {
        let selected = quiz.pick == i
        let correct = quiz.graded && card.answer == i
        let incorrect = selected && !correct
        let color:Color = correct ? winGreen : (incorrect ? missRed : .blueInk)
        let text = card.options[i]
        let state = correct ? "正确选项" : (incorrect ? "选择错误" : "")
        return Button { quiz.answer(i) } label: {
            HStack(spacing:small ? 10 : 14) {
                ZStack {
                    RoundedRectangle(cornerRadius:10,style:.continuous)
                        .fill(quiz.graded && (correct || incorrect) ? color : Color(0xE4E9FF))
                    if correct || incorrect {
                        Image(systemName:correct ? "checkmark":"xmark").font(.cn(16,.bold)).foregroundStyle(.white)
                    } else {
                        Text("\(i+1)").font(.cn(17,.bold)).foregroundStyle(Color.blueInk)
                    }
                }
                .frame(width:35,height:35)
                Text(text).font(.cn(small ? 17 : 19,.semibold))
                    .foregroundStyle(correct || incorrect ? color : Color.ink)
                    .multilineTextAlignment(.leading).lineLimit(2).minimumScaleFactor(0.8)
                    .frame(maxWidth:.infinity,alignment:.leading)
            }.padding(.horizontal,small ? 15 : 21)
                .frame(maxWidth:.infinity).frame(height:small ? 76 : 90)
        }
        .buttonStyle(AnswerStyle(fill:correct ? Color(0xEDFAF4) : (incorrect ? Color(0xFFF2F2) : Color(0xF8F9FF)),
                                 line:correct || incorrect ? color : Color(0xD3DAF5),enabled:quiz.open))
        .disabled(!quiz.open)
        .accessibilityLabel("选项 \(i+1)，\(text)" + state)
    }
    private var liveStatus: String {
        if quiz.paused {return "已暂停"}
        if quiz.phase == .prompt {return "正在读题，可以抢答"}
        if quiz.history.wait == 0 {return "不限时，想好再选"}
        return "还剩 \(quiz.seconds) 秒"
    }
    private func feedback(_ card:QuizCard) -> some View {
        VStack(alignment:.leading,spacing:small ? 10 : 13) {
            if quiz.open {
                HStack {
                    label(quiz.paused ? "pause.fill" : (quiz.phase == .countdown ? "timer":"waveform"), liveStatus)
                    Spacer()
                    label("checkmark.circle.fill","答对 \(quiz.score) 题",winGreen)
                    if quiz.streak > 1 {
                        label("flame.fill","连对 \(quiz.streak) 题",Color(0xAB5507)).padding(.leading,8)
                    }
                }
                GeometryReader { geo in
                    let fraction = quiz.phase == .countdown && quiz.history.wait > 0 ? quiz.remaining / Double(quiz.history.wait) : 1
                    Capsule().fill(Color(0xE8ECF8))
                        .overlay(alignment:.leading) {
                            Capsule().fill(quiz.phase == .countdown && quiz.history.wait>0 && quiz.remaining < 3 ? Color(0xE79818) : Color.blueInk)
                                .frame(width:geo.size.width*max(0,min(1,fraction)))
                        }
                }.frame(height:6)
                Text(quiz.history.wait==0 ? "按 1 或 2 作答，也可以点「听答案」。" : "按 1 或 2 作答。读完选项再计时，不选也能听答案。")
                    .foregroundStyle(Color.secondaryInk).font(.cn(14))
            } else {
                let won=quiz.correct(quiz.index)
                let text=won ? (quiz.streak>1 ? "连对 \(quiz.streak) 题！" : "答对了！") : (quiz.pick == -1 ? "这题先听答案" : "这题选反了")
                HStack {
                    label(won ? "checkmark.seal.fill" : (quiz.pick == -1 ? "headphones":"arrow.counterclockwise.circle.fill"),text,won ? winGreen : .blueInk)
                    Text("正确选项是 \(card.answer+1)").font(.cn(14,.semibold)).foregroundStyle(Color.secondaryInk)
                    Spacer()
                    Text(quiz.paused ? "已暂停" : (quiz.phase == .interlude ? "\(quiz.seconds) 秒后继续" : "正在讲解"))
                        .font(.cn(13,.medium)).foregroundStyle(Color.secondaryInk)
                }
                Text(card.why).font(.cn(small ? 16 : 18)).lineSpacing(small ? 4 : 6).fixedSize(horizontal:false,vertical:true)
            }
            if quiz.silentFallback {
                Text("部分音频无法播放，仍可看文字作答。").font(.cn(13)).foregroundStyle(missRed)
            }
        }.frame(maxWidth:.infinity,alignment:.topLeading)
    }
    private func choice(_ title:String,_ selected:Bool,action:@escaping()->Void) -> some View {
        Button(action:action) { if selected {Label(title,systemImage:"checkmark")} else {Text(title)} }
    }
    private func primary(_ title:String,_ icon:String,action:@escaping()->Void) -> some View {
        Button(action:action) {
            HStack(spacing:8) {
                Text(title)
                Image(systemName:icon).font(.cn(13,.semibold))
            }.font(.cn(15,.semibold)).foregroundStyle(.white)
                .padding(.horizontal,21).frame(height:42)
                .background(Color.blueInk,in:Capsule())
        }.buttonStyle(TouchStyle(radius:21)).accessibilityLabel(title)
    }
    private var controls: some View {
        HStack(spacing:small ? 12 : 20) {
            Button {quiz.toggle()} label: {
                label(quiz.paused ? "play.fill" : "pause.fill",quiz.paused ? "继续":"暂停")
                    .padding(.horizontal,9).frame(height:37)
            }.buttonStyle(TouchStyle()).disabled(!quiz.canPause).help("空格键")
            Button {quiz.replay()} label: {
                label("arrow.counterclockwise",quiz.open ? "重听问题" : "重听讲解",.secondaryInk)
                    .padding(.horizontal,8).frame(height:37)
            }.buttonStyle(TouchStyle())
            Menu {
                Text("选项读完后的答题时间")
                ForEach([5,8,15,30,0],id:\.self) { n in
                    choice(n==0 ? "不限时" : "\(n) 秒", n==quiz.history.wait) {quiz.setWait(n)}
                }
            } label: {
                label("timer",quiz.history.wait == 0 ? "不限时" : "\(quiz.history.wait) 秒",.secondaryInk)
            }.menuStyle(.borderlessButton).fixedSize().help("调整答题时间")
            Menu {
                Text("本局语速")
                ForEach([0.75,1,1.15,1.25,1.5,1.75,2],id:\.self) { speed in
                    choice(String(format:"%g 倍",speed),quiz.rate==speed){quiz.setRate(speed)}
                }
            } label: {
                Text(String(format:"%g 倍",quiz.rate)).font(.cn(14,.semibold))
            }.menuStyle(.borderlessButton).fixedSize().help("调整本局语速")
            Spacer()
            if quiz.open {
                primary("听答案","headphones"){quiz.answer(-1)}
            } else {
                primary(quiz.index+1==quiz.round.count ? "看成绩" : "下一题","arrow.right"){quiz.advance()}
            }
        }
    }
    private func questionPage(_ card:QuizCard) -> some View {
        VStack(spacing:0) {
            VStack(spacing:0) {
                top
                masthead(card)
            }.padding(.horizontal,side).frame(maxWidth:.infinity)
                .background(CoverBackground())
            VStack(alignment:.leading,spacing:0) {
                Spacer(minLength:small ? 17 : 25)
                HStack(spacing:17) { option(card,0);option(card,1) }
                Spacer(minLength:small ? 17 : 26)
                feedback(card).frame(minHeight:small ? 96 : 112,alignment:.top)
                Spacer(minLength:8)
                Rectangle().fill(Color.rule).frame(height:1)
                controls.padding(.vertical,small ? 15 : 23)
            }.padding(.horizontal,side)
        }.background(.white)
    }
    private func reviewRow(_ q:QuizCard, pick:Int) -> some View {
        let correct = pick == q.answer
        let skipped = pick == -1
        let color:Color = correct ? winGreen : (skipped ? .secondaryInk:missRed)
        return HStack(spacing:13) {
            Image(systemName:correct ? "checkmark.circle.fill" : (skipped ? "minus.circle" : "xmark.circle.fill"))
                .font(.cn(16,.semibold)).foregroundStyle(color).accessibilityHidden(true)
            Text(correct ? "答对" : (skipped ? "未答":"答错")).font(.cn(14,.medium)).foregroundStyle(color)
            Text("第 \(q.id) 题").font(.cn(13)).monospacedDigit().frame(width:80,alignment:.trailing)
                .foregroundStyle(Color.secondaryInk)
            Text(quiz.titles[q.id] ?? "").font(.cn(15,.medium)).lineLimit(1)
            Spacer()
            Button { station.leaveChallenge(listenTo:q.id) } label: {
                label("headphones","听完整解法").frame(height:32).padding(.horizontal,9)
            }.buttonStyle(TouchStyle())
        }.frame(height:small ? 43 : 51)
    }
    private var summary: some View {
        VStack(spacing:0) {
            VStack(spacing:0) {
                top
                HStack(spacing:22) {
                    if !quiz.isReview && quiz.score == 5 {
                        GoldenMic(small:small)
                    } else {
                        Image(systemName:quiz.score == quiz.round.count ? "checkmark.seal.fill" : "flag.checkered")
                            .font(.cn(small ? 46:62,.medium))
                            .foregroundStyle(quiz.score == quiz.round.count ? winGreen : .blueInk)
                            .accessibilityHidden(true)
                    }
                    VStack(alignment:.leading,spacing:9) {
                        HStack(spacing:11) {
                            Text(quiz.summaryTitle).font(.cn(small ? 27:32,.bold))
                            if !quiz.isReview && quiz.score == 5 {
                                Text("获得金话筒").font(.cn(14,.semibold)).foregroundStyle(Color(0x864805))
                                    .padding(.horizontal,12).padding(.vertical,6)
                                    .background(Color(0xFFF1C6),in:Capsule())
                            }
                        }
                        Text("答对 \(quiz.score) / \(quiz.round.count) 题    ·    历史最高连对 \(quiz.history.best) 题")
                            .font(.cn(15,.medium)).foregroundStyle(Color(0x434E7C))
                    }
                    Spacer()
                    RadioArt().frame(width:small ? 161 : 215)
                }.frame(height:small ? 125:170)
            }.padding(.horizontal,side).background(CoverBackground())
            VStack(spacing:0) {
                Spacer(minLength:10)
                // 复练时题数会变，旧行只读取本局的快照。
                let results = Array(zip(quiz.round,quiz.picks))
                ForEach(results,id:\.0.id) { pair in
                    reviewRow(pair.0,pick:pair.1)
                    if pair.0.id != results.last?.0.id {Rectangle().fill(Color.rule).frame(height:1)}
                }
                Spacer(minLength:10)
                HStack(spacing:15) {
                    if quiz.speaking {
                        Button {quiz.toggle()} label: {
                            label(quiz.paused ? "play.fill":"pause.fill",quiz.paused ? "继续播报" : "暂停播报",.secondaryInk)
                                .frame(height:32).padding(.horizontal,5)
                        }.buttonStyle(TouchStyle())
                    }
                    Spacer()
                    if !quiz.unanswered.isEmpty {
                        Button {quiz.begin(rate:quiz.rate,retry:quiz.unanswered.shuffled())} label: {
                            label("arrow.clockwise","再练这 \(quiz.unanswered.count) 题")
                                .padding(.horizontal,17).frame(height:42)
                                .background(Color(0xEBEEFF),in:Capsule())
                        }.buttonStyle(TouchStyle(radius:21))
                    }
                    primary("再来五题","bolt.fill") {quiz.begin(rate:quiz.rate)}
                }.padding(.bottom,small ? 19 : 28)
            }.padding(.horizontal,side)
        }.background(.white)
    }
    var body: some View {
        Group {
            if isSummary {summary}
            else if let current=quiz.current {questionPage(current)}
        }.frame(maxWidth:.infinity,maxHeight:.infinity)
    }
}
