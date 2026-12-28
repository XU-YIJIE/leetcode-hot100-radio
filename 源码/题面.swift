import SwiftUI
import AppKit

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
                }.buttonStyle(TouchStyle(radius:16))
            }
            .padding(.leading,inset).padding(.top,8)
            .frame(maxWidth:.infinity,alignment:.leading)
            RadioArt().frame(width:compact ? 196 : 304)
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
    private func sampleRow(_ name:String, _ value:String, note:Bool = false) -> some View {
        HStack(alignment:.firstTextBaseline,spacing:12) {
            Text(name).font(.cn(14,.semibold)).foregroundStyle(Color.blueInk).fixedSize()
            Text(value)
                .font(value.contains("\n") ? .system(size:compact ? 15 : 16,design:.monospaced) : .cn(compact ? 15 : 16))
                .monospacedDigit()
                .lineSpacing(4).foregroundStyle(note ? Color(0x475373) : Color.ink)
                .textSelection(.enabled).fixedSize(horizontal:false,vertical:true)
                .frame(maxWidth:.infinity,alignment:.leading)
        }
    }
    private var question: some View {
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
        }
    }
    private var sample: some View {
        VStack(alignment:.leading,spacing:compact ? 4 : 7) {
            sampleRow("输入",q.sample.input)
            sampleRow("输出",q.sample.output)
            sampleRow("解释",q.sample.explanation,note:true)
        }
        .padding(.horizontal,15).padding(.vertical,compact ? 8 : 12)
        .background(Color(0xF3F5FD),in:RoundedRectangle(cornerRadius:10))
    }
    private var answer: some View {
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
                        Text(showSolution ? "看题干" : "展开")
                        Image(systemName:showSolution ? "chevron.up":"chevron.down").font(.cn(11,.semibold))
                    }
                    .font(.cn(13,.medium)).foregroundStyle(Color.secondaryInk)
                    .padding(.horizontal,8).frame(height:30)
                }.buttonStyle(TouchStyle())
                .accessibilityLabel(showSolution ? "收起解法，回到题干和题例" : "展开解法")
                plainAction(model.stage == .answer || model.hasEnded ? "重听解法" : "直接听解法",
                            model.stage == .answer || model.hasEnded ? "arrow.counterclockwise" : "play.fill") {
                    model.jumpToAnswer()
                }
                .background(Color(0xECF0FF),in:RoundedRectangle(cornerRadius:8))
            }
            if showSolution {
                Text(q.solution).font(.cn(compact ? 16 : 17)).lineSpacing(compact ? 5 : 7)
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
    private func transcript(includePrompt:Bool) -> some View {
        let gap:CGFloat = compact ? 8 : 13
        return VStack(alignment:.leading,spacing:gap) {
            if includePrompt { question }
            sample
            if includePrompt { Rectangle().fill(Color.rule).frame(height:1) }
            answer.id("解法")
        }
        .frame(maxWidth:850,alignment:.leading)
        .padding(.horizontal,inset)
        .padding(.vertical,compact ? 8 : 17)
        .frame(maxWidth:.infinity,alignment:.center)
        .fixedSize(horizontal:false,vertical:true)
    }
    var body: some View {
        // 小窗口优先把题例与解法完整排在一起。较长的题例始终可以滚动查看。
        ViewThatFits(in:.vertical) {
            transcript(includePrompt:true)
            if showSolution { transcript(includePrompt:false) }
            ScrollViewReader { proxy in
                ScrollView {
                    transcript(includePrompt:true).id("题干")
                }
                .onChange(of:model.revision * 2 + (showSolution ? 1 : 0), initial:true) { _,_ in
                    proxy.scrollTo(showSolution ? "解法" : "题干",anchor:.top)
                }
            }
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
        .foregroundStyle(Color.ink)
        .tint(Color.blueInk)
        .environment(\.locale,Locale(identifier:"zh_CN"))
        .environment(\.colorScheme,.light)
        .ignoresSafeArea()
    }
}
