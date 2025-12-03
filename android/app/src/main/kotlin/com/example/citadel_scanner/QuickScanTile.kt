package com.example.citadel_scanner  // <--- LƯU Ý: Dòng này phải giống hệt dòng đầu tiên trong file MainActivity.kt của bạn

import android.content.Intent
import android.os.Build
import android.service.quicksettings.TileService
import androidx.annotation.RequiresApi

// Chỉ chạy trên Android 7.0 trở lên (Giờ ai cũng dùng cái này rồi)
@RequiresApi(Build.VERSION_CODES.N)
class QuickScanTile : TileService() {

    // Khi người dùng bấm vào nút trên thanh công cụ
    override fun onClick() {
        super.onClick()

        // Tạo lệnh mở App
        val intent = Intent(this, MainActivity::class.java)
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

        // Mở App và tự động thu gọn thanh thông báo
        startActivityAndCollapse(intent)
    }
}