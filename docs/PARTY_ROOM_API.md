# StarJoy 語音房 API 契約（第一版）

本文件定義 Android App 與正式後端之間的語音房資料契約。**文件本身不代表 API 已部署。**

## 身分驗證

所有端點均須使用已登入玩家的 Bearer access token。後端必須驗證 token 的簽章、有效期限及使用者狀態；不可相信 App 傳入的 owner_id、user_id 或 role。

成功回應使用 JSON。錯誤回應格式：

```json
{ "error": { "code": "room_full", "message": "房間已滿" } }
```

## 端點

### GET /v1/party-rooms

取得可加入的公開房間列表。

可選 query：`limit`（預設 20，最大 50）、`cursor`。

回應：

```json
{
  "rooms": [
    {
      "id": "uuid",
      "name": "週末聊天",
      "owner": { "id": "uuid", "display_name": "玩家" },
      "member_count": 3,
      "capacity": 8,
      "is_public": true,
      "status": "open"
    }
  ],
  "next_cursor": null
}
```

不得回傳密碼雜湊、access token、私人房間密碼或其他玩家的敏感資料。

### POST /v1/party-rooms

建立房間。

請求：

```json
{
  "name": "週末聊天",
  "capacity": 8,
  "is_public": true,
  "password": null
}
```

私人房必須提供至少 4 個字元的密碼。後端應將密碼雜湊後保存，絕不可回傳密碼或雜湊。

回應：

```json
{
  "room": {
    "id": "uuid",
    "name": "週末聊天",
    "capacity": 8,
    "is_public": true,
    "status": "open"
  },
  "my_seat": 1,
  "my_role": "host"
}
```

### POST /v1/party-rooms/{room_id}/join

加入房間。

請求：

```json
{ "password": null }
```

回應：

```json
{ "room_id": "uuid", "seat_no": 2, "role": "member" }
```

後端必須在交易中鎖定房間並分配座位，避免併發加入超過容量；重複加入應具冪等性。

### POST /v1/party-rooms/{room_id}/leave

離開房間。回應：`{ "ok": true }`。

房主離開時，第一版先關閉房間並移除房間成員；不可留下無主持人的開放房間。

### GET /v1/party-rooms/{room_id}

取得房間資料及成員名單。只有公開房或已獲授權的房間成員可讀取。私人房資料不得被未授權使用者枚舉。

回應：

```json
{
  "room": {
    "id": "uuid",
    "name": "週末聊天",
    "owner": { "id": "uuid", "display_name": "玩家" },
    "member_count": 2,
    "capacity": 8,
    "is_public": false,
    "status": "open"
  },
  "members": [
    { "user_id": "uuid", "display_name": "玩家", "avatar_url": null, "seat_no": 1, "role": "host" }
  ],
  "my_membership": {
    "user_id": "uuid", "display_name": "玩家", "avatar_url": null, "seat_no": 1, "role": "host"
  }
}
```

未加入的玩家可讀取公開房資料；私人房只允許現有成員讀取。對不存在、已關閉及無權讀取的私人房統一回傳 `room_unavailable`，避免洩漏私人房是否存在。成員名單只包含公開個人資料、席位及房間角色，不包含登入憑證。

## 錯誤代碼

- `authentication_required`：未登入或 token 無效
- `room_unavailable`：房間不存在或已關閉
- `room_full`：房間已滿
- `invalid_room_password`：私人房密碼錯誤
- `private_room_password_required`：建立私人房未提供密碼
- `invalid_room_name`：房間名稱不合法
- `invalid_capacity`：人數超出允許範圍
- `forbidden`：沒有房間操作權限
- `rate_limited`：操作過於頻繁

## 安全與驗收

- 每個端點都要在伺服器端驗證玩家身分及房間權限。
- 建立、加入、離開須有速率限制及稽核紀錄。
- 房間人數及座位分配必須由資料庫交易保證，不可由客戶端自行決定。
- 不可將服務角色金鑰或資料庫管理金鑰放入 App。
- 測試至少涵蓋未登入、密碼錯誤、房間已滿、重複加入、非房主關房及併發加入。

## 即時語音的界線

以上 API 只負責房間狀態與成員管理，**不會傳輸語音**。即時語音還需要獨立的 WebRTC/SFU 媒體服務、短效房間憑證、麥克風權限、斷線重連及實機測試。不得把「加入房間成功」當成「語音已可通話」。

## 後端架構決策（整合基準）

目前專案同時存在 App 使用的 REST API 契約，以及依賴 Supabase Auth/RLS 的資料庫 migration。為避免兩套身分與資料來源分裂，建議採用以下單一架構作為實作基準：

- **Android App → 自建 REST API → Supabase Auth/Postgres**。App 只呼叫 REST API；Supabase Postgres 是房間與成員狀態的唯一資料來源。
- REST API 是薄型 BFF／適配層，負責驗證請求、轉換 API JSON、錯誤映射、速率限制與稽核，不另建一份房間資料庫。
- App 登入取得的 Supabase access token 必須由 REST API 驗證。呼叫 Supabase 資料庫時，應以該使用者的 JWT 身分執行需要 `auth.uid()` 的查詢／RPC，讓 RLS 與 RPC 的使用者身分一致。不可把 App 傳入的 user_id 當成身分，也不可用 service-role 權限繞過使用者授權來執行一般玩家操作。
- Supabase service-role key（若管理工作確實需要）只能留在伺服器端，絕不可放進 Flutter App；一般房間操作不應依賴 service-role 權限。
- WebRTC/SFU 媒體服務是獨立子系統；房間資料庫只管理房間、成員與權限，不承載音訊。

### REST 端點與現有 SQL 的對應

| REST API | Supabase 實作責任 |
|---|---|
| `GET /v1/party-rooms` | 以使用者 JWT 查詢符合 RLS 的公開開放房間；額外聚合成員數與房主公開顯示名稱 |
| `POST /v1/party-rooms` | 呼叫 `create_party_room(name, capacity, is_public, password)`；RPC 回傳 room UUID，REST 層再組成 `room`、`my_seat`、`my_role` |
| `POST /v1/party-rooms/{id}/join` | 呼叫 `join_party_room(room_id, password)`；RPC 回傳座位號，REST 層補上 room_id 與 member role |
| `POST /v1/party-rooms/{id}/leave` | 呼叫 `leave_party_room(room_id)`；成功後回傳 `{ "ok": true }` |
| `GET /v1/party-rooms/{id}` | 以使用者 JWT 查詢房間與受 RLS 保護的成員名單 |

REST 層應把 SQL/RPC 的已知錯誤轉成契約中的 HTTP 狀態碼與 `error.code`，不得把資料庫原始錯誤、密碼雜湊或內部憑證回傳給 App。

### 實作前必須補齊的資料契約缺口

1. **房主顯示名稱**：目前 migration 的房間資料只保存 `owner_id`，沒有定義玩家公開個人資料表或 `display_name` 來源。列表 API 的 `owner.display_name` 在確定資料來源前不可假造；應先決定採用既有 profiles 表或新增受 RLS 保護的公開資料表。
2. **成員人數**：migration 沒有 `member_count` 欄位；REST 層必須由成員資料安全聚合，不能相信客戶端回報。
3. **容量限制**：SQL 限制為 2–12 席。REST 層與 Flutter 驗證應一致採用 2–12，並由資料庫作最後防線。
4. **私人房讀取**：現有房間 SELECT policy 允許房主／成員讀取自己的房間，公開房只允許讀取 open 狀態；REST 層不得擴大可見範圍，也不可透過錯誤訊息洩漏私人房是否存在。
5. **交易與併發**：加入必須由既有 `join_party_room` RPC 的房間列鎖定與唯一座位約束保證；不要在 REST 層先查人數再自行分配座位。

### 目前狀態與部署界線

上述是供後端實作採用的整合決策與映射規格，**不是已部署的 REST server，也不是已連線的 Supabase 專案**。目前 repository 尚未提供可確認的 REST server 程式、Supabase 專案 URL／公開 anon 設定、已套用 migration 的部署紀錄或端到端測試。取得並安全設定這些環境後，才能實作與驗證真正的後端橋接。不得把任何 Supabase service-role secret 放進 repository 或聊天內容。



## 實作架構決策（2026-12-23）

檢查現有程式後確認：目前 `backend/src/server.ts` 的登入系統自行管理 `users`/`sessions` 並簽發 HS256 JWT；它不是 Supabase Auth token。因此原先 Supabase migration 中的 `auth.users`、`auth.uid()` 不會自動識別目前 REST API 的使用者。

現階段語音房的唯一實作資料來源定為 REST API 使用的 PostgreSQL：
- `backend/migrations/003_party_rooms.sql` 使用現有 `users` 外鍵建立房間、密碼雜湊與成員資料表。
- REST API 驗證自有 JWT/session 後，以 `claims.userId` 作為資料庫操作身分。
- 房間加入／離開的交易與容量檢查由 REST 後端執行；不能把客戶端提供的 user ID 當作權限依據。
- `supabase/migrations/20261217000100_party_rooms.sql` 因使用另一套 Supabase Auth 身分系統，暫不作為目前 REST API 的部署 migration；未完成身分遷移前不可混用。

此提交只補齊資料庫 schema 與 migration runner，尚未新增語音房 HTTP handlers，也未部署資料庫。後續應依此 schema 實作 REST 端點及交易測試。
