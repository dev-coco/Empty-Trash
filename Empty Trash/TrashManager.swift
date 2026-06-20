import Foundation
import AppKit
import Combine

class TrashManager: ObservableObject {
    private var fileDescriptor: CInt = -1
    private var source: DispatchSourceFileSystemObject?
    
    // 获取用户废纸篓路径
    let trashURL = FileManager.default.urls(for: .trashDirectory, in: .userDomainMask).first!
    
    // 检查是否有完全磁盘访问权限
    func checkPermission() -> Bool {
        do {
            _ = try FileManager.default.contentsOfDirectory(at: trashURL, includingPropertiesForKeys: nil)
            return true
        } catch {
            return false
        }
    }
    
    
    func startMonitoring() {
        // 如果已经在监听，先停止，防止重复
        stopMonitoring()
        
        let path = trashURL.path
        fileDescriptor = open(path, O_EVTONLY)
        
        guard fileDescriptor != -1 else {
            print("❌ 无法打开废纸篓路径，监听失败。")
            return
        }
        
        source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fileDescriptor, eventMask: .write, queue: DispatchQueue.global())
        
        source?.setEventHandler { [weak self] in
            // 延迟 1 秒，确保大文件或文件夹移动操作彻底完成后再执行
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                self?.emptyTrash()
            }
        }
        
        // 设置取消监听时的清理动作
        source?.setCancelHandler { [weak self] in
            guard let self = self else { return }
            close(self.fileDescriptor)
        }
        
        source?.resume()
        print("✅ 监听已启动")
    }
    
    // 停止监听并释放资源
    func stopMonitoring() {
        if source != nil {
            source?.cancel()
            source = nil
            print("🛑 监听已停止")
        }
    }
    
    // 清空废纸篓
    func emptyTrash() {
        let fileManager = FileManager.default
        do {
            let fileURLs = try fileManager.contentsOfDirectory(at: trashURL, includingPropertiesForKeys: nil)
            if fileURLs.isEmpty { return }
            
            print("🗑️ 检测到新项目，正在执行清空...")
            
            for fileURL in fileURLs {
                try fileManager.removeItem(at: fileURL)
            }
            
            
        } catch {
            print("❌ 清空失败: \(error.localizedDescription)")
        }
    }
}
