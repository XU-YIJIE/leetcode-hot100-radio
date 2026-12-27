import SwiftUI
import AppKit

struct TouchStyle: ButtonStyle {
    var radius: CGFloat = 8
    var shade = Color.ink.opacity(0.055)
    @State private var hovered = false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(RoundedRectangle(cornerRadius: radius))
            .background(RoundedRectangle(cornerRadius:radius,style:.continuous)
                .fill(hovered && enabled ? shade : .clear))
            .opacity(enabled ? (configuration.isPressed ? 0.64 : 1) : 0.34)
            .onHover { hovered = $0 }
    }
}

extension Question {
    var tint: Color {
        switch level {
        case "简单": return Color(0x007658)
        case "困难": return Color(0xBF374C)
        default: return Color(0xA05C04)
        }
    }
}

enum Shelf: String,CaseIterable {
    case all = "全部", liked = "收藏", heard = "已听"
}
extension Notification.Name {
    static let radioFind = Notification.Name("搜索题库")
    static let radioLocate = Notification.Name("回到当前题目")
}

struct LibraryView: View {
    let model: Station
    @State private var shelf: Shelf = .all
    @State private var query = ""
    @FocusState private var isFinding: Bool
    private var matches: [Question] {
        let key = query.trimmingCharacters(in:.whitespacesAndNewlines)
        return model.questions.filter { item in
            if shelf == .liked && !model.record.favorites.contains(item.id) { return false }
            if shelf == .heard && !model.record.completed.contains(item.id) { return false }
            return key.isEmpty || item.title.contains(key) || item.topic.contains(key)
                || item.level.contains(key) || String(item.id).contains(key)
        }
    }
    private var finder: some View {
        HStack(spacing:8) {
            Image(systemName:"magnifyingglass").font(.cn(14,.medium)).accessibilityHidden(true)
            TextField("搜索题号、题名或分类", text:$query)
                .textFieldStyle(.plain).font(.cn(14)).focused($isFinding)
                .onSubmit {
                    if let q = matches.first {
                        model.select(q.id)
                        isFinding = false
                    }
                }
                .onExitCommand { query = ""; isFinding = false }
                .foregroundStyle(Color.ink)
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName:"xmark.circle.fill").font(.cn(14))
                }.buttonStyle(.plain).accessibilityLabel("清空搜索")
            }
        }
        .foregroundStyle(Color.secondaryInk)
        .padding(.horizontal,11).frame(height:36)
        .background(.white,in:RoundedRectangle(cornerRadius:10))
        .overlay(RoundedRectangle(cornerRadius:10).stroke(isFinding ? Color.blueInk : .rule,lineWidth:isFinding ? 1.6 : 1))
        .onReceive(NotificationCenter.default.publisher(for:.radioFind)) { _ in
            shelf = .all
            isFinding = true
        }
    }
    private var switcher: some View {
        HStack(spacing:2) {
            ForEach(Shelf.allCases,id:\.self) { filter in
                let selected = shelf == filter
                Button { shelf = filter; isFinding = false } label: {
                    Text(filter.rawValue)
                        .font(.cn(13,selected ? .semibold : .medium))
                        .foregroundStyle(selected ? Color.blueInk : .secondaryInk)
                        .frame(maxWidth:.infinity).frame(height:28)
                        .background(RoundedRectangle(cornerRadius:7)
                            .fill(selected ? Color.white : Color.clear)
                            .shadow(color:selected ? Color.black.opacity(0.065) : .clear,radius:1.5,y:1))
                }
                .buttonStyle(TouchStyle(radius:7))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }.padding(3).background(Color(0xE7EAF3),in:RoundedRectangle(cornerRadius:10))
    }
    private func row(_ q: Question) -> some View {
        let selected = model.item.id == q.id
        let favorite = model.record.favorites.contains(q.id)
        let completed = model.record.completed.contains(q.id)
        return Button {
            isFinding = false
            model.select(q.id)
        } label: {
            HStack(spacing:9) {
                Text("\(q.id)").monospacedDigit()
                    .foregroundStyle(selected ? Color.blueInk : Color(0x657088))
                    .font(.cn(12,selected ? .semibold : .regular))
                    .frame(width:30,alignment:.trailing)
                Text(q.title)
                    .font(.cn(14,selected ? .semibold : .regular))
                    .foregroundStyle(selected ? Color.blueInk : Color.ink)
                    .lineLimit(1).truncationMode(.tail)
                    .frame(maxWidth:.infinity,alignment:.leading)
                if selected {
                    Image(systemName:"waveform")
                        .font(.cn(15,.bold)).foregroundStyle(Color.blueInk)
                        .frame(width:28)
                } else if favorite && shelf != .liked {
                    Image(systemName:"star.fill")
                        .font(.cn(13)).foregroundStyle(Color(0xD18A16)).frame(width:28)
                } else if completed && shelf != .heard {
                    Image(systemName:"checkmark.circle.fill").foregroundStyle(Color(0x148268)).frame(width:28)
                } else {
                    Text(q.level).font(.cn(11.5,.medium)).foregroundStyle(q.tint).frame(width:28)
                }
            }
            .padding(.leading,5).padding(.trailing,11)
            .frame(height:40)
            .background(selected ? Color(0xDEE4FF) : .clear,in:RoundedRectangle(cornerRadius:9,style:.continuous))
        }
        .buttonStyle(TouchStyle(radius:9))
        .help("第 \(q.id) 题，\(q.title)，\(q.topic)，\(q.level)")
        .accessibilityLabel("播放第 \(q.id) 题，\(q.title)，\(q.level)")
        .accessibilityAddTraits(selected ? .isSelected : [])
        .contextMenu {
            Button("播放题目") { model.select(q.id) }
            Button("直接听解法") { model.select(q.id,play:false); model.jumpToAnswer() }
            Divider()
            Button(favorite ? "取消收藏" : "收藏题目") { model.favorite(q.id) }
            if let url=q.link { Button("在力扣打开原题") { NSWorkspace.shared.open(url) } }
        }
    }
    private var empty: some View {
        VStack(spacing:10) {
            Image(systemName:query.isEmpty ? (shelf == .liked ? "star" : "headphones") : "magnifyingglass")
                .font(.cn(24)).foregroundStyle(Color.secondaryInk)
            if !query.isEmpty {
                Text("没有找到匹配的题目").font(.cn(14,.medium))
                Button("清空搜索") {query=""}.buttonStyle(.link)
            } else {
                Text(shelf == .liked ? "还没有收藏的题目" : "还没有听完的题目").font(.cn(14,.medium))
                Text(shelf == .liked ? "点题名下的星标即可收藏" : "听完解法后，题目会显示在这里")
                    .font(.cn(12)).foregroundStyle(Color.secondaryInk)
            }
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity)
    }
    private var questionList: some View {
        let items = matches
        return ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing:2) {
                    ForEach(items) { q in row(q).id(q.id) }
                }.padding(.horizontal,11).padding(.vertical,4)
            }
            .overlay { if items.isEmpty { empty } }
            .onAppear { proxy.scrollTo(model.item.id,anchor:.center) }
            .onChange(of:model.item.id) { _, id in
                if query.isEmpty { proxy.scrollTo(id,anchor:.center) }
            }
            .onChange(of:shelf) { _, filter in
                if filter == .all && query.isEmpty { proxy.scrollTo(model.item.id,anchor:.center) }
                else if let first = items.first { proxy.scrollTo(first.id,anchor:.top) }
            }
            .onChange(of:query) { _, text in
                if text.isEmpty { proxy.scrollTo(model.item.id,anchor:.center) }
                else if let first = items.first { proxy.scrollTo(first.id,anchor:.top) }
            }
            .onReceive(NotificationCenter.default.publisher(for:.radioLocate)) { _ in
                query = ""
                shelf = .all
                isFinding = false
                DispatchQueue.main.async {proxy.scrollTo(model.item.id,anchor:.center)}
            }
        }
    }
    private var progress: some View {
        VStack(spacing:10) {
            HStack {
                Label("力扣热题",systemImage:"headphones")
                Spacer()
                Text("已听 \(model.record.completed.count) / \(model.questions.count)").monospacedDigit()
            }.font(.cn(13,.medium)).foregroundStyle(Color.secondaryInk)
            GeometryReader { proxy in
                Capsule().fill(Color(0xDDE2EF))
                    .overlay(alignment:.leading) {
                        Capsule().fill(Color.blueInk).frame(width:proxy.size.width * CGFloat(model.record.completed.count) / CGFloat(model.questions.count))
                    }
            }.frame(height:5)
        }.padding(.horizontal,22).frame(height:76)
    }
    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:9) {
                BrandMark().frame(width:36,height:36)
                Text("热题电台").font(.cn(22,.bold)).tracking(0.6)
                Spacer()
                Button {
                    NotificationCenter.default.post(name:.radioLocate,object:nil)
                } label: {
                    Image(systemName:"scope").font(.cn(16,.medium)).frame(width:29,height:30)
                }
                .buttonStyle(TouchStyle()).foregroundStyle(Color.secondaryInk)
                .help("定位当前题目").accessibilityLabel("定位当前题目")
            }.padding(.leading,19).padding(.trailing,17).padding(.top,49).padding(.bottom,19)
            finder.padding(.horizontal,18)
            switcher.padding(.horizontal,18).padding(.top,13).padding(.bottom,10)
            questionList
            if !model.quiz.history.review.isEmpty {
                Button { isFinding=false; model.startChallenge(review:true) } label: {
                    HStack(spacing:8) {
                        Image(systemName:"arrow.counterclockwise.circle.fill").font(.cn(16))
                        Text("挑战复习").font(.cn(13,.semibold))
                        Spacer()
                        Text("待练 \(model.quiz.history.review.count) 题").font(.cn(12))
                        Image(systemName:"chevron.right").font(.cn(10,.bold))
                    }.foregroundStyle(Color.blueInk).padding(.horizontal,11).frame(height:36)
                    .background(Color(0xE6EAFF),in:RoundedRectangle(cornerRadius:9))
                }.buttonStyle(TouchStyle()).padding(.horizontal,14).padding(.vertical,7)
                .help("从答错或没选的题目中抽取最多五题")
            }
            Rectangle().fill(Color.rule).frame(height:1)
            progress
        }
        .background(Color(0xF3F5FA))
        .overlay(alignment:.trailing) { Rectangle().fill(Color.rule).frame(width:1) }
    }
}
