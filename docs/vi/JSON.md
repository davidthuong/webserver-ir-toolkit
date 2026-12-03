# Xuất JSON Lines

[English](../en/JSON.md) · [README](README.md)

## Bật và lưu an toàn

```bash
sudo bash webshell-triage.sh --root /srv/www/site --out /root/triage.txt \
  --json /root/triage-new.jsonl
```

JSON chỉ bật khi yêu cầu. Report vẫn được tạo; header chỉ thêm một dòng
`json:   /absolute/path`. Không có `--json` thì nội dung report và terminal không
đổi. Scanner ghi report, file JSON nếu được yêu cầu và dữ liệu tạm riêng trong
WORK; không sửa các file đang kiểm tra.

- FILE phải là **file mới**, có thư mục cha tồn tại, cho phép ghi và truy cập.
  Đường dẫn vật lý của thư mục cha được đổi thành tuyệt đối trước khi quét hoặc
  đổi thư mục. Đường dẫn tương đối tính từ thư mục khởi chạy.
- Từ chối mọi đích đã tồn tại và symlink, kể cả symlink treo. Từ chối đường dẫn
  trùng report, kể cả đích dự phòng. Việc từ chối đích JSON đã tồn tại xảy ra
  **trước khi chạm vào report**.
- File được tạo độc quyền bằng noclobber của bash và giữ mở trên fd 9. Bản ghi
  được đệm trong WORK, **chỉ ghi ra fd này khi kết thúc**. File JSON rỗng không
  thể tự khớp signature khi đang quét, kể cả nằm trong thư mục được quét. Trên
  host đáng ngờ, dùng thư mục đầu ra được bảo vệ: tạo độc quyền không ngăn được
  kẻ tấn công sửa chính thư mục cha.
- Bị ngắt hoặc lỗi sớm có thể để lại file rỗng. Lỗi ghi cuối lần chạy có thể để
  lại dữ liệu thiếu; chỉ dùng kết quả khi có cả `run` đầu tiên và `summary` cuối.
  Việc đọc buffer, ghi nối bản ghi/bộ đếm và ghi descriptor đều được kiểm tra rõ
  ràng, không dựa vào `set -e`. Cờ lỗi trong WORK truyền lỗi ghi nối từ subshell
  pipeline về tiến trình cha; lỗi đọc buffer không thể theo sau bằng summary
  thành công. Không tạo FILE trước bằng `touch`; lần chạy lại cần tên khác.
- Trong chế độ JSON, `--days` phải là số nguyên thập phân không âm. Scanner không
  cần dependency mới lúc chạy: không Python, jq hay iconv.

## Bản ghi và thứ tự trường

UTF-8 JSON Lines: mỗi dòng kết thúc bằng LF chứa một object, không có array bao
ngoài. Bỏ qua trường chưa biết. Trường mà kiểm tra không biết được sẽ **bị bỏ**,
không dùng `null`. Thứ tự dưới đây cố định ở phía phát sinh; phía đọc nên dùng key.

### `run` — bản ghi đầu tiên

Thứ tự: `type`, `schema`, `tool`, `version`, `host`, `started`, `root`, `panels`, `webserver`,
`roots`, `options`.

| Trường | Ý nghĩa |
|---|---|
| `type` | `run` |
| `schema` | Số nguyên `1` |
| `tool` | `webshell-triage.sh` |
| `version` | `IR_VERSION` của công cụ, hiện là `0.2.0`; bổ sung trong schema 1 |
| `host` | Hostname dùng trong report |
| `started` | Mốc UTC ISO-8601 kết thúc bằng `Z`, lấy trước khi quét |
| `root` | Boolean: có UID 0 hay không; false nghĩa là kiểm tra có thể thiếu |
| `panels` | Array gồm mọi panel phát hiện được; rỗng nếu không biết |
| `webserver` | Mô tả web server phát hiện được; dùng `unknown` khi chưa xác định |
| `roots` | Các root thực sự được quét sau loại trùng, không phải đầu vào CLI chưa kiểm |
| `options` | Theo thứ tự: `days` (số nguyên), `http`, `checksums`, `no_nice`, `explicit_roots` (boolean). `no_nice` mô tả cờ CLI, không phải độ ưu tiên process được kế thừa |

Các trường nhận diện mô tả lần chạy đã hoàn thành dù `run` được ghi đầu tiên.
Phase 4 thêm `version` ngay sau `tool`, giữ nguyên `schema:1`.
Header text cũng thêm `  version=0.2.0` ở cuối; `--version` in phiên bản mà không quét.

### `finding` — bằng chứng trong report, không phải kết luận mã độc

Thứ tự section 6: `type`, `section`, `check`, `sig_id` nếu có, `path`, `line` nếu
có, `excerpt`, rồi `mtime`, `owner`, `size`, `perm` nếu có.

```json
{"type":"finding","section":"6","check":"signature","sig_id":"WSIR-SIG-001","path":"/srv/www/site/suspect.php","line":12,"excerpt":"example match","mtime":"2026-11-30T10:00:00Z","owner":"siteuser","size":123,"perm":"644"}
```

- `section` là ID dạng chuỗi; `check` là slug kebab-case ổn định của kiểm tra con.
- `sig_id` lấy từ block SIGIDS được build vào scanner, theo thứ tự PATTERNS.
  Chỉ gán ID cho tối đa 150 ứng viên thực sự được report nêu tên, bằng một grep
  cho mỗi pattern trên tập đó, tối đa bốn dòng nguồn khớp trên mỗi file. Nhiều
  match trên cùng một dòng chỉ tạo một dòng tra cứu gán ID cho mỗi ID. Dấu NUL
  phân cách tên file giữ an toàn khi đường dẫn chứa dấu hai chấm. File SIGIDS chỉ
  được tạo khi bật JSON, nên danh sách file mới nhất không JSON không có thêm
  file dữ liệu nội bộ. Gán ID **theo dòng nguồn**: một hit khớp nhiều ID tạo
  một bản ghi cho mỗi ID, theo thứ tự pattern. Nhiều hit `grep -o` cùng dòng vẫn
  là các bằng chứng riêng. Nếu bất ngờ không gán được ID thì bỏ trường `sig_id`.
- `line` là số dòng nguồn thập phân dương khi hit được in có dạng `N:MATCH` hợp
  lệ. `excerpt` chính là dòng `hit: N:MATCH` của section 6 sau phép cắt cả dòng
  200 byte hiện có, bỏ phần thụt đầu và tiền tố `hit: N:`; vì vậy có thể ngắn hơn
  200 byte. Với diagnostic file binary hoặc dòng không có số dòng hợp lệ, bỏ
  `line` và `sig_id`, còn `excerpt` giữ nguyên cả dòng report đã in, gồm tiền tố
  `    hit: `. Vẫn giữ path và metadata biết được; không bịa dòng `0`. Pipeline
  grep tạo report văn bản không thay đổi.
- `mtime` là UTC ISO-8601 `Z`, chuyển từ epoch trong cùng lần stat dùng cho
  metadata đã in; `owner` là phần user, `size` là số byte dạng số nguyên, `perm`
  là chuỗi quyền bát phân. Trường stat không đọc được sẽ bị bỏ.

Các section khác: `type`, `section`, `check`, `path` nếu có, `excerpt`, rồi
`excerpt_truncated` nếu cần. Excerpt là dòng report, cắt còn tối đa 200 **byte
đầu vào**; `excerpt_truncated:true` cho biết JSON phải cắt thêm. Quy tắc `path`
giống bộ gom artifact hiện có: lấy token cuối phân cách bằng dấu cách nếu token
bắt đầu bằng `/`, kể cả đường dẫn tuyệt đối đứng riêng. Đây không phải parser
cho tiền tố grep hay mọi tên file chứa dấu cách. Bằng chứng vẫn có excerpt khi
không tách được path. Section 6 truyền path riêng, không dùng quy tắc này.

Danh sách file, nội dung cron, bất thường quyền và chẩn đoán checksum cũng là
bản ghi bằng chứng. Số đếm là **số bản ghi được xuất**, không phải số file duy
nhất, số site, số ca nhiễm xác nhận hay điểm mức độ nghiêm trọng.

### `check` — khả năng chạy kiểm tra con

Thứ tự: `type`, `section`, `check`, `status`, `reason`. Loại bản ghi bổ sung này
làm rõ kiểm tra tùy chọn mà không ghi nhầm cả section 17 thành skipped.
`http`, `wordpress-checksums`, `joomla-checksums` có `not-requested` khi cờ tương
ứng tắt. Thiếu wp-cli, không hạ được quyền và không biết domain HTTP tạo chẩn
đoán `skipped`. Chúng không phải finding và không tăng số đếm. Section 6 không
có webroot tạo `check:temporary-directories,status:ran` nếu vẫn chạy phần quét thư
mục tạm có sẵn; bản ghi này không đổi trạng thái `skipped` của section. Không
tự bịa root skip cho các kiểm tra khác thực sự vẫn chạy.

### `inventory` — metadata CMS đã cài, không phải finding

Thứ tự: `type`, `cms`, `version` nếu biết, `root`, `extensions`, `extensions_truncated`.
Mỗi thư mục site vật lý phát hiện được có một bản ghi trong section 19. `cms` là
`wordpress`, `joomla` hoặc `drupal`; Drupal 7 cũng dùng `drupal`. `root` giữ nguyên
đường dẫn tuyệt đối do `cd -P` phân giải. Text cũng giữ toàn bộ root, escape gạch
chéo ngược và control byte (`\n`, `\t`, `\xNN`), không cắt mất định danh site.

```json
{"type":"inventory","cms":"wordpress","version":"6.4.3","root":"/srv/www/site","extensions":[{"kind":"plugin","slug":"woocommerce","name":"WooCommerce","version":"8.5.2"},{"kind":"mu-plugin","slug":"loader"}],"extensions_truncated":false}
```

Thứ tự extension: `kind`, `slug`, `name` nếu biết, `version` nếu biết, rồi `core`
(boolean, chỉ Joomla). Bỏ trường tên/phiên bản không biết, không dùng `null`; text
hiện `?` nếu thiếu phiên bản. Kind của WordPress: `plugin`, `mu-plugin`, `theme`;
Joomla: `component`, `module`, `plugin`, `template`, `package`, `library`; Drupal:
`module`, `theme`, `profile`. Slug plugin Joomla là `group/name`; slug khác lấy từ
tên thư mục hoặc basename metadata, không lấy đường dẫn do manifest khai báo.

- Chỉ xét ROOTS hiện có và thư mục con trực tiếp, loại trùng bằng đường dẫn vật lý.
  Bỏ thư mục site ứng viên, file metadata và thư mục trung gian trong site nếu là
  symlink. Không quét cây đệ quy lần nữa. Khi nhiều dấu hiệu cùng tồn tại, ưu tiên
  WordPress, rồi Joomla, rồi Drupal.
- Đọc phiên bản core ở các file cố định. WordPress đọc **comment trong 8 KiB đầu**
  của plugin/theme, có cả plugin một file; thư mục plugin không header thuộc
  section 16, không được thêm vào kiểm kê. Vẫn liệt kê file PHP must-use không
  header. File plugin/theme thường, không symlink được chọn sơ bộ bằng một batch
  xargs/grep phân cách NUL cho mỗi loại, không đọc/parse lần lượt từng file. Grep
  sơ bộ có thể đọc quá 8 KiB; chỉ parser comment có giới hạn mới chọn mục kiểm kê.
  Không match là bình thường; grep lỗi thì bỏ cả phần ứng viên đã xuất của batch
  đó, không hủy scan. Một file đối chứng khớp cố định trong WORK phân biệt không
  match với lỗi qua các batch xargs chia theo giới hạn đối số; đường dẫn đối chứng
  luôn bị loại trước khi đọc metadata. Không kiểm kê Joomla <3. Chỉ đọc manifest có
  root extension/install của Joomla hiện đại tại các vị trí nông đã nêu.
- Drupal 8+ dùng glob độ sâu cố định cho `.info.yml` trong modules/themes/profiles
  và modules/themes của từng site, gồm submodule; Drupal 7 dùng `.info` trong
  từng site. Không đọc `core/`, `tests/`, `node_modules/`. Đây là parser scalar đơn
  giản, **không phải trình thông dịch XML/YAML/PHP đầy đủ**: không mở entity, tải
  DTD, include, tính biểu thức, đọc giá trị YAML nhiều dòng hay truy vấn activation/database.
- Giới hạn đọc/parse metadata là 8.192 byte cho header/metadata extension Drupal,
  65.536 byte cho phiên bản core/manifest Joomla. Joomla thử prefix 512 byte trước,
  chỉ dừng sớm khi cả ba trường metadata đã đóng ngoài comment/CDATA; nếu chưa đủ
  thì đọc phần còn lại trong cùng giới hạn 64 KiB. Một lượt duyệt token lấy
  name/version/author đầu tiên. Trường nằm sau giới hạn được coi là chưa biết.
  Tên/slug/phiên bản chỉ giữ dòng đầu, bỏ nháy và khoảng trắng hai đầu, loại C0/DEL,
  cắt còn **100 byte đầu vào**. Sau đó `json_str` sửa UTF-8 sai. Text in nguyên giá
  trị scalar đã làm sạch (dòng extension không nhận là core còn hiện tên); không
  áp dụng giới hạn 100 byte này cho root.
- Joomla `core:true` chỉ nghĩa là **manifest tự khai author `Joomla! Project`**,
  không xác minh toàn vẹn. Text luôn giữ mọi slug/phiên bản được chấp nhận: mỗi
  extension bên thứ ba một dòng, nhóm tự nhận core gộp và ngắt dòng ở 200 byte.
  Backdoor cũng tự khai author như vậy được; đừng loại nhóm này khỏi việc rà soát.
- Tối đa MAXHITS (400) site và 400 extension/dòng report mỗi site. Chạm giới hạn
  được báo trong text và `truncated:true` của section 19; giới hạn extension còn
  đặt `extensions_truncated:true` tại site. Số đếm chỉ gồm mục đã chấp nhận, không
  phải toàn bộ bản cài khi đã cắt bớt. Dòng core-claimed dài có thể chạm giới hạn
  dòng trước khi đủ 400 mục. Không spawn process theo từng file extension.

Đây là metadata chưa xác minh của file đã cài, không phải trạng thái bật/tắt hay
thông tin lỗ hổng. Kiểm kê không so phiên bản, gắn cờ cũ, gọi mạng, chạy PHP, wp-cli
hay drush. Thay file giữa lúc quét vẫn có race: kiểm tra file thường và symlink
không phải snapshot nguyên tử hay thao tác mở với `O_NOFOLLOW`.

### `section` — mọi section, gồm 2B, 5B, 19 và 18

Thứ tự: `type`, `id`, `title`, `status`, `reason` nếu có, `findings`, `truncated`,
rồi `inventory` chỉ ở section 19 (số bản ghi site đã xuất). Section 19 luôn có
`findings:0`: kiểm kê không vào ARTIFACTS hay tổng số nhiễm/account.
Xuất một bản ghi khi mở section kế tiếp; đóng section 18 trước summary.
Thứ tự section là `1,2,2B,3,4,5,5B,6,7,8,9,10,11,12,13,14,15,16,17,19,18`:
**tra bằng ID, không dựa vào vị trí**. Section 19 chạy trước 18 để SUMMARY luôn cuối.

- `status`: `ran`, `skipped`, hoặc `not-requested`; `reason` giải thích vì sao
  không chạy. `ran` là đã thử chạy, **không** đảm bảo mọi lệnh thành công hoặc
  đọc được mọi file. Lần chạy không phải root không bị mô tả ngầm là kiểm đủ.
- Không có root: section 6–12, 16, 17, 19 là `skipped` với lý do chính xác `no webroots`.
  Section 19 in `no webroots -- nothing to inventory`. Có root nhưng không thấy CMS
  thì section 19 là `ran`, `inventory:0`, và text nói rõ không tìm thấy bản cài.
  Section 6 vẫn giữ phần quét thư mục tạm có sẵn, với khả năng chạy được báo riêng
  như trên; finding từ phạm vi này vẫn có thể xuất hiện. Trạng thái section mô tả
  khả năng quét webroot, không khẳng định mọi kiểm tra phụ đều bị bỏ qua, tương tự
  section 14 vẫn có thể liệt kê hoạt động đăng nhập.
- Section 5B skipped nếu thiếu cả Imunify và maldet. Section 14 skipped với
  `no access logs found` khi không tìm được access log; phần liệt kê đăng nhập
  riêng trong section đó vẫn có thể chạy. Không có nhánh hiện hữu nào bỏ cả
  section chỉ vì không phải root.
- `findings` đếm bản ghi finding của section, gồm nhiều ID cho một hit; số 0 ở
  section chưa phủ finding không đồng nghĩa sạch.
- `truncated` là true khi có ứng viên section 6 thứ 151, hoặc cap của section
  thấy MAXHITS+1 dòng (MAXHITS mặc định 400). MAXHITS dòng report đầu không đổi.
  Các giới hạn `head` nhỏ hơn như bốn hit signature hay top mười chưa được cờ
  này theo dõi toàn diện.

### `summary` — bản ghi cuối

Thứ tự: `type`, `ended`, `sections`, `verdict_sections`, `skipped_sections`,
`findings_total`, `inventory_sites`. `ended` là UTC `Z`. `sections` ánh xạ mọi ID
tới `{status,findings}`. `verdict_sections` liệt kê ID có `ran`, không phải section
đã được xác nhận độc lập là sạch; `skipped_sections` liệt kê các ID còn lại.
`findings_total` là tổng bản ghi finding, không phải số file nhiễm duy nhất.
`inventory_sites` bằng `inventory` của section 19 và số bản ghi kiểm kê đã xuất,
tách biệt với finding. Các trường bổ sung này vẫn giữ `schema:1`.

## Phạm vi và slug kiểm tra ổn định

Cả 21 section đều có bản ghi section. Section 19 chỉ xuất bản ghi kiểm kê.
Hiện xuất finding cho:

| Section | Slug `check` |
|---|---|
| 5 | `ld-so-preload`, `ld-preload-env`, `user-crontab`, `system-cron`, `directadmin-crontab`, `plesk-scheduled-task`, `systemd-recent`, `systemd-command`, `shell-startup`, `ssh-authorized-key`, `ssh-config-sudoers`, `account`, `suid` |
| 6 | `signature` |
| 7 | `long-line`, `two-step-variable-function`, `two-step-command`, `low-whitespace` |
| 8 | `php-in-non-php` |
| 9 | `htaccess`, `htaccess-cloaking`, `php-ini` |
| 12 | `upload-dir-executable`, `double-extension` |
| 16 | `owner-readonly`, `world-writable`, `zero-byte-php`, `random-text`, `wordpress-autoloader`, `plugin-no-header`, `unexpected-core-directory`, `xor-decoder`, `document-element-script`, `builtin-name`, `blockchain`, `cloaking` |
| 17 | `long-base64`, `long-line`, `wordpress-checksums`, `joomla-checksums`, `php-in-non-php`, `http` |
| 1, 2, 2B, 3, 4, 5B, 10, 11, 13, 14, 15, 18 | Chỉ có bản ghi section; phủ finding là việc tiếp theo |

## Escape, giới hạn và tính ổn định

`json_str` dùng vòng lặp byte thuần bash với `LC_ALL=C` **cục bộ**, kiểm UTF-8
(gồm chuỗi overlong, surrogate và biên U+10FFFF), giữ nguyên văn bản đa byte hợp
lệ, thay mỗi byte sai bằng U+FFFD (`�`). Không dùng iconv. ASCII in được có
đường nhanh không tạo process, chỉ escape nháy kép và gạch chéo ngược. Control
byte dùng escape JSON ngắn nếu có, còn lại dùng `\u00XX`, kể cả DEL. Chuỗi bash
không chứa được NUL.

Ở đây GNU `cut -c1-200` cắt theo byte: excerpt report có thể kết thúc giữa một ký
tự UTF-8; JSON sửa chuỗi hỏng đó bằng U+FFFD. Giới hạn 200 byte áp dụng cho bằng
chứng đầu vào trước escape/thay thế, không phải độ dài JSON trên dây. Tên file
chứa newline không biểu diễn trung thực được qua pipeline hướng dòng hiện tại;
đây cũng là giới hạn có sẵn của text report. File đổi giữa lúc quét có thể làm
metadata hoặc gán hit bị lệch theo thời điểm; đây không phải snapshot nguyên tử.

Trong các phiên bản minor 0.x, schema chỉ thay đổi theo hướng bổ sung: phía đọc
phải bỏ qua key và loại bản ghi chưa biết. Có thể thêm trường, gồm `version` ở
Phase 4, và kiểm tra được phủ mới; không coi số đếm giữa hai lần là so sánh được
nếu chưa xem phạm vi và trạng thái section. Thay đổi phá tương thích cần giá trị
`schema` mới. CI trên cây tổng hợp không chứng minh đường dẫn control panel.

## So sánh hai lần chạy

jq là công cụ phân tích tùy chọn, **không phải dependency của scanner**:

```bash
jq -c 'select(.type=="finding") | {section,check,sig_id,path}' a.jsonl | sort > a.txt
jq -c 'select(.type=="finding") | {section,check,sig_id,path}' b.jsonl | sort > b.txt
comm -13 a.txt b.txt    # newly observed records
comm -23 a.txt b.txt    # records no longer observed
```

Xem summary cuối và các section skipped/truncated trước. Phép so này không xét
excerpt hay timestamp, cũng không chứng minh finding biến mất là đã khắc phục.

## Test và so sánh text khi không bật JSON

```bash
bash tools/test-json.sh                       # JSON + inventory/filter helpers; workstation-safe
bash tools/build-signatures.sh --check
# Linux/CI only, never on a workstation with endpoint AV:
bash tools/test-signatures.sh -v
bash tools/verify-readonly.sh
```

CI so commit Phase 3 `a9620cc` với scanner này không bật JSON trong từng distro
container sạch, trước test tạo fixture. Chỉ bỏ đúng token `  version=X.Y.Z` thêm
ở cuối **header MỚI**. Cả hai luồng phải có đúng một header đúng dạng; thiếu,
trùng hoặc sai dạng đều **FAIL**. So sánh toàn bộ section 19 và dòng tổng kết CMS,
không còn loại trừ. Test helper an toàn cho máy trạm kiểm header sai dạng và việc
giữ nguyên nội dung kiểm kê.

Giữ các phần che cũ: hàng process/socket của section 3/4, ngày header, uptime/load,
tên WORK ngẫu nhiên và timestamp trong đúng lệnh lưu bằng chứng dưới NEXT STEPS:
`tar czf /root/evidence-YYYY-MM-DD-HHMM.tar.gz -T /tmp/tmp.<WORK>/cand`. Phần che
timestamp không sửa bằng chứng excerpt. Lệnh chạy lại chính xác từ checkout đã có
commit đó, không cần thêm mạng:

```bash
git show a9620cc:webshell-triage.sh | docker exec -i lab bash -c 'cat > /opt/phase3-scanner.sh'
docker exec lab bash /src/tools/test-text-parity.sh /opt/phase3-scanner.sh
# Inventory timings deliberately keep their older Phase 2 comparison:
git show b4ae960:webshell-triage.sh | docker exec -i lab bash -c 'cat > /opt/phase2-scanner.sh'
docker exec lab bash /src/tools/test-inventory.sh /opt/phase2-scanner.sh
```

Test kiểm kê đối chiếu tập CMS/extension fixture vô hại chính xác, JSON nghiêm ngặt
và text, rồi thêm dữ liệu quy mô lớn vào cây benchmark: một site WordPress với
40 plugin, 40 header chính và **600 file PHP không header, mỗi file ~20 KiB**,
cùng một site Joomla với **200 manifest kiểu core, mỗi file ~4 KiB**. Test kiểm
cả hai site lớn thực sự có mặt trong report mới. Đo thời gian không JSON bằng
`date +%s%N`: bảy lần xen kẽ mỗi scanner, in toàn bộ thời gian thô, hai giá trị tối
thiểu và tỉ lệ. Nếu cặp chạy đầu dự báo cả bài test vượt tám phút, in lý do rồi
chuyển xuống năm lần mỗi scanner. Hai ngân sách tuyệt đối quyết định kết quả: trên cây
fixture chức năng, thời gian tối thiểu chỉ được tăng tối đa **250 ms** so với Phase 2;
trên cây lớn, section 19 chỉ được mất tối đa **1,30 s**. Cả hai tỉ lệ được in để tham khảo.

Mỗi lần benchmark đặt `IR_TIME_SECTION19=1` cho cả hai phiên bản scanner. Chỉ bản
mới dùng cờ này: hai timestamp bao quanh `inventory_run` in
`section19 wall ns: N` **chỉ ra stderr**, không vào report/JSON. In thời gian từng
lần của section này riêng và trong danh sách thô. Chi phí timestamp vẫn nằm trong
tổng thời gian Phase 3; mặc định cờ tắt. Không đổi locale hay môi trường khác của
scanner. `tools/test-inventory-helpers.sh` an toàn cho máy trạm còn yêu cầu chọn
ứng viên từ 300 file không header ~20 KiB trong mười giây; wrapper riêng trong
PATH đếm đúng một lần gọi grep (hai khi có theme). Test kiểm đường dẫn phân cách
NUL, header nằm quá giới hạn, batch có match xen batch không match, bỏ đầu ra khi
grep lỗi và kết quả manifest khi dừng sớm/đọc tiếp. Các test này không khởi chạy scanner.

Timeout hay thiếu điều kiện Linux/root/Python/timeout không được báo thành bài
test thành công. Python chỉ là dependency của test.

`lab` phải là container Linux mới thuộc nhóm hỗ trợ, checkout mount chỉ đọc tại
`/src`, đã cài GNU tool như CI, không có scan chạy cạnh tranh. Script so cả report
và terminal. Trên host root đang hoạt động vẫn có race dù đã che: phiên đăng nhập,
log, systemd unit hoặc file tạm có thể đổi giữa hai lần. Chẩn đoán diff; không mở
rộng phần che chỉ để CI xanh.
