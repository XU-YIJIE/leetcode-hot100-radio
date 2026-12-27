import AppKit
import SwiftUI
import AVFoundation

@main @MainActor
final class RadioApp: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var model: Station!
    var keys: Any?
    var test = false
    static func main() {
        let app = NSApplication.shared
        let delegate = RadioApp()
        #if CHECK
        delegate.test = true
        #endif
        app.setActivationPolicy(delegate.test ? .accessory : .regular)
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        let directory = Bundle.main.resourceURL!
        do {
            let data = try Question.load(from:directory.appendingPathComponent("题库.json"))
            model = Station(questions:data,directory:directory.appendingPathComponent("音频"),
                            defaults:test ? nil : .standard, muted:test)
        } catch {
            if test { print(error); exit(2) }
            let alert=NSAlert()
            alert.messageText="打不开题库"
            alert.informativeText="请确认热题电台的应用文件完整，再重新打开。"
            alert.addButton(withTitle:"退出")
            alert.runModal()
            NSApp.terminate(nil)
            return
        }
        buildMenus()
        window=NSWindow(contentRect:NSRect(x:0,y:0,width:1090,height:744),
            styleMask:[.titled,.closable,.miniaturizable,.resizable,.fullSizeContentView],
            backing:.buffered,defer:false)
        window.title="热题电台"
        window.minSize=NSSize(width:850,height:588)
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = false
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named:.aqua)
        window.backgroundColor = .white
        window.tabbingMode = .disallowed
        let view=NSHostingView(rootView:Studio(model:model))
        view.sizingOptions = []
        window.contentView=view
        window.center()
        window.initialFirstResponder = view
        if !test {
            window.setFrameAutosaveName("热题电台主窗口")
            window.makeKeyAndOrderFront(nil)
            window.makeFirstResponder(window)
            NSApp.activate(ignoringOtherApps:true)
        }
        keys = NSEvent.addLocalMonitorForEvents(matching:.keyDown) { [weak self] event in
            guard let self, event.window === self.window, !(self.window.firstResponder is NSTextView),
                  event.modifierFlags.intersection([.command,.control,.option,.shift]).isEmpty else { return event }
            let game=self.model.quiz
            if game.active {
                if event.isARepeat {return nil}
                switch event.keyCode {
                case 18,83: game.answer(0)
                case 19,84: game.answer(1)
                case 49: game.toggle()
                case 53: self.model.leaveChallenge()
                case 36,76: if game.graded {game.advance()}
                default: return event
                }
                return nil
            }
            switch event.keyCode {
            case 49: if !event.isARepeat { self.model.playPause() }
            case 123: self.model.rewind(-10)
            case 124: self.model.rewind(10)
            default: return event
            }
            return nil
        }
        #if CHECK
        if CommandLine.arguments.contains("手动检查") {
            NSApp.setActivationPolicy(.regular)
            window.makeKeyAndOrderFront(nil)
            window.makeFirstResponder(window)
            NSApp.activate(ignoringOtherApps:true)
        } else {
            runChecks()
        }
        #endif
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { !test }
    func applicationWillTerminate(_ notification:Notification) {
        if let keys { NSEvent.removeMonitor(keys) }
        model?.close()
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool {
        window?.makeKeyAndOrderFront(nil)
        return true
    }
    private func buildMenus() {
        let root=NSMenu()
        func menu(_ title:String) -> NSMenu {
            let m=NSMenu(title:title)
            let e=NSMenuItem(title:title,action:nil,keyEquivalent:"")
            root.addItem(e)
            e.submenu=m
            return m
        }
        let app=menu("热题电台")
        app.addItem(withTitle:"关于热题电台",action:#selector(about),keyEquivalent:"").target=self
        app.addItem(.separator())
        app.addItem(withTitle:"隐藏热题电台",action:#selector(NSApplication.hide(_:)),keyEquivalent:"h")
        app.addItem(withTitle:"退出热题电台",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        let edit=menu("编辑")
        edit.addItem(withTitle:"撤销",action:Selector(("undo:")),keyEquivalent:"z")
        edit.addItem(.separator())
        edit.addItem(withTitle:"剪切",action:#selector(NSText.cut(_:)),keyEquivalent:"x")
        edit.addItem(withTitle:"拷贝",action:#selector(NSText.copy(_:)),keyEquivalent:"c")
        edit.addItem(withTitle:"粘贴",action:#selector(NSText.paste(_:)),keyEquivalent:"v")
        edit.addItem(withTitle:"全选",action:#selector(NSText.selectAll(_:)),keyEquivalent:"a")
        edit.addItem(.separator())
        edit.addItem(withTitle:"搜索题库",action:#selector(find),keyEquivalent:"f").target=self
        edit.addItem(withTitle:"定位当前题目",action:#selector(locate),keyEquivalent:"l").target=self
        let play=menu("播放")
        play.addItem(withTitle:"播放或暂停（空格键）",action:#selector(toggle),keyEquivalent:"p").target=self
        play.addItem(withTitle:"上一题",action:#selector(previous),keyEquivalent:"[").target=self
        play.addItem(withTitle:"下一题",action:#selector(next),keyEquivalent:"]").target=self
        play.addItem(withTitle:"重听题干",action:#selector(replay),keyEquivalent:"r").target=self
        play.addItem(withTitle:"直接听解法",action:#selector(solution),keyEquivalent:"j").target=self
        play.addItem(withTitle:"收藏或取消收藏",action:#selector(like),keyEquivalent:"d").target=self
        play.addItem(.separator())
        play.addItem(withTitle:"五题挑战",action:#selector(challenge),keyEquivalent:"g").target=self
        play.addItem(withTitle:"回到电台",action:#selector(backToRadio),keyEquivalent:"").target=self
        let win=menu("窗口")
        win.addItem(withTitle:"最小化",action:#selector(NSWindow.performMiniaturize(_:)),keyEquivalent:"m")
        win.addItem(withTitle:"缩放",action:#selector(NSWindow.performZoom(_:)),keyEquivalent:"")
        win.addItem(withTitle:"关闭",action:#selector(NSWindow.performClose(_:)),keyEquivalent:"w")
        NSApp.mainMenu=root
    }
    @objc private func about() {
        let panel=NSAlert()
        panel.messageText="热题电台"
        panel.informativeText="第 1.1 版\n\n力扣热题一百道，普通话离线播报。\n\n题干为口语化改写，原题以力扣中文站为准。收藏、进度和播放偏好只保存在本机。\n\n空格键播放或暂停，左右方向键回退或前进十秒。挑战中按数字一或二抢答。"
        panel.addButton(withTitle:"好")
        panel.beginSheetModal(for:window)
    }
    @objc private func challenge() { model.startChallenge() }
    @objc private func backToRadio() { model.leaveChallenge() }
    @objc private func toggle() {
        if model.quiz.active {model.quiz.toggle()} else {model.playPause()}
    }
    @objc private func previous() {model.previous()}
    @objc private func next() {model.next()}
    @objc private func replay() {model.replay()}
    @objc private func solution() {model.jumpToAnswer()}
    @objc private func like() {model.favorite(model.item.id)}
    @objc private func find() {NotificationCenter.default.post(name:.radioFind,object:nil)}
    @objc private func locate() {NotificationCenter.default.post(name:.radioLocate,object:nil)}
}

extension RadioApp: NSMenuItemValidation {
    func validateMenuItem(_ item:NSMenuItem) -> Bool {
        guard let model else {return false}
        switch item.action {
        case #selector(about): return true
        case #selector(backToRadio): return model.quiz.active
        case #selector(toggle): return !model.quiz.active || model.quiz.canPause
        case #selector(previous): return !model.quiz.active && model.canGoBack
        default: return !model.quiz.active
        }
    }
}
