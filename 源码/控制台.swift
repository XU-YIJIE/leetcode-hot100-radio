import SwiftUI

private func timeText(_ time:Double) -> String {
    let seconds=Int(max(0,time))
    return String(format:"%02d:%02d",seconds/60,seconds%60)
}

struct WaveTrack: View {
    let model: Station
    @State private var preview: Double?
    var current: Double {preview ?? model.position}
    var q: Question {model.item}

    var body: some View {
        HStack(spacing:14) {
            Text(timeText(current)).monospacedDigit().foregroundStyle(Color.blueInk)
            GeometryReader { geo in
                let width=geo.size.width
                let length=q.length
                let head=max(0,min(1,current/length))
                let mark=q.promptTime/length
                let clips=q.clips
                Canvas { ctx,size in
                    let h=size.height
                    let bars=max(1,Int(width/4.5))
                    let stride=width/CGFloat(bars)
                    let marker=width*mark
                    for i in 0..<bars {
                        let t=(Double(i)+0.5)/Double(bars)
                        let x=t*width
                        if abs(x-marker) < 5 {continue}
                        let samples=t<mark ? clips[0].wave : clips[1].wave
                        let part=t<mark ? t/mark : (t-mark)/(1-mark)
                        let index=min(samples.count-1,Int(Double(samples.count)*part))
                        let level=CGFloat(samples[index])/100
                        let barHeight=4 + (h-11)*level
                        let color = t < head ? Color.blueInk : (t<mark ? Color(0xA6B1DF) : Color(0xC1C9E3))
                        let rect=CGRect(x:x-stride*0.30,y:(h-barHeight)*0.5,width:stride*0.6,height:barHeight)
                        ctx.fill(Path(roundedRect:rect,cornerRadius:2),with:.color(color))
                    }
                    ctx.fill(Path(roundedRect:.init(x:marker-1,y:5,width:2,height:h-10),cornerRadius:1),with:.color(Color(0x838FBB)))
                    ctx.fill(Path(ellipseIn:.init(x:marker-2.8,y:2,width:5.6,height:5.6)),with:.color(Color(0x838FBB)))
                    let point=width*head
                    ctx.fill(Path(roundedRect:.init(x:point-1.65,y:1,width:3.3,height:h-2),cornerRadius:2),with:.color(Color.blueInk))
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance:0).onChanged { value in
                    preview = max(0,min(1,value.location.x/width))*length
                }.onEnded { value in
                    let t=max(0,min(1,value.location.x/width))*length
                    preview=nil
                    model.seek(to:t)
                })
                .help("拖动调整进度，圆点是解法起点。思考倒计时单独计算。")
            }.frame(height:39)
            Text(timeText(q.length)).monospacedDigit().foregroundStyle(Color.secondaryInk)
        }.font(.cn(13,.medium))
        .accessibilityElement(children:.ignore)
        .accessibilityLabel("播放进度")
        .accessibilityValue("\(timeText(current))，总时长 \(timeText(q.length))")
        .accessibilityAdjustableAction { direction in
            model.rewind(direction == .increment ? 5 : -5)
        }
        .onChange(of:model.revision) { _,_ in preview=nil }
    }
}

struct Transport: View {
    let model: Station
    let inset: CGFloat
    let compact: Bool
    private var activeName: String {
        if model.hasEnded { return "重新播放" }
        if model.isPlaying { return "暂停" }
        return model.position>0 ? "继续播放" : "开始播放"
    }
    private func tool(_ system:String, _ label: String, _ size:CGFloat=19,action:@escaping()->Void) -> some View {
        Button(action:action) {
            Image(systemName:system).font(.cn(size,.semibold))
                .frame(width:compact ? 29 : 36,height:38)
                .foregroundStyle(Color.ink)
        }.buttonStyle(TouchStyle(radius:10))
        .accessibilityLabel(label).help(label)
    }
    private var mainButton: some View {
        Button { model.playPause() } label: {
            ZStack {
                Circle().fill(LinearGradient(colors:[Color(0x586BF1),Color(0x4253D4)],startPoint:.top,endPoint:.bottom))
                    .shadow(color:Color(0x243CBF).opacity(0.19),radius:7,y:4)
                Image(systemName:model.hasEnded ? "arrow.counterclockwise" : (model.isPlaying ? "pause.fill" : "play.fill"))
                    .font(.cn(compact ? 21 : 24,.bold)).foregroundStyle(.white)
                    .offset(x:model.isPlaying || model.hasEnded ? 0 : 1.7)
            }.frame(width:compact ? 53 : 60,height:compact ? 53 : 60)
        }
        .buttonStyle(TouchStyle(radius:32,shade:.blueInk))
        .help(activeName + "（空格键）").accessibilityLabel(activeName)
    }
    private func choice(_ label:String,_ active:Bool,action:@escaping()->Void) -> some View {
        Button(action:action) {
            if active {Label(label,systemImage:"checkmark")}
            else { Text(label) }
        }
    }
    private var mode: some View {
        Menu {
            ForEach(PlayMode.allCases,id:\.self) { mode in
                choice(mode.rawValue,model.record.mode==mode) { model.setMode(mode) }
            }
        } label: {
            HStack(spacing:6) {
                Image(systemName:model.record.mode.icon).font(.cn(15,.semibold))
                Text(model.record.mode.rawValue).font(.cn(13,.medium))
                Image(systemName:"chevron.down").font(.cn(9,.bold))
            }.foregroundStyle(Color.blueInk).frame(height:32)
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        .help("播放模式").accessibilityLabel("播放模式，\(model.record.mode.rawValue)")
    }
    private var gap: some View {
        let seconds = model.record.pauseSeconds
        return Menu {
            Text("题干与解法之间的思考时间")
            ForEach([0,3,5,10,15,30,60],id:\.self) { count in
                choice(count==0 ? "不等待" : "\(count) 秒",seconds == count) { model.setGap(count) }
            }
        } label: {
            HStack(spacing:4) {
                Image(systemName:"timer").font(.cn(15,.medium))
                Text(seconds == 0 ? "不等待" : "\(seconds) 秒").font(.cn(13,.medium))
            }
            .foregroundStyle(Color.secondaryInk).frame(height:32)
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        .help("思考时间").accessibilityLabel("思考时间，\(seconds) 秒")
    }
    private var speed: some View {
        Menu {
            Text("播放速度")
            ForEach([0.75,1,1.15,1.25,1.5,1.75,2],id:\.self) { rate in
                choice(String(format:"%g 倍",rate),model.rate == rate) { model.setRate(rate) }
            }
        } label: {
            Text(String(format:"%g 倍",model.rate))
                .font(.cn(13,.semibold)).foregroundStyle(Color.blueInk)
                .padding(.horizontal,9).frame(height:28)
                .background(Color(0xEDF0FF),in:RoundedRectangle(cornerRadius:7))
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        .help("播放速度").accessibilityLabel("播放速度，\(String(format:"%g",model.rate)) 倍")
    }
    var body: some View {
        VStack(spacing:0) {
            Rectangle().fill(Color.rule).frame(height:1)
            VStack(spacing:compact ? 11 : 15) {
                WaveTrack(model:model)
                ZStack {
                    HStack(spacing:compact ? 8 : 16) {
                        mode
                        Spacer()
                        gap
                        speed
                    }
                    HStack(spacing:compact ? 9 : 16) {
                        tool("backward.end.fill","上一题") { model.previous() }.disabled(!model.canGoBack)
                        tool("gobackward.10","后退十秒",21) { model.rewind(-10) }.disabled(model.position < 0.02)
                        mainButton
                        tool("goforward.10","前进十秒",21) { model.rewind(10) }.disabled(model.hasEnded)
                        tool("forward.end.fill","下一题") { model.next() }
                    }
                }
            }
            .padding(.horizontal,inset)
            .padding(.top,compact ? 13 : 17)
            .padding(.bottom,compact ? 18 : 24)
        }.background(.white)
    }
}
