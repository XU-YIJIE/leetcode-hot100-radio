import SwiftUI
import AppKit

/// 读取正在播报的那一段语音的波形，停顿时收回电波。
private struct PlayingRadio: View {
    let model: Station
    @Environment(\.accessibilityReduceMotion) private var reduce
    private var signal: CGFloat {
        guard !reduce, model.isPlaying, !model.isThinking else {return 0}
        let answer = model.stage == .answer
        let clip = model.item.clips[answer ? 1:0]
        let elapsed = max(0,model.position - (answer ? model.item.promptTime:0))
        let step = min(clip.wave.count-1,Int(elapsed/clip.seconds*Double(clip.wave.count)))
        return CGFloat(clip.wave[step])/100
    }
    var body: some View {
        RadioArt(signal:signal)
    }
}

struct QuestionCover: View {
    let model: Station
    let inset: CGFloat
    let compact: Bool
    var q: Question { model.item }
    private var coverTitle: String {
        switch q.id {
        case 34: return "在排序数组中查找元素的\n第一个和最后一个位置"
        case 105: return "从前序与中序遍历序列\n构造二叉树"
        case 438: return "找到字符串中所有\n字母异位词"
        default: return q.title
        }
    }
    private func tag(_ icon: String,_ title: String,filled: Bool = false) -> some View {
        HStack(spacing:6) {
            Image(systemName:icon).foregroundStyle(filled ? Color(0xBE7300) : Color(0x39468B))
            Text(title)
        }
        .font(.cn(13,.medium))
        .foregroundStyle(Color(0x354171))
        .padding(.horizontal,13).frame(height:32)
        .background(.white.opacity(0.76),in:Capsule())

    }
    var body: some View {
        HStack(alignment:.center,spacing:4) {
            VStack(alignment:.leading,spacing:0) {
                HStack(spacing:11) {
                    Text("第 \(q.id) 题").font(.cn(15,.semibold)).foregroundStyle(Color.blueInk)
                    Rectangle().fill(Color(0xBBC3DE)).frame(width:1,height:12)
                    Text(q.topic).font(.cn(14,.medium)).foregroundStyle(Color(0x566188))
                    HStack(spacing:5) {
                        Circle().fill(q.tint).frame(width:6,height:6)
                        Text(q.level).font(.cn(13,.medium)).foregroundStyle(q.tint)
                    }
                    .padding(.horizontal,9).padding(.vertical,4)
                    .background(Color.white.opacity(0.6),in:Capsule())
                }
                .lineLimit(1).minimumScaleFactor(0.8)
                Text(coverTitle)
                    .font(.cn(compact ? 29 : 35,.bold)).tracking(0.6)
                    .lineLimit(2).minimumScaleFactor(0.66).lineSpacing(3)
                    .fixedSize(horizontal:false, vertical:true)
                    .padding(.top,11).padding(.bottom,20)
                    .textSelection(.enabled)
                HStack(spacing:10) {
                    Button { model.favorite(q.id) } label: {
                        tag(model.isFavorite ? "star.fill" : "star", model.isFavorite ? "已收藏" : "收藏",filled:model.isFavorite)
                    }.help(model.isFavorite ? "取消收藏" : "收藏题目")
                    if let link = q.link {
                        Button { NSWorkspace.shared.open(link) } label: {
                            tag("arrow.up.right","力扣原题")
                        }.help("在浏览器中查看力扣中文原题")
                    }
                    Button { model.startChallenge() } label: {
                        HStack(spacing:5) {
                            Image(systemName:"bolt.fill").foregroundStyle(Color(0xFFDC6D)).font(.cn(14,.bold))
                            Text("五题挑战").font(.cn(13,.semibold))
                        }.padding(.horizontal,13).frame(height:32)
                            .foregroundStyle(.white).background(Color.blueInk,in:Capsule())
                    }.help("随机五题，听选项后按一或二抢答")
                }.buttonStyle(TouchStyle(radius:16))
            }
            .padding(.leading,inset).padding(.top,8)
            .frame(maxWidth:.infinity,alignment:.leading)
            PlayingRadio(model:model).frame(width:compact ? 196 : 304)
                .padding(.trailing,compact ? 4 : max(13,inset - 40)).padding(.top,12)
        }
        .frame(height:compact ? 186 : 228)
        .background(CoverBackground())
    }
}

struct TranscriptView: View {
    let model: Station
    let inset: CGFloat
    let compact: Bool
    private var q: Question {model.item}
    private var showSolution: Bool { model.revealed }
    private func sectionTitle(_ text:String,_ icon:String,_ active: Bool) -> some View {
        HStack(spacing:9) {
            Image(systemName:icon)
                .font(.cn(18,.semibold))
                .foregroundStyle(active ? Color.blueInk : Color(0x717995))
                .frame(width:21).accessibilityHidden(true)
            Text(text).font(.cn(19,.semibold))
        }.accessibilityAddTraits(.isHeader)
    }
    private func plainAction(_ text:String,_ icon:String,action:@escaping () -> Void) -> some View {
        Button(action:action) {
            HStack(spacing:6) {
                Image(systemName:icon).font(.cn(12,.semibold))
                Text(text).font(.cn(13,.medium))
            }
            .padding(.horizontal,9).frame(height:30)
            .foregroundStyle(Color.blueInk)
        }.buttonStyle(TouchStyle())
    }
    private func question(example: Bool) -> some View {
        VStack(alignment:.leading,spacing:compact ? 8 : 12) {
            HStack {
                sectionTitle("题干","text.alignleft",model.stage == .prompt)
                Spacer()
                plainAction("重听题干","arrow.counterclockwise") { model.replay() }
            }
            Text(q.prompt).font(.cn(compact ? 16 : 17))
                .lineSpacing(7).textSelection(.enabled)
                .fixedSize(horizontal:false,vertical:true)
                .frame(maxWidth:.infinity,alignment:.leading)
            if example {
                HStack(alignment:.firstTextBaseline,spacing:11) {
                    Text("举例").font(.cn(14,.semibold)).foregroundStyle(Color.blueInk)
                        .fixedSize()
                    Text(q.example).font(.cn(compact ? 15 : 16))
                        .lineSpacing(5).foregroundStyle(Color(0x475373))
                        .textSelection(.enabled).fixedSize(horizontal:false,vertical:true)
                }
                .frame(maxWidth:.infinity,alignment:.leading)
                .padding(.horizontal,15).padding(.vertical,13)
                .background(Color(0xF3F5FD),in:RoundedRectangle(cornerRadius:10))
                .padding(.top,3)
            }
        }
    }
    private func answer(alone: Bool) -> some View {
        VStack(alignment:.leading,spacing:compact ? 8 : 12) {
            HStack(spacing:9) {
                sectionTitle("解法","lightbulb",model.stage == .answer)
                if model.isThinking {
                    Text("思考 \(model.countdown) 秒")
                        .font(.cn(13,.semibold)).monospacedDigit()
                        .foregroundStyle(Color.blueInk)
                        .padding(.horizontal,10).frame(height:25)
                        .background(Color(0xECEFFF),in:Capsule())
                }
                Spacer()
                Button { model.revealed.toggle() } label: {
                    HStack(spacing:6) {
                        Text(showSolution ? (alone ? "看题干" : "收起") : "展开")
                        Image(systemName:showSolution ? "chevron.up":"chevron.down").font(.cn(11,.semibold))
                    }
                    .font(.cn(13,.medium)).foregroundStyle(Color.secondaryInk)
                    .padding(.horizontal,8).frame(height:30)
                }.buttonStyle(TouchStyle())
                .accessibilityLabel(showSolution ? (alone ? "查看题干" : "收起解法") : "展开解法")
                plainAction(model.stage == .answer || model.hasEnded ? "重听解法" : "直接听解法",
                            model.stage == .answer || model.hasEnded ? "arrow.counterclockwise" : "play.fill") {
                    model.jumpToAnswer()
                }
                .background(Color(0xECF0FF),in:RoundedRectangle(cornerRadius:8))
            }
            if showSolution {
                Text(q.solution).font(.cn(compact ? 16 : 17)).lineSpacing(7)
                    .textSelection(.enabled).fixedSize(horizontal:false,vertical:true)
                    .frame(maxWidth:.infinity,alignment:.leading)
                HStack(alignment:.firstTextBaseline,spacing:8) {
                    Image(systemName:"chart.line.uptrend.xyaxis").font(.cn(14,.semibold)).foregroundStyle(Color.blueInk).accessibilityHidden(true)
                    Text(q.cost).font(.cn(15,.medium)).lineSpacing(5).foregroundStyle(Color(0x465473))
                        .textSelection(.enabled).fixedSize(horizontal:false,vertical:true)
                }.padding(.top,3)
            } else if model.isThinking {
                Text(model.isPlaying ? "先想一想，倒计时结束后自动讲解。" : "思考倒计时已暂停。")
                    .font(.cn(15)).foregroundStyle(Color.secondaryInk)
            } else {
                Text(model.stage == .answer || model.hasEnded ? "解法已收起，展开可查看讲稿。" :
                    (model.record.pauseSeconds == 0 ? "读完题干和例子后，自动讲解。" :
                     "题干播完后，留 \(model.record.pauseSeconds) 秒思考，再自动讲解。"))
                    .font(.cn(15)).foregroundStyle(Color.secondaryInk)
            }
        }
    }
    private func transcript(example:Bool, answerOnly:Bool = false) -> some View {
        let gap:CGFloat = example ? (compact ? 13 : 20) : 13
        return VStack(alignment:.leading,spacing:gap) {
            if !answerOnly {
                question(example:example)
                Rectangle().fill(Color.rule).frame(height:1)
            }
            answer(alone:answerOnly)
        }
        .frame(maxWidth:850,alignment:.leading)
        .padding(.horizontal,inset)
        .padding(.top,compact ? 16 : (example ? 25 : 20))
        .padding(.bottom,compact ? 13 : 17)
        .frame(maxWidth:.infinity,alignment:.center)
        .fixedSize(horizontal:false,vertical:true)
    }
    var body: some View {
        // 优先保留完整的题干和例子。空间不足时依次折叠例子和题干。
        ViewThatFits(in:.vertical) {
            transcript(example:true)
            if showSolution { transcript(example:false) }
            ScrollView {
                transcript(example:!showSolution,answerOnly:showSolution)
            }
            .id(model.revision * 2 + (showSolution ? 1 : 0))
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topLeading)
    }
}

struct Studio: View {
    @Bindable var model: Station
    var body: some View {
        GeometryReader { size in
            let small = size.size.width < 1000 || size.size.height < 714
            let margin:CGFloat = small ? 28 : max((size.size.width - 278 - 850)/2, min(55,(size.size.width - 280) * 0.056))
            if model.quiz.active {
                ChallengeView(station:model,size:size.size)
            } else {
                HStack(spacing:0) {
                    LibraryView(model:model)
                        .frame(width:size.size.width < 1000 ? 246 : 278)
                    VStack(spacing:0) {
                        QuestionCover(model:model,inset:margin,compact:small)
                        TranscriptView(model:model,inset:margin,compact:small)
                        Transport(model:model,inset:margin,compact:small)
                    }
                    .background(.white)
                    .overlay(alignment:.center) {
                        if let error = model.alert {
                            HStack {
                                Image(systemName:"exclamationmark.circle")
                                Text(error).fixedSize(horizontal:false,vertical:true)
                                Button("关闭") {model.alert=nil}
                            }.padding().background(.regularMaterial,in:RoundedRectangle(cornerRadius:12))
                                .padding(.horizontal,36)
                        }
                    }
                }
            }
        }
        .foregroundStyle(Color.ink)
        .tint(Color.blueInk)
        .environment(\.locale,Locale(identifier:"zh_CN"))
        .environment(\.colorScheme,.light)
        .ignoresSafeArea()
    }
}
