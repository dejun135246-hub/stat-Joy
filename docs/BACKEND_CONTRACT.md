# StarJoy 後端服務契約（第一版）

## 核心原則
- Android 客戶端不直接連接資料庫，也不自行決定金幣餘額、禮物扣款、房間權限或管理資格。
- 所有 API 使用 HTTPS；登入後使用短效存取憑證與可撤銷的更新憑證。
- 密碼只在 TLS 保護下傳送，伺服器端使用成熟密碼雜湊演算法保存，禁止明文保存或記錄。
- 每個需要登入的請求都在伺服器端驗證身分、角色與資源存取權。
- 金流與虛擬幣交易使用冪等鍵、不可變交易流水及伺服器端餘額計算。

## 建議 API 邊界
### 身分與玩家
- POST /v1/auth/register
- POST /v1/auth/login
- POST /v1/auth/refresh
- POST /v1/auth/logout
- GET /v1/me
- PATCH /v1/me/profile

### 好友與訊息
- GET /v1/friends
- POST /v1/friend-requests
- GET /v1/conversations
- GET /v1/conversations/{id}/messages
- POST /v1/conversations/{id}/messages

### 語音房
- GET /v1/rooms
- POST /v1/rooms
- POST /v1/rooms/{id}/join
- POST /v1/rooms/{id}/leave
- POST /v1/rooms/{id}/seats/{seatId}/request

### 錢包與送禮
- GET /v1/wallet
- GET /v1/wallet/transactions
- POST /v1/gifts/send

送禮請求必須包含唯一 idempotency_key。伺服器須在同一筆資料庫交易中驗證送禮者餘額、收禮者、禮物價格、扣款、入帳與交易流水；重送同一冪等鍵不得重複扣款。

## 第一階段資料模型
- users：登入識別、密碼雜湊、帳號狀態、建立時間。
- player_profiles：暱稱、頭像、簡介、等級及公開資料。
- sessions：憑證雜湊、到期時間、撤銷時間與裝置資訊。
- audit_events：操作者、動作、目標、時間及必要的風險資訊。

## 安全與隱私
- 不回傳其他玩家的私人登入資料。
- 封鎖、檢舉、申訴與未成年人保護需在上線前納入權限及營運流程。
- 管理操作必須有角色權限、理由與稽核紀錄。
- 不在程式碼庫提交 API 金鑰、簽章金鑰、服務帳號憑證或正式環境密碼。

## 尚待決定的部署依賴
正式登入、即時語音、推播及資料持久化需要部署後端與安全設定。此契約是客戶端／後端整合邊界，不代表伺服器已經部署。
