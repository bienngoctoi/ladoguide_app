# Ladoguide Activepieces Event Contract

## Muc dich

Day la lop event-driven rieng cho webhook automation, tach biet hoan toan voi first-party tracking/cookie analytics.

- Khong dung cookie
- Khong phu thuoc session tracking
- Khong luu event vao DB
- Fail silent neu webhook loi hoac khong cau hinh

Runtime sender hien tai:

- [EventDispatcher.php](/D:/laragon/www/ladoguide/app/Services/EventDispatcher.php)
- Webhook env: `ACTIVEPIECES_WEBHOOK`

## Webhook Envelope

Moi event gui ra Activepieces deu co format:

```json
{
  "event": "PLACE_SUBMIT",
  "payload": {},
  "meta": {
    "user_id": 123,
    "user_name": "Nguyen Van A",
    "ip": "127.0.0.1",
    "time": "2026-04-06 10:30:00"
  }
}
```

## Event Contracts

### 1. USER_REGISTER

Nguon:

- Web register
- Popup register
- API register
- Google register khi tao user moi

Payload:

```json
{
  "event": "USER_REGISTER",
  "payload": {
    "email": "user@example.com"
  }
}
```

Telegram goi y:

- Gui thong bao co user moi dang ky
- Kem email va thoi gian

AI/automation goi y:

- Dong bo sang CRM
- Gan tag `new_user`

### 2. PLACE_SUBMIT

Nguon:

- Form dong gop dia diem tu frontend map

Payload:

```json
{
  "event": "PLACE_SUBMIT",
  "payload": {
    "name": "Bet Coffee & Tea",
    "address": "Da Lat, Lam Dong",
    "category": "Cafe",
    "area": "Da Lat",
    "phone": "0909000000",
    "user_submit": "Nguyen Van A"
  }
}
```

Telegram goi y:

- Gui ngay vao nhom duyet dia diem
- Noi dung: ten, khu vuc, loai hinh, nguoi gui

AI/automation goi y:

- Tao task moderation
- Dua vao hang doi enrichment

### 3. FEED_CREATE

Nguon:

- Tao bai dang user post

Payload:

```json
{
  "event": "FEED_CREATE",
  "payload": {
    "content": "Hom nay minh vua di san may o Da Lat...",
    "link": "https://ladoguide.test/@username/posts/12"
  }
}
```

Telegram goi y:

- Chi gui neu co tu khoa can moderator chu y

AI/automation goi y:

- Phan loai chu de bai viet
- Trich xuat diem den nhac toi

### 4. FEED_COMMENT

Nguon:

- Comment bai feed

Payload:

```json
{
  "event": "FEED_COMMENT",
  "payload": {
    "content": "Cho nay dep that, ban di tam may gio?",
    "feed_id": 12,
    "link": "https://ladoguide.test/@username/posts/12"
  }
}
```

Telegram goi y:

- Gui canh bao neu comment chua tu khoa nhay cam

AI/automation goi y:

- Sentiment analysis
- Flag moderation

### 5. REVIEW_CREATE

Nguon:

- Review frontend
- Review API

Payload:

```json
{
  "event": "REVIEW_CREATE",
  "payload": {
    "place_name": "Thac Datanla",
    "rating": 5,
    "content": "Canh dep, duong di de, rat dang trai nghiem.",
    "images_count": 3,
    "link": "https://ladoguide.test/dia-diem/thac-datanla"
  }
}
```

Telegram goi y:

- Gui review 1 sao hoac review co noi dung tieu cuc vao nhom CSKH

AI/automation goi y:

- Phan tich sentiment
- Tong hop diem manh/diem yeu dia diem

### 6. REPORT_CREATE

Nguon:

- Report place
- Report post
- Report review

Payload:

```json
{
  "event": "REPORT_CREATE",
  "payload": {
    "reporter": "Nguyen Van A",
    "reason": "Noi dung khong dung su that",
    "target_link": "https://ladoguide.test/dia-diem/thac-datanla#reviews"
  }
}
```

Telegram goi y:

- Gui ngay vao nhom moderation
- Dat muc uu tien cao

AI/automation goi y:

- Phan loai loai vi pham
- Tao ticket moderation

### 7. TRIP_CREATE

Nguon:

- User tao trip/plan moi tu trip planner

Payload:

```json
{
  "event": "TRIP_CREATE",
  "payload": {
    "trip_id": 123,
    "name": "Chuyen di Da Lat 3 ngay",
    "is_public": true,
    "user_id": 456,
    "user_name": "Nguyen Van A"
  }
}
```

Telegram goi y:

- Thong bao co trip moi duoc tao
- Hien thi ten trip va user tao

## Activepieces Flow Blueprint

## Flow 1: Incoming Ladoguide Events

Trigger:

- Webhook Trigger

Buoc xu ly:

1. Nhan body JSON tu Ladoguide
2. Dung Router hoac cac nhanh `Branch` theo `event`
3. Mapping tung event sang Telegram, CRM, moderation

Nhanh de xuat:

- `USER_REGISTER` -> Telegram + CRM
- `PLACE_SUBMIT` -> Telegram moderation
- `FEED_CREATE` -> Telegram notification
- `FEED_COMMENT` -> Telegram notification (neu co tu khoa nhay cam)
- `REVIEW_CREATE` -> Telegram neu rating thap
- `REPORT_CREATE` -> Telegram moderation high priority
- `TRIP_CREATE` -> Telegram notification

## Telegram Message Templates

### PLACE_SUBMIT

```text
[PLACE_SUBMIT]
Ten: {{payload.name}}
Khu vuc: {{payload.area}}
Loai hinh: {{payload.category}}
Nguoi gui: {{payload.user_submit}}
SDT: {{payload.phone}}
Dia chi: {{payload.address}}
```

### REPORT_CREATE

```text
[REPORT_CREATE]
Nguoi bao cao: {{payload.reporter}}
Ly do: {{payload.reason}}
Link: {{payload.target_link}}
```

### REVIEW_CREATE

```text
[REVIEW_CREATE]
Dia diem: {{payload.place_name}}
Rating: {{payload.rating}}/5
Anh: {{payload.images_count}}
Noi dung: {{payload.content}}
Link: {{payload.link}}
```

### TRIP_CREATE

```text
[TRIP_CREATE]
Trip: {{payload.name}}
User: {{payload.user_name}}
Public: {{payload.is_public}}
```

## Setup Toi Thieu Ben Activepieces

Ban van can 1 lan setup toi thieu ben Activepieces:

1. Tao flow moi voi Webhook Trigger
2. Copy webhook URL vao `ACTIVEPIECES_WEBHOOK`
3. Them Router/Branch theo field `event`
4. Them Telegram/CRM actions (khong can AI)
5. Publish flow

Neu khong lam 5 buoc nay thi Ladoguide van gui webhook, nhung ben Activepieces khong co flow nao nhan va xu ly.

## Tai lieu tham khao

- Activepieces Webhook Trigger: https://www.activepieces.com/docs/build-pieces/piece-reference/triggers/webhook-trigger
- Activepieces Building Flows: https://www.activepieces.com/docs/flows/building-flows
- Activepieces Flow API: https://www.activepieces.com/docs/endpoints/flows/update
