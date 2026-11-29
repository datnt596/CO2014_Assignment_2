# Simulation — CO2014 Assignment 2

## Chạy SQL mẫu trong source/

Sau khi load schema và routine theo thứ tự trong README, mở MySQL client từ thư mục gốc repository:

```powershell
mysql -h 127.0.0.1 -P 3307 -u root -p --default-character-set=utf8mb4 --abort-source-on-error
```

Trong prompt `mysql>` chạy:

```sql
SOURCE source/run_simulation.sql;
```

Nếu dùng MySQL client bên trong container từ README:

```powershell
docker cp source co2014-mysql:/tmp/source
docker exec -it -w /tmp co2014-mysql mysql -u root -p --default-character-set=utf8mb4 --abort-source-on-error
```

Sau đó chạy cùng lệnh SOURCE trên. Đường dẫn SOURCE tính từ working directory của client. Runner chạy inspect → fixture → XP → search → streak → ROLLBACK trong một kết nối. Không chạy từng file bằng các kết nối riêng vì biến session và transaction sẽ mất. Nếu script gặp lỗi, chạy `ROLLBACK;` trước khi thử lại. Không dùng `--force`.

File `01_sample_data.sql` tạo tài khoản learner/instructor/dual-role, khóa học, bài học, enrollment và completion. Fixture chỉ phục vụ SQL demo; rollback nên không cấp dữ liệu lâu dài cho Flask và không thay thế seed Part 1.2. Trigger XP hiện thiếu nên stored XP chưa khớp expected sum: ghi BLOCKED, không coi script là bài test tự động PASS.

Chạy riêng từng negative case sau runner:

```sql
SOURCE source/error_search_1.sql;
SOURCE source/error_search_2.sql;
SOURCE source/error_search_3.sql;
SOURCE source/error_search_4.sql;
SOURCE source/error_streak_null.sql;
SOURCE source/error_streak_unknown.sql;
```

Mỗi file cố ý báo lỗi: lần lượt 50301–50304, 50401, 50402. Không đưa chúng vào runner happy path. File unknown tự chọn ID chưa tồn tại.

DBeaver không hiểu lệnh SOURCE như SQL server: chạy nội dung các file 00, 01, 02, 03, 05 lần lượt trong cùng SQL editor/kết nối ở chế độ manual commit. File 05 kết thúc bằng ROLLBACK. Chạy file `error_*.sql` riêng. Chỉ dùng database disposable; runner không load hoặc reset schema.


Tài liệu diễn tập từ database đến màn hình và bằng chứng báo cáo. Chạy theo từng bước, ghi PASS/FAIL/BLOCKED/NOT RUN dựa trên kết quả thực tế. Không chạy nguyên văn toàn tài liệu như một SQL script. Các block lỗi cố ý phải chạy riêng; nếu SQL client dừng giữa transaction thì chạy ROLLBACK trước khi tiếp tục.

## 1. Chuẩn bị và load project (Part 1.1)

Làm theo README để tạo MySQL 8 riêng, kiểm tra ngày và load SQL từ 01 đến 06 đúng thứ tự. Schema xóa database nên không chạy trên DB có giá trị. Không dùng 07_demo.sql trước khi gán đầy đủ biến của nó.


```sql
SOURCE source/00_inspect.sql;
```

Kỳ vọng 18 bảng; số trigger/routine tăng theo phần nhóm đã triển khai. Đếm object không chứng minh logic đúng. Không đổi timezone hệ thống; nếu nhóm thống nhất UTC+7, có thể dùng `SET SESSION time_zone='+07:00'` trong phiên demo và bảo đảm kết nối ứng dụng cũng dùng timezone đã thống nhất.

## 2. Seed toàn nhóm (Part 1.2)

**BLOCKED hiện tại:** 06_seed.sql rỗng. Sau khi Phúc cung cấp seed, kiểm tra mỗi bảng có ít nhất 5 dòng bằng COUNT(*) trên từng bảng (không dùng TABLE_ROWS ước lượng), khóa ngoại hợp lệ và dữ liệu có ý nghĩa. Cần learner-only, instructor-only, dual-role, completion liên tiếp/đứt chuỗi, classroom và subscription chặn xóa.

Block sau chỉ là fixture riêng cho search/streak, không thay seed và không chứng minh Part 1.2. Chạy trong một kết nối trên DB disposable, không qua CRUD stub. INSERT trực tiếp ở đây dành cho fixture SQL, không phải cách ứng dụng thực hiện CRUD. Không chạy nếu schema/seed nhóm có yêu cầu khác chưa đối chiếu.


```sql
SOURCE source/01_sample_data.sql;
```

## 3. CRUD và semantic constraints (Part 2.1)

**BLOCKED hiện tại:** sp_InsertUser chỉ trả NewUserID=0; update/delete không làm gì. Không gọi thành công rồi kết luận CRUD PASS.

Khi Đạt triển khai, thực hiện trên DB disposable khác hoặc sau ROLLBACK fixture: gọi sp_InsertUser với signature trong 03_users_crud.sql, truy vấn USERS và subclass xác nhận user/role thực sự được tạo; gọi sp_UpdateUser rồi SELECT kiểm chứng; gọi sp_DeleteUser rồi xác nhận bản ghi không còn. Dùng ID lấy từ kết quả thực, không mặc định ID=1. Thử username/email trùng, input không hợp lệ, instructor đang quản lý lớp và learner có subscription active; ghi mã lỗi thực, xác nhận bản ghi bị chặn vẫn còn. Quy ước blank password phải theo hợp đồng Đạt, không tự suy diễn.

Không coi ROLLBACK bên ngoài bảo vệ dữ liệu nếu routine tự COMMIT.

## 4. Trigger (Part 2.2)

**BLOCKED hiện tại:** 02a/02b rỗng. Fixture ở bước 2 vẫn có thể tạo completion do thiếu SC8; không kết luận constraint đã được enforce.

Sau khi hoàn thiện: chạy từng case của 07_demo.sql với biến đúng fixture và trạng thái dữ liệu đã xác nhận. SC8 cần kiểm tra completion hợp lệ, chưa enrollment, chưa prerequisite, ngày tương lai, ngày trước enrollment, UPDATE timestamp, DELETE enrollment có completion, đổi prerequisite làm dữ liệu cũ không hợp lệ. Mỗi case có expected error cụ thể theo implementation của Đức, và rollback riêng.

Với XP, dùng fixture đang mở ở bước 2:


```sql
SOURCE source/02_demo_xp.sql;
```

Thêm case DELETE completion có XP dương và UPDATE chuyển learner/course theo hợp đồng trigger; so sánh CourseXP trước rồi TotalXP với SUM thực. Không sửa stored XP để giả lập trigger thành công.

## 5. Query procedures (Part 2.3a và 2.3b)

Trong cùng phiên fixture:


```sql
SOURCE source/03_demo_search.sql;
```

Không trả PasswordHash. Sort XP phải theo số, NULL instructor-only cuối cả hai chiều; dùng thêm learner có tổng XP 2/20/100 từ seed để minh họa. Fixture này không tự tạo ba tổng đó. Tên sort theo FirstName rồi LastName; UserID tăng dần phân xử tie.

Chạy riêng các negative case:


**2.3b BLOCKED:** 04b_leaderboard.sql rỗng. Khi Hưng cung cấp signature thực, gọi với course/date/min-XP hợp lệ, không match và input lỗi; chứng minh join, GROUP BY, HAVING, ORDER BY bằng source và kết quả SUM đối chiếu. Không đặt tên/signature giả để chạy demo.

## 6. Functions (Part 2.4a và 2.4b)


```sql
SOURCE source/05_demo_streak.sql;
```

Chạy riêng `SELECT fn_CurrentStreak(NULL);` (50401). Chọn ID chưa tồn tại bằng SELECT trước khi gọi để nhận 50402. Hàm dùng cursor trên DISTINCT DATE, bắt đầu CURDATE và dừng ở gap; không dùng stored CurrentStreak, không tái dựng ngày bị replay ghi đè.

**2.4b BLOCKED:** 05b_fn_progress.sql rỗng. Khi có signature thực, demo learner enrolled có 0/một phần/toàn bộ lesson, input không tồn tại, không enrollment; đối chiếu completed count/total count và quy ước kết quả của Hưng.

## 7. Flask và thao tác màn hình (Part 3.1–3.3)

Làm theo README để cài dependency và app/.env. Fixture transaction ở trên đã rollback và không hiển thị qua kết nối Flask khác; màn hình cần seed đã commit trên DB disposable. Không mở transaction fixture rồi kỳ vọng Flask thấy dữ liệu chưa commit.

- **Hiện tại BLOCKED startup:** leaderboard không export bp. Không tạo placeholder trong production để báo tích hợp PASS.
- **3.1:** sau khi user form hoàn thiện, tạo/sửa/xóa qua form; SELECT database xác nhận. Input lỗi phải giữ dữ liệu, hiển thị lỗi nghiệp vụ.
- **3.2:** mở /users, thử keyword, learner/instructor/both, ngày biên, sort XP hai chiều; so sánh với CALL trực tiếp. Kiểm tra no-match, invalid input và DB unavailable. Streak NULL cho instructor-only hiển thị N/A, learner không có hoạt động là 0; lỗi function hiển thị Unavailable.
- Edit hiện hiển thị unavailable vì chưa có route thật. Delete dùng POST, thử Cancel không gửi request, Confirm gọi sp_DeleteUser; kiểm tra user đã mất hoặc còn nguyên kèm lỗi cụ thể. Stub hiện phải báo không xóa được. GET delete phải trả 405.
- **3.3 BLOCKED:** chờ leaderboard/progress UI thật, đối chiếu UI với routine và kết quả aggregation trực tiếp.

## 8. Bằng chứng, báo cáo và kết thúc

Lưu version MySQL, ngày/timezone, commit/diff, lệnh đã chạy và kết quả thực. Chụp 2–4 ảnh thực: search/filter, lỗi validation, streak cases và UI khi chạy được. Không chụp mock rồi gọi là full integration. Đánh dấu bước chưa có dependency là BLOCKED, chưa thực hiện là NOT RUN.

Mô tả tiếng Anh gợi ý (chỉ dùng câu đã có evidence):

- Search: The procedure joins USERS with its LEARNER and INSTRUCTOR subclasses and preserves overlapping roles without duplicate accounts. It applies literal keyword matching, inclusive date filters and type-safe sorting.
- Streak: The function validates account identity and uses a cursor over distinct completion dates to calculate consecutive activity ending today. Instructor-only accounts return NULL; invalid identifiers raise specific errors.
- UI: The directory calls the search procedure and retrieves calculated streaks in batches. Editing and deletion acceptance depend on the shared user form and CRUD procedures being complete.

Đức nhận demo để tích hợp vào 07_demo.sql; Đạt nhận ảnh và mô tả report; Phúc bổ sung seed/XP scenarios; Hưng hoàn thiện Blueprint/progress/leaderboard. Không sửa file của các thành viên trong buổi diễn tập. Dừng container local khi xong bằng `docker stop co2014-mysql`; giữ lại để review, không tự xóa dữ liệu. Không commit/push khi chưa có approval.

