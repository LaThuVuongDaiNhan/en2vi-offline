# Dịch Anh - Việt Offline (Chụp màn hình & Nhập chữ)

Tool dịch **Anh → Việt** chạy hoàn toàn **offline** trên máy tính, gồm 2 chức năng chính:
1. **Chụp vùng màn hình và dịch** sang tiếng Việt
2. **Nhập chữ trực tiếp và dịch** sang tiếng Việt

---

## Yêu cầu trước khi chạy

* **Python**: Nếu máy chưa có, file cài đặt offline sẽ cung cấp sẵn link tải. Khi cài nhớ tích **Add Python to PATH**.
* **AutoHotkey (AHK)**: Cần cài thêm AutoHotkey tại [autohotkey.com](https://www.autohotkey.com/) để chạy file `DichAnh.ahk`.

---

## Cài đặt

1. Tải các file trong repo về máy và giải nén vào một thư mục.
2. Chạy `cai_dat_offline.bat` để cài môi trường Python và gói dịch offline.
3. Cài **AutoHotkey** (nếu chưa có) rồi chạy file `DichAnh.ahk`.

---

## Cách sử dụng (Phím tắt)

* **`Ctrl + Alt + D`** — Chụp màn hình và dịch (Chế độ 1).
* **`Ctrl + Shift + Alt + D`** — Chụp màn hình và dịch (Chế độ 2).
* **`Ctrl + Alt + T`** — Mở khung để nhập chữ trực tiếp và dịch.

---

## Lưu ý

* **2 chế độ chụp và dịch**: Cả `Ctrl + Alt + D` và `Ctrl + Shift + Alt + D` đều dùng để chụp màn hình và dịch, nhưng mỗi chế độ đang có lỗi dịch riêng (không hiện lỗi màn hình, chỉ là dịch chưa chuẩn ở một số trường hợp như bỏ sót đoạn hoặc gộp dòng thay vì xuống dòng) và mình **không có kế hoạch sửa**. Gặp lỗi ở chế độ nào thì bạn chuyển sang dùng chế độ còn lại để thay thế.
* **Chất lượng bản dịch**: Vì dịch hoàn toàn **offline**, nhiều lúc bản dịch sẽ hơi **thô** — ưu tiên dịch sát nghĩa hơn là mượt theo ngữ cảnh.
* **Khắc phục nhanh**: Nếu `DichAnh.ahk` không nhận phím tắt trong một số cửa sổ/game, thử chạy với quyền **Run as administrator**. Nếu server dịch chưa phản hồi, kiểm tra file `argos_server.log`.