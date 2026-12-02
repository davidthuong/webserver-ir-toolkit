# Thêm và bảo trì signature

[English](../en/SIGNATURES.md) · [Hướng dẫn đóng góp](../../CONTRIBUTING.md)

## Sửa dữ liệu, không sửa scanner

Thêm signature bằng cách thêm một file có số thứ tự trong `signatures/`. Công cụ
build tạo lại heredoc PATTERNS và danh sách SIGIDS trong `webshell-triage.sh`, cùng
thứ tự và cùng bỏ bản ghi retired. `--check` kiểm cả hai block, gồm yêu cầu mỗi cặp
dấu mở/kết thúc đầy đủ xuất hiện đúng một lần. Commit cả dữ liệu
và scanner đã tạo lại; không sửa heredoc bằng tay. Scanner vẫn là một file bash
hoàn chỉnh, triển khai độc lập, không cần parser hay dependency mới lúc chạy.
Đây là thao tác **lúc build** trên repository, không phải thao tác scanner làm
trên máy được kiểm tra; đảm bảo chỉ đọc không thay đổi.

## Tham chiếu định dạng

Chỉ `signatures/[0-9][0-9][0-9]-*.sig` được coi là signature. `_template.sig` là
mẫu có chú thích, không được nạp. Dùng UTF-8 không BOM, xuống dòng LF
(`.gitattributes` buộc LF cho `.sig` và `.fixture`). Parser dùng vòng lặp bash 4.2
`while IFS= read -r`, không bao giờ source hay eval nội dung những file này.

Mọi key trong header phải đứng trước dấu mở block đầu tiên. Mỗi key xuất hiện
một lần, dạng `key: value`; `refs:` và `notes:` không bắt buộc và có thể để trống.
Dòng header bắt đầu bằng `#` là chú thích. Header có dòng trống, key lạ hoặc key
trùng sẽ bị báo lỗi. Mỗi giá trị nằm trên một dòng; không có quy tắc quote hay
escape của YAML.

| Key | Bắt buộc | Ý nghĩa |
|---|---|---|
| `id` | có | `WSIR-SIG-NNN`, khớp tiền tố ba chữ số của tên file |
| `title` | có | Mô tả ngắn đặc tính cần phát hiện |
| `section` | có | `6`; các section khác dùng fixture chung, không dùng pattern đánh số |
| `author` | có | Ghi công, ví dụ `github:your-handle` |
| `added` | có | Ngày đưa vào, `YYYY-MM-DD`; giữ nguyên ngày gốc khi sửa |
| `refs` | không | Link tham khảo trên một dòng; để trống hoặc bỏ hẳn đều được |
| `notes` | không | Lý do, phạm vi, giới hạn hoặc giải thích control chỉ mang tính tổng quát |
| `status` | không | Bỏ key này nếu đang dùng; giá trị duy nhất được khai báo là `retired` |
| `pattern` | có | Đúng một dòng POSIX ERE, được biên dịch bằng `grep -E` |

Mọi ký tự sau `pattern: ` được giữ **nguyên văn**, kể cả dấu gạch chéo ngược,
dấu nháy và khoảng trắng. Không bọc ERE thêm bằng dấu nháy kiểu shell. Không dùng
`grep -P`, không có cú pháp pattern nhiều dòng. Dòng đúng bằng `PATTERNS` được
dành riêng: nó sẽ kết thúc heredoc của shell nên build từ chối giá trị này.

### Các block

Mỗi signature đánh số cần ít nhất một block `detect` và một block `clean`, kể cả
bản ghi đã ngừng dùng. Xem template để có ví dụ đầy đủ:

```text
--- detect: synthetic-detect.php
<?php // WSIR_SYNTHETIC_022: inert sentinel, not a payload
--- clean: synthetic-clean.php
<?php // An inert near miss belongs here, with its source named.
--- end
```

- Block mở bằng đúng `--- detect: filename` hoặc `--- clean: filename`.
  Tên file quyết định phần mở rộng; dùng `.php` hoặc `.js` tùy trường hợp.
- Tên file phải là basename không rỗng, chỉ gồm chữ cái, chữ số, `.`, `_` hoặc
  `-`, không được là `.` hay `..`. Không có đường dẫn, khoảng trắng hay traversal.
  Tên detect không được trùng trong toàn bộ thư mục mẫu độc giả lập của lab;
  tên clean không được trùng trong thư mục mẫu sạch.
- Mỗi dòng tiếp theo là nội dung fixture nguyên văn cho tới dấu mở block tiếp
  hoặc `--- end`. Dòng trống, thụt đầu dòng và chú thích `#` trong block đều là
  dữ liệu. Mỗi dòng nội dung được ghi kèm ký tự xuống dòng cuối; không nội suy.
- Một dòng `--- end` cuối cùng kết thúc file. Không đặt nội dung sau dòng đó.
  Loại block `--- ` không được biết hoặc thiếu dấu kết thúc đều là lỗi.
- Test chỉ ghi các đoạn này **trong lab tạm**, rồi xóa lab. Tuyệt đối không thêm
  file `.php` hoặc `.js` được tạo ra vào repository.

Fixture cho các kiểm tra không thuộc từng pattern section 6 nằm trong
`signatures/_shared/section7/`, `_shared/section16/` và `_shared/clean/`, dạng
`*.fixture`. Chúng dùng cùng cú pháp block nhưng không có header, kết thúc bằng
`--- end`, và có thể chứa nhiều block. Hai thư mục đầu chỉ cho phép `detect`;
thư mục cuối chỉ cho phép `clean`. Control sạch dùng chung là `jquery-domeval.js`.

### Đánh số và ngừng dùng

Tiền tố ba chữ số quyết định thứ tự pattern trong scanner. Chọn số chưa từng dùng
kế tiếp; **không đánh số lại, không tái sử dụng số**, kể cả sau khi ngừng dùng.
Lần chuyển đổi đầu tiên giữ nguyên thứ tự 001–021 từng byte.

Để ngừng dùng một pattern, giữ file, id, metadata và các control, thêm
`status: retired` trước các block. Build lại rồi test. Cả hai công cụ vẫn kiểm
định bản ghi; build bỏ pattern đó, test không tạo fixture của nó và không yêu
cầu pattern có trong scanner. Giải thích lý do trong `notes:` và PR.

## Build, kiểm tra và test

Từ thư mục gốc repository, khi thêm signature mới (022 là số kế tiếp tại lần
chuyển đổi đầu tiên; kiểm tra các file hiện tại trước khi chọn):

```bash
cp signatures/_template.sig signatures/022-your-pattern.sig
# Edit the file: metadata, pattern, detect reproduction and clean control.
bash tools/build-signatures.sh
bash tools/build-signatures.sh --check
bash tools/test-signatures.sh -v                 # Linux host or CI only
# Off Linux/on a workstation, use this INSTEAD of the full test:
bash tools/test-signatures.sh --patterns-only -v
```

Build kiểm định toàn bộ signature đánh số và fixture chung trước khi thay scanner
bằng file tạm đặt cạnh đích rồi rename, giữ nguyên quyền file. `--check` không ghi
vào checkout: file tạm nằm ngoài checkout nên chạy được trên mount chỉ đọc của
container CI. Nếu khác, công cụ in unified diff.

Test **vẫn lấy pattern thực sự được phát hành từ scanner**. Nó kiểm thêm rằng mỗi
pattern dữ liệu đang dùng có mặt nguyên văn và mỗi detect fixture khớp **pattern
của chính nó**, không chỉ khớp một pattern khác trong bộ. Mỗi fixture sạch phải
**không khớp pattern nào** được phát hành. Kết quả verbose có dạng:

```text
WSIR-SIG-001  detect 2/2  clean 0/1 flagged
```

| Lệnh | Exit 0 | Exit 1 | Exit 2 |
|---|---|---|---|
| `build-signatures.sh` | Kiểm định và build thành công | Dữ liệu signature/fixture sai, kể cả ERE không biên dịch được | Lỗi môi trường, ví dụ thiếu đầu vào hoặc không tạo được file tạm |
| `build-signatures.sh --check` | Hợp lệ và khớp scanner | Dữ liệu sai hoặc heredoc được tạo ra bị lệch (in diff khi lệch) | Lỗi môi trường |
| `test-signatures.sh` (có hoặc không có `--patterns-only`) | PASS | FAIL: pattern phát hành hỏng, không khớp pattern của chính nó, quên build, bỏ sót hoặc báo nhầm mẫu sạch | INCONCLUSIVE: lỗi parse/thiếu dữ liệu, không trích được pattern hoặc không chạy được scanner ở đây |

Layer 2 yêu cầu scanner thật nêu tên fixture trong **report**, gồm control chung
section 7 và 16, đồng thời xuất JSON với đúng `sig_id` riêng của mỗi fixture
section 6. Test kiểm mọi dòng là UTF-8/JSON hợp lệ, số đếm section và một control
tên file cần escape độc lập; Python chỉ là dependency kiểm thử. CI kiểm build trước các self-check chỉ đọc trên
cả sáu môi trường Linux, gồm bash 4.2 của CentOS 7. `--patterns-only` không chứng
minh gì về layer 2 hay đường dẫn control panel. Ghi đủ số phát hiện/tổng và số
mẫu sạch bị báo nhầm/tổng trong PR.

## Một clean control tốt

Chọn cấu trúc hợp lệ mà phiên bản **tham hơn một chút** của pattern sẽ báo nhầm,
không phải đoạn vô hại tùy ý. Ưu tiên trích đoạn nhỏ từ phần mềm phổ biến thật,
ghi tên phần mềm (và phiên bản/đường dẫn nếu biết) trong chú thích fixture. Không
khẳng định nguồn hay phiên bản mà bạn chưa kiểm tra.

Ví dụ hiện có: `is_email()` của WordPress so với `mail()`, phương thức FTP riêng
`_exec()` so với hàm toàn cục `exec()`, đường dẫn có dấu nháy của UpdraftPlus so
với modifier `/e`, phép ép kiểu của Jetpack so với việc gọi kết quả
`str_replace()`, byte header PNG của Drupal so với chữ cái ghép thành tên hàm,
và Drupal UrlHelper giải mã đối số so với giải mã blob nhúng. Giữ các control
chống tái phát này.

Không nhân đôi control giữa các file `.sig`. Một số control ban đầu liên quan
đến nhiều ý gần nhau. Khi chưa có control chuyên biệt, dùng một control sạch
còn lại và ghi trong `notes:`:

```text
The clean control here is not specific to this pattern; a dedicated one is wanted.
```

Lần chuyển đổi đầu tiên cần ghi chú đó ở 002, 005, 009 và 021. Thay những control tổng quát
này bằng đoạn code sạch gần khớp từ phần mềm thật là một đóng góp hữu ích.

## Mẫu tái hiện tổng hợp an toàn

Chỉ minh họa **đặc tính**, không tạo payload hoạt động. Dùng đầu vào vô hại,
placeholder chưa định nghĩa hoặc chú thích; không làm shell hoàn chỉnh nối
request với lệnh, endpoint upload dùng được hay stage tải về có thể thực thi.
Nếu cần địa chỉ, dùng dải dành cho tài liệu `192.0.2.0/24`, không dùng host thật.
Fixture chỉ được đọc như văn bản, không được thực thi. Không sao chép mã độc thật
hay dữ liệu sự cố; xem [SECURITY.md](../../SECURITY.md).

**Antivirus đầu cuối:** chỉ commit block fixture dạng văn bản `.sig`/`.fixture`.
File PHP/JS chỉ tồn tại trong lab kiểm thử dùng xong bỏ, nhưng AV vẫn có thể cách
ly chúng và làm mất giá trị lần chạy đầy đủ. Chạy full test trên Linux/CI, không
chạy trên workstation; dùng `--patterns-only` cục bộ. Không test nào tải mẫu về.
