# Ladoguide API Documentation

## Base
- Base URL: `/api`
- Response type: `application/json`
- Auth: `Authorization: Bearer {token}` for protected endpoints (`auth:sanctum`)

## Standard Response Contract
- Success:
```json
{
  "success": true,
  "data": {},
  "meta": {}
}
```
- Error:
```json
{
  "message": "Validation or runtime error message",
  "errors": {}
}
```

## 1. System
- `GET /api`
- `GET /api/health`
- `GET /api/config`

## 2. Auth
- `POST /api/auth/register`
- `POST /api/auth/login`
- `POST /api/auth/google`
- `POST /api/auth/refresh`
- `POST /api/auth/logout` (auth)

## 3. Places
- `GET /api/places`
- `GET /api/places/featured`
- `GET /api/places/premium`
- `GET /api/places/search`
- `GET /api/places/nearby`
- `GET /api/places/map-data`
- `GET /api/places/slug/{slug}`
- `GET /api/places/{id}`
- `GET /api/places/{id}/reviews`
- `GET /api/places/nearby-review-candidates`

Common query params:
- `per_page`, `page`
- `area_id`, `type_id`, `vibe_id`
- `is_featured`
- `sort_by` (`created_at`, `updated_at`, `title`, `average_rating`, `total_reviews`, `view_count`)
- `sort_order` (`asc`, `desc`)

## 4. Articles
- `GET /api/articles`
- `GET /api/articles/featured`
- `GET /api/articles/search`
- `GET /api/articles/category/{slug}`
- `GET /api/articles/slug/{slug}`
- `GET /api/articles/{id}`

## 5. Map
- `GET /api/map/places`
- `GET /api/map/place/{id}`
- `GET /api/map/radius`
- `GET /api/map/clusters`
- `GET /api/map/route`

## 6. Taxonomy
- `GET /api/taxonomy/all`
- `GET /api/taxonomy/areas`
- `GET /api/taxonomy/areas/{slug}`
- `GET /api/taxonomy/types`
- `GET /api/taxonomy/types/{slug}`
- `GET /api/taxonomy/vibes`
- `GET /api/taxonomy/vibes/{slug}`
- `GET /api/taxonomy/categories`

## 7. Reviews
- Public:
  - `GET /api/reviews`
  - `GET /api/reviews/statistics`
  - `GET /api/reviews/place/{placeId}`
  - `GET /api/reviews/{id}`
- Protected:
  - `GET /api/reviews/user/my-reviews` (auth)
  - `POST /api/reviews` (auth)
  - `PUT /api/reviews/{id}` (auth)
  - `DELETE /api/reviews/{id}` (auth)

## 8. Search
- `GET /api/search/global`
- `GET /api/search/suggestions`
- `GET /api/search/advanced`
- Legacy:
  - `GET /api/search`
  - `GET /api/areas`
  - `GET /api/types`
  - `GET /api/vibes`

## 9. Weather
- `GET /api/weather`
- `GET /api/weather/places`
- `GET /api/weather/places/{place}`

## 10. Vouchers
- Public:
  - `GET /api/vouchers`
  - `GET /api/vouchers/{voucher}`
- Protected:
  - `GET /api/user/vouchers` (auth)
  - `POST /api/user/vouchers/{voucher}/toggle` (auth)

## 11. Trips
- Public:
  - `GET /api/trips/public`
  - `GET /api/trips/{trip}`
- Protected:
  - `POST /api/trips`
  - `POST /api/trips/{trip}/days`
  - `POST /api/trips/{trip}/items`
  - `DELETE /api/trips/{trip}/items/{item}`
  - `POST /api/trips/{trip}/optimize-route`
  - `POST /api/trips/{trip}/optimize`
  - `POST /api/trips/{trip}/clone`
  - `DELETE /api/trips/{trip}`

## 12. User
- `GET /api/user/profile` (auth)
- `PUT /api/user/profile` (auth)
- `GET /api/user/reviews` (auth)
- `GET /api/user/locations` (auth)
- `GET /api/user/photos` (auth)
- `GET /api/user/favorites` (auth)
- `POST /api/user/favorites` (auth)
- `DELETE /api/user/favorites/{place}` (auth)
- `POST /api/user/claim-location` (auth)
- `GET /api/user/profile-views` (auth)
- `GET /api/users/{username}` (public)

## 13. User Notifications
- `GET /api/user/notifications` (auth)
- `POST /api/user/notifications/{id}/read` (auth)
- `POST /api/user/notifications/read-all` (auth)
- `DELETE /api/user/notifications/{id}` (auth)
- `DELETE /api/user/notifications` (auth)

## 14. Utilities
- `GET /api/nearby-places`
- `GET /api/geocode/address`
- `POST /api/google-maps/resolve`

## 15. Tracking / Newsletter
- `POST /api/track`
- `POST /api/track-batch`
- `POST /api/newsletter`

## Quick smoke test
```bash
curl -s http://ladoguide.test/api/health
curl -s "http://ladoguide.test/api/places?per_page=3"
curl -s "http://ladoguide.test/api/map/places?limit=10"
curl -s "http://ladoguide.test/api/vouchers?per_page=6"
curl -s "http://ladoguide.test/api/trips/public"
```

---

## Authentication Configuration Notes

### Sanctum Setup (API Auth)

**Config required in `config/auth.php`:**
```php
'guards' => [
    'web' => ['driver' => 'session', 'provider' => 'users'],
    'sanctum' => ['driver' => 'sanctum', 'provider' => 'users'], // Required for API auth
],
```

**Middleware config in `bootstrap/app.php`:**
```php
// Prevent redirect on auth failures - return JSON instead
$middleware->redirectGuestsTo(fn () => null);
$middleware->redirectUsersTo(fn () => null);
```

**Exception handler for API auth failures:**
```php
$exceptions->render(function (AuthenticationException $e, Request $request) {
    if ($request->is('api/*') || $request->expectsJson()) {
        return response()->json([
            'success' => false,
            'message' => 'Unauthenticated.',
            'error' => 'authentication_required',
        ], 401);
    }
});
```

### Auth Flow for Mobile Apps

1. **Login/Register** → Receive `{access_token, refresh_token, token_type: "Bearer"}`
2. **API Calls** → Include header `Authorization: Bearer {access_token}`
3. **Token Expired** → Use `POST /api/auth/refresh` with `refresh_token`
4. **Logout** → Call `POST /api/auth/logout` with `refresh_token`

### Error Responses

**401 Unauthorized:**
```json
{
  "success": false,
  "message": "Unauthenticated.",
  "error": "authentication_required"
}
```

**422 Validation Error:**
```json
{
  "message": "Validation error message",
  "errors": {
    "field": ["Error details"]
  }
}
```

