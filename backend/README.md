# StarJoy API

StarJoy 的第一階段身分服務。此服務目前包含註冊、登入、更新登入憑證、登出及目前玩家資料 API；不代表完整社交、語音房或錢包服務已完成。

## 技術需求

- Node.js 22+
- PostgreSQL 14+
- HTTPS reverse proxy（正式環境必須）
- 一組至少 32 bytes 的隨機 JWT secret

## 本機啟動

1. 複製 `.env.example` 為 `.env`，填入 PostgreSQL 連線字串及隨機 JWT secret。
2. 建立空的 PostgreSQL 資料庫。
3. 安裝依賴並套用資料表：

```sh
npm install
npm run migrate
```

4. 啟動開發伺服器：

```sh
npm run dev
```

健康檢查：`GET /health`

## API

- `POST /v1/auth/register` — `account`, `password`, `display_name`
- `POST /v1/auth/login` — `account`, `password`
- `POST /v1/auth/refresh` — `refresh_token`
- `POST /v1/auth/logout` — Bearer access token
- `GET /v1/me` — Bearer access token

## 社交資料庫基礎

`002_social.sql` 已建立好友邀請／好友關係、封鎖名單、一對一／群組對話成員、訊息及安全檢舉資料表。這些是資料結構，不代表對應 API 或即時推送已完成；所有訊息讀寫必須在 API 層驗證對話成員資格，並檢查雙向封鎖狀態。

註冊與登入成功會回傳 `user_id`、`access_token`、`refresh_token` 及 access token 的 `expires_at`。

## 安全注意事項

- 正式環境只允許 HTTPS；JWT secret 和資料庫密碼不得提交到 Git。
- 密碼以 Argon2id 雜湊；更新憑證只保存 SHA-256 雜湊，並於更新時輪替。
- 每個受保護請求都檢查 session 是否已撤銷或過期。
- 註冊、登入及更新憑證設有獨立速率限制。
- 登出會撤銷目前裝置的 session。
- 正式部署前仍需加入監控、備份與還原演練、帳號找回流程、郵件／手機驗證、CORS allowlist、WAF 及安全測試。
- 金幣、儲值、送禮和語音服務尚未在此 API 實作；不得用客戶端餘額取代伺服器帳本。

## 部署狀態

目前只有原始碼與 CI 驗證流程，尚未連接正式 PostgreSQL，也沒有正式 API 網域或部署憑證。不要將此開發服務當成可供真實玩家使用的正式環境。


## 語音房資料庫

`003_party_rooms.sql` 將語音房資料表加入**目前 REST API 使用的同一個 PostgreSQL 資料庫**，外鍵直接參照既有 `users`，成員資料參照同一套使用者 ID。密碼雜湊由 API 層使用 Argon2id 產生；資料庫不保存明文密碼。

`npm run migrate` 會依檔名順序套用 `001_identity.sql`、`002_social.sql`、`003_party_rooms.sql`，並以 `schema_migrations` 記錄已套用項目。每次執行使用交易與 advisory lock，避免多個部署程序同時套用 migration。

**重要架構界線：**目前 REST API 自行管理 `users`、`sessions` 並簽發 HS256 JWT；既有 `supabase/migrations/20261217000100_party_rooms.sql` 則依賴 Supabase `auth.users`/`auth.uid()`。兩者身分系統不同，不能對同一套 API 直接混用。現階段正式實作基準改為本資料夾的 PostgreSQL schema；Supabase migration 暫作獨立原型，不應套用到 REST API 資料庫。未完成正式部署及端到端測試前，不代表語音房已可供玩家使用。


## 語音房 API（目前實作）

所有語音房路由都要求有效的 REST API Bearer access token：

- `GET /v1/party-rooms?limit=20` — 列出公開且開放中的房間。
- `POST /v1/party-rooms` — 建立房間；JSON 欄位為 `name`、`capacity`、`is_public`、`password`。成功回傳 `room`、`my_seat`、`my_role`。
- `POST /v1/party-rooms/:roomId/join` — 加入房間；私人房需傳 `password`。成功回傳 `room_id`、`seat_no`、`role`。
- `GET /v1/party-rooms/:roomId` — 取得房間、成員及目前玩家席位。私人房只允許已加入成員讀取。
- `POST /v1/party-rooms/:roomId/leave` — 離開房間；成功回傳 `{ "ok": true }`。

這些端點目前是 REST 請求／回應，不提供即時事件推送或語音媒體傳輸。成員列表不會自動即時更新；App 目前只能手動重新整理。

## 身分與資料庫架構決策

**唯一正式後端基準：自建 REST API + PostgreSQL。** App 的註冊、登入、session、JWT、玩家資料與語音房資料都使用這一套資料庫及使用者 ID。語音房 migration `003_party_rooms.sql` 外鍵參照同一套 `users`，不可改成 Supabase Auth ID。

Supabase 專案中曾建立的 `auth.users` / `auth.uid()` 語音房 SQL 是早期獨立原型，不是目前 REST API 的 migration，也不應部署到 REST API 的 PostgreSQL。除非日後明確決定遷移整個身分系統，否則不可讓 App 同時持有兩套互不相通的使用者 ID 或 token。

LiveKit／WebRTC SFU 媒體連線仍未整合。未來應由已驗證的 REST API 產生短效、房間範圍受限的 LiveKit token；LiveKit API secret 只能放在伺服器環境變數，絕不能放進 Flutter App。正式環境需要獨立部署 PostgreSQL、REST API 與 SFU 服務，並以 HTTPS/WSS 連線。
