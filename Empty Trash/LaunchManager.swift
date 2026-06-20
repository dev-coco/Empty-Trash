import Foundation
import ServiceManagement
import Combine
import SwiftUI

// 开机自启动管理器
class LaunchManager: ObservableObject {

    // 绑定 UI 控件
    @Published var isLaunchAtLoginEnabled: Bool = false
    
    init() {
        checkStatus()
    }
    
    // 检查当前的系统状态
    func checkStatus() {
        // 这个 API 需要 macOS 13.0+
        if #available(macOS 13.0, *) {
            self.isLaunchAtLoginEnabled = (SMAppService.mainApp.status == .enabled)
        } else {
            // 旧版本 macOS 不可用
            self.isLaunchAtLoginEnabled = false
        }
    }
    
    // 切换开机启动状态
    func toggleLaunchAtLogin(newValue: Bool) {
        // 同样检查系统版本
        guard #available(macOS 13.0, *) else {
            print("❌ 系统版本过低，不支持 SMAppService")
            return
        }

        do {
            if newValue {
                // 注册开机启动
                try SMAppService.mainApp.register()
            } else {
                // 取消开机启动
                try SMAppService.mainApp.unregister()
            }
            // 更新状态
            self.isLaunchAtLoginEnabled = newValue
        } catch {
            print("❌ 修改开机启动失败: \(error.localizedDescription)")
            // 重置回系统的实际状态
            checkStatus()
        }
    }
}
