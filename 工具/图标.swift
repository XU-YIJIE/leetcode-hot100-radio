import SwiftUI
import AppKit

@main
enum AppIcon {
    @MainActor static func main() throws {
        _ = NSApplication.shared
        let folder=URL(fileURLWithPath:CommandLine.arguments[1],isDirectory:true)
        for points in [16,32,128,256,512] {
            for factor in [1,2] {
                let name="icon_\(points)x\(points)" + (factor == 2 ? "@2x" : "") + ".png"
                let view=BrandMark().frame(width:870,height:870)
                    .shadow(color:Color(0x162378).opacity(0.28),radius:18,y:13)
                    .frame(width:1024,height:1024)
                let renderer=ImageRenderer(content:view)
                renderer.scale=CGFloat(points * factor)/1024
                guard let image = renderer.cgImage,
                      let bytes = NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:]) else {
                    throw CocoaError(.fileWriteUnknown)
                }
                try bytes.write(to:folder.appendingPathComponent(name))
            }
        }
    }
}
