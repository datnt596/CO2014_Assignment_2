# Đánh giá Assignment 2: tiến độ và phân công

**Nhóm:** CC01 – Group 04 · Duolingo-inspired learning platform  
**Cập nhật theo repository:** 30/11/2026  
**Căn cứ:** đề gốc `Introduction of Ass2.docx`, phân công tại `docs/ASSIGNMENT_2_CONTEXT.md`, và trạng thái file đang có trong working tree.

> Đây là đánh giá source hiện tại, không phải xác nhận nghiệm thu runtime. `Hoàn thành` nghĩa là phần code được giao hiện có implementation trong repo; tích hợp/chạy theo rubric có thể vẫn cần dependency của thành viên khác.

## Tiến độ theo rubric và người phụ trách

| Phần | Yêu cầu / nhận xét | Người phụ trách theo phân công | File / trách nhiệm | Tiến độ hiện tại |
|---|---|---|---|---|
| **1.1 — Schema** | Triển khai đủ mô hình A1, PK/FK, data và semantic constraints. Repo có 18 bảng, PK/FK, CHECK cùng trigger/procedure hỗ trợ. Cần đối chiếu từng semantic constraint A1 và chứng minh các đường DML vi phạm được chặn. | **Nguyễn Kiên Đức** | `sql/01_schema.sql`; phối hợp trigger tại `sql/02a_trigger_sc8.sql` | **Hoàn thành một phần** — schema nền tảng có; chưa có kiểm chứng đầy đủ mọi semantic constraint. |
| **1.2 — Seed data** | Dữ liệu có nghĩa, tối thiểu 5 dòng cho mỗi bảng. Cần dữ liệu hỗ trợ các kịch bản demo như learner/instructor/dual-role, activity, lớp học và subscription. | **Trần Hoàng Phúc** | `sql/06_seed.sql` | **Chưa triển khai** — file hiện rỗng. Fixture SQL trong `source/` chỉ dành cho demo hẹp, rollback và không thay seed. |
| **2.1 — CRUD procedures** | Insert/update/delete cho USERS, validation và lỗi cụ thể; xác định điều kiện xóa được/bị chặn và lý do. | **Nguyễn Tất Đạt** | `sql/03_users_crud.sql` | **Chưa triển khai** — Insert trả `NewUserID=0`; update/delete là stub, không thực hiện thay đổi dữ liệu. |
| **2.2.1 — Constraint trigger** | Chọn ràng buộc nghiệp vụ cần trigger, chỉ ra INSERT/UPDATE/DELETE có thể vi phạm, viết trigger và demo cả thành công lẫn thất bại. Nhóm chọn SC8 về lesson completion/enrollment/prerequisite/thời gian. | **Nguyễn Kiên Đức** | `sql/02a_trigger_sc8.sql`, demo tích hợp `sql/07_demo.sql` | **Chưa triển khai theo file được giao** — `02a` đang rỗng. Schema có một số trigger khác, nhưng không thay thế implementation SC8 nhóm chọn. |
| **2.2.2 — Derived attribute trigger** | Tính thuộc tính dẫn xuất và xử lý các DML liên quan; tính CourseXP trước TotalXP theo phụ thuộc. | **Trần Hoàng Phúc** | `sql/02b_trigger_xp.sql` | **Chưa triển khai** — file hiện rỗng. |
| **2.3a — User search procedure** | Query chỉ đọc, join USERS với subclass, WHERE/ORDER BY, role/date/keyword/sort và demo. | **Dương Triệu Minh Duy** | `sql/04a_search_users.sql` | **Hoàn thành phần implementation được giao** — procedure search hiện có. Tích hợp full-chain vẫn phụ thuộc các file và seed của nhóm. |
| **2.3b — Course leaderboard procedure** | Procedure thứ hai có join, aggregate, GROUP BY, HAVING, WHERE và ORDER BY; demo gọi procedure. | **Trần Tiến Hưng** | `sql/04b_leaderboard.sql` | **Chưa triển khai** — file hiện rỗng. |
| **2.4a — Current streak function** | Function có input validation, query, cursor và loop tính streak từ dữ liệu lưu. | **Dương Triệu Minh Duy** | `sql/05a_fn_streak.sql` | **Hoàn thành phần implementation được giao** — function hiện có validation, cursor và loop. Cần kiểm thử lại cùng seed/trigger tích hợp của nhóm. |
| **2.4b — Course progress function** | Function thứ hai có validation, cursor, loop và phép tính tiến độ khóa học. | **Trần Tiến Hưng** | `sql/05b_fn_progress.sql` | **Chưa triển khai** — file hiện rỗng. |
| **3.1 — User CRUD form** | Form tạo/sửa/xóa USERS, gọi các procedure 2.1, validate và hiển thị lỗi nghiệp vụ. | **Nguyễn Tất Đạt** | `app/screens/user_form.py`, `app/templates/user_form.html`; phần shared Flask gồm `app/app.py`, `app/db.py`, `app/templates/base.html` | **Chưa triển khai** — route hiện là placeholder, template rỗng, CRUD procedures cũng chưa hoạt động. |
| **3.2 — User list** | Danh sách gọi 2.3a; searchable/sortable, input filters, validation/error handling; truy cập sửa/xóa trực tiếp từ danh sách. | **Dương Triệu Minh Duy**; phụ thuộc **Đạt** cho form/edit và CRUD | `app/screens/user_list.py`, `app/templates/user_list.html`; tích hợp với `user_form` và `sp_DeleteUser` | **Hoàn thành một phần** — search/filter/sort và streak đã code; edit chưa có route thật; delete không thể thành công với CRUD stub. Full app import còn bị leaderboard Blueprint rỗng chặn. |
| **3.3 — Additional routine screen** | Màn hình ứng dụng chứng minh thêm procedure hoặc function từ 2.3/2.4. | **Trần Tiến Hưng** | `app/screens/leaderboard.py`, `app/templates/leaderboard.html`; kết nối routine 2.3b/2.4b | **Chưa triển khai** — cả Blueprint/template và routine leaderboard/progress hiện rỗng. |

## Nhận xét về setup và cấu trúc

- Chọn **MySQL 8 + Flask/PyMySQL/Jinja** phù hợp lựa chọn DBMS được đề cho phép và phù hợp ứng dụng demo kết nối database.
- Tách SQL vào `sql/`, mỗi màn hình vào `app/screens/` và `app/templates/`, dùng Blueprint, là cấu trúc đơn giản và đủ cho quy mô bài tập. Không cần đổi framework hay thêm nhiều tầng kiến trúc để đáp ứng rubric.
- Luồng USERS xuyên suốt CRUD → search procedure → user form/list đáp ứng liên kết giữa các phần 2.1, 2.3 và 3.1/3.2.
- Ứng dụng hiện chưa khởi động đầy đủ: `app/app.py` import leaderboard Blueprint nhưng `app/screens/leaderboard.py` rỗng. Đây là blocker tích hợp của phần Hưng; không phải lý do để thay đổi schema.
- `.gitignore` bỏ qua `docs/`; do đó tài liệu mới trong thư mục này có thể không xuất hiện trong Git nếu không xử lý ignore hoặc force-add khi nhóm quyết định. Repo cũng chưa có dependency manifest như `requirements.txt`. Hai điểm này làm việc dựng lại project kém thuận tiện; manifest là cải thiện setup, không phải yêu cầu chấm điểm rõ ràng trong đề.
- `source/` chứa fixture cho search/streak, chạy trong transaction rồi rollback. Nó không thay thế `06_seed.sql`, không đủ 5 dòng mỗi bảng và không để lại dữ liệu cho một kết nối Flask khác.
- `sql/07_demo.sql` tham chiếu session variables như `@learner_ok`, `@lesson_1` mà file chưa tự khởi tạo. Demo tổng cần gán ID từ seed hoặc fixture trước khi chạy, và cần chia các case lỗi riêng để có thể đọc kết quả.

## Phụ thuộc cần phối hợp

- **Đạt → Duy:** cung cấp route edit thật và hợp đồng CRUD/error để nút Edit/Delete ở danh sách dùng được.
- **Hưng → toàn ứng dụng:** hoàn thiện Blueprint leaderboard để `app.py` import/startup; cung cấp routine và màn hình phần 3.3.
- **Phúc → demo dữ liệu và XP:** hoàn thiện seed trước khi xác nhận trigger XP và các kịch bản tổng điểm.
- **Đức → full SQL chain:** hoàn thiện SC8 và tích hợp demo có fixture/biến được gán rõ ràng.
- **Cả nhóm:** load từ database sạch theo đúng thứ tự, chạy ứng dụng với DB đã có seed commit, đối chiếu kết quả thực tế và đánh dấu PASS/BLOCKED/NOT RUN bằng bằng chứng. Không kết luận thành công chỉ từ việc routine tồn tại hoặc CALL không báo lỗi.

## Kết luận

Cấu trúc tổng thể phù hợp Assignment 2 và không cần redesign. Tiến độ chức năng hiện chưa đủ để nghiệm thu toàn bài: seed, CRUD, SC8/XP, leaderboard/progress và form CRUD còn thiếu; phần user list đã triển khai một phần nhưng chờ edit/delete và app integration. Các trạng thái trong bảng phản ánh source hiện tại, chưa xác nhận runtime toàn hệ thống.
