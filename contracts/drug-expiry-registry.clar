;; Medical Drug Expiry Registry Contract
;; Tracks pharmaceutical drug batches and prevents distribution of expired medications

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-expired (err u103))
(define-constant err-invalid-quantity (err u104))
(define-constant err-insufficient-stock (err u105))
(define-constant err-recalled (err u106))
(define-constant err-not-approved (err u107))
(define-constant err-invalid-date (err u108))
(define-constant err-already-disposed (err u109))
(define-constant err-not-manufacturer (err u110))
(define-constant err-not-authority (err u111))
(define-constant err-invalid-batch (err u112))

;; Warning period (blocks before expiry to trigger warnings)
(define-constant warning-period u1440) ;; ~10 days in blocks

;; Data Variables
(define-data-var batch-counter uint u0)
(define-data-var next-distribution-id uint u0)

;; Data Maps

;; Store drug batch information
(define-map drug-batches
  { batch-id: uint }
  {
    product-name: (string-ascii 100),
    manufacturer: principal,
    manufacture-date: uint,
    expiry-date: uint,
    initial-quantity: uint,
    current-quantity: uint,
    regulatory-approval: bool,
    is-recalled: bool,
    is-disposed: bool,
    created-at-block: uint
  }
)

;; Track distribution history
(define-map distribution-records
  { distribution-id: uint }
  {
    batch-id: uint,
    from: principal,
    to: principal,
    quantity: uint,
    distribution-date: uint,
    verified: bool
  }
)

;; Track regulatory authorities
(define-map regulatory-authorities
  { authority: principal }
  { authorized: bool, added-at: uint }
)

;; Track authorized manufacturers
(define-map authorized-manufacturers
  { manufacturer: principal }
  { authorized: bool, added-at: uint }
)

;; Track distributor inventory
(define-map distributor-inventory
  { distributor: principal, batch-id: uint }
  { quantity: uint, received-at: uint }
)

;; Track disposal records
(define-map disposal-records
  { batch-id: uint }
  {
    disposed-by: principal,
    disposal-date: uint,
    disposal-method: (string-ascii 50),
    quantity-disposed: uint
  }
)

;; Track batch distribution count
(define-map batch-distribution-count
  { batch-id: uint }
  { count: uint }
)

;; Initialize contract owner as authority and manufacturer
(map-set regulatory-authorities 
  { authority: contract-owner }
  { authorized: true, added-at: u0 }
)

(map-set authorized-manufacturers
  { manufacturer: contract-owner }
  { authorized: true, added-at: u0 }
)

;; Read-only functions

(define-read-only (get-batch-info (batch-id uint))
  (map-get? drug-batches { batch-id: batch-id })
)

(define-read-only (get-distribution-record (distribution-id uint))
  (map-get? distribution-records { distribution-id: distribution-id })
)

(define-read-only (is-batch-expired (batch-id uint))
  (match (map-get? drug-batches { batch-id: batch-id })
    batch-data (ok (>= stacks-block-height (get expiry-date batch-data)))
    err-not-found
  )
)

(define-read-only (is-batch-expiring-soon (batch-id uint))
  (match (map-get? drug-batches { batch-id: batch-id })
    batch-data 
      (let ((time-to-expiry (- (get expiry-date batch-data) stacks-block-height)))
        (ok (and (< stacks-block-height (get expiry-date batch-data))
                 (<= time-to-expiry warning-period)))
      )
    err-not-found
  )
)

(define-read-only (get-distributor-inventory (distributor principal) (batch-id uint))
  (map-get? distributor-inventory { distributor: distributor, batch-id: batch-id })
)

(define-read-only (is-regulatory-authority (authority principal))
  (default-to false
    (get authorized (map-get? regulatory-authorities { authority: authority }))
  )
)

(define-read-only (is-authorized-manufacturer (manufacturer principal))
  (default-to false
    (get authorized (map-get? authorized-manufacturers { manufacturer: manufacturer }))
  )
)

(define-read-only (get-disposal-record (batch-id uint))
  (map-get? disposal-records { batch-id: batch-id })
)

(define-read-only (get-batch-counter)
  (ok (var-get batch-counter))
)

(define-read-only (can-distribute-batch (batch-id uint))
  (match (map-get? drug-batches { batch-id: batch-id })
    batch-data
      (ok (and 
        (< stacks-block-height (get expiry-date batch-data))
        (not (get is-recalled batch-data))
        (not (get is-disposed batch-data))
        (get regulatory-approval batch-data)
        (> (get current-quantity batch-data) u0)
      ))
    err-not-found
  )
)

;; Private functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Public functions

;; Add regulatory authority
(define-public (add-regulatory-authority (authority principal))
  (begin
    (asserts! (is-contract-owner) err-unauthorized)
    (ok (map-set regulatory-authorities
      { authority: authority }
      { authorized: true, added-at: stacks-block-height }
    ))
  )
)

;; Remove regulatory authority
(define-public (remove-regulatory-authority (authority principal))
  (begin
    (asserts! (is-contract-owner) err-unauthorized)
    (ok (map-set regulatory-authorities
      { authority: authority }
      { authorized: false, added-at: stacks-block-height }
    ))
  )
)

;; Add authorized manufacturer
(define-public (add-authorized-manufacturer (manufacturer principal))
  (begin
    (asserts! (or (is-contract-owner) (is-regulatory-authority tx-sender)) err-unauthorized)
    (ok (map-set authorized-manufacturers
      { manufacturer: manufacturer }
      { authorized: true, added-at: stacks-block-height }
    ))
  )
)

;; Remove authorized manufacturer
(define-public (remove-authorized-manufacturer (manufacturer principal))
  (begin
    (asserts! (or (is-contract-owner) (is-regulatory-authority tx-sender)) err-unauthorized)
    (ok (map-set authorized-manufacturers
      { manufacturer: manufacturer }
      { authorized: false, added-at: stacks-block-height }
    ))
  )
)

;; Register new drug batch
(define-public (register-drug-batch
  (product-name (string-ascii 100))
  (manufacture-date uint)
  (expiry-date uint)
  (initial-quantity uint)
  (regulatory-approval bool)
)
  (let
    (
      (new-batch-id (+ (var-get batch-counter) u1))
    )
    (asserts! (is-authorized-manufacturer tx-sender) err-not-manufacturer)
    (asserts! (> initial-quantity u0) err-invalid-quantity)
    (asserts! (> expiry-date manufacture-date) err-invalid-date)
    (asserts! (> expiry-date stacks-block-height) err-invalid-date)
    
    (map-set drug-batches
      { batch-id: new-batch-id }
      {
        product-name: product-name,
        manufacturer: tx-sender,
        manufacture-date: manufacture-date,
        expiry-date: expiry-date,
        initial-quantity: initial-quantity,
        current-quantity: initial-quantity,
        regulatory-approval: regulatory-approval,
        is-recalled: false,
        is-disposed: false,
        created-at-block: stacks-block-height
      }
    )
    
    (map-set batch-distribution-count
      { batch-id: new-batch-id }
      { count: u0 }
    )
    
    (var-set batch-counter new-batch-id)
    (ok new-batch-id)
  )
)

;; Update regulatory approval
(define-public (update-regulatory-approval (batch-id uint) (approved bool))
  (let
    (
      (batch-data (unwrap! (map-get? drug-batches { batch-id: batch-id }) err-not-found))
    )
    (asserts! (is-regulatory-authority tx-sender) err-not-authority)
    
    (ok (map-set drug-batches
      { batch-id: batch-id }
      (merge batch-data { regulatory-approval: approved })
    ))
  )
)

;; Recall batch
(define-public (recall-batch (batch-id uint))
  (let
    (
      (batch-data (unwrap! (map-get? drug-batches { batch-id: batch-id }) err-not-found))
    )
    (asserts! (or (is-regulatory-authority tx-sender)
                  (is-eq tx-sender (get manufacturer batch-data))) err-unauthorized)
    
    (ok (map-set drug-batches
      { batch-id: batch-id }
      (merge batch-data { is-recalled: true })
    ))
  )
)

;; Distribute batch
(define-public (distribute-batch (batch-id uint) (recipient principal) (quantity uint))
  (let
    (
      (batch-data (unwrap! (map-get? drug-batches { batch-id: batch-id }) err-not-found))
      (new-distribution-id (+ (var-get next-distribution-id) u1))
      (current-stock (get current-quantity batch-data))
      (recipient-inventory (default-to 
        { quantity: u0, received-at: u0 }
        (map-get? distributor-inventory { distributor: recipient, batch-id: batch-id })
      ))
      (dist-count (default-to { count: u0 } (map-get? batch-distribution-count { batch-id: batch-id })))
    )
    ;; Validation checks
    (asserts! (> quantity u0) err-invalid-quantity)
    (asserts! (>= current-stock quantity) err-insufficient-stock)
    (asserts! (< stacks-block-height (get expiry-date batch-data)) err-expired)
    (asserts! (not (get is-recalled batch-data)) err-recalled)
    (asserts! (not (get is-disposed batch-data)) err-already-disposed)
    (asserts! (get regulatory-approval batch-data) err-not-approved)
    (asserts! (or (is-eq tx-sender (get manufacturer batch-data))
                  (is-some (map-get? distributor-inventory { distributor: tx-sender, batch-id: batch-id })))
              err-unauthorized)
    
    ;; Update batch quantity
    (map-set drug-batches
      { batch-id: batch-id }
      (merge batch-data { current-quantity: (- current-stock quantity) })
    )
    
    ;; Record distribution
    (map-set distribution-records
      { distribution-id: new-distribution-id }
      {
        batch-id: batch-id,
        from: tx-sender,
        to: recipient,
        quantity: quantity,
        distribution-date: stacks-block-height,
        verified: true
      }
    )
    
    ;; Update recipient inventory
    (map-set distributor-inventory
      { distributor: recipient, batch-id: batch-id }
      {
        quantity: (+ (get quantity recipient-inventory) quantity),
        received-at: stacks-block-height
      }
    )
    
    ;; Update distribution count
    (map-set batch-distribution-count
      { batch-id: batch-id }
      { count: (+ (get count dist-count) u1) }
    )
    
    ;; Decrease sender inventory if not manufacturer
    (if (not (is-eq tx-sender (get manufacturer batch-data)))
      (match (map-get? distributor-inventory { distributor: tx-sender, batch-id: batch-id })
        sender-inventory
          (map-set distributor-inventory
            { distributor: tx-sender, batch-id: batch-id }
            (merge sender-inventory { quantity: (- (get quantity sender-inventory) quantity) })
          )
        false
      )
      true
    )
    
    (var-set next-distribution-id new-distribution-id)
    (ok new-distribution-id)
  )
)

;; Dispose expired batch
(define-public (dispose-batch (batch-id uint) (disposal-method (string-ascii 50)))
  (let
    (
      (batch-data (unwrap! (map-get? drug-batches { batch-id: batch-id }) err-not-found))
      (inventory (map-get? distributor-inventory { distributor: tx-sender, batch-id: batch-id }))
      (disposal-quantity (if (is-eq tx-sender (get manufacturer batch-data))
        (get current-quantity batch-data)
        (default-to u0 (get quantity inventory))
      ))
    )
    (asserts! (>= stacks-block-height (get expiry-date batch-data)) err-not-found)
    (asserts! (not (get is-disposed batch-data)) err-already-disposed)
    (asserts! (> disposal-quantity u0) err-invalid-quantity)
    
    ;; Record disposal
    (map-set disposal-records
      { batch-id: batch-id }
      {
        disposed-by: tx-sender,
        disposal-date: stacks-block-height,
        disposal-method: disposal-method,
        quantity-disposed: disposal-quantity
      }
    )
    
    ;; Mark batch as disposed if manufacturer is disposing
    (if (is-eq tx-sender (get manufacturer batch-data))
      (map-set drug-batches
        { batch-id: batch-id }
        (merge batch-data { is-disposed: true, current-quantity: u0 })
      )
      ;; Clear distributor inventory
      (map-delete distributor-inventory { distributor: tx-sender, batch-id: batch-id })
    )
    
    (ok true)
  )
)

;; Verify batch authenticity
(define-public (verify-batch (batch-id uint))
  (let
    (
      (batch-data (unwrap! (map-get? drug-batches { batch-id: batch-id }) err-not-found))
    )
    (ok {
      product-name: (get product-name batch-data),
      manufacturer: (get manufacturer batch-data),
      is-expired: (>= stacks-block-height (get expiry-date batch-data)),
      is-recalled: (get is-recalled batch-data),
      regulatory-approval: (get regulatory-approval batch-data),
      can-distribute: (and 
        (< stacks-block-height (get expiry-date batch-data))
        (not (get is-recalled batch-data))
        (not (get is-disposed batch-data))
        (get regulatory-approval batch-data)
      )
    })
  )
)

;; Get batch expiry status
(define-public (check-expiry-status (batch-id uint))
  (let
    (
      (batch-data (unwrap! (map-get? drug-batches { batch-id: batch-id }) err-not-found))
      (expiry-date (get expiry-date batch-data))
      (time-remaining (if (> expiry-date stacks-block-height) (- expiry-date stacks-block-height) u0))
    )
    (ok {
      batch-id: batch-id,
      expiry-date: expiry-date,
      current-block: stacks-block-height,
      is-expired: (>= stacks-block-height expiry-date),
      blocks-to-expiry: time-remaining,
      is-expiring-soon: (and (< stacks-block-height expiry-date) (<= time-remaining warning-period))
    })
  )
)

