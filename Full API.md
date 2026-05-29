# LADOGUIDE - FULL API (Runtime)

Cập nhật: 2026-04-16  
Phạm vi: toàn bộ endpoint trong `routes/api.php` đang chạy thực tế.

Nguồn đối chiếu:
- `php artisan route:list --json --path=api --except-vendor`
- Validation/rule trong các controller API và controller frontend đang gắn vào route API.

## 1) Snapshot nhanh

- Tổng endpoint API: `93`
- Public: `62`
- Auth Sanctum: `31`
- Theo method:
  - `GET`: 63
  - `POST`: 22
  - `PUT`: 2
  - `DELETE`: 6

Lưu ý:
- Prefix đúng là `/api` (không phải `/api/`).
- Endpoint mới đã có trong runtime: `POST /api/user/place-submissions`.
- `auth/google` dùng `access_token` (không phải `token`).
- `auth/refresh` dùng `refresh_token` (không phải `token`).
- Review API dùng `experience_tags` (vibe id), không nhận `images[]`.

## 2) Quy ước chung

- Base URL: `https://<domain>/api`
- Auth: `Authorization: Bearer <sanctum_token>`
- Content-Type:
  - JSON: đa số endpoint
  - Multipart: endpoint có upload ảnh
- Endpoint có throttle:
  - `GET /api/geocode/address`: `20 req/phút`
  - `GET /api/geocode/reverse`: `20 req/phút`
  - `POST /api/google-maps/resolve`: `20 req/phút`
  - `POST /api/track`, `POST /api/track-batch`: throttle group `tracking`

---

## 3) Danh mục endpoint (đúng method + payload)

### 3.1 System (3)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| GET | `/api` | Không | Không có body/query bắt buộc |
| GET | `/api/config` | Không | Không có body/query bắt buộc |
| GET | `/api/health` | Không | Không có body/query bắt buộc |

### 3.2 Places (9)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| GET | `/api/places` | Không | Query: `area_id?`, `type_id?`, `vibe_id?`, `is_featured?`, `is_premium?`, `search?`, `sort_by?`, `sort_order?`, `per_page?`, `page?` |
| GET | `/api/places/featured` | Không | Query: `limit?` |
| GET | `/api/places/premium` | Không | Query: `limit?` |
| GET | `/api/places/search` | Không | Query: `q` (bắt buộc), `filters?` (`area_id?`, `type_id?`, `vibe_id?`) |
| GET | `/api/places/nearby` | Không | Query: `lat`, `lng` (bắt buộc), `radius?` (km, `1..200`) |
| GET | `/api/places/map-data` | Không | Query: `north?`, `south?`, `east?`, `west?`, `type_id?`, `limit?` |
| GET | `/api/places/slug/{slug}` | Không | Path: `slug` |
| GET | `/api/places/{id}` | Không | Path: `id` |
| GET | `/api/places/{id}/reviews` | Không | Path: `id`; Query: `per_page?` |

### 3.3 Articles (6)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| GET | `/api/articles` | Không | Query: `category_id?`, `is_featured?`, `search?`, `per_page?` |
| GET | `/api/articles/featured` | Không | Query: `limit?` |
| GET | `/api/articles/search` | Không | Query: `q` (bắt buộc, min 2 ký tự) |
| GET | `/api/articles/category/{slug}` | Không | Path: `slug`; Query: `per_page?` |
| GET | `/api/articles/slug/{slug}` | Không | Path: `slug` |
| GET | `/api/articles/{id}` | Không | Path: `id` |

### 3.4 Map (5)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| GET | `/api/map/places` | Không | Query: `north?`, `south?`, `east?`, `west?`, `type_id?`, `area_id?`, `featured?`, `premium?`, `limit?` |
| GET | `/api/map/place/{id}` | Không | Path: `id` |
| GET | `/api/map/radius` | Không | Query: `lat`, `lng` (bắt buộc), `radius?` (km, `1..100`) |
| GET | `/api/map/clusters` | Không | Query bắt buộc: `zoom`, `north`, `south`, `east`, `west` |
| GET | `/api/map/route` | Không | Query bắt buộc: `from_lat`, `from_lng`, `to_lat`, `to_lng`; Query: `mode?` (`driving|walking|cycling`) |

### 3.5 Taxonomy (8)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| GET | `/api/taxonomy/all` | Không | Không có query bắt buộc |
| GET | `/api/taxonomy/areas` | Không | Query: `parent_only?`, `with_children?`, `with_count?` |
| GET | `/api/taxonomy/areas/{slug}` | Không | Path: `slug` |
| GET | `/api/taxonomy/types` | Không | Query: `parent_only?`, `with_children?`, `with_count?` |
| GET | `/api/taxonomy/types/{slug}` | Không | Path: `slug` |
| GET | `/api/taxonomy/vibes` | Không | Query: `with_count?` |
| GET | `/api/taxonomy/vibes/{slug}` | Không | Path: `slug` |
| GET | `/api/taxonomy/categories` | Không | Query: `with_count?` |

### 3.6 Reviews (8)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| GET | `/api/reviews` | Không | Query: `place_id?`, `rating?`, `user_id?`, `sort_by?`, `sort_order?`, `per_page?` |
| GET | `/api/reviews/statistics` | Không | Không có query bắt buộc |
| GET | `/api/reviews/place/{placeId}` | Không | Path: `placeId`; Query: `rating?`, `experience_tag?`, `per_page?` |
| GET | `/api/reviews/{id}` | Không | Path: `id` |
| GET | `/api/reviews/user/my-reviews` | Có | Query: `per_page?` |
| POST | `/api/reviews` | Có | Body JSON: `place_id`, `rating`, `content`, `experience_tags?[]` |
| PUT | `/api/reviews/{id}` | Có | Body JSON: `rating?`, `content?`, `experience_tags?[]` |
| DELETE | `/api/reviews/{id}` | Có | Path: `id` |

### 3.7 Search (3)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| GET | `/api/search/global` | Không | Query: `q` (bắt buộc), `types?` (`places,articles,areas,types`) |
| GET | `/api/search/suggestions` | Không | Query: `q` (bắt buộc, min 2 ký tự) |
| GET | `/api/search/advanced` | Không | Query: `q?`, `area_id?`, `type_id?`, `vibe_id?`, `min_rating?`, `max_rating?`, `is_featured?`, `sort_by?`, `sort_order?`, `per_page?` |

### 3.8 Weather (3)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| GET | `/api/weather` | Không | Query bắt buộc: `lat`, `lng`; Query: `include_forecast?` |
| GET | `/api/weather/places` | Không | Query: `ids` (chuỗi id cách nhau bằng dấu phẩy) |
| GET | `/api/weather/places/{place}` | Không | Path: `place` |

### 3.9 Vouchers Public (2)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| GET | `/api/vouchers` | Không | Query: `q?`, `area_id?`, `type_id?`, `place_id?`, `lat?`, `lng?`, `radius_km?`, `per_page?` |
| GET | `/api/vouchers/{voucher}` | Không | Path: `voucher` |

### 3.10 Trips (10)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| GET | `/api/trips/public` | Không | Query: `city?`, `days?`, `sort?` |
| GET | `/api/trips/{trip}` | Không | Path: `trip` |
| POST | `/api/trips` | Có | Body JSON: `name`, `description?`, `is_public?` |
| POST | `/api/trips/{trip}/days` | Có | Body JSON: `dates[]` |
| POST | `/api/trips/{trip}/items` | Có | Body JSON: `date`, `items[]` |
| DELETE | `/api/trips/{trip}/items/{item}` | Có | Path: `trip`, `item` |
| POST | `/api/trips/{trip}/optimize-route` | Có | Không body bắt buộc |
| POST | `/api/trips/{trip}/optimize` | Có | Không body bắt buộc |
| POST | `/api/trips/{trip}/clone` | Có | Không body bắt buộc |
| DELETE | `/api/trips/{trip}` | Có | Path: `trip` |

### 3.11 Nearby/Geocode/Google Maps (4)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| GET | `/api/nearby-places` | Không | Query bắt buộc: `lat`, `lng`; Query: `radius?` (m), `limit?` |
| GET | `/api/geocode/address` | Không | Query bắt buộc: `address` |
| GET | `/api/geocode/reverse` | Không | Query bắt buộc: `lat`, `lng` |
| POST | `/api/google-maps/resolve` | Không | Body JSON: `url` |

### 3.12 Tracking (2)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| POST | `/api/track` | Không | Body JSON: `user_id`, `session_id`, `event`, `location_id?`, `metadata?`, `timestamp?` |
| POST | `/api/track-batch` | Không | Body JSON: `events[]` (mỗi item giống `/api/track`) |

### 3.13 Legacy compatibility (5)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| GET | `/api/search` | Không | Query: `q?`, `limit?` |
| GET | `/api/areas` | Không | Không có query bắt buộc |
| GET | `/api/types` | Không | Không có query bắt buộc |
| GET | `/api/vibes` | Không | Không có query bắt buộc |
| GET | `/api/places/nearby-review-candidates` | Không | Không có query bắt buộc |

### 3.14 Auth (5)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| POST | `/api/auth/register` | Không | Body JSON: `name`, `email`, `password`, `password_confirmation`, `username?` |
| POST | `/api/auth/login` | Không | Body JSON: `email`, `password` |
| POST | `/api/auth/google` | Không | Body JSON: `access_token` |
| POST | `/api/auth/refresh` | Không | Body JSON: `refresh_token` |
| POST | `/api/auth/logout` | Có | Body JSON: `refresh_token?` |

### 3.15 User (18)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| GET | `/api/user/profile` | Có | Không có query bắt buộc |
| PUT | `/api/user/profile` | Có | Body `multipart/form-data`: `name`, `username`, `headline?`, `bio?`, `country?`, `city?`, `public_contact_email?`, `interests?[]`, `avatar?`, `cover_image?`, `wishlist_visibility?` |
| GET | `/api/user/reviews` | Có | Query: `per_page?` |
| GET | `/api/user/locations` | Có | Query: `per_page?` |
| GET | `/api/user/photos` | Có | Query: `per_page?` |
| GET | `/api/user/favorites` | Có | Query: `per_page?` |
| POST | `/api/user/favorites` | Có | Body JSON: `place_id` |
| DELETE | `/api/user/favorites/{place}` | Có | Path: `place` |
| POST | `/api/user/claim-location` | Có | Body JSON: `place_id`, `claimed_business_name?`, `contact_email?`, `contact_phone?`, `note?` |
| POST | `/api/user/place-submissions` | Có | Body `multipart/form-data`: `title`, `description?`, `address?`, `phone?`, `website?`, `coordinate_pair?`, `source_map_url?`, `google_maps_cid?`, `google_maps_feature_id?`, `opening_hours?`, `highlight_note?`, `lat?`, `lng?`, `area_id?`, `type_id?`, `vibe_id?`, `thumbnail?`, `gallery?[]` |
| GET | `/api/user/profile-views` | Có | Không có query bắt buộc |
| GET | `/api/user/notifications` | Có | Không có query bắt buộc |
| POST | `/api/user/notifications/{id}/read` | Có | Không body bắt buộc |
| POST | `/api/user/notifications/read-all` | Có | Không body bắt buộc |
| DELETE | `/api/user/notifications/{id}` | Có | Path: `id` |
| DELETE | `/api/user/notifications` | Có | Không body bắt buộc |
| GET | `/api/user/vouchers` | Có | Query: `per_page?` |
| POST | `/api/user/vouchers/{voucher}/toggle` | Có | Không body bắt buộc |

### 3.16 Public user profile (1)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| GET | `/api/users/{username}` | Không | Path: `username` |

### 3.17 Newsletter (1)
| Method | Endpoint | Auth | Payload |
|---|---|---|---|
| POST | `/api/newsletter` | Không | Body JSON: `email` |

---

## 4) Payload chi tiết cho endpoint ghi dữ liệu (POST/PUT)

### 4.1 Auth

`POST /api/auth/register`
```json
{
  "name": "string, bắt buộc, max 255",
  "username": "string, tùy chọn, alpha_dash, max 50, unique",
  "email": "string email, bắt buộc, unique",
  "password": "string, bắt buộc",
  "password_confirmation": "string, bắt buộc theo rule confirmed"
}
```

`POST /api/auth/login`
```json
{
  "email": "string email, bắt buộc",
  "password": "string, bắt buộc"
}
```

`POST /api/auth/google`
```json
{
  "access_token": "string, bắt buộc"
}
```

`POST /api/auth/refresh`
```json
{
  "refresh_token": "string, bắt buộc"
}
```

`POST /api/auth/logout`
```json
{
  "refresh_token": "string, tùy chọn"
}
```

### 4.2 Reviews

`POST /api/reviews`
```json
{
  "place_id": "integer, bắt buộc, exists:places,id",
  "rating": "integer, bắt buộc, 1..5",
  "content": "string, bắt buộc, min 2, max 5000",
  "experience_tags": ["integer vibe_id, tùy chọn"]
}
```

`PUT /api/reviews/{id}`
```json
{
  "rating": "integer, tùy chọn, 1..5",
  "content": "string, tùy chọn, min 10, max 5000",
  "experience_tags": ["integer vibe_id, tùy chọn"]
}
```

### 4.3 Trips

`POST /api/trips`
```json
{
  "name": "string, bắt buộc, max 180",
  "description": "string, tùy chọn, max 4000",
  "is_public": "boolean, tùy chọn"
}
```

`POST /api/trips/{trip}/days`
```json
{
  "dates": ["YYYY-MM-DD, bắt buộc, >= hôm nay"]
}
```

`POST /api/trips/{trip}/items`
```json
{
  "date": "YYYY-MM-DD, bắt buộc, >= hôm nay",
  "items": [
    {
      "location_id": "integer, bắt buộc, exists:places,id",
      "duration": "string, tùy chọn, max 32",
      "arrival_time": "HH:mm, tùy chọn",
      "departure_time": "HH:mm, tùy chọn"
    }
  ]
}
```

`POST /api/trips/{trip}/optimize-route`  
`POST /api/trips/{trip}/optimize`  
`POST /api/trips/{trip}/clone`  
Không có body bắt buộc.

### 4.4 User

`PUT /api/user/profile` (`multipart/form-data`)
```json
{
  "name": "string, bắt buộc, max 255",
  "username": "string, bắt buộc, alpha_dash, max 50, unique",
  "headline": "string, tùy chọn, max 255",
  "bio": "string, tùy chọn, max 2000",
  "country": "string, tùy chọn, max 120",
  "city": "string, tùy chọn, max 120",
  "public_contact_email": "email, tùy chọn",
  "interests": ["string, tùy chọn, tối đa 10 phần tử"],
  "avatar": "file ảnh jpg/jpeg/png/webp, max 4MB, tùy chọn",
  "cover_image": "file ảnh jpg/jpeg/png/webp, max 6MB, tùy chọn",
  "wishlist_visibility": "public|private, tùy chọn"
}
```

`POST /api/user/favorites`
```json
{
  "place_id": "integer, bắt buộc, exists:places,id"
}
```

`POST /api/user/claim-location`
```json
{
  "place_id": "integer, bắt buộc, exists:places,id",
  "claimed_business_name": "string, tùy chọn, max 255",
  "contact_email": "email, tùy chọn",
  "contact_phone": "string, tùy chọn, max 30",
  "note": "string, tùy chọn, max 4000"
}
```

`POST /api/user/place-submissions` (`multipart/form-data`)
```json
{
  "title": "string, bắt buộc, max 255",
  "description": "string, tùy chọn",
  "address": "string, tùy chọn, max 255",
  "phone": "string, tùy chọn, max 20",
  "website": "url, tùy chọn, max 255",
  "coordinate_pair": "string, tùy chọn, ví dụ '11.94,108.45'",
  "source_map_url": "url, tùy chọn, max 4000",
  "google_maps_cid": "string, tùy chọn, max 255",
  "google_maps_feature_id": "string, tùy chọn, max 255",
  "opening_hours": "string, tùy chọn, max 1000",
  "highlight_note": "string, tùy chọn, max 2000",
  "lat": "string số, tùy chọn, max 50",
  "lng": "string số, tùy chọn, max 50",
  "area_id": "integer, tùy chọn, exists:areas,id",
  "type_id": "integer, tùy chọn, exists:types,id",
  "vibe_id": "integer, tùy chọn, exists:vibes,id",
  "thumbnail": "file ảnh, tùy chọn, max 4MB",
  "gallery": ["file ảnh, tùy chọn, tối đa 9 ảnh, mỗi ảnh max 4MB"]
}
```

`POST /api/user/notifications/{id}/read`  
`POST /api/user/notifications/read-all`  
`POST /api/user/vouchers/{voucher}/toggle`  
Không có body bắt buộc.

### 4.5 Nearby/Google/Tracking/Newsletter

`POST /api/google-maps/resolve`
```json
{
  "url": "string, bắt buộc, max 4000"
}
```

`POST /api/track`
```json
{
  "user_id": "string, bắt buộc, max 64",
  "session_id": "string, bắt buộc, max 64",
  "event": "string, bắt buộc, 1 trong: page_view, view_location, click_phone, click_map, search, favorite, share, scroll_depth, time_on_page, bounce",
  "location_id": "integer, tùy chọn, exists:places,id",
  "metadata": "object, tùy chọn",
  "timestamp": "unix timestamp integer > 0, tùy chọn"
}
```

`POST /api/track-batch`
```json
{
  "events": [
    {
      "user_id": "string, bắt buộc",
      "session_id": "string, bắt buộc",
      "event": "string, bắt buộc, cùng rule như /api/track",
      "location_id": "integer, tùy chọn",
      "metadata": "object, tùy chọn",
      "timestamp": "integer, tùy chọn"
    }
  ]
}
```

`POST /api/newsletter`
```json
{
  "email": "string email, bắt buộc"
}
```

---

## 5) Checklist “Mobile-ready API”

| Hạng mục | Trạng thái | Endpoint liên quan | Ghi chú |
|---|---|---|---|
| Đăng ký/đăng nhập/token | Sẵn sàng | `/api/auth/register`, `/api/auth/login`, `/api/auth/refresh`, `/api/auth/logout`, `/api/auth/google` | Đủ cho mobile auth cơ bản |
| Danh mục taxonomy | Sẵn sàng | `/api/taxonomy/*`, legacy `/api/areas|types|vibes` | Có cả cây cha-con và đếm số lượng |
| Danh sách/chi tiết địa điểm | Sẵn sàng | `/api/places*`, `/api/map*`, `/api/search*` | Đủ filter + map + search |
| Geocode/Reverse geocode | Sẵn sàng | `/api/geocode/address`, `/api/geocode/reverse`, `/api/google-maps/resolve` | Có throttle bảo vệ |
| Đánh giá (review) + vibe tags | Sẵn sàng | `/api/reviews*` | Dùng `experience_tags` đồng bộ vibe |
| Favorites địa điểm | Sẵn sàng | `/api/user/favorites*` | Đủ list/add/remove |
| Trip planner | Sẵn sàng | `/api/trips*` | Có create/update items/optimize/clone/delete |
| Voucher | Sẵn sàng | `/api/vouchers*`, `/api/user/vouchers*` | Có list/detail/lưu-bỏ lưu |
| Notification user | Sẵn sàng | `/api/user/notifications*` | Có list/read/read-all/delete |
| Gửi địa điểm nhanh | Sẵn sàng (tạo mới) | `/api/user/place-submissions` | Đã có flow pending + notify admin |
| Tracking hành vi | Sẵn sàng | `/api/track`, `/api/track-batch` | Có rule event rõ ràng |
| Hồ sơ người dùng | Sẵn sàng | `/api/user/profile`, `/api/users/{username}`, `/api/user/profile-views` | Có update + public profile |
| Quản lý bài cộng đồng/follow | Thiếu | (không có trong `/api`) | Hiện logic này nằm ở web routes/controller |
| Quên mật khẩu/xác minh email thuần API | Thiếu | (không có trong `/api/auth`) | Mobile app thường cần endpoint riêng |
| Push token (FCM/APNS) | Thiếu | (chưa thấy route) | Cần để gửi push notification |
| Quản lý place submission (list/edit/cancel của user) | Một phần | Hiện có `POST /api/user/place-submissions` | Chưa có list/update/delete cho submission từ app |
| Claim location có upload giấy tờ | Một phần | `POST /api/user/claim-location` | API hiện chỉ nhận metadata text, chưa nhận file chứng từ |

---

## 6) Kết luận

Tài liệu này đã được đồng bộ theo runtime hiện tại của codebase, đúng `method` + `payload` cho toàn bộ `93` API route đang khai báo trong `routes/api.php`, đồng thời bổ sung checklist “Mobile-ready API” để làm mốc triển khai app mobile.
