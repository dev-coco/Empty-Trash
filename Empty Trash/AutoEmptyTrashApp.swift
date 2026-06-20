import SwiftUI

@main
struct AutoEmptyTrashApp: App {
    // 处理废纸篓监控和清理
    @StateObject var trashManager = TrashManager()
    // 处理开机启动
    @StateObject var launchManager = LaunchManager()
    
    // 持久化存储用户的配置
    @AppStorage("isAutoEmptyEnabled") private var isAutoEmptyEnabled = false
    
    var body: some Scene {
        // 菜单栏创建一个图标
        MenuBarExtra("menu_auto_empty", systemImage: "trash") {
            
            Toggle("menu_auto_empty", isOn: Binding(
                get: { isAutoEmptyEnabled },
                set: { newValue in
                    handleAutoEmptyToggle(newValue)
                }
            ))
            
            Toggle("menu_launch_at_login", isOn: Binding(
                get: { launchManager.isLaunchAtLoginEnabled },
                set: { newValue in
                    launchManager.toggleLaunchAtLogin(newValue: newValue)
                }
            ))
            
            Divider()
            
            Button("menu_quit") {
                NSApplication.shared.terminate(nil)
            }
        }
        
        // 监听自动清理状态的变化
        .onChange(of: isAutoEmptyEnabled, initial: true) { _, enabled in
            if enabled {
                // 开启前先检查是否有“完全磁盘访问权限”
                if trashManager.checkPermission() {
                    // 启动废纸篓监听器
                    trashManager.startMonitoring()
                } else {
                    isAutoEmptyEnabled = false
                }
            } else {
                // 停止监听器
                trashManager.stopMonitoring()
            }
        }
    }
    
    // 自动清理的逻辑处理
    func handleAutoEmptyToggle(_ newValue: Bool) {
        if newValue {
            // 开启功能前先检查权限
            if trashManager.checkPermission() {
                isAutoEmptyEnabled = true
            } else {
                // 程序没有权限，引导用户到系统设置开启权限
                showPermissionAlert()
            }
        } else {
            // 关闭开关
            isAutoEmptyEnabled = false
        }
    }
    
    // 弹出系统警告弹窗，要求授权权限
    func showPermissionAlert() {
        let alert = NSAlert()
        alert.messageText = String(localized: "alert_permission_title")
        alert.informativeText = String(localized: "alert_permission_message")
        alert.alertStyle = .warning
        alert.addButton(withTitle: String(localized: "btn_open_settings"))
        alert.addButton(withTitle: String(localized: "btn_cancel"))
        
        // 弹窗置顶
        NSApp.activate(ignoringOtherApps: true)
        
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
                NSWorkspace.shared.open(url)
            }
        }
    }
}
