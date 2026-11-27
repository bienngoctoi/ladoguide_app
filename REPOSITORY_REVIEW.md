**Review toàn bộ Ladoguide App — 27/11/2026**

**Cập nhật sau sửa lỗi — 27/11/2026**

Đã xử lý cả **13 mục R01–R13** trong bảng review bên dưới và chuyển toàn bộ remote data source đang có (Auth/Home, 4 endpoint) sang **Retrofit**. Phần review gốc từ đoạn “Repo hiện…” trở đi ghi nhận trạng thái trước sửa tại commit `9c2ec73`; các số dòng và kết quả kiểm chứng trong phần đó được giữ làm lịch sử, không mô tả implementation hiện tại.

| Mục | Thay đổi hiện tại |
|---|---|
| R01/R02 | Các 401 cùng chờ một recovery; auth endpoint bỏ qua recovery; mỗi request replay tối đa một lần. Cancel/dispose đều kết thúc handler. Refresh/retry lỗi đồng bộ phiên và AuthBloc; response cũ không xóa phiên đăng nhập mới. |
| R03 | INTERNET đã nằm trong main manifest; kiểm tra trực tiếp APK release mới có quyền này. |
| R04 | Release dùng signing riêng từ `android/key.properties` hoặc biến môi trường; thiếu credential thì build bị chặn rõ ràng. Đã build bằng chứng thư tạm `Ladoguide Local Verification`, không dùng Android Debug. Khóa phát hành thật cần được chủ dự án cung cấp theo README. |
| R05 | Xóa phiên cục bộ trước khi thu hồi phía server; lỗi mạng/500 không giữ token. Login/refresh về muộn không thể khôi phục token sau logout. |
| R06 | Form chỉ trim email; password được validate/gửi nguyên văn; controller được dispose. |
| R07 | Home có retry/pull refresh ở empty/error/content, giữ nội dung cũ khi refresh thất bại và chặn tải trùng. |
| R08 | Không dựng rating/ảnh/giá mặc định như dữ liệu thật; bỏ lịch trình và bài viết mẫu; trạng thái thiếu dữ liệu được ghi rõ. Schema sai bị từ chối. |
| R09 | Profile render guest/member theo AuthState; khách có login, member có logout. CTA/AppBar chờ login thành công rồi chuyển tab Booking thật. Chưa bổ sung API hồ sơ/đặt tour ngoài phạm vi sửa lỗi. |
| R10 | Hai logger dùng redaction chung cho header/body/query/URL và dữ liệu lồng nhau, không log exception thô hay đọc upload stream. |
| R11 | Explore/Profile dùng SafeArea; regression widget test xác nhận nội dung nằm ngoài top inset. |
| R12 | Đã thay test phép cộng bằng suite **53 regression test** cho auth/storage/Retrofit/Home/Profile/Explore/form/logger; thêm workflow analyze/test/codegen/build Android debug. |
| R13 | Bỏ ignore `pubspec.lock`, giữ lockfile cùng source; README/CI ghim Flutter 3.44.0. |

Retrofit dùng `sl<DioClient>().dio`, giữ nguyên cùng instance Dio với interceptor auth/error/log; `.g.dart` do generator sinh, không chỉnh tay. Các request login/refresh dùng DTO và `@Extra` để bỏ qua recovery. Repository kiểm tra `requireData`; `ApiListResponse<T>` kiểm tra list/object trước khi map để không biến response sai thành kết quả rỗng. Chạy lại bằng `dart run build_runner build` hoặc `watch`; hướng dẫn nằm trong README.

Kiểm chứng sau sửa: bộ **53/53 test pass**, codegen thành công, build APK release bằng khóa kiểm chứng tạm thành công (**54,3 MB**), `aapt` có INTERNET và `apksigner` xác nhận chứng thư riêng. Build không có signing credential bị từ chối đúng thiết kế. Khóa tạm chỉ phục vụ kiểm chứng, không được đưa vào repo hoặc dùng phát hành. Chưa gọi API production, chưa QA trên thiết bị thật hoặc build iOS. Cảnh báo bảo trì Gradle/AGP/Kotlin từ toolchain cũ vẫn được ghi nhận, ngoài 13 lỗi đã sửa.

---

Repo hiện là bộ khung Flutter có một phần tích hợp API, chưa đủ để phát hành như một ứng dụng du lịch hoàn chỉnh. Cấu trúc thư mục tương đối rõ và code còn nhỏ, nhưng cần sửa luồng xác thực, cấu hình Android release và hoàn thiện một hành trình người dùng trước khi mở rộng tính năng.

Phạm vi đã đọc: toàn bộ 54 file Dart trong `lib` (2.262 dòng), test, cấu hình Android/iOS, dependency, tài liệu API, kiến trúc và Activepieces. Review dựa trên source hiện tại và các kiểm tra ghi bên dưới. Các mô tả backend trong tài liệu được xem là contract tham khảo; không xác nhận tình trạng backend production ngày review.

Mức ưu tiên: **P1** cần xử lý trước khi phát hành hoặc trước khi thêm request cần xác thực; **P2** ảnh hưởng chức năng, độ tin cậy hoặc khả năng bảo trì; **P3** cải thiện và chuẩn bị cho giai đoạn tiếp theo. Phần tính năng chưa làm được liệt kê riêng với lỗi của phần đã có.

**Các vấn đề ưu tiên, theo ảnh hưởng thực tế:**

| ID | Mức | Vấn đề | Vị trí chính |
|---|---|---|---|
| R01 | P1 | Request 401 đồng thời có thể không bao giờ hoàn tất | `lib/core/services/auth_flow_coordinator.dart:38` |
| R02 | P1 | Refresh/retry trả 401 gây treo toàn bộ phiên xử lý xác thực | `lib/core/services/auth_flow_coordinator.dart:42` |
| R03 | P1 | Android release thiếu quyền Internet | `android/app/src/main/AndroidManifest.xml:1` |
| R04 | P1 trước phát hành store | Release Android đang ký bằng debug key | `android/app/build.gradle.kts:37` |
| R05 | P2 | Đăng xuất phụ thuộc thành công của API nên lỗi mạng giữ nguyên phiên | `lib/features/auth/data/repositories/auth_repository_impl.dart:44` |
| R06 | P2 | Password bị trim trước khi gửi | `lib/features/auth/presentation/widgets/login_bottom_sheet.dart:155` |
| R07 | P2 | Home lỗi mạng thì không có thao tác tải lại | `lib/features/home/presentation/pages/home_page.dart:39` |
| R08 | P2 | Dữ liệu thiếu và nội dung mẫu được trình bày như dữ liệu thật | `lib/features/home/data/models/destination_model.dart:20` |
| R09 | P2 | Profile và CTA đăng nhập không phản ánh phiên hiện tại | `lib/features/profile/presentation/pages/profile_page.dart:18` |
| R10 | P2 | Log debug ghi password, Authorization và token | `lib/core/network/interceptors/logging_interceptor.dart:11` |
| R11 | P2 | Explore/Profile không bảo vệ nội dung khỏi status bar/notch | `lib/features/home/presentation/pages/main_page.dart:32` |
| R12 | P2 | Test hiện tại không kiểm tra hành vi app | `test/widget_test.dart:10` |
| R13 | P2 | Lockfile dependency bị loại khỏi Git | `.gitignore:35` |

**R01 — Request 401 đồng thời bị bỏ lại.** `ErrorInterceptor.onError` giữ handler để coordinator xử lý (`lib/core/network/interceptors/error_interceptor.dart:14`). Khi một lần refresh/login đang diễn ra, coordinator trả về ngay cho request đến sau ở dòng 38, nhưng không resolve/reject hay đưa nó vào hàng đợi. Vì vậy request đầu có thể thành công còn các request khác vẫn chờ vô hạn. Timeout HTTP không giải quyết được một response đã tới nhưng bị giữ trong interceptor. Mock đã tái hiện: request thứ nhất refresh và retry thành công, request thứ hai nhận 401 trong lúc refresh vẫn pending, không được replay. Cần cho các request cùng chờ một Future refresh, rồi hoàn tất từng handler bằng retry hoặc reject.

**R02 — Refresh token hết hạn không chuyển được sang đăng nhập lại.** Coordinator await `refreshToken()` trong lúc `_authInProgress=true`. Request `/auth/refresh` đi qua cùng Dio/ErrorInterceptor. Nếu refresh trả 401, request refresh quay vào nhánh R01 và bị bỏ lại; request gốc chờ refresh nên cũng treo. Nếu request retry ở dòng 44 hoặc 53 vẫn trả 401, cơ chế này cũng bị lặp lại. Hai trường hợp refresh 401 và refresh 200 nhưng retry 401 đều đã tái hiện riêng bằng mock; login sheet không được mở trong cả hai ca. Recovery cũng áp dụng cho `/auth/login`: với sheet đã mở và có refresh token, login 401 → refresh 200 → retry login 401 giữ AuthBloc ở loading. Ca đối chứng không có token chuyển failure bình thường, nên không thể kết luận mọi lần nhập sai mật khẩu đều treo. Cần đánh dấu request auth không chạy recovery, giới hạn số lần replay, và kết thúc rõ ràng khi refresh thất bại. Khi token bị từ chối, cần đồng bộ việc xóa phiên và AuthState; không dùng một state `authenticated` cũ làm bằng chứng người dùng vừa đăng nhập lại.

**R03 — Bản debug có mạng nhưng bản release mất mạng.** Quyền `android.permission.INTERNET` chỉ có trong `android/app/src/debug/AndroidManifest.xml:6` và `src/profile/AndroidManifest.xml:6`, thiếu trong main manifest. Đã build release thành công và kiểm tra trực tiếp bằng `aapt dump permissions`: APK không có quyền INTERNET, chỉ có ACCESS_NETWORK_STATE và permission nội bộ. Manifest merger của build debug cho thấy INTERNET được thêm từ debug manifest. Chuyển khai báo này vào main manifest rồi kiểm tra lại APK. Các luồng API và tải ảnh đều phụ thuộc quyền này. Tham khảo [Flutter networking](https://docs.flutter.dev/data-and-backend/networking).

**R04 — Chưa có signing cấu hình phát hành.** `release.signingConfig` đang lấy `signingConfigs.getByName("debug")`. Kiểm tra APK release bằng `apksigner verify --print-certs` thành công và trả về chứng thư `C=US, O=Android, CN=Android Debug`. Cần upload/release key riêng trước khi đưa lên Google Play, quản lý thông tin khóa ngoài source control và thiết lập signing cho môi trường build. Việc build được APK không chứng minh APK đã sẵn sàng phát hành. Tham khảo [Android app signing](https://developer.android.com/studio/publish/app-signing).

**R05 — Đăng xuất không hoàn tất khi offline/server lỗi.** Repository await logout từ server trước khi xóa token. Khi request throw, `clearTokens()` không chạy; AuthBloc cũng không có catch/finally cho logout (`auth_bloc.dart:31`) nên không chuyển sang unauthenticated. Mock logout HTTP 500 đã xác nhận repository throw và giữ lại cả access token lẫn refresh token. Cần bảo đảm người dùng kết thúc phiên cục bộ kể cả khi API lỗi, đồng thời xử lý việc thu hồi token phía server theo chính sách riêng. Kiểm thử thêm timeout và token đã hết hạn.

**R06 — Không giữ nguyên mật khẩu người dùng.** Form gọi `_passwordController.text.trim()`. Mật khẩu chứa khoảng trắng ở đầu/cuối sẽ bị thay đổi và không thể đăng nhập đúng. Chỉ chuẩn hóa email; gửi nguyên password và đối chiếu validation với contract backend.

**R07 — Người dùng bị kẹt màn Home lỗi.** Home không truyền `onRetry` vào `AppErrorWidget`, không có pull-to-refresh. `IndexedStack` giữ trang nên đổi tab rồi quay lại không tạo `HomeRequested` mới. Widget test với repository giả lập lỗi xác nhận: không có nút Retry hay RefreshIndicator, đổi Home → Explore → Home vẫn giữ lỗi và tổng số lần gọi repository là 1. Thêm retry ở error/empty state và refresh danh sách; giữ dữ liệu cũ khi refresh thất bại nếu phù hợp.

**R08 — Nội dung mẫu dễ gây hiểu nhầm.** Model mặc định rating thiếu thành **4.5**, ảnh thiếu thành ảnh ngẫu nhiên Picsum và giá thiếu thành 0. UI lấy địa điểm để dựng “Lịch trình n” với “3 ngày • 5 điểm” cố định (`home_page.dart:105`), đồng thời lặp ba bài viết mẫu (`:155`). Trước khi phát hành cần dùng dữ liệu đúng nguồn hoặc hiển thị trạng thái “chưa có thông tin”. Không tự tạo rating, lịch trình và ảnh đại diện như thông tin của địa điểm. Nhãn “được đánh giá cao” hiện dùng lại danh sách featured mà không có lọc/sắp xếp rating phía app.

**R09 — Trạng thái tài khoản và UI không đồng bộ.** Profile luôn ghi “Khách du lịch / Đăng nhập…” và luôn có nút đăng xuất, kể cả đã đăng nhập hoặc đang là khách. CTA “Đặt tour ngay” luôn mở login sheet (`home_page.dart:171`). Nút trên AppBar chỉ coi đúng `unauthenticated` là chưa đăng nhập, trong khi `failure/loading` cũng không phải phiên đã xác thực. Cần render theo AuthState, hiển thị thông tin user từ API và cho hành động tiếp tục sau login. Hiện nút Booking trên AppBar chỉ hiện snackbar, chưa chuyển tab hay tạo booking.

**R10 — Lộ bí mật trong log debug.** LoggingInterceptor ghi toàn bộ header/body và response; CurlLoggerInterceptor cũng đưa Authorization/password/refresh token vào lệnh cURL. `DioClient` chỉ thêm hai logger trong `kDebugMode`, vì vậy phát hiện này có phạm vi **debug**, chưa có bằng chứng log bí mật ở release. Cần che các field nhạy cảm trong cả hai logger trước khi log được chia sẻ qua ticket, chat hoặc công cụ thu thập log.

**R11 — Vùng an toàn của thiết bị chưa nhất quán.** MainPage đặt IndexedStack trực tiếp vào Scaffold body; Home có AppBar riêng nhưng Explore/Profile không có SafeArea/AppBar. Hai trang dùng ListView với padding cố định 16 nên không nhận cơ chế tự thêm padding hệ thống của ListView. Widget test với màn hình logic 390 × 844 và top inset 44 xác nhận cả tiêu đề Explore lẫn Profile bắt đầu ở y=16, nằm trong vùng inset. Chưa kiểm tra trên thiết bị thật. Nên thống nhất shell hoặc bọc các trang phù hợp bằng SafeArea.

**R12 — Test pass hiện không phản ánh chất lượng app.** Test Dart duy nhất chỉ assert `1 + 1 == 2`; test iOS cũng chưa có assertion nghiệp vụ. Không có bộ unit/widget/integration test thực tế hoặc cấu hình CI được track trong repo. Ưu tiên kiểm tra session/401/refresh/logout, JSON mapping, Home loading/error/empty/retry, login sheet và smoke test APK release. Không cần viết test cho mọi wrapper UI nhỏ.

**R13 — Build ở các máy khác nhau có thể resolve dependency khác nhau.** `pubspec.lock` có ở máy hiện tại nhưng bị ignore và không được track. `pubspec.yaml` dùng version ranges; ví dụ Dio khai báo `^5.7.0` trong khi local resolve 5.9.2. Nên track lockfile cho application, ghi rõ Flutter SDK dùng để phát triển/build, và dùng cùng SDK trong CI. Tham khảo [Dart lockfile guidance](https://dart.dev/tools/pub/private-files).

**Tính năng thực tế trong repo:**

| Khu vực | Đã triển khai | Phần còn thiếu |
|---|---|---|
| Khởi động và shell | DI, MaterialApp, theme sáng/tối, 4 tab với IndexedStack | Luồng khởi động có xử lý lỗi storage/config; điều hướng chi tiết |
| Auth | Form email/password, login/refresh/logout API, secure token storage, startup đọc token | Sửa R01/R02/R05; profile user; register, social login, quên mật khẩu |
| Home | GET featured places, Bloc với loading/error/empty/success, ảnh có thư viện cache | Retry/refresh, chi tiết, tìm kiếm, lọc, xem tất cả; nội dung trip/article thật |
| Explore | Ô tìm kiếm, chips và mô tả | Chưa có API, xử lý keyword, kết quả, lọc hoặc map |
| Booking | Tab và thông báo sẽ triển khai | Chưa có model, repository, API, tạo/lịch sử/trạng thái booking |
| Profile | Gửi sự kiện logout | Chưa tải/sửa profile; chưa render guest/member theo state |
| Location/connectivity | Service wrapper và đăng ký DI | Chưa có caller nghiệp vụ, cấu hình quyền hoặc UX cho các trạng thái quyền |
| Review/favorites/trips/articles/vouchers/notifications/submission/tracking | Có mô tả backend trong tài liệu | Chưa có feature mobile tương ứng |
| Activepieces | File contract và payload mẫu | Đây là tài liệu automation backend; chưa có integration Flutter |

Các nút Google, Facebook, quên mật khẩu và đăng ký trong login sheet đều có callback rỗng. Search của Home/Explore không nối state/API; chips chỉ là `Chip`; các nút “Xem tất cả” có callback rỗng; card địa điểm/lịch trình/bài viết chưa có `onTap`. `AppRouter` chỉ định nghĩa `/`, mọi route khác cũng quay về MainPage. Ba Bloc Explore/Booking/Profile chưa đăng ký handler và không được page sử dụng.

Repo hiện có **4 endpoint call site**: `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`, `GET /places/featured`. Không nên dùng con số 93 endpoint trong `Full API.md` để mô tả mức hoàn thiện app. Booking cũng chưa có endpoint tương ứng trong tài liệu API này; cần xác định đây là đặt tour, đặt dịch vụ, hay kế hoạch chuyến đi, vì các luồng có model/trạng thái khác nhau.

**Đánh giá cấu trúc và các ranh giới phụ thuộc:**

Luồng hiện tại là `Page → Bloc → RepositoryImpl → RemoteDataSource → NetworkService → Dio`, có nhánh auth thông qua `ErrorInterceptor → AuthEventBus → AuthFlowCoordinator`. GetIt là nơi ghép dependency. Đây là cách chia thư mục theo feature, bên trong chia data/domain/presentation; phù hợp để tiếp tục phát triển app có quy mô nhỏ này.

Điểm tốt là auth và Home đã có lớp riêng; HTTP có cấu hình tập trung, timeout, interceptor; token được lưu bằng secure storage; theme và widget dùng lại đã được tách; Home có các trạng thái cơ bản. Chưa cần viết lại repo hoặc thêm nhiều tầng chỉ để làm đầy cấu trúc.

Các phần nên điều chỉnh khi sửa tiếp:

- **Domain chưa độc lập.** AuthBloc/HomeBloc và coordinator nhận concrete repository; `HomeRepository` lại import model từ data. Nên inject interface, bổ sung refresh vào auth contract nếu tiếp tục dùng repository cho nghiệp vụ này, và chỉ tách entity/use case khi có nhu cầu thực tế.
- **Vòng đời Bloc không nhất quán.** HomeBloc đăng ký lazy singleton (`injection.dart:81`) nhưng được cấp qua `BlocProvider(create:)` (`home_page.dart:19`), provider sẽ đóng nó khi trang dispose. Nếu MainPage được tạo lại, GetIt có thể trả Bloc đã đóng. AuthBloc cũng đăng ký singleton (`injection.dart:80`) nhưng cấp qua `BlocProvider(create:)` (`app.dart:19`), có cùng rủi ro khi root dispose/remount. Chuyển tab hiện không gây lỗi vì IndexedStack giữ trang. Dùng factory cho Bloc theo màn hình hoặc quản lý singleton bằng owner duy nhất và `BlocProvider.value`.
- **Core phụ thuộc feature auth.** BottomSheetService import trực tiếp LoginBottomSheet. Với app hiện tại vẫn kiểm soát được; khi có nhiều feature, cân nhắc chuyển sang lớp điều phối ở cấp app hoặc truyền builder để tránh core biết UI cụ thể của feature.
- **Có abstraction nhưng chưa có hành vi tương ứng.** PaginationListView chỉ bọc ListView.builder; ba Bloc rỗng; nhiều service chỉ đăng ký chưa dùng. Nên giữ các phần có mục đích rõ, tránh xem chúng như tính năng đã hoàn thành.

**Dữ liệu API và xử lý lỗi cần củng cố:**

- `ApiResponse.success/message/errors` được parse nhưng datasource không kiểm tra success; NetworkService cast trực tiếp toàn bộ response sang `Map<String,dynamic>`. Cần chốt schema, cơ chế lỗi HTTP/business và hành vi với body rỗng, HTML hoặc JSON khác hình dạng trước khi mở rộng API.
- AuthTokenModel dùng chuỗi rỗng khi thiếu token; AuthBloc vẫn emit authenticated sau login nếu không throw. Nên validate payload bắt buộc và không lưu session không hợp lệ.
- Startup chỉ kiểm tra token có tồn tại; đây là cách khôi phục phiên tạm thời, không phải xác nhận server còn chấp nhận phiên. Phải có đường chuyển về unauthenticated khi server từ chối.
- `AuthInterceptor.onRequest` async không catch lỗi đọc secure storage; nếu storage throw thì handler có thể không được hoàn tất. Cần chuyển lỗi vào pipeline, đồng thời xử lý lỗi startup thay vì để bỏ lỡ `runApp` hoặc lỗi Bloc không được kiểm soát.
- ErrorInterceptor mới xử lý riêng 401 và connection timeout. Timeout được bọc lại nhưng mất type/response gốc; lỗi validation 422 và các lỗi khác bị Bloc đổi thành thông báo chung. Nên chuẩn hóa lỗi có type/status/field errors, giữ thông tin chẩn đoán và hiển thị thông báo phù hợp.
- Tài liệu chưa có response fixture đầy đủ cho token và featured places. Không đủ bằng chứng để khẳng định `thumbnail`, `price`, `average_rating` luôn đúng kiểu hoặc đúng đơn vị. Cần fixture/contract test với JSON thật đã loại thông tin nhạy cảm, đặc biệt số dạng chuỗi, null và pagination metadata.
- URL production đang hardcode ở `app_constants.dart:3`. Nên có cấu hình dev/staging/prod bằng cơ chế build phù hợp, tránh dùng production cho mọi kiểm tra phát triển.

**UI, vòng đời và khả năng tiếp cận:**

- Home và Explore tạo TextEditingController trong build, login sheet giữ controller nhưng không dispose. Nên để State sở hữu và giải phóng controller; tránh mất nội dung khi rebuild.
- InfiniteScrollList chưa được dùng, nhưng thiếu dispose ScrollController và thiếu guard `isLoading/hasMore`, có thể gọi loadMore ở mỗi scroll tick gần cuối. Xử lý trước khi dùng cho danh sách thực.
- SearchField chưa expose onChanged/onSubmitted dù AppTextField có hỗ trợ. TagWidget chưa có cơ chế chọn/bỏ chọn. Thiết kế API component theo tương tác thực tế.
- AppImage chưa có UI placeholder/error hoặc nhãn ảnh. PriceWidget luôn gắn `$` và làm tròn số nguyên; cần đơn vị tiền tệ từ contract, không thể kết luận phải là VND chỉ từ repo.
- `flutter_localizations` và `intl` đã khai báo nhưng MaterialApp chưa cấu hình delegates/supportedLocales; chuỗi Anh/Việt đang hardcode. Có darkTheme nhưng nhiều background/text màu cố định, cần kiểm tra độ tương phản ở cả hai chế độ.
- Icon chỉ có biểu tượng như show/hide password và Booking chưa có tooltip/nhãn hành động rõ. Cần kiểm tra screen reader, màn hình hẹp và font hệ thống lớn. Các Row và card có chiều cao cố định là điểm cần kiểm tra layout, không tự coi mọi chỗ này là lỗi overflow đã được xác nhận.

**Android/iOS và phát hành:**

- Ngoài R03/R04, LocationService/PermissionService chưa đủ native configuration: Android thiếu coarse/fine location, iOS thiếu `NSLocationWhenInUseUsageDescription`; cần cấu hình plugin theo chế độ quyền sử dụng. Hiện chưa có caller nên đây là điều kiện trước khi làm nearby/map, không phải lỗi đang xảy ra trong một luồng UI đã có.
- Chưa thấy cấu hình loại trừ dữ liệu secure storage khỏi Android backup; cần đối chiếu hướng dẫn phiên bản plugin và kiểm tra restore/migrate thiết bị trước khi phát hành, tránh rủi ro khóa mã hóa không khôi phục được.
- Tên hiển thị Android còn `ladoguide_app`; icon/launch assets cần QA thương hiệu trước khi phát hành. Cần kiểm tra signing/provisioning iOS, quyền, privacy declarations và thiết bị thật trong đợt release riêng.
- Chỉ có Android/iOS platform trong repo. Không có thư mục web/desktop để xem là các nền tảng đã được hỗ trợ.

**Tài liệu và vệ sinh repo:**

- README vẫn là nội dung Flutter mẫu; thiếu setup SDK, môi trường, lệnh build/test, cấu trúc, cách lấy cấu hình và quy trình phát hành.
- FRONTEND_ARCHITECTURE mô tả Laravel Blade, JavaScript, Vite, SEO và Jest/Cypress, không phải kiến trúc Flutter đang có. Prefix `/api/v1` trong tài liệu này cũng khác cấu hình `/api` thực tế của app. Nên tách tài liệu web/backend và viết tài liệu mobile đúng source.
- `Full API.md` là snapshot backend ghi ngày 16/04/2026; chính tài liệu ghi thiếu forgot password/email verification API, push token và một số CRUD submission. Cần xác nhận backend hiện tại khi đưa các tính năng này vào kế hoạch.
- Activepieces contract có TRIP_CREATE nhưng samples thiếu; samples lại có AI_REWRITE_REQUEST/AI_UPDATE_DESCRIPTION_CALLBACK mà contract chưa mô tả. Đây là sai lệch tài liệu, chưa phải bằng chứng integration app bị lỗi.
- `nginx-error-pages.example.conf` thuộc backend. Nên đưa vào khu tài liệu tích hợp để phân biệt với cấu hình chạy Flutter.

**Kiểm chứng đã chạy và giới hạn:**

- Môi trường kiểm chứng: Flutter **3.44.0 stable**, Dart **3.12.0**; source tại commit `9c2ec73`. Các ca HTTP dùng Dio adapter giả lập và token tổng hợp lưu trong bộ nhớ; không gửi request ra mạng.
- `flutter analyze --no-pub`: không có compile error/warning; có **2 info lint** `curly_braces_in_flow_control_structures` tại login sheet dòng 111 và 127. Lệnh kết thúc exit code 1 vì còn issue.
- `flutter test --no-pub`: **1 test pass**, là phép cộng trong test/widget_test.dart; chưa có giá trị xác minh nghiệp vụ.
- `flutter build apk --release --no-pub`: **thành công**, tạo `build/app/outputs/flutter-apk/app-release.apk`, Flutter báo **53,2 MB**. `aapt` xác nhận thiếu INTERNET; `apksigner` xác nhận ký bằng Android Debug. Chưa cài/chạy APK trên thiết bị.
- Build có cảnh báo về Gradle **8.12.0**, AGP **8.9.1**, Kotlin **2.1.0** và việc app/`shared_preferences_android` còn dùng Kotlin Gradle Plugin cần migration trong các bản Flutter tương lai. Đây là việc bảo trì toolchain; build hiện tại vẫn thành công.
- Lượt kiểm chứng cuối: **10/10 test pass**, gồm 1 test sẵn có, 7 ca auth chẩn đoán và 2 ca UI Home/inset. Chúng xác nhận hành vi lỗi hiện tại, không phải bộ regression test chứng minh lỗi đã được sửa và không thay đổi kết luận R12 về test được track trong repo. File chẩn đoán tạm trong phiên này là `/tmp/ladoguide_auth_review_verification_test.dart` và `/tmp/ladoguide_ui_review_test.dart`.
- Không gọi API production, không sử dụng tài khoản thật, chưa chạy end-to-end trên thiết bị và chưa build/xác minh iOS. Các rủi ro contract/backend được nêu với giới hạn này.
- Không thay đổi implementation trong đợt review; file báo cáo này là tài liệu bổ sung.

**Bằng chứng chẩn đoán cục bộ:**

| Ca kiểm tra | Kết quả quan sát |
|---|---|
| Một request 401 → refresh 200 → retry 200 | Hoàn tất thành công; gọi endpoint bảo vệ 2 lần, refresh 1 lần. Đây là ca đối chứng cho bộ mock. |
| Hai request 401 đồng thời, giữ refresh chờ đến khi request thứ hai đã nhận 401 | Request thứ nhất hoàn tất sau refresh; request thứ hai vẫn pending, chỉ gọi 1 lần và không được retry. |
| Request 401 → refresh 401 | Request gốc và refresh bị giữ; không mở login sheet. |
| Request 401 → refresh 200 → retry 401 | Request gốc vẫn pending; endpoint bảo vệ gọi 2 lần, refresh 1 lần; không mở login sheet. |
| Logout trả HTTP 500 | Repository throw DioException; cả hai token cục bộ còn nguyên. |
| Sheet đăng nhập đang mở, không có token, login trả 401 | AuthBloc chuyển failure; sheet vẫn mở. Đây là ca đối chứng, không phải mọi login 401 đều treo. |
| Sheet đang mở, có refresh token, login 401 → refresh 200 → retry login 401 | AuthBloc giữ loading; login gọi 2 lần, refresh 1 lần. |
| Home repository giả lập lỗi, đổi tab rồi quay lại | Lỗi vẫn hiện; repository chỉ được gọi 1 lần; không có Retry/RefreshIndicator. |
| Explore/Profile với top inset 44 | Cả hai tiêu đề có y=16, nằm trong vùng status bar/notch giả lập. |

Các ca pending quan sát đủ response/event cần thiết rồi dùng timeout ngoài request **150 ms** để kết thúc phép đo; ca đối chứng hoàn tất trong giới hạn **2 giây**. Khoảng quan sát hữu hạn tự nó không chứng minh chờ vô hạn; kết luận về request không được hoàn tất dựa thêm vào nhánh `if (_authInProgress) return` không lưu hoặc resolve/reject handler. Hai ca login mount sheet thật rồi dispatch `AuthLoginRequested` trực tiếp, chưa kiểm tra thao tác submit form. Hai kiểm tra Home/inset dùng widget thật cùng repository giả; chưa thay thế QA thiết bị.

Lệnh chạy lại bộ kiểm chứng trong phiên hiện tại:

```sh
flutter test --no-pub test/widget_test.dart /tmp/ladoguide_auth_review_verification_test.dart /tmp/ladoguide_ui_review_test.dart --reporter expanded
```

**Thứ tự triển khai đề xuất:**

1. **Ổn định nền tảng:** sửa R01–R06, thêm kiểm thử xác thực có ý nghĩa, quyền Internet, signing và lockfile; thống nhất lỗi/session.
2. **Hoàn thành một hành trình đọc nội dung:** Home → tìm kiếm/lọc → danh sách → chi tiết địa điểm, có retry và ảnh lỗi; dùng dữ liệu thật, bỏ nội dung mẫu gây hiểu nhầm.
3. **Hoàn thành hành trình tài khoản:** guest/member, profile, đăng ký/social login theo backend, logout và favorites/review.
4. **Mở rộng theo ưu tiên sản phẩm:** trip planner, article, map/nearby, voucher và notification. Chốt backend/scope Booking trước khi xây UI nghiệp vụ này.
5. **Chuẩn bị phát hành:** CI analyze/test/build, kiểm tra release trên thiết bị, text scale/dark mode/accessibility, tài liệu setup và quy trình ký/phát hành.

Tiêu chí để đánh giá hoàn thành nên là người dùng thực hiện được một hành trình với dữ liệu thật, có xử lý lỗi và có kiểm chứng, thay vì số lượng thư mục, Bloc hoặc endpoint trong tài liệu.
