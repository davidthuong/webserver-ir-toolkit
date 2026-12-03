# Bộ công cụ xử lý sự cố web server

[![tests](https://github.com/davidthuong/webserver-ir-toolkit/actions/workflows/tests.yml/badge.svg)](https://github.com/davidthuong/webserver-ir-toolkit/actions/workflows/tests.yml)

Công cụ triage **chỉ đọc** và quy trình xử lý cho server shared hosting bị webshell —
DirectAdmin, Plesk, cPanel hoặc không panel, trên Apache, nginx, OpenLiteSpeed và
LiteSpeed Enterprise.

**Không có gì trong repo này xoá, di chuyển, chmod hay sửa bất kỳ file nào trên server được
kiểm tra.** Scanner chỉ đọc và ghi report, cùng file JSON nếu được yêu cầu. Mọi bước có tính phá hoại đều để cho
người đọc báo cáo tự quyết định.

Đừng tin lời — chạy `bash tools/verify-readonly.sh` để tự kiểm chứng trên server của mình.

🇬🇧 **[English documentation](../../README.md)**

---

## Vì sao cần thêm một bộ nữa

Phần lớn hướng dẫn về webshell dừng ở "chạy scanner rồi xoá cái nó tìm được". Cách đó bỏ qua
hai thứ quyết định server có sạch lâu dài hay không:

**Persistence nằm ngoài webroot.** Imunify360, maldet và ClamAV tìm file trong webroot. Chúng
không kiểm cron của user, systemd unit, `authorized_keys`, file `.forward`, hay
`/etc/ld.so.preload`. Dọn sạch mà sót một dòng cron thì 10 phút sau shell về lại.

**Đường vào.** Xoá shell mà không tìm ra đường upload là một vòng lặp, không phải cách sửa.
Bộ công cụ này đối chiếu access log với mtime của file để định vị lỗ hổng đã cho file vào.

Và một cái bẫy làm mất thời gian hơn mọi cái khác: viết rule `.htaccess` trên web server không
bao giờ đọc `.htaccess`. Xem [MITIGATION.md](MITIGATION.md).

---

## Nội dung

| Tài liệu | Dùng để làm gì |
|---|---|
| [webshell-triage.sh](../../webshell-triage.sh) | Scanner chỉ đọc, 21 section (19 chạy trước SUMMARY cuối cùng, 18) |
| [tools/baseline.sh](../../tools/baseline.sh) | Baseline lúc sạch và báo thay đổi hằng ngày, dùng sau khi dọn |
| [PLAYBOOK.md](PLAYBOOK.md) | Quy trình 8 phase, đúng thứ tự |
| [MITIGATION.md](MITIGATION.md) | Chặn thực thi PHP — công thức đúng cho từng web server |
| [HARDENING.md](HARDENING.md) | Phòng ngừa, xếp theo hiệu quả trên công sức |
| [IMUNIFY360.md](IMUNIFY360.md) | Vì sao server có Imunify360 mà vẫn bị shell |
| [INTAKE.md](INTAKE.md) | Lấy mẫu về phân tích mà không bị AV xoá |
| [ROADMAP.md](ROADMAP.md) | Cái gì đã kiểm chứng thực tế, cái gì theo tài liệu, sắp làm gì |

---

## Chạy

```bash
git clone https://github.com/davidthuong/webserver-ir-toolkit.git
sudo bash webserver-ir-toolkit/webshell-triage.sh --days 60
```

**Xác minh trước khi chạy trên production.** Bản phát hành đầu tiên là `v0.2.0`;
các URL này chỉ dùng được sau khi người bảo trì phát hành, không phải bản chụp `main`.

```bash
curl -fsSLO https://github.com/davidthuong/webserver-ir-toolkit/releases/download/v0.2.0/webshell-triage.sh
curl -fsSLO https://github.com/davidthuong/webserver-ir-toolkit/releases/download/v0.2.0/SHA256SUMS
sha256sum -c --ignore-missing SHA256SUMS
gh attestation verify webshell-triage.sh --repo davidthuong/webserver-ir-toolkit   # optional
```

Hai dòng đầu tải script và danh sách checksum của bản phát hành. Dòng thứ ba kiểm
file không bị hỏng hoặc thay thế so với danh sách của bản đó; nó không tự xác thực
nguồn gốc danh sách. Dòng thứ tư, tùy chọn, xác minh provenance từ workflow phát
hành của repo này tại tag; cần kiểm workflow và source ref được báo. Không bước nào
chứng minh script hết lỗi hay host sạch.

Tuỳ chọn:

```
--days N        cửa sổ thời gian cho phần "file mới sửa" (mặc định 30)
--root PATH     GIỚI HẠN scan vào đúng đường dẫn này; bỏ auto-detect (dùng nhiều lần được)
--out FILE      chỗ ghi báo cáo (mặc định /root/triage-<host>-<time>.txt)
--json FILE     ghi thêm JSON Lines vào file MỚI (từ chối file đã tồn tại/symlink)
--checksums     đối chiếu core WordPress và Joomla với bản phát hành chính thức (chậm, check mạnh nhất)
--http          gọi thêm HTTP tới từng site (section 17, mặc định tắt)
--no-nice       không hạ ưu tiên CPU/IO
--version       in webshell-triage.sh 0.2.0 rồi thoát, không quét
```

Đọc **section 2B** trước — nó cho biết web server nào đang thực sự phục vụ request, và điều đó
quyết định mọi biện pháp giảm thiểu khả dụng. Rồi tới **section 5** (persistence), **16**
(chống dọn và inject client-side) và **14** (đường vào).

---

## Chạy trên server production

An toàn, với một lưu ý — và lưu ý đó về **tải**, không phải về hư hỏng.

**Không có gì trong webroot bị sửa.** Không `rm`, `mv`, `chmod`, `chown`, không sửa file tại chỗ.
Đầu ra được ghi là report (mặc định trong `/root`), cùng file JSON nếu bạn yêu cầu.
JSON được tạo độc quyền, chỉ ghi khi kết thúc; lần chạy bị ngắt có thể để lại file rỗng.
Schema, phạm vi và giới hạn: [JSON.md](JSON.md). Chính đảm bảo này là lý do script đáng chạy
giữa lúc đang xử lý sự cố, và nó được giữ có chủ đích — xem [CONTRIBUTING.md](../../CONTRIBUTING.md).

**Chi phí thực sự là I/O.** Script đọc toàn bộ webroot trên máy. Trên shared server có hàng
trăm account, riêng việc page cache bị đẩy đã đủ làm MySQL chậm thấy rõ, dù không hề có thao tác
ghi nào. Ba cơ chế xử lý chuyện đó:

| Cơ chế | Chi tiết |
|---|---|
| Ưu tiên thấp | Tự re-exec dưới `nice -n 19 ionice -c3`. Tắt bằng `--no-nice` |
| Một lượt, không phải mỗi file một lượt | Ứng viên được tìm bằng **một** `grep -r` cho mỗi webroot. Pipeline theo từng file trên ~100 account sẽ là hàng trăm nghìn lần spawn process — biến một báo cáo chỉ đọc thành sự cố do chính mình gây ra |
| Check chậm là opt-in | `--checksums` (cần mạng, 10–30 giây mỗi WordPress) và `--http` (gọi ra ngoài) đều mặc định tắt |

**Khuyên dùng cho lần chạy đầu:**

```bash
# giới hạn 1 site trước, xem report ra sao
sudo bash webshell-triage.sh --root /home/user1/domains/site.com/public_html --days 60

# rồi toàn bộ máy, giờ thấp điểm
sudo bash webshell-triage.sh --days 60

# thêm check mạnh nhất khi đã biết thời gian chạy chấp nhận được
sudo bash webshell-triage.sh --days 60 --checksums
```

Mở `uptime` ở một shell khác để theo dõi trong lần chạy đầy đủ đầu tiên. Nếu load vượt mức máy chịu
được thì **cứ dừng** — không có gì bị bỏ lại ở trạng thái nửa vời, vì ngay từ đầu không có gì bị thay đổi.

**`--http` cần quyết định riêng.** Nó gọi HTTP ra từng site. Giữa lúc đang xử lý sự cố thì có
thể bị chính rule khoanh vùng của bạn chặn, và attacker đang theo dõi site sẽ thấy. Nhưng nó cũng
là check **duy nhất** thấy được inject nằm trong database hoặc trong cấu hình web server —
quét file bao nhiêu cũng không ra.

---

## Script kiểm những gì

**Xâm nhập ở tầng web**
19 pattern signature webshell, obfuscation, PHP nhúng trong file ảnh, `.htaccess` / `.user.ini`
độc, file thực thi trong thư mục upload, double extension, file mới sửa, sai quyền và sai chủ
sở hữu, dấu hiệu timestomping.

**Persistence** — phần mà scanner thương mại bỏ qua
Cron của user (kể cả `crontab.conf` của DirectAdmin và ScheduledTasks của Plesk), systemd unit,
`rc.local`, file khởi động shell, `/etc/ld.so.preload`, `LD_PRELOAD`, SUID lạ, SSH
`authorized_keys`, sudoers, user UID 0, `.forward` backdoor, lạm dụng mail queue.

**Môi trường**
Web server và bản (edition), `.htaccess` có được đọc hay không, các PHP binary theo từng version
và version nào có extension bảo vệ, tình trạng scanner đã cài.

**Chống dọn và inject client-side**
File PHP mà chính chủ sở hữu không ghi được — backdoor tự đặt lại `chmod 0444` mỗi lần được gọi
sẽ sống sót qua mọi scanner dọn bằng cách xoá rỗng nội dung. File PHP 0 byte — không phải rác mà
là dấu vết scanner đó để lại, và mốc thời gian của chúng dựng lại được timeline tái nhiễm.
`mu-plugins` và drop-in của WordPress — nạp mọi request và không bao giờ hiện trong danh sách
plugin. Thư mục plugin không có plugin header. Thư mục chèn vào trong cây core. JavaScript tự
giải mã bằng XOR key lặp rồi chèn thẻ script, ghép chuỗi từ thuộc tính `.name` của built-in để vô
hiệu hoá tìm kiếm từ khoá, hoặc tải payload từ smart contract blockchain thay vì từ domain.

**Phát hiện tổng quát — cho họ mã độc chưa ai biết**
Mọi section dựa vào signature đều chung một điểm yếu: chỉ tìm được cái đã có người mô tả. Nhóm
check này mô hình hoá **cái gì là bình thường** thay vì mô hình hoá mã độc. Chuỗi base64 liền
rất dài và dòng đơn cực dài trong file PHP, ngưỡng đặt từ đo đạc chứ không từ cảm tính — payload
độc thực tế có chuỗi base64 56.030 ký tự và dòng dài 56.101, so với 1.467 và 1.499 của một icon
nhúng hợp lệ. Nội dung trái với phần mở rộng của chính nó. Và `wp core verify-checksums` cùng
`wp plugin verify-checksums` — chỉ hỏi file có khớp với bản wordpress.org phát hành hay không,
nên báo được mọi file core bị sửa và mọi file lạ trong thư mục plugin, bất kể nội dung hay mức độ
obfuscate. Đây là check duy nhất ở đây tìm được họ mã độc mà chưa ai từng thấy.

Joomla không có lệnh tương đương, nên `--checksums` tự làm việc đó: đọc phiên bản của từng site từ
`administrator/manifests/files/joomla.xml`, tải gói Full Package chính thức đúng phiên bản đó từ
GitHub releases của dự án, rồi so từng file. Nó báo mọi file core khác với bản phát hành — PHP, và
cả JavaScript trong `media/` là nơi mã chèn phía trình duyệt nằm — cùng mọi file PHP không có trong
bản phát hành nhưng nằm trong một thư mục có trong bản phát hành, đúng chỗ backdoor bị thả vào thư
mục component của core. Extension cài vào thư mục riêng nên không bị báo. Site nào không tải được
bản phát hành sẽ bị ghi là chưa kiểm, không bị bỏ qua. Không có gì được thực thi.

Với `--http`, script gọi mỗi site hai lần — bình thường, và giả khách mobile đến từ Google — rồi
so sánh các thẻ script. Cách này bắt được inject nằm trong **database** hoặc trong **cấu hình web
server** — những chỗ mà quét file không thấy — và lộ ra cơ chế cloaking dùng để ẩn payload khỏi
chính chủ site.

**Kiểm kê CMS và extension — section 19 (trước SUMMARY, section 18)**
Mặc định bật: core WordPress, plugin theo thư mục/một file, mu-plugin và theme;
core Joomla 3+ cùng manifest extension ở độ sâu nông; core, module, theme và profile
Drupal 8+, cộng core/file `.info` theo site của Drupal 7. Xét mỗi root đã phát hiện
và thư mục con trực tiếp, loại trùng theo đường dẫn vật lý, chỉ đọc metadata tĩnh
có giới hạn. Không chạy PHP, quét đệ quy thêm, gọi mạng hay spawn process theo từng
extension. Bỏ thư mục site ứng viên và đường dẫn metadata là symlink. Phiên bản
chưa biết hiện `?` trong text và bị bỏ khỏi JSON; giá trị bỏ control và giới hạn
100 byte đầu vào.

Cờ `core` của Joomla chỉ là khai báo author mà kẻ tấn công sửa được, **không phải
xác minh**; mọi slug/phiên bản tự nhận core đã chấp nhận đều hiện trong text gộp.
Thư mục plugin WordPress không header vẫn thuộc section 16. Giới hạn 400 site,
400 mục extension/dòng report mỗi site, có báo cắt bớt rõ ràng. Không xác định
trạng thái kích hoạt, không hỗ trợ Joomla <3, không có dữ liệu lỗ hổng. Xem
[JSON.md](JSON.md) để biết đường dẫn, giới hạn đọc và thứ tự trường. Kiểm kê không
phải finding nhiễm mã độc và không tăng bộ đếm artifact/account.

**Truy vết**
Đối chiếu access log với mtime của shell, endpoint task của component CMS và status code chúng
trả về, hoạt động đăng nhập panel/FTP/SSH, toàn vẹn binary hệ thống qua `rpm -Va`, checksum core
WordPress.

---

## Độ tin cậy của signature

Đo trên bộ mẫu công khai — 710 webshell và backdoor từ bốn bộ sưu tập công khai, và ~33.700 file
PHP của WordPress core kèm 12 plugin phổ biến, Joomla và Drupal:

| | |
|---|---|
| Mã độc bị các mục xét theo nội dung phát hiện | 483/710 (68%) |
| Trong đó riêng 21 signature | 373/710 (53%) |
| Signature báo nhầm code sạch | 0 |
| File sạch bị mục heuristic nêu tên để xem xét | khoảng 0,5% |

Đọc thẳng dòng đầu: khoảng một phần ba webshell công khai lọt qua mọi kiểm tra theo nội dung. Vì
vậy `--checksums` (file có khớp bản hãng phát hành không?) và baseline lúc sạch quan trọng hơn mọi
pattern. Phương pháp, số liệu theo từng nguồn và giới hạn: [ROADMAP.md](ROADMAP.md).

Chính bộ code sạch giữ cho pattern trung thực. Nó làm lộ tám lỗi báo nhầm trong bộ cũ — `is_email(`
bị đọc thành `mail(`, `$this->_exec(` thành `exec(`, class `TimeZoneHelper` thành trang lưu trữ
deface Zone-H — mỗi lỗi đã sửa và có một mẫu sạch canh giữ trong `signatures/`.

Shell chia 2 bước, tách input và chỗ dùng nó ra nhiều câu lệnh
(`$f = $_POST['a']; $f($_POST['b']);`, hoặc `$c = $_POST['c']; system($c);`) được bắt bằng cách
yêu cầu **cả hai** nửa cùng nằm trong một file, thay vì bằng pattern một dòng.

**Sửa signature trong `signatures/`, rồi build và test cả hai chiều** — định dạng ở
[SIGNATURES.md](SIGNATURES.md):

```bash
bash tools/build-signatures.sh
bash tools/test-signatures.sh            # pattern, cộng scanner chạy đầu-cuối
bash tools/test-signatures.sh --patterns-only   # khi không ở trên host Linux
```

Nó đọc pattern trực tiếp từ `webshell-triage.sh` nên không thể lệch khỏi code nó đang kiểm, và
nó test cả hai chiều cộng thêm một thứ mà không chiều nào phủ: phát hiện có **thật sự vào tới
file report** hay không. Bộ pattern báo nhầm code hợp lệ sẽ bị bỏ qua, và một scanner bị bỏ qua
thì tệ hơn là không có.

Muốn kiểm scanner trên control panel thật thay vì cây thư mục tổng hợp, dùng `tools/lab-check.sh`
trên **máy lab**: nó cắm mẫu thử vô hại vào một site, quét toàn máy và kiểm report có tìm thấy
từng mẫu không. Script này **có ghi vào webroot**, nên tuyệt đối không chạy trên máy đang điều
tra. Xem [CONTRIBUTING.md](../../CONTRIBUTING.md).

---

## Giới hạn, nói thẳng

**Signature không thay được scanner chuyên dụng.** Điểm mạnh của bộ này là persistence và truy
vết đường vào. Chạy **song song** với Imunify360, maldet hoặc ClamAV, không phải thay thế.

**Báo cáo sạch không chứng minh server sạch.** Rootkit tầng kernel, implant chỉ nằm trong RAM,
và một attacker khéo đã dọn dấu vết sẽ không hiện ra ở đây.

**Bị chiếm quyền root thì dọn dẹp là vô nghĩa.** Nếu `/etc/ld.so.preload` có nội dung, có user
UID 0 lạ, hoặc `rpm -Va` báo binary hệ thống bị đổi → phải dựng lại trên hạ tầng mới. Xem
PLAYBOOK Phase 0.

**Mức kiểm chứng không đồng đều.** CentOS 7, DirectAdmin và OpenLiteSpeed có bằng
chứng thực tế trong lịch sử. Apache, Plesk, cPanel, CyberPanel và Virtualmin có bằng
chứng lab theo phiên bản, không phải kiểm chứng trên host bị chiếm. nginx độc lập và
LiteSpeed Enterprise vẫn theo tài liệu; Debian/Ubuntu có CI và bằng chứng trên host
không bị chiếm, chưa xác minh đường dẫn package/log khi xử lý sự cố. Phiên bản, kiểm
tra và giới hạn cụ thể nằm trong [ROADMAP.md](ROADMAP.md#phạm-vi-nền-tảng).
Rất mong được đóng góp sửa theo [CONTRIBUTING.md](../../CONTRIBUTING.md).

---

## Đừng commit dữ liệu sự cố

`samples/` và `reports/` nằm trong `.gitignore` có lý do. Thư mục đầu chứa mã độc thật — push
lên repo public là phát tán mã độc và bị khoá account. Thư mục sau chứa hostname, địa chỉ IP và
đường dẫn nội bộ.

Liếc `git status` trước mỗi lần commit.

---

## Thứ tự làm

1. **PLAYBOOK** Phase 0–1 — cô lập, giữ bằng chứng, chưa xoá gì
2. **IMUNIFY360** — nếu đã có scanner, tìm hiểu vì sao nó không chặn được
3. **webshell-triage.sh** — quét, đọc báo cáo
4. **MITIGATION** — khoanh vùng, dùng công thức cho web server thật của mình, rồi kiểm chứng
5. **PLAYBOOK** Phase 4 — tìm đường vào **trước khi** dọn
6. **PLAYBOOK** Phase 5–6 — dọn, đổi toàn bộ credentials
7. **HARDENING** — bịt bề mặt tấn công
8. **PLAYBOOK** Phase 8 — theo dõi 2–4 tuần; quét lại sau 48h và sau 1 tuần

---

## Đóng góp

### Đóng góp đầu tiên trong 15 phút

Chọn một việc nhỏ; không cần dữ liệu sự cố hay mã độc. Xem
[issue cho người mới](https://github.com/davidthuong/webserver-ir-toolkit/issues?q=is%3Aopen+label%3A%22good+first+issue%22)
hoặc [sửa thông tin thực tế](https://github.com/davidthuong/webserver-ir-toolkit/issues?q=is%3Aopen+label%3Afield-correction).
Các issue nháp chờ người bảo trì đăng nằm ở [docs/seed-issues.md](../seed-issues.md).

**A. Xác minh một đường dẫn trên stack bạn vận hành.** Chọn issue `field-correction`
và đọc section scanner được nêu. Trên host bạn quản trị, chỉ thu metadata filesystem
và phiên bản hệ điều hành/panel/web server; issue có các đường dẫn riêng cho stack.
Ví dụ:

```bash
grep '^PRETTY_NAME=' /etc/os-release
ls -ld /etc/nginx /usr/local/lsws /usr/local/hestia /var/log/nginx /var/log/apache2
# Thay các đường dẫn mẫu bằng đường dẫn config, root và log thật trên máy của bạn:
stat -c '%F %a %s %n' /path/to/config /path/to/document-root /path/to/access.log
```

Đường dẫn không tồn tại hay lỗi quyền truy cập cũng là bằng chứng hữu ích. Không
cài package, khởi động lại dịch vụ, chạy scanner hay cắm fixture lab chỉ để báo
một đường dẫn. Trên host nghi bị chiếm, dùng công cụ đáng tin theo quy trình xử lý
sự cố. Ẩn hostname, IP, tên user/domain và phần đường dẫn có thể định danh khỏi
đầu ra; không đăng nội dung config, dữ liệu site, dòng log, lệnh cron hay key.
Dùng [form sửa thông tin thực tế](https://github.com/davidthuong/webserver-ir-toolkit/issues/new?template=field-correction.yml),
ghi phiên bản, đường dẫn scanner giả định so với thực tế, đầu ra `ls -ld`/`stat`
đã ẩn danh và cách xác minh; dẫn lại issue khởi đầu. Không bắt buộc gửi PR code.

**B. Thêm một mẫu sạch đối chứng, không đổi khả năng phát hiện.** Đọc
[SIGNATURES.md](SIGNATURES.md), chọn một cấu trúc hợp lệ gần giống mẫu mà signature
hiện có xét, rồi chỉ chép cấu trúc khối `--- clean:` trong
`signatures/_template.sig` vào đúng file `signatures/NNN-*.sig`, trước `--- end`.
Dùng tên fixture không trùng, giữ toàn bộ mẫu đối chứng cũ và ghi phần mềm, phiên
bản chính xác cùng đường dẫn source tương đối trong comment khi biết. Không chép
cả template đè lên signature đã đánh số, không thêm file fixture PHP vào checkout.
Sau đó, từ thư mục gốc checkout:

```bash
bash tools/build-signatures.sh --check
bash tools/test-signatures.sh --patterns-only -v
```

Mở PR nêu vì sao mẫu sạch này gần giống nhưng không nên bị báo, kèm đầu ra
**số phát hiện/tổng số mẫu phát hiện** và **số mẫu sạch bị báo/tổng số mẫu sạch**.
Mẫu sạch không được khớp bất kỳ pattern đang phát hành nào. Hai lệnh trên không
chạy scanner; CI chạy các bài test Linux đầy đủ còn lại. Không chạy test fixture
đầy đủ trên workstation có antivirus endpoint.

PR không nháp cùng repo nhận xét AI tự động; PR từ fork chỉ được xét sau khi
người bảo trì gắn `ai-review`. Bot không push hay approve; thiếu secret tùy chọn
`OPENAI_API_KEY` / `ANTHROPIC_API_KEY` thì bỏ qua model đó. Cách bật và giới hạn an
toàn: [CONTRIBUTING.md](../../CONTRIBUTING.md). Đo lại bộ mẫu ngoại tuyến:
[MEASUREMENT.md](MEASUREMENT.md).

---

## Giấy phép

MIT — xem [LICENSE](../../LICENSE).

Rất hoan nghênh đóng góp, đặc biệt là sửa chữa từ thực tế cho các stack đánh dấu chưa kiểm
chứng ở trên. **Đóng góp bằng tiếng Việt hoàn toàn được**, không cần dịch.
