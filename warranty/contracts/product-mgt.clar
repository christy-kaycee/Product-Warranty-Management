;; Product Warranty Management Smart Contract
;; Manages product warranties, claims, and manufacturer verification

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_EXPIRED (err u103))
(define-constant ERR_INVALID_DURATION (err u104))
(define-constant ERR_CLAIM_EXISTS (err u105))
(define-constant ERR_INVALID_STATUS (err u106))
(define-constant ERR_NOT_ACTIVE (err u107))

;; Data Variables
(define-data-var warranty-nonce uint u0)
(define-data-var claim-nonce uint u0)

;; Data Maps
(define-map manufacturers principal bool)

(define-map products
  uint
  {
    manufacturer: principal,
    product-name: (string-ascii 50),
    model: (string-ascii 30),
    warranty-duration: uint,
    created-at: uint,
    active: bool
  }
)

(define-map warranties
  uint
  {
    product-id: uint,
    owner: principal,
    purchase-date: uint,
    expiry-date: uint,
    serial-number: (string-ascii 50),
    active: bool
  }
)

(define-map claims
  uint
  {
    warranty-id: uint,
    claimant: principal,
    issue-description: (string-ascii 200),
    claim-date: uint,
    status: (string-ascii 20),
    resolution: (optional (string-ascii 200))
  }
)

(define-map warranty-by-serial (string-ascii 50) uint)
(define-map user-warranties principal (list 100 uint))
(define-map product-warranties uint (list 1000 uint))

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (is-manufacturer (account principal))
  (default-to false (map-get? manufacturers account))
)

;; Manufacturer Management
(define-public (add-manufacturer (manufacturer principal))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (ok (map-set manufacturers manufacturer true))
  )
)

(define-public (remove-manufacturer (manufacturer principal))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (ok (map-delete manufacturers manufacturer))
  )
)

;; Product Management
(define-public (register-product 
  (product-name (string-ascii 50))
  (model (string-ascii 30))
  (warranty-duration uint))
  (let ((product-id (+ (var-get warranty-nonce) u1)))
    (asserts! (is-manufacturer tx-sender) ERR_UNAUTHORIZED)
    (asserts! (> warranty-duration u0) ERR_INVALID_DURATION)
    (map-set products product-id {
      manufacturer: tx-sender,
      product-name: product-name,
      model: model,
      warranty-duration: warranty-duration,
      created-at: block-height,
      active: true
    })
    (var-set warranty-nonce product-id)
    (ok product-id)
  )
)

(define-public (deactivate-product (product-id uint))
  (let ((product (unwrap! (map-get? products product-id) ERR_NOT_FOUND)))
    (asserts! (is-eq (get manufacturer product) tx-sender) ERR_UNAUTHORIZED)
    (ok (map-set products product-id (merge product {active: false})))
  )
)

;; Warranty Registration
(define-public (register-warranty
  (product-id uint)
  (serial-number (string-ascii 50))
  (purchase-date uint))
  (let (
    (product (unwrap! (map-get? products product-id) ERR_NOT_FOUND))
    (warranty-id (+ (var-get claim-nonce) u1))
    (expiry-date (+ purchase-date (get warranty-duration product)))
    (existing-warranties (default-to (list) (map-get? user-warranties tx-sender)))
  )
    (asserts! (get active product) ERR_NOT_ACTIVE)
    (asserts! (is-none (map-get? warranty-by-serial serial-number)) ERR_ALREADY_EXISTS)
    (asserts! (<= purchase-date block-height) ERR_INVALID_DURATION)
    
    (map-set warranties warranty-id {
      product-id: product-id,
      owner: tx-sender,
      purchase-date: purchase-date,
      expiry-date: expiry-date,
      serial-number: serial-number,
      active: true
    })
    
    (map-set warranty-by-serial serial-number warranty-id)
    (map-set user-warranties tx-sender (unwrap-panic (as-max-len? (append existing-warranties warranty-id) u100)))
    (var-set claim-nonce warranty-id)
    (ok warranty-id)
  )
)

;; Warranty Transfer
(define-public (transfer-warranty (warranty-id uint) (new-owner principal))
  (let ((warranty (unwrap! (map-get? warranties warranty-id) ERR_NOT_FOUND)))
    (asserts! (is-eq (get owner warranty) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get active warranty) ERR_NOT_ACTIVE)
    (asserts! (< block-height (get expiry-date warranty)) ERR_EXPIRED)
    
    (ok (map-set warranties warranty-id (merge warranty {owner: new-owner})))
  )
)

;; Claim Management
(define-public (file-claim
  (warranty-id uint)
  (issue-description (string-ascii 200)))
  (let (
    (warranty (unwrap! (map-get? warranties warranty-id) ERR_NOT_FOUND))
    (claim-id (+ (var-get claim-nonce) u1))
  )
    (asserts! (is-eq (get owner warranty) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get active warranty) ERR_NOT_ACTIVE)
    (asserts! (< block-height (get expiry-date warranty)) ERR_EXPIRED)
    
    (map-set claims claim-id {
      warranty-id: warranty-id,
      claimant: tx-sender,
      issue-description: issue-description,
      claim-date: block-height,
      status: "pending",
      resolution: none
    })
    
    (var-set claim-nonce claim-id)
    (ok claim-id)
  )
)

(define-public (update-claim-status
  (claim-id uint)
  (new-status (string-ascii 20))
  (resolution (optional (string-ascii 200))))
  (let (
    (claim (unwrap! (map-get? claims claim-id) ERR_NOT_FOUND))
    (warranty (unwrap! (map-get? warranties (get warranty-id claim)) ERR_NOT_FOUND))
    (product (unwrap! (map-get? products (get product-id warranty)) ERR_NOT_FOUND))
  )
    (asserts! (is-eq (get manufacturer product) tx-sender) ERR_UNAUTHORIZED)
    
    (ok (map-set claims claim-id (merge claim {
      status: new-status,
      resolution: resolution
    })))
  )
)

;; Read-only Functions
(define-read-only (get-product (product-id uint))
  (ok (unwrap! (map-get? products product-id) ERR_NOT_FOUND))
)

(define-read-only (get-warranty (warranty-id uint))
  (ok (unwrap! (map-get? warranties warranty-id) ERR_NOT_FOUND))
)

(define-read-only (get-warranty-by-serial (serial-number (string-ascii 50)))
  (let ((warranty-id (unwrap! (map-get? warranty-by-serial serial-number) ERR_NOT_FOUND)))
    (ok (unwrap! (map-get? warranties warranty-id) ERR_NOT_FOUND))
  )
)

(define-read-only (get-claim (claim-id uint))
  (ok (unwrap! (map-get? claims claim-id) ERR_NOT_FOUND))
)

(define-read-only (check-warranty-validity (warranty-id uint))
  (let ((warranty (unwrap! (map-get? warranties warranty-id) ERR_NOT_FOUND)))
    (ok {
      valid: (and (get active warranty) (< block-height (get expiry-date warranty))),
      expiry-date: (get expiry-date warranty),
      active: (get active warranty)
    })
  )
)

(define-read-only (get-user-warranties (user principal))
  (ok (default-to (list) (map-get? user-warranties user)))
)

(define-read-only (is-manufacturer-registered (account principal))
  (ok (is-manufacturer account))
)

;; Initialize contract owner as manufacturer
(map-set manufacturers CONTRACT_OWNER true)