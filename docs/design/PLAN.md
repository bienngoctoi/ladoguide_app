software — Ladoguide là ứng dụng Flutter phục vụ tìm địa điểm và lập lịch trình ở Lâm Đồng.
Deal: white-mint-tiles; nền trắng và nhấn bạc hà giữ ảnh địa điểm làm trọng tâm. Geist variable, radius round. Hero centred, moment letters-assemble được deal cho landing page nhưng không gắn HTML/shader/scroll effect vào các màn giao dịch native. Native adaptation: hero entrance một lần, linked card lift 2px, reduced-motion theo MediaQuery. CSS tokens gốc: bg #ffffff, surface #f3f3f3, ink #232323, muted #686868, accent #a1ffcb, action #232323; on-accent #232323. Native bottom navigation/desktop navigation rail thay nav/footer của website.

Voice: tiếng Việt rõ ràng, theo tác vụ; dùng tên địa điểm và nội dung từ API; không tạo rating/giá/review/lịch trình. CTA chính: Tìm địa điểm. Đối tượng: người tìm địa điểm và sắp xếp chuyến đi Lâm Đồng. Tên Ladoguide do dự án cung cấp, không đặt tên mới.

- Home: logo/location, headline, search, một ảnh phong cảnh Đà Lạt; API featured place cards; bài viết; hành động lập lịch trình. Mobile một cột, tablet/desktop 2–3 cột theo chiều rộng. Không dùng carousel, không bắt mỗi tác vụ cao bằng một viewport.
- Explore: keyword/debounce/suggestions, taxonomy/rating/sort, kết quả có paging, retry/empty.
- Place: ảnh API, thông tin địa điểm, map/weather, favorite/reviews/claim.
- Map: real tiles, markers, nearby/radius, route do backend trả; list fallback.
- Article/voucher: list/search/detail, nội dung HTML được render, save voucher có auth.
- Trips: public list, create/clone, date itinerary, real mutation confirmation/error.
- Account: guest gate/login/register/Google khi đã cấu hình, profile edit, collections, notifications, submissions, settings/consent.

Ảnh: Wikimedia Commons File:Da_Lat_Jpg_(160914399).jpeg, Dong Dang, CC0, tìm qua photos.mjs. Bản crop bỏ dòng watermark ở đáy; không dùng ảnh này để giả làm thumbnail của địa điểm từ API. Hero: assets/images/da-lat.jpg. Đây là ảnh phong cảnh khu vực dùng thay ảnh thương hiệu, cần chủ dự án duyệt/thay ảnh riêng trước khi phát hành. Ảnh từng địa điểm chỉ lấy API. Font: Google Fonts Geist, SIL OFL, license ở assets/fonts/OFL.txt.

Skill kiểm tra HTML/DOM landing pages, còn app dùng Flutter render tree/canvas. Không thay màn Flutter bằng trang quảng cáo để làm đẹp kết quả gate. Kiểm chứng chính: Flutter analyze, tests, APK release, widget renders tại 320/390/768/1440 và screenshot web QA. Ghi đúng kết quả gate; không tuyên bố PASS cho các điều kiện DOM không áp dụng.
