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

Thứ tự: `type`, `schema`, `tool`, `host`, `started`, `root`, `panels`, `webserver`,
`roots`, `options`.

| Trường | Ý nghĩa |
|---|---|
| `type` | `run` |
| `schema` | Số nguyên `1` |
| `tool` | `webshell-triage.sh` |
| `host` | Hostname dùng trong report |
| `started` | Mốc UTC ISO-8601 kết thúc bằng `Z`, lấy trước khi quét |
| `root` | Boolean: có UID 0 hay không; false nghĩa là kiểm tra có thể thiếu |
| `panels` | Array gồm mọi panel phát hiện được; rỗng nếu không biết |
| `webserver` | Mô tả web server phát hiện được; dùng `unknown` khi chưa xác định |
| `roots` | Các root thực sự được quét sau loại trùng, không phải đầu vào CLI chưa kiểm |
| `options` | Theo thứ tự: `days` (số nguyên), `http`, `checksums`, `no_nice`, `explicit_roots` (boolean). `no_nice` mô tả cờ CLI, không phải độ ưu tiên process được kế thừa |

Các trường nhận diện mô tả lần chạy đã hoàn thành dù `run` được ghi đầu tiên.
Chủ ý chưa có `version` cho tới Phase 4 khi thêm `IR_VERSION`.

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

### `section` — mọi section, gồm 2B, 5B và 18

Thứ tự: `type`, `id`, `title`, `status`, `reason` nếu có, `findings`, `truncated`.
Xuất một bản ghi khi mở section kế tiếp; đóng section 18 trước summary.

- `status`: `ran`, `skipped`, hoặc `not-requested`; `reason` giải thích vì sao
  không chạy. `ran` là đã thử chạy, **không** đảm bảo mọi lệnh thành công hoặc
  đọc được mọi file. Lần chạy không phải root không bị mô tả ngầm là kiểm đủ.
- Không có root: section 6–12, 16, 17 là `skipped` với lý do chính xác `no webroots`.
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
`findings_total`. `ended` là UTC `Z`. `sections` ánh xạ mọi ID tới `{status,findings}`.
`verdict_sections` liệt kê ID có `ran`, không phải các section đã được xác nhận
độc lập là sạch; `skipped_sections` liệt kê các ID còn lại. `findings_total` là
tổng số bản ghi finding, không phải số file nhiễm duy nhất.

## Phạm vi và slug kiểm tra ổn định

Cả 20 section đều có bản ghi section. Hiện xuất finding cho:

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
bash tools/test-json.sh                       # extracted helpers only; workstation-safe
bash tools/build-signatures.sh --check
# Linux/CI only, never on a workstation with endpoint AV:
bash tools/test-signatures.sh -v
bash tools/verify-readonly.sh
```

CI so commit Phase 1 `8bc6dbc` với scanner này không bật JSON trong từng distro
container sạch, trước test tạo fixture. Giữ mọi section, chỉ che hàng process và
socket của section 3/4, ngày header, uptime/load, tên WORK ngẫu nhiên và timestamp
trong đúng lệnh lưu bằng chứng được in dưới NEXT STEPS:
`tar czf /root/evidence-YYYY-MM-DD-HHMM.tar.gz -T /tmp/tmp.<WORK>/cand`. Phần che
timestamp này không sửa bằng chứng excerpt chứa văn bản tương tự. Lệnh chạy lại
chính xác từ checkout có sẵn commit đó, không cần thêm mạng:

```bash
git show 8bc6dbc:webshell-triage.sh | docker exec -i lab bash -c 'cat > /opt/phase1-scanner.sh'
docker exec lab bash /src/tools/test-text-parity.sh /opt/phase1-scanner.sh
```

`lab` phải là container Linux mới thuộc nhóm hỗ trợ, checkout mount chỉ đọc tại
`/src`, đã cài GNU tool như CI, không có scan chạy cạnh tranh. Script so cả report
và terminal. Trên host root đang hoạt động vẫn có race dù đã che: phiên đăng nhập,
log, systemd unit hoặc file tạm có thể đổi giữa hai lần. Chẩn đoán diff; không mở
rộng phần che chỉ để CI xanh.
