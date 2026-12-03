# Đo lại các bộ mẫu

[English](../en/MEASUREMENT.md) · [ROADMAP](ROADMAP.md) · [Chính sách bảo mật](../../SECURITY.md)

## Hai dòng số liệu nói gì

Kết quả lịch sử trong ROADMAP là **483/710 (68%)** file PHP không trùng được các
mục theo nội dung 6, 7, 16 hoặc 17 nêu tên; riêng section 6 là **373/710 (53%)**.
Đây không phải tỉ lệ phát hiện mọi họ webshell, kết luận host sạch, hay khẳng định
file còn lại vô hại. Mảnh code/config cũng có thể đủ điều kiện dù không phải shell
chạy được. Signature không đủ để kết luận.

Dòng code sạch là **0 báo nhầm signature trên khoảng 33.700 file PHP**; heuristic
7/16/17 nêu tên 90/47/39 file để xem xét. Hit heuristic không xác nhận nhiễm mã độc.
Lần đo sạch lịch sử giữ cấu trúc ứng dụng thật; phiên bản và danh sách plugin không
được ghi đầy đủ. Không biến mẫu số gần đúng thành số chính xác hay tuyên bố tái lập
từng byte.

Công cụ ngoại tuyến mới in mẫu số chính xác của chính lần chạy và `IR_VERSION`.
Không thay số đã công bố trong ROADMAP. Signature hiện tại, bộ lọc PHP theo văn bản,
lô phẳng và bộ sạch mới ghim phiên bản có thể cho kết quả khác; cần xét heuristic
phụ thuộc cấu trúc và giới hạn JSON path bên dưới.

## Ranh giới an toàn

**Chỉ chạy với quyền root trên VM Linux dùng một lần do bạn quản lý. Không chạy
trên máy trạm có AV, production, trong repo này, hay dưới bất kỳ webroot nào.**
Không đưa mã độc thật vào git, issue, PR hay CI; tuân thủ [SECURITY.md](../../SECURITY.md).
Các lệnh dưới đây là công thức lab thủ công, không phải lệnh CI hay script tự chạy.
Không chạy PHP, cài dependency, phục vụ bộ mẫu hay bật web server. Tách VM khỏi mạng
production và hủy sau thử nghiệm.

`measure-corpus.sh` không tải gì. Script phân giải thư mục đầu vào/cha work bằng
`cd -P`, từ chối các quy ước webroot của section 2: `/home/*/domains/*/{public_html,private_html}`,
`/home/*/public_html`, cây Plesk `/var/www/vhosts/...`, `/var/www`,
`/usr/share/nginx/html`, `/srv/www`, `/opt/lampp/htdocs`, thêm `/home/*/www` theo
hướng thận trọng. Xét cả đích vật lý của symlink, root trong userdata cPanel và DB
Plesk; truy vấn panel lỗi thì không kết luận được. Work cũng không được là `/`,
nằm dưới `/tmp`, `/var/tmp`, `/dev/shm`, `/var/spool/cron` hay `/home/*/tmp`, vì
section 6 quét các chỗ đó. Đây là bảo vệ theo quy ước đường dẫn, không phải phát
hiện mọi cấu hình nginx/Apache tùy ý.

## Bộ mã độc đã ghim commit

Đây là các commit upstream được cung cấp cho đợt này, cũng là commit cuối trước
khi dựng bộ lab ngày **2026-11-15**. Không dùng HEAD nhánh tại thời điểm quét.

| Bộ sưu tập | Commit | Phần được chọn |
|---|---|---|
| JohnTroony/php-webshells | `226a15d0684e2f893caed0b94fbbf0037b89adea` | Toàn bộ repo |
| bartblaze/PHP-backdoors | `8ca75ed86a5594fb2efb4629cc417f220cda9c82` | Toàn bộ repo |
| nikicat/web-malware-collection | `0ae7c5bff1aad36ea12e19579997c902580879a5` | Toàn bộ repo |
| tennc/webshell | `6b17eae4a0bc792f996a38ce32772e4db9c7c799` | Chỉ `php/` |

Từ checkout toolkit đáng tin trên VM dùng một lần, chọn thư mục **mới**, ngoài
checkout và mọi webroot. Không chạy interpreter/build tool từ cây đã tải. Mỗi
clone/lần giải nén có thư mục mới, rỗng riêng.

```bash
LAB="$HOME/ir-corpus-lab"
(umask 077; mkdir -m 700 "$LAB")   # refuses an existing lab; choose another name
mkdir "$LAB/sources" "$LAB/malware" "$LAB/clean" "$LAB/archives"

git clone https://github.com/JohnTroony/php-webshells.git "$LAB/sources/johntroony"
git -C "$LAB/sources/johntroony" checkout --detach 226a15d0684e2f893caed0b94fbbf0037b89adea
git clone https://github.com/bartblaze/PHP-backdoors.git "$LAB/sources/bartblaze"
git -C "$LAB/sources/bartblaze" checkout --detach 8ca75ed86a5594fb2efb4629cc417f220cda9c82
git clone https://github.com/nikicat/web-malware-collection.git "$LAB/sources/nikicat"
git -C "$LAB/sources/nikicat" checkout --detach 0ae7c5bff1aad36ea12e19579997c902580879a5
git clone https://github.com/tennc/webshell.git "$LAB/sources/tennc"
git -C "$LAB/sources/tennc" checkout --detach 6b17eae4a0bc792f996a38ce32772e4db9c7c799

cp -a "$LAB/sources/johntroony" "$LAB/malware/johntroony"
cp -a "$LAB/sources/bartblaze" "$LAB/malware/bartblaze"
cp -a "$LAB/sources/nikicat" "$LAB/malware/nikicat"
cp -a "$LAB/sources/tennc/php" "$LAB/malware/tennc-php"
```

Dùng shell có `set -e` cho công thức này: dừng khi tải/checkout/copy lỗi, không đổi
sang `main` hay bản latest không ghim để tiếp tục. Script chỉ chọn file thường,
không theo symlink, bỏ metadata `.git/` vì đó không phải nguồn repo. Không coi
cơ sở dữ liệu Git được copy sang là đầu vào PHP.

## Bộ sạch: giới hạn ghi chép và công thức ghim cho lần sau

**Phiên bản patch chính xác dùng cho số liệu ROADMAP không được ghi lại.** Ghi
chép chỉ nói WordPress core cùng 12 plugin, Joomla 6.2 và Drupal 11.4. ROADMAP còn
bảy tên: WooCommerce, Elementor, Jetpack, Wordfence, Yoast, UpdraftPlus và WP File
Manager. Năm tên còn lại và phiên bản của cả 12 plugin đều **chưa được ghi lại**.
Không tự bịa.

Công thức core mới ghim **WordPress 6.9.12, Joomla 6.2.2, Drupal 11.4.14**, lấy từ
kho phát hành chính thức. Chỉ tải trên VM. URL có phiên bản không có nghĩa lần đo
cũ dùng các patch đó; đợt triển khai ngoại tuyến chưa kiểm URL còn tải được hay
không. URL lỗi phải làm công thức dừng.

```bash
curl -fSL https://wordpress.org/wordpress-6.9.12.tar.gz -o "$LAB/archives/wordpress-6.9.12.tar.gz"
curl -fSL https://github.com/joomla/joomla-cms/releases/download/6.2.2/Joomla_6.2.2-Stable-Full_Package.tar.gz -o "$LAB/archives/joomla-6.2.2.tar.gz"
curl -fSL https://ftp.drupal.org/files/projects/drupal-11.4.14.tar.gz -o "$LAB/archives/drupal-11.4.14.tar.gz"
mkdir "$LAB/clean/wordpress" "$LAB/clean/joomla" "$LAB/clean/drupal"
tar --no-same-owner --no-same-permissions -xzf "$LAB/archives/wordpress-6.9.12.tar.gz" -C "$LAB/clean/wordpress"
tar --no-same-owner --no-same-permissions -xzf "$LAB/archives/joomla-6.2.2.tar.gz" -C "$LAB/clean/joomla"
tar --no-same-owner --no-same-permissions -xzf "$LAB/archives/drupal-11.4.14.tar.gz" -C "$LAB/clean/drupal"
(cd "$LAB/archives" && sha256sum *.tar.gz) > "$LAB/clean-archive-SHA256SUMS"
```

Công thức tạo phép so **chỉ core** đã ghim, không tái tạo bộ 12 plugin lịch sử.
Muốn gồm plugin, chọn rõ phiên bản phát hành, lấy archive có phiên bản từ nguồn
chính thức của bên phát hành, giải nén mỗi gói vào thư mục rỗng riêng, lưu tên/
phiên bản/URL/SHA256 cùng kết quả. Bảy slug WordPress.org biết được là
`woocommerce`, `elementor`, `jetpack`, `wordfence`, `wordpress-seo`, `updraftplus`,
`wp-file-manager`. Không dùng URL plugin không phiên bản. Không thể dựng lại đủ
12 plugin đã ghim từ phần ghi chép còn lại; phải nêu phạm vi đã chọn và chấp nhận
kết quả khác. Hash lưu sau khi tải giúp định danh đầu vào, không tự xác thực nhà
phát hành.

## Chạy và đọc kết quả

```bash
# From the trusted toolkit checkout, not a downloaded collection:
sudo bash tools/measure-corpus.sh --malware "$LAB/malware" --clean "$LAB/clean" \
  --work "$LAB/work-v0.2.0" --keep
# Optional alternate scanner (must carry a plain IR_VERSION assignment):
# sudo bash tools/measure-corpus.sh --malware "$LAB/malware" --clean "$LAB/clean" --scanner /root/other/webshell-triage.sh
```

- `--work NEW_DIR` cần thư mục cha đã tồn tại và đích **chưa tồn tại**; không dùng
  lại/xóa thư mục có sẵn của bạn. Mặc định dùng `mktemp -d "$HOME/measure-corpus.XXXXXX"`
  riêng tư. Chỉ dọn thư mục mới tạo; `--keep` giữ chẩn đoán và có thể cả mã độc sống.
  Từ chối work có khoảng trắng/gạch chéo ngược hoặc chồng lấn đầu vào để tránh
  đếm thiếu âm thầm do cách scanner tách path.
- Chọn file chứa `<?` (`grep -aE '<\?'`): gồm `<?php`, `<?=`, short tag và file
  binary có văn bản. Đây không phải parser PHP; bỏ fragment không tag, có thể nhận
  cả opener kiểu XML.
- Loại trùng mỗi tập riêng theo SHA256, theo thứ tự byte của path nguồn, rồi copy
  thành `<sha256>.php` vào lô **80**. Bản copy có mode 600; không sửa/chạy nguồn.
  Kiểm hash lại sau copy. Không giữ heuristic theo tên, quyền hay cấu trúc.
- Một lần scanner cho mỗi lô: `--root BATCH --days 36500 --out REPORT --json JSON
  --no-nice`. Không ghi đè locale/môi trường scanner. Đếm JSON, không grep report.
  Phát hiện malware là hợp các file có finding `path` ở 6/7/16/17; signature chỉ
  dùng 6. Bộ sạch đếm file riêng theo từng section, luôn kèm mẫu số, không cộng
  các tập giao nhau.
- Dòng theo bộ sưu tập lấy thư mục đầu dưới DIR; file nằm ngay DIR thuộc nhóm
  riêng. File trùng giữa nhiều bộ chỉ thuộc lần xuất hiện đầu theo thứ tự path;
  đây không phải từng bộ tự loại trùng độc lập.
- Mỗi lô phải exit 0, `run` đầu/`summary` cuối, schema 1/version/root/batch-root
  đúng và đúng một section 6/7/16/17 `ran`, không cắt bớt. Bộ đếm section phải
  khớp finding/summary. JSON lỗi, section thiếu/bị cắt, tập rỗng hay lỗi I/O đều
  **exit 2**, không kết luận không phát hiện/sạch. Bộ đọc awk nhận UTF-8 nguyên
  văn và escape ASCII do scanner xuất; codepoint escape không hỗ trợ bị từ chối.
- **Exit 0** là đo được, không phải sạch. `ran` không chứng minh mọi grep giấu lỗi
  đã thành công. Finding không có JSON `path` không quy được về file nên không
  tính; một số diagnostic heuristic hiện chỉ có excerpt. Xem JSON giữ lại và giới
  hạn scanner trước khi so phạm vi giữa phiên bản. Đo lại có thể khác số lịch sử
  dù dùng đúng commit malware.

## Test và bằng chứng

`tools/test-measure-json.sh` an toàn cho máy trạm (cũng được `tools/test-json.sh`
gọi) chỉ dùng JSON trơ: lô không finding/một finding, bản ghi sai/thiếu/bị cắt/
skipped và key trùng. Không khởi chạy scanner hay tạo fixture signature; đây là
bài khác với integration test dưới đây.

CI chạy `tools/test-measure-corpus.sh` trên runner Ubuntu root và năm container
Linux, **chỉ dùng fixture `.sig` tổng hợp**: malware 22/22, signature 22/22, báo
nhầm signature/heuristic sạch 0/23; kiểm loại trùng, chia lô, từ chối path và JSON
thiếu/bị cắt. Không tải malware. `IR_MEASURE_BATCH=5` là núm **chỉ cho test**,
nhận 1..80, không phải tùy chọn scanner hay cách nới cap production. Không chạy
bài test trên máy trạm có AV. CI chứng minh cơ chế đo, không chứng minh số corpus
thật đã công bố hay phạm vi đường dẫn control panel.
