# Lộ trình

Dự án đang ở đâu, cái gì đã kiểm chứng, và sắp làm gì.

🇬🇧 **[English version](../../ROADMAP.md)**

Toàn bộ bộ công cụ này được viết trong lúc xử lý sự cố thật trên shared hosting. Phân biệt
quan trọng nhất trong tài liệu này là giữa **cái đã chạy thật trên server bị chiếm** và **cái
viết theo tài liệu nhà cung cấp**. Cả hai đều được phát hành; chỉ một cái đã được chứng minh.

---

## Hiện trạng

Scanner hiện có 21 section (section 19 đứng trước SUMMARY cuối cùng, section 18)
và **chỉ đọc** theo thiết kế. [tools/verify-readonly.sh](../../tools/verify-readonly.sh)
kiểm thuộc tính đó; fixture Phase 3 nay đọc cả ba họ CMS.
[tools/test-signatures.sh](../../tools/test-signatures.sh) kiểm bộ pattern.
Tài liệu duy trì song song tiếng Anh và tiếng Việt. Các phép đo lịch sử bên dưới
vẫn là lịch sử; CI Phase 3 và Phase 4 đã merge đều pass phép kiểm chỉ đọc đủ 21
section, có và không có `--json`, trên cả sáu môi trường Linux.

### Đã triển khai: kiểm kê CMS và extension

Section 19 mặc định bật: core/plugin WordPress (gồm một file và must-use)/theme;
core Joomla 3+ và manifest component/module/plugin/template/package/library ở độ
sâu nông; metadata core/module/theme/profile Drupal 8+ (gồm submodule), cộng core
và `.info` theo site của Drupal 7. Phát hiện bằng root hiện có và glob thư mục con
một cấp, không quét cây lần nữa. Giới hạn lượng đọc/giá trị; bỏ site ứng viên và
đường dẫn metadata là symlink. Tối đa 400 site, 400 mục extension/dòng report mỗi
site, có báo cắt bớt rõ ràng.

Khai báo author core của Joomla không phải xác minh và vẫn hiện trong text/JSON.
Không hỗ trợ Joomla <3; thư mục plugin WordPress không header vẫn thuộc section 16.
Không truy vấn activation/database hay dữ liệu lỗ hổng, đúng chủ đích. Phạm vi và
giới hạn cụ thể ở [JSON.md](JSON.md). `tools/test-inventory.sh` kiểm fixture vô hại,
đối tượng filesystem gây treo, tập kiểm kê chính xác trong text/JSON và mức tăng
hai ngân sách thời gian tuyệt đối: thời gian tối thiểu tăng không quá 250 ms so với
Phase 2 trên cây fixture chức năng, và section 19 không quá 1,30 s trên cây lớn (600
file PHP phụ trợ không header, 40 header plugin chính và 200 manifest Joomla). SPEC
yêu cầu <5%; với cây quét chưa tới một giây thì đó chỉ là vài lần tạo process, nên
người bảo trì chọn ngân sách tuyệt đối. Cả hai tỉ lệ vẫn được in ra. Bảy lần xen kẽ mỗi bản,
giảm xuống năm nếu cặp chạy đầu dự báo bài test vượt tám phút; in riêng thời gian
section 19. Kiểm kê và ngân sách thời gian đã pass trên cả sáu môi trường Linux CI
trong các lần chạy Phase 3 và Phase 4 đã merge, được dẫn bên dưới. Đây là nghiệm
thu trên fixture tổng hợp, không phải kiểm chứng đường dẫn control panel.

### Khả năng phát hiện, và cách đo

| Lớp | Kết quả | Cách đo |
|---|---|---|
| Bộ mã độc công khai | **483/710 (68%)** bị các mục xét theo nội dung phát hiện; riêng signature 373/710 (53%) | 710 mẫu PHP không trùng từ bốn bộ sưu tập công khai — JohnTroony/php-webshells 52/65, bartblaze/PHP-backdoors (thu từ site bị chiếm) 110/177, nikicat/web-malware-collection 120/161, thư mục `php/` của tennc/webshell 201/307. Lấy các file chứa mã PHP, loại trùng theo sha256, quét bằng `--root` theo lô 80 file để giới hạn dòng của mỗi mục không che mất kết quả. Chỉ tính mục 6, 7, 16 và 17; không tính các mục liệt kê file vì lý do khác. Trước đợt này: 455/710. [Nguồn ghim commit, đo lại ngoại tuyến và giới hạn](MEASUREMENT.md) |
| Bộ code sạch công khai | **0 báo nhầm signature** trên ~33.700 file PHP; các mục heuristic 7, 16, 17 nêu tên 90, 47 và 39 file để người xem xét (khoảng 0,5%) | WordPress core kèm 12 plugin phổ biến (WooCommerce, Elementor, Jetpack, Wordfence, Yoast, UpdraftPlus, WP File Manager và các plugin khác), Joomla 6.2, Drupal 11.4, quét nguyên cấu trúc thư mục thật. Trước đợt này signature báo nhầm 8 file trong số đó. [Phần phiên bản chưa ghi lại và công thức đo mới](MEASUREMENT.md) |
| Signature webshell, thực tế | 16/16 phát hiện, 0/12 báo nhầm | 16 dạng shell thật, đối chứng bằng 12 mẫu code sạch chọn đúng những cấu trúc mà pattern viết vội hay báo nhầm. Là phép đo một lần trên mẫu sống, **không** chạy lại được từ repo này |
| Bộ mẫu hồi quy cho signature | 22/22 phát hiện, 0/24 báo nhầm, 21/21 pattern có mẫu, 2/2 mẫu mục 7 được report nêu tên | `tools/test-signatures.sh`, commit kèm và chạy lại được: mỗi pattern một fixture tổng hợp, cộng các mẫu code sạch đối chứng — có một mẫu cho mỗi lỗi báo nhầm mà bộ code sạch làm lộ ra. Đã kiểm là nó **thất bại đúng lúc cần** — pattern hỏng cú pháp, pattern bị xoá, pattern quá tham, và report rỗng |
| Chống dọn + inject client-side | 5/5 phát hiện, 0/7 báo nhầm | Mẫu lấy từ một vụ xâm nhập thật, gồm loader dùng XOR key lặp |
| Ngưỡng phát hiện tổng quát | Phân biệt rõ | Đo thật: payload độc có chuỗi base64 **56.030** ký tự, icon nhúng hợp lệ **1.467** |
| Toàn vẹn core Joomla (`--checksums`) | Báo đủ 5/5 file bị cài cắm, 0 báo sai trên ba bản phát hành nguyên vẹn | Lab: Joomla 3.10.12, 5.3.4 và 6.2.0 nguyên bản cho 0 sửa / 0 thêm; một site 6.2.0 có file PHP core bị sửa, JS core bị sửa, và PHP thả vào thư mục component của core, thư mục gốc và `libraries/vendor` bị báo đủ cả năm, trong khi `configuration.php`, `autoload_psr4.php` do Joomla tự sinh, một component và một plugin bên thứ ba, và cache trang không bị báo. Một phiên bản không tồn tại bị ghi là chưa kiểm |
| Baseline drift (`tools/baseline.sh`) | báo đủ mọi loại thay đổi; không báo file rác trong cache hay file không đổi | `tools/test-baseline.sh`, chạy trong CI trên sáu môi trường Linux: PHP bị sửa, mới, bị xoá và đổi quyền, PHP nằm sâu hai cấp trong thư mục cache, `.htaccess`, một crontab, một unit được bật bằng symlink mới và một symlink bị đổi đích đều được báo ở nhóm ưu tiên; một ảnh mới ở nhóm thứ yếu; file không phải PHP thay đổi trong cache và file không đổi không bị báo. Trên một host Virtualmin thật, so sánh ngay sau khi lấy baseline cho kết quả sạch, và một file PHP thả vào được báo. Bài test bắt được một lỗi trước khi phát hành: quy tắc loại trừ khớp cả đường dẫn đầy đủ, nên webroot nằm dưới bất kỳ thư mục nào tên `tmp` mất hết file không phải PHP |
| Đảm bảo chỉ đọc | **PASS — 21 section, có và không có `--json`, trên cả sáu môi trường Linux CI** | `tools/verify-readonly.sh` chạy trọn scanner trên cây fixture gồm cả ba họ CMS; sha256, quyền và danh sách file giống hệt trước/sau. Các lần CI Phase 3/4 đã merge dẫn bên dưới đều pass; chỉ cho phép đầu ra report/JSON đã chỉ định. Cây tổng hợp không kiểm chứng đường dẫn panel |

Các dòng này **không** nói cùng một điều. Hai dòng bộ mẫu công khai là phép đo duy nhất trên một
lượng lớn mã độc thật và code sạch thật, và đó là con số trung thực nhất: khoảng một phần ba
webshell công khai lọt qua mọi kiểm tra theo nội dung. Trong 255 mẫu mà bộ pattern cũ bỏ sót, 61
mẫu không đọc input nào và không gọi hàm kiểu eval hay exec nào — là file include, mảnh code và
file cấu hình trong bộ sưu tập chứ không phải shell — nên tỉ lệ sót trên shell thật thấp hơn con
số thô, nhưng không đủ thấp để coi signature là đủ. Đó là lý do toolkit còn dựa vào đối chiếu
package (`--checksums`) và baseline lúc sạch, hai cách không cần nhận ra mã độc. Dòng thực tế là
kết quả mã độc của một vụ thật, một lần; dòng hồi quy là thứ ai cũng chạy lại được sau khi sửa
pattern. Các bộ mẫu không nằm trong repo này, vì repo không chứa mã độc; nguồn và phương pháp ở
trên đủ để dựng lại.

Các bài tự kiểm chạy trong [CI](../../.github/workflows/tests.yml) ở mỗi lần push và mỗi
pull request: trên runner Ubuntu với quyền root, và trong container CentOS 7, AlmaLinux 8 và 9,
Debian 12, Ubuntu 24.04. Đó là nơi lớp đầu-cuối của bài test signature — lớp chạy scanner rồi
đọc ngược report — lần đầu chạy với chính `webshell-triage.sh` thay vì một scanner giả sinh ra
report. Tới Phase 2, cả sáu môi trường đã chạy trọn 20 section khi đó và report gọi
tên đủ mọi fixture. Phase 3 đã thêm section 19.
[CI Phase 3 lần 47019744704](https://github.com/davidthuong/webserver-ir-toolkit/actions/runs/47019744704)
và [CI Phase 4 lần 47027015901](https://github.com/davidthuong/webserver-ir-toolkit/actions/runs/47027015901)
đã merge đều pass cả sáu môi trường, gồm phép kiểm chỉ đọc 21 section của
`tools/verify-readonly.sh` có/không `--json` và nghiệm thu kiểm kê/ngân sách thời gian.
Đó là kết quả CI đã ghi nhận, không phải phép đo corpus mới hay bằng chứng trên
host bị chiếm cho các panel.

Điều một lần chạy xanh **không** chứng minh, nói rõ đúng tinh thần của tài liệu này: bất cứ thứ
gì liên quan tới control panel. Không runner nào cài DirectAdmin, Plesk hay cPanel, nên CI chỉ
kiểm scanner trên hệ điều hành, bash và grep đó với một webroot tổng hợp, và không nói gì về
việc nhận diện panel, crontab theo user hay đường dẫn log của panel. Bảng bên dưới không đổi vì
nó. Phần kiểm chứng thực tế đứng sau bảng đó đến từ một host production mà nhóm duy trì không
còn quyền truy cập, nên các dòng ấy là ghi nhận về thứ đã quan sát được, không phải thứ được
kiểm lại sau mỗi thay đổi.

### Phạm vi nền tảng

| Stack | Trạng thái |
|---|---|
| CentOS 7 / dòng RHEL | **Đã kiểm chứng thực tế** trên CentOS 7; máy lab AlmaLinux 9.7 (Virtualmin); AlmaLinux 8 mới chỉ trong CI |
| DirectAdmin | **Đã kiểm chứng thực tế** |
| OpenLiteSpeed | **Đã kiểm chứng thực tế** — gồm cả việc `.htaccess` bị bỏ qua trong im lặng |
| ProFTPD | **Đã kiểm chứng thực tế** |
| Imunify360 | **Đã kiểm chứng thực tế** trên bản có license. Agent 8.11 do cPanel cài kèm (bản miễn phí ImunifyAV) đã kiểm trong lab: CLI và định dạng config khác, và scanner giờ nói rõ nó gặp sản phẩm nào |
| Apache | Đã kiểm trong lab với Apache 2.4 trên AlmaLinux 9 dưới Virtualmin, và với EasyApache của cPanel: nhận diện web server, `AllowOverride`, log theo site, và tên miền cho `--http` đọc từ các khối `<VirtualHost>`. Chưa chạy trên host Apache bị chiếm |
| Plesk | Đã kiểm trong lab trên Plesk Obsidian 18.0.82 (image container của hãng, service khởi động tay, không có systemd): nhận diện panel, document root đọc từ database của panel, scheduled task, mô hình nginx đứng trước Apache và log theo từng site. Lần chạy đó tìm ra bốn lỗi, đều thuộc loại "section rỗng trông như sạch". Đã kiểm lại sau các thay đổi dùng chung về log, FTP và `--http` bằng `tools/lab-check.sh`: 10/10. `--http` mới được kiểm tới mức đọc tên miền từ database của panel và tải đúng server; container không chạy được Apache của Plesk sau nginx khi không có systemd, nên phần so sánh nội dung được kiểm trên cPanel và CyberPanel thay vào đó. Chưa chạy trên host Plesk bị chiếm |
| cPanel | Đã kiểm trong lab trên cPanel & WHM 138 (Ubuntu 24.04, cài thật, license trial, một account có subdomain và addon domain): nhận diện panel, document root đọc từ `/var/cpanel/userdata` kể cả addon domain nằm ngoài `public_html`, crontab theo user, đường dẫn EasyApache và `AllowOverride`, PHP binary, log đăng nhập, và các file `.gz` theo tháng mà cPanel dồn access log vào. Mẫu thử là tổng hợp; chưa chạy trên host cPanel bị chiếm |
| nginx | Theo tài liệu |
| LiteSpeed Enterprise | Theo tài liệu — phân biệt edition rất quan trọng, và script **từ chối đoán** |
| CyberPanel | Đã kiểm trong lab trên CyberPanel 3.0 với OpenLiteSpeed 2.5.7 (Ubuntu 24.04, cài thật, một site có child domain): nhận diện panel, document root, crontab theo user, access log theo site, đăng nhập Pure-FTPd đọc từ `/var/log/syslog`, và tên miền cho `--http` đọc từ cấu hình vhost của OpenLiteSpeed. Lần chạy đó tìm ra ba lỗi: không nhận ra panel, báo không có FTP trong khi FTP đang chạy, và `--http` không tải site nào. Mẫu thử là tổng hợp; chưa chạy trên host CyberPanel bị chiếm |
| Virtualmin | Đã kiểm trong lab trên Virtualmin 8.3 GPL (AlmaLinux 9.7, LAMP, ProFTPD, một virtual server có sub-server) bằng `tools/lab-check.sh`: 10/10. Lần chạy đó tìm ra ba lỗi: không nhận ra panel, `--http` không biết tên miền của site chính, và đăng nhập ProFTPD qua PAM không khớp mẫu FTP nào. Mẫu thử là tổng hợp; chưa chạy trên host Virtualmin bị chiếm |
| Debian / Ubuntu | Scanner và cả hai bài tự kiểm chạy trong CI và trên một host Ubuntu 24.04 thật không có panel; đường dẫn package và log viết theo tài liệu, chưa chạy trên host bị chiếm |

Hai tính năng **chưa từng dùng** trên sự cố thật: `--http` (fetch black-box và so sánh
cloaking) và `--checksums` (đối chiếu package WordPress). Cái thứ hai xét về cấu trúc là check
mạnh nhất trong toàn bộ toolkit, vì nó hỏi file có khớp bản upstream phát hành hay không, chứ
không hỏi nó có giống thứ ai đó từng mô tả hay không.

Cả hai giờ đã chạy trong lab, trên một site WordPress 7.1 dưới cPanel với các thay đổi cố ý và
vô hại. `--checksums` báo đúng một file core bị sửa, một file thêm vào core, một file plugin bị
sửa và một file thêm vào plugin. `--http` báo đúng một thẻ script chỉ phục vụ cho thiết bị di
động đến từ công cụ tìm kiếm — sau khi sửa, vì trước đó nó suy ra tên miền từ đường dẫn kiểu
DirectAdmin và lặng lẽ không fetch gì trên mọi panel khác. Không kết quả nào nói lên chúng sẽ
ra sao trước một kẻ tấn công đang cố vượt qua chúng.

---

## Sắp làm

Xếp theo mức giảm rủi ro report bị sai trong im lặng.

**Toàn vẹn extension Joomla.** `--checksums` giờ đã đối chiếu core Joomla với bản phát hành chính
thức. Extension bên thứ ba thì chưa: không có nguồn tập trung cho các bản phát hành của chúng, mà
trong vụ sự cố, phần lớn backdoor và đường vào lại nằm ở đó. Bước tiếp theo là đối chiếu extension
đã cài với gói phát hành của chính nó, khi tìm được gói đó.

**Xuất định dạng máy đọc được — đã triển khai, phủ finding một phần.** `--json FILE`
xuất JSON Lines với run/summary, trạng thái đủ 21 section, kiểm kê section 19 và
finding cho section
5, 6, 7, 8, 9, 12, 16, 17. Section 6 có ID signature được phát hành; kiểm tra tùy chọn
có bản ghi khả năng chạy rõ ràng. Xem [JSON.md](JSON.md). Phủ finding cho
1, 2, 2B, 3, 4, 5B, 10, 11, 13, 14, 15, 18 vẫn là việc tiếp theo. CI Phase 2 thêm
kiểm tra UTF-8/JSON, an toàn ghi và giữ nguyên text khi không bật JSON; không mở rộng
khẳng định kiểm chứng panel hay thay thế bằng chứng đo lường lịch sử ở trên.

**Baseline ngoài máy.** `tools/baseline.sh` lưu baseline ngay trên máy nó theo dõi, nên kẻ có
quyền root sửa được cả hai. Công cụ in ra hash của baseline để người vận hành giữ ở nơi khác; đưa
chính baseline ra ngoài máy và so sánh từ đó sẽ đóng nốt khoảng hở này.

**Bảng thuật ngữ song ngữ.** `containment` và `mitigation` hiện có chỗ đang dịch lẫn nhau. Một
bảng thuật ngữ sẽ giữ hai nhánh ngôn ngữ không trôi xa nhau khi có người đóng góp.

---

## Về sau

**Công cụ dọn dẹp có backup và rollback**, tách hoàn toàn khỏi scanner và không bao giờ được
scanner gọi. Đảm bảo chỉ đọc chính là lý do người xử lý sự cố dám chạy scanner giữa lúc đang
có sự cố, và đảm bảo đó không thương lượng. Công cụ dọn nếu có sẽ nhận **danh sách file do
người duyệt** làm đầu vào.

**Sửa chữa từ thực tế cho các stack chưa kiểm chứng.** Đây là thứ người bảo trì không tự tạo
ra được; cần người đang vận hành đúng stack đó. Một dòng sửa đường dẫn log giá trị hơn một
tính năng mới.

---

## Không làm

**Không khai thác, không quét host mình không quản trị, không có chức năng "kiểm tra xem người
khác có dính không".** Đây là công cụ phòng thủ để soi server của chính mình.

**Không tự động xoá hay quarantine trong scanner.** Như trên — tính chất chỉ đọc là thứ chịu
lực.

**Không duy trì cơ sở dữ liệu lỗ hổng.** Các advisory được trích dẫn như ví dụ minh hoạ cách
truy đường vào, kèm liên kết tới nhà cung cấp để tra phạm vi version hiện hành. Tự nuôi dữ
liệu version ở đây sẽ tạo ra một cơ sở dữ liệu cũ mà người ta lại tin.

**Không thay thế scanner thương mại.** Điểm mạnh của bộ này là bề mặt persistence và truy vết
đường vào — thứ Imunify360, maldet và ClamAV không phủ. Chạy **song song**, không thay thế.

---

## Đóng góp

Xem [CONTRIBUTING.md](../../CONTRIBUTING.md). Đóng góp giá trị nhất, theo thứ tự: sửa chữa cho
các stack đánh dấu chưa kiểm chứng ở trên, code sạch bị scanner báo nhầm, và kỹ thuật né tránh
mà pattern bỏ sót — mô tả bằng **bản tái hiện tối giản tổng hợp**, không bao giờ gửi kèm mẫu thật.

**Đóng góp bằng tiếng Việt hoàn toàn được**, không cần dịch.
