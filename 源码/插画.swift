import SwiftUI
import AppKit

extension Color {
    init(_ hex: Int) {
        self.init(.sRGB,red:Double((hex >> 16) & 255)/255,green:Double((hex >> 8) & 255)/255,blue:Double(hex & 255)/255)
    }
    static let ink = Color(0x19213B)
    static let secondaryInk = Color(0x616B82)
    static let blueInk = Color(0x4254D4)
    static let rule = Color(0xE3E7F1)
}
extension Font {
    static func cn(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
}

struct BrandMark: View {
    var body: some View {
        Canvas { ctx,size in
            ctx.scaleBy(x:size.width/44,y:size.height/44)
            let tile = Path(roundedRect:CGRect(x:1,y:1,width:42,height:42),cornerRadius:12,style:.continuous)
            ctx.fill(tile,with:.linearGradient(Gradient(colors:[Color(0x6178FF),Color(0x3B49C9)]),
                startPoint:.init(x:12,y:0),endPoint:.init(x:31,y:44)))
            for (i,h) in [8.0,18,26,16,7].enumerated() {
                let x = CGFloat(10+i*6)
                ctx.fill(Path(roundedRect:CGRect(x:x-1.65,y:23-h/2,width:3.3,height:h),cornerRadius:1.65),with:.color(.white))
            }
            ctx.fill(Path(ellipseIn:CGRect(x:30,y:7,width:6.5,height:6.5)),with:.color(Color(0xFFD262)))
        }.aspectRatio(1,contentMode:.fit).accessibilityHidden(true)
    }
}

/// 画布依次绘制天线、机壳、调频盘、扬声器和旋钮。保持等比，不裁掉天线尖端。
struct RadioArt: View {
    var icon = false
    var signal: CGFloat = 0
    var body: some View {
        Canvas { ctx,size in
            let scale = min(size.width/332, size.height/216)
            ctx.translateBy(x:(size.width-332*scale)/2,y:(size.height-216*scale)/2)
            ctx.scaleBy(x:scale,y:scale)
            let ink = Color(0x1A287A), gold = Color(0xFFCD55), paper = Color(0xFFFEF6)
            func rect(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ r:CGFloat) -> Path {
                Path(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerRadius:r,style:.continuous)
            }
            func circ(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat) -> Path {
                Path(ellipseIn:CGRect(x:x-r,y:y-r,width:2*r,height:2*r))
            }
            func fill(_ path:Path,_ c:Color,_ width:CGFloat = 0) {
                ctx.fill(path,with:.color(c))
                if width>0 {ctx.stroke(path,with:.color(ink),lineWidth:width)}
            }
            func line(_ x:CGFloat,_ y:CGFloat,_ x2:CGFloat,_ y2:CGFloat,_ c:Color,_ w:CGFloat) {
                var p=Path()
                p.move(to:CGPoint(x:x,y:y))
                p.addLine(to:CGPoint(x:x2,y:y2))
                ctx.stroke(p,with:.color(c),style:StrokeStyle(lineWidth:w,lineCap:.round))
            }
            func spark(_ x:CGFloat,_ y:CGFloat,_ s:CGFloat,_ c:Color) {
                var p=Path()
                let center=CGPoint(x:x,y:y)
                p.move(to:.init(x:x,y:y-s))
                for pt in [CGPoint(x:x+s*0.8,y:y),CGPoint(x:x,y:y+s),CGPoint(x:x-s*0.8,y:y),CGPoint(x:x,y:y-s)] {
                    p.addQuadCurve(to:pt,control:center)
                }
                fill(p,c)
            }
            if !icon {
                fill(circ(176,111,90),Color.white.opacity(0.42))
                fill(circ(299,139,3.2),Color(0x8798FF))
                fill(circ(38,96,2.5),Color(0x899BFF))
                spark(60,70,11+4*signal,Color(0x667CF0))
                spark(283,158,10,Color(0x536BEB))
                spark(210,25,9+3*signal,Color(0xFFBC35))
                spark(293,56,14,Color(0xFFB733))
                fill(Path(ellipseIn:CGRect(x:54,y:179,width:219,height:15)),Color(0x6879D8).opacity(0.15))
                for i in 0..<3 {
                    var path=Path()
                    let point=CGPoint(x:251,y:90)
                    path.addArc(center:point,radius:CGFloat(20+i*10) + CGFloat(i+1)*2.1*signal,startAngle:.degrees(-100),endAngle:.degrees(-30),clockwise:false)
                    ctx.stroke(path,with:.color(Color(0x4B60DA)),style:StrokeStyle(lineWidth:3.6,lineCap:.round))
                }
                for i in 0..<2 {
                    var path=Path()
                    path.addArc(center:.init(x:78,y:124),radius:CGFloat(22+i*10) + CGFloat(i+1)*3*signal,startAngle:.degrees(150),endAngle:.degrees(210),clockwise:false)
                    ctx.stroke(path,with:.color(Color(0x6075E8)),style:StrokeStyle(lineWidth:3,lineCap:.round))
                }
            }
            ctx.translateBy(x:166,y:123)
            ctx.rotate(by:.degrees(-7))
            ctx.translateBy(x:-166,y:-123)
            line(151,76,100,12,ink,5.2)
            line(151,76,100,12,paper,1.9)
            line(152,76,128,46,ink,7.8)
            line(152,76,128,46,Color(0xB9C6FC),3.6)
            fill(circ(100,12,5.2),gold,2.5)
            fill(rect(99,168,29,14,5),ink)
            fill(rect(208,168,29,14,5),ink)
            fill(rect(196,59,28,18,5),gold,2.6)
            fill(rect(161,59,25,21,6),paper,2.6)
            fill(rect(85,69,170,111,19),Color(0x3543BA),3)
            let front=rect(77,65,170,110,19)
            ctx.fill(front,with:.linearGradient(Gradient(colors:[Color(0x708AFF),Color(0x4757DB)]),startPoint:.init(x:114,y:65),endPoint:.init(x:192,y:177)))
            ctx.stroke(front,with:.color(ink),lineWidth:3)
            ctx.stroke(rect(80,68,164,104,16),with:.color(Color.white.opacity(0.40)),lineWidth:1.4)
            fill(rect(92,79,139,28,6),ink)
            fill(rect(92,78,139,26,6),paper,2.4)
            line(100,96.5,223,96.5,ink,1.3)
            for i in 0..<28 {
                let x=CGFloat(i)*4.4+102
                line(x,94,x,i%3==0 ? 85:90,ink,i%3==0 ? 1.45:1.0)
            }
            fill(rect(175,81,4.5,20,2.2),Color(0xFF8246))
            for i in 0..<13 {
                for j in 0..<6 {
                    let x=CGFloat(96+i*6)+CGFloat(j%2)*2.9
                    let y=CGFloat(120+j*7)
                    if (i==0 || i==12) && (j==0 || j==5) { continue }
                    fill(circ(x,y+0.9,1.96),Color(0x93A2FF))
                    fill(circ(x,y,1.96),ink)
                }
            }
            fill(circ(208,140,23),ink)
            fill(circ(205,136,23),gold,2.8)
            ctx.stroke(circ(205,136,19.8),with:.color(Color(0xFFF0B1)),lineWidth:1.6)
            fill(circ(205,136,12),Color(0xFFDA7A))
            line(208,130,213,121,ink,3.5)
        }
        .aspectRatio(332/216,contentMode:.fit)
        .accessibilityHidden(true)
    }
}

struct CoverBackground: View {
    var body: some View {
        ZStack(alignment:.trailing) {
            LinearGradient(colors:[Color(0xF0F3FF),Color(0xE5E9FF),Color(0xCFD9FF)],startPoint:.topLeading,endPoint:.bottomTrailing)
            Canvas { ctx,size in
                let w=size.width,h=size.height
                for i in 0..<10 {
                    var p=Path()
                    let v=CGFloat(i)*5.4
                    p.move(to:.init(x:w*0.15,y:h+16+v))
                    p.addCurve(to:.init(x:w+8,y:0.4*h+v*0.8),
                               control1:.init(x:w*0.56,y:h-137+v),
                               control2:.init(x:w*0.75,y:h+91+v))
                    ctx.stroke(p,with:.color(Color.white.opacity(0.52)),lineWidth:1.25)
                }
                for j in 0..<4 {
                    for i in 0..<8 {
                        ctx.fill(Path(ellipseIn:.init(x:w-98+Double(i)*13,y:h-45+Double(j)*13,width:2,height:2)),with:.color(Color(0x788FE1).opacity(0.35)))
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}
