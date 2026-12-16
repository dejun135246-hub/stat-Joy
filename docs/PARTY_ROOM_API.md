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
