# IP phát hiện cạnh dùng AXI4-Lite trên Arty A7-35T

Thiết kế phát hiện cạnh lên và cạnh xuống trên 8 tín hiệu, chốt cờ sự kiện và cho phép phần mềm cấu hình, đọc, xóa cờ qua AXI4-Lite. Bản thử trên kit dùng MicroBlaze, Vitis và 4 switch; trạng thái được hiển thị trên LED và terminal UART.

## Nội dung

- `rtl/`: mã custom IP và mạch nối với kit.
- `ip_repo/`: custom IP đã đóng gói cho Vivado IP Catalog.
- `board/`, `constraints/`: lọc dội và gán chân Arty A7-35T.
- `vitis/main.c`: ứng dụng MicroBlaze.
- `sim/`: testbench AXI.
- `scripts/`: tạo project phần cứng và workspace Vitis.
- `bao_cao/`: mã báo cáo LaTeX và ảnh.
- `video/kiem_thu.mp4`: video thử nghiệm trên kit.
- `docs/`: báo cáo timing và DRC của lần build đã lưu.

## Báo cáo và video

- [Báo cáo PDF](bao_cao/main.pdf) và [mã LaTeX](bao_cao/main.tex).
- [Video và ảnh thực nghiệm trên Google Drive](https://drive.google.com/drive/folders/1qk1rFBZhmomP5ZQtmHYZSWdRlYZIl55S?usp=sharing).
- [Ảnh IP Catalog](bao_cao/hinh/ip_catalog.png), [block design](bao_cao/hinh/block_design.png) và [terminal](bao_cao/hinh/terminal.png).

## Thanh ghi IP

Địa chỉ cơ sở `0x40000000`. Các bit 7:0 tương ứng 8 kênh.

| Offset | Thanh ghi | Chức năng |
|---|---|---|
| `0x00` | RISE_EN | Cho phép cạnh lên |
| `0x04` | FALL_EN | Cho phép cạnh xuống |
| `0x08` | FLAGS | Đọc cờ sự kiện |
| `0x0C` | CLEAR | Ghi 1 vào bit để xóa cờ tương ứng |
| `0x10` | INPUT | Đọc đầu vào sau đồng bộ |

## Chạy trên kit

Mở project tạo bằng `scripts/build.tcl` trong Vivado 2026.1, tạo bitstream và export XSA. Dùng Vitis tạo platform và application theo `scripts/build_vitis.py`. Cần nạp cả bitstream và ELF lên MicroBlaze. Mở UART ở **115200 baud, 8N1**. SW0–SW3 là đầu vào; BTN0–BTN3 xóa cờ; LD4–LD7 hiển thị bốn cờ.

Ví dụ thực nghiệm: `00 → 01 → 03 → 02 → 00 → 01 → 00`. Video và ảnh terminal là kết quả thử nghiệm thực tế, không thay thế kiểm thử đầy đủ trên cả 8 kênh.

## Tạo lại project

Chạy `vivado -mode batch -source scripts/build.tcl` tại thư mục repository. Script tạo lại `hw/` với tùy chọn `-force`; sao lưu các sửa đổi ở đó trước khi chạy. Sau khi có `export/edge_custom.xsa`, chạy `vitis -s scripts/build_vitis.py`. Script tạo workspace mới; không chạy đè workspace đang dùng. Các file build và đường dẫn cục bộ không được đưa vào Git.

Báo cáo được biên dịch bằng XeLaTeX từ `bao_cao/main.tex`. Chân `irq` của IP chưa nối tới bộ xử lý; chương trình sử dụng polling. File DRC còn cảnh báo CFGBVS/CONFIG_VOLTAGE và timing chưa có input/output delay ngoài.


