# Dịch Anh - Việt Offline (Chụp màn hình & Nhập chữ)

Tool dịch **Anh → Việt** chạy offline trên máy tính, gồm 2 chức năng chính: chụp vùng màn hình để dịch và nhập chữ trực tiếp để dịch.

## Yêu cầu trước khi chạy

* **Python**: Nếu máy chưa có, file cài đặt offline sẽ cung cấp sẵn link tải. Khi cài nhớ tích **Add Python to PATH**.
* **AutoHotkey (AHK)**: Cần tự cài thêm AutoHotkey tại [autohotkey.com](https://www.autohotkey.com/) để chạy file `DichAnh.ahk`.

## Cách cài đặt

1. Tải toàn bộ file trong repo về máy và giải nén vào một thư mục.
2. Chạy `cai_dat_offline.bat` để cài môi trường Python và gói dịch offline.
3. Cài **AutoHotkey** (nếu chưa có) rồi chạy file `DichAnh.ahk`.

## Cách sử dụng

| Phím tắt / Thao tác | Chức năng | Ghi chú |
| :--- | :--- | :--- |
| `Ctrl + Alt + D` | Chụp màn hình và dịch (Chế độ 1) | Có lỗi dịch riêng ở một số trường hợp (không báo lỗi màn hình, không định sửa) — gặp đoạn bị lỗi thì đổi sang chế độ kia |
| `Ctrl + Shift + Alt + D` | Chụp màn hình và dịch (Chế độ 2) | Bù trừ cho chế độ 1 ở các ca như bỏ sót đoạn hoặc gộp dòng thay vì xuống dòng (không định sửa) |
| `Ctrl + Alt + T` | Mở khung nhập chữ để dịch | Nhập hoặc dán trực tiếp văn bản tiếng Anh cần dịch sang tiếng Việt |

## Lưu ý

* **Chất lượng bản dịch**: Chạy hoàn toàn **offline** nên bản dịch nhiều lúc sẽ hơi **thô** — ưu tiên sát nghĩa hơn là mượt theo ngữ cảnh.
* **Khắc phục nhanh**: Nếu `DichAnh.ahk` không nhận phím tắt trong một số cửa sổ/game, thử chạy với quyền **Run as administrator**. Nếu server dịch chưa phản hồi, kiểm tra `argos_server.log`.