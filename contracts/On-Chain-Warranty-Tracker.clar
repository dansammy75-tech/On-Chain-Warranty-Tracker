(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-WARRANTY-NOT-FOUND (err u101))
(define-constant ERR-WARRANTY-EXPIRED (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-PERIOD (err u104))
(define-constant ERR-INVALID-OWNER (err u105))

(define-constant ERR-RATING-EXISTS (err u106))
(define-constant ERR-INVALID-RATING (err u107))
(define-constant ERR-NO-CLAIM-MADE (err u108))

(define-constant ERR-EXTENSION-NOT-FOUND (err u109))
(define-constant ERR-EXTENSION-EXISTS (err u110))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u111))
(define-constant ERR-EXTENSION-UNAVAILABLE (err u112))

(define-constant ERR-TRANSFER-LIMIT-REACHED (err u113))
(define-constant ERR-NO-HISTORY (err u114))

(define-data-var warranty-counter uint u0)

(define-map warranties
  { warranty-id: uint }
  {
    product-name: (string-ascii 100),
    brand: (string-ascii 50),
    model: (string-ascii 50),
    serial-number: (string-ascii 100),
    owner: principal,
    manufacturer: principal,
    purchase-date: uint,
    warranty-period-blocks: uint,
    warranty-end-block: uint,
    purchase-price: uint,
    retailer: (string-ascii 100),
    is-active: bool,
    transfer-count: uint
  }
)

(define-map warranty-by-serial
  { serial-number: (string-ascii 100) }
  { warranty-id: uint }
)

(define-map user-warranties
  { owner: principal, warranty-id: uint }
  { exists: bool }
)

(define-public (register-warranty 
  (product-name (string-ascii 100))
  (brand (string-ascii 50))
  (model (string-ascii 50))
  (serial-number (string-ascii 100))
  (owner principal)
  (warranty-period-blocks uint)
  (purchase-price uint)
  (retailer (string-ascii 100)))
  (let 
    (
      (warranty-id (+ (var-get warranty-counter) u1))
      (current-block stacks-block-height)
      (warranty-end (+ current-block warranty-period-blocks))
    )
    (asserts! (> warranty-period-blocks u0) ERR-INVALID-PERIOD)
    (asserts! (is-none (map-get? warranty-by-serial { serial-number: serial-number })) ERR-ALREADY-EXISTS)
    
    (map-set warranties
      { warranty-id: warranty-id }
      {
        product-name: product-name,
        brand: brand,
        model: model,
        serial-number: serial-number,
        owner: owner,
        manufacturer: tx-sender,
        purchase-date: current-block,
        warranty-period-blocks: warranty-period-blocks,
        warranty-end-block: warranty-end,
        purchase-price: purchase-price,
        retailer: retailer,
        is-active: true,
        transfer-count: u0
      }
    )
    
    (map-set warranty-by-serial
      { serial-number: serial-number }
      { warranty-id: warranty-id }
    )
    
    (map-set user-warranties
      { owner: owner, warranty-id: warranty-id }
      { exists: true }
    )
    
    (var-set warranty-counter warranty-id)
    (ok warranty-id)
  )
)

(define-public (transfer-warranty (warranty-id uint) (new-owner principal))
  (let 
    (
      (warranty-data (unwrap! (map-get? warranties { warranty-id: warranty-id }) ERR-WARRANTY-NOT-FOUND))
      (current-owner (get owner warranty-data))
    )
    (asserts! (or (is-eq tx-sender current-owner) (is-eq tx-sender (get manufacturer warranty-data))) ERR-UNAUTHORIZED)
    (asserts! (get is-active warranty-data) ERR-WARRANTY-EXPIRED)
    (asserts! (<= stacks-block-height (get warranty-end-block warranty-data)) ERR-WARRANTY-EXPIRED)
    
    (map-delete user-warranties { owner: current-owner, warranty-id: warranty-id })
    
    (map-set warranties
      { warranty-id: warranty-id }
      (merge warranty-data { 
        owner: new-owner,
        transfer-count: (+ (get transfer-count warranty-data) u1)
      })
    )
    
    (map-set user-warranties
      { owner: new-owner, warranty-id: warranty-id }
      { exists: true }
    )
    
    (ok true)
  )
)

(define-public (claim-warranty (warranty-id uint) (claim-description (string-ascii 500)))
  (let 
    (
      (warranty-data (unwrap! (map-get? warranties { warranty-id: warranty-id }) ERR-WARRANTY-NOT-FOUND))
      (owner (get owner warranty-data))
    )
    (asserts! (is-eq tx-sender owner) ERR-UNAUTHORIZED)
    (asserts! (get is-active warranty-data) ERR-WARRANTY-EXPIRED)
    (asserts! (<= stacks-block-height (get warranty-end-block warranty-data)) ERR-WARRANTY-EXPIRED)
    
    (print {
      event: "warranty-claimed",
      warranty-id: warranty-id,
      claimant: tx-sender,
      claim-description: claim-description,
      claim-block: stacks-block-height
    })
    
    (ok true)
  )
)

(define-public (void-warranty (warranty-id uint))
  (let 
    (
      (warranty-data (unwrap! (map-get? warranties { warranty-id: warranty-id }) ERR-WARRANTY-NOT-FOUND))
      (manufacturer (get manufacturer warranty-data))
    )
    (asserts! (is-eq tx-sender manufacturer) ERR-UNAUTHORIZED)
    
    (map-set warranties
      { warranty-id: warranty-id }
      (merge warranty-data { is-active: false })
    )
    
    (ok true)
  )
)

(define-read-only (get-warranty (warranty-id uint))
  (map-get? warranties { warranty-id: warranty-id })
)

(define-read-only (get-warranty-by-serial (serial-number (string-ascii 100)))
  (match (map-get? warranty-by-serial { serial-number: serial-number })
    warranty-ref (map-get? warranties { warranty-id: (get warranty-id warranty-ref) })
    none
  )
)

(define-read-only (check-warranty-status (warranty-id uint))
  (match (map-get? warranties { warranty-id: warranty-id })
    warranty-data 
      (let 
        (
          (is-expired (> stacks-block-height (get warranty-end-block warranty-data)))
          (blocks-remaining 
            (if (> (get warranty-end-block warranty-data) stacks-block-height)
              (- (get warranty-end-block warranty-data) stacks-block-height)
              u0
            )
          )
        )
        (some {
          warranty-id: warranty-id,
          is-active: (get is-active warranty-data),
          is-expired: is-expired,
          is-valid: (and (get is-active warranty-data) (not is-expired)),
          blocks-remaining: blocks-remaining,
          owner: (get owner warranty-data),
          transfer-count: (get transfer-count warranty-data)
        })
      )
    none
  )
)

(define-read-only (is-warranty-owner (warranty-id uint) (user principal))
  (match (map-get? warranties { warranty-id: warranty-id })
    warranty-data (is-eq user (get owner warranty-data))
    false
  )
)

(define-read-only (get-warranty-count)
  (var-get warranty-counter)
)

(define-read-only (has-user-warranty (owner principal) (warranty-id uint))
  (is-some (map-get? user-warranties { owner: owner, warranty-id: warranty-id }))
)



(define-map warranty-ratings
  { warranty-id: uint, reviewer: principal }
  {
    rating: uint,
    review: (string-ascii 300),
    submitted-at: uint
  }
)

(define-map product-ratings
  { brand: (string-ascii 50), model: (string-ascii 50) }
  {
    total-rating: uint,
    review-count: uint,
    average-rating: uint
  }
)

(define-map warranty-claims
  { warranty-id: uint, claimant: principal }
  { claim-made: bool }
)

(define-public (submit-rating (warranty-id uint) (rating uint) (review (string-ascii 300)))
  (let 
    (
      (warranty-data (unwrap! (map-get? warranties { warranty-id: warranty-id }) ERR-WARRANTY-NOT-FOUND))
      (owner (get owner warranty-data))
      (brand (get brand warranty-data))
      (model (get model warranty-data))
      (rating-key { warranty-id: warranty-id, reviewer: tx-sender })
      (product-key { brand: brand, model: model })
      (current-product-rating (default-to { total-rating: u0, review-count: u0, average-rating: u0 } 
                                (map-get? product-ratings product-key)))
    )
    (asserts! (is-eq tx-sender owner) ERR-UNAUTHORIZED)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-RATING)
    (asserts! (is-none (map-get? warranty-ratings rating-key)) ERR-RATING-EXISTS)
    (asserts! (is-some (map-get? warranty-claims { warranty-id: warranty-id, claimant: tx-sender })) ERR-NO-CLAIM-MADE)
    
    (map-set warranty-ratings rating-key
      {
        rating: rating,
        review: review,
        submitted-at: stacks-block-height
      }
    )
    
    (let 
      (
        (new-total (+ (get total-rating current-product-rating) rating))
        (new-count (+ (get review-count current-product-rating) u1))
        (new-average (/ new-total new-count))
      )
      (map-set product-ratings product-key
        {
          total-rating: new-total,
          review-count: new-count,
          average-rating: new-average
        }
      )
    )
    
    (print {
      event: "rating-submitted",
      warranty-id: warranty-id,
      reviewer: tx-sender,
      rating: rating,
      brand: brand,
      model: model
    })
    
    (ok true)
  )
)

(define-read-only (get-warranty-rating (warranty-id uint) (reviewer principal))
  (map-get? warranty-ratings { warranty-id: warranty-id, reviewer: reviewer })
)

(define-read-only (get-product-rating (brand (string-ascii 50)) (model (string-ascii 50)))
  (map-get? product-ratings { brand: brand, model: model })
)

(define-map extension-packages
  { manufacturer: principal, package-id: uint }
  {
    brand: (string-ascii 50),
    model: (string-ascii 50),
    extension-blocks: uint,
    price-ustx: uint,
    is-available: bool
  }
)

(define-map manufacturer-package-counter
  { manufacturer: principal }
  { count: uint }
)

(define-map active-extensions
  { warranty-id: uint }
  {
    extensions-purchased: uint,
    total-blocks-extended: uint
  }
)

(define-public (create-extension-package
  (brand (string-ascii 50))
  (model (string-ascii 50))
  (extension-blocks uint)
  (price-ustx uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? manufacturer-package-counter { manufacturer: tx-sender }))))
      (package-id (+ current-count u1))
    )
    (asserts! (> extension-blocks u0) ERR-INVALID-PERIOD)
    (asserts! (> price-ustx u0) ERR-INSUFFICIENT-PAYMENT)
    
    (map-set extension-packages
      { manufacturer: tx-sender, package-id: package-id }
      {
        brand: brand,
        model: model,
        extension-blocks: extension-blocks,
        price-ustx: price-ustx,
        is-available: true
      }
    )
    
    (map-set manufacturer-package-counter
      { manufacturer: tx-sender }
      { count: package-id }
    )
    
    (ok package-id)
  )
)

(define-public (purchase-extension (warranty-id uint) (manufacturer principal) (package-id uint))
  (let
    (
      (warranty-data (unwrap! (map-get? warranties { warranty-id: warranty-id }) ERR-WARRANTY-NOT-FOUND))
      (extension-pkg (unwrap! (map-get? extension-packages { manufacturer: manufacturer, package-id: package-id }) ERR-EXTENSION-NOT-FOUND))
      (current-extensions (default-to { extensions-purchased: u0, total-blocks-extended: u0 } 
                            (map-get? active-extensions { warranty-id: warranty-id })))
    )
    (asserts! (is-eq tx-sender (get owner warranty-data)) ERR-UNAUTHORIZED)
    (asserts! (get is-available extension-pkg) ERR-EXTENSION-UNAVAILABLE)
    (asserts! (and (is-eq (get brand warranty-data) (get brand extension-pkg))
                   (is-eq (get model warranty-data) (get model extension-pkg))) ERR-INVALID-OWNER)
    
    (try! (stx-transfer? (get price-ustx extension-pkg) tx-sender manufacturer))
    
    (map-set warranties
      { warranty-id: warranty-id }
      (merge warranty-data {
        warranty-end-block: (+ (get warranty-end-block warranty-data) (get extension-blocks extension-pkg)),
        warranty-period-blocks: (+ (get warranty-period-blocks warranty-data) (get extension-blocks extension-pkg))
      })
    )
    
    (map-set active-extensions
      { warranty-id: warranty-id }
      {
        extensions-purchased: (+ (get extensions-purchased current-extensions) u1),
        total-blocks-extended: (+ (get total-blocks-extended current-extensions) (get extension-blocks extension-pkg))
      }
    )
    
    (print {
      event: "extension-purchased",
      warranty-id: warranty-id,
      buyer: tx-sender,
      manufacturer: manufacturer,
      package-id: package-id,
      blocks-extended: (get extension-blocks extension-pkg),
      price-paid: (get price-ustx extension-pkg)
    })
    
    (ok true)
  )
)

(define-read-only (get-extension-package (manufacturer principal) (package-id uint))
  (map-get? extension-packages { manufacturer: manufacturer, package-id: package-id })
)

(define-read-only (get-warranty-extensions (warranty-id uint))
  (map-get? active-extensions { warranty-id: warranty-id })
)

(define-map warranty-transfer-history
  { warranty-id: uint, transfer-index: uint }
  {
    from-owner: principal,
    to-owner: principal,
    transfer-block: uint,
    transfer-reason: (optional (string-ascii 200)),
    initiated-by: principal
  }
)

(define-map warranty-history-counter
  { warranty-id: uint }
  { count: uint }
)

(define-private (record-transfer-history
  (warranty-id uint)
  (from-owner principal)
  (to-owner principal)
  (reason (optional (string-ascii 200))))
  (let
    (
      (current-count (default-to u0 (get count (map-get? warranty-history-counter { warranty-id: warranty-id }))))
      (new-index (+ current-count u1))
    )
    (map-set warranty-transfer-history
      { warranty-id: warranty-id, transfer-index: new-index }
      {
        from-owner: from-owner,
        to-owner: to-owner,
        transfer-block: stacks-block-height,
        transfer-reason: reason,
        initiated-by: tx-sender
      }
    )
    (map-set warranty-history-counter
      { warranty-id: warranty-id }
      { count: new-index }
    )
    (ok new-index)
  )
)

(define-read-only (get-transfer-history (warranty-id uint) (transfer-index uint))
  (map-get? warranty-transfer-history { warranty-id: warranty-id, transfer-index: transfer-index })
)

(define-read-only (get-transfer-count (warranty-id uint))
  (default-to u0 (get count (map-get? warranty-history-counter { warranty-id: warranty-id })))
)

(define-read-only (get-full-provenance (warranty-id uint))
  (let
    (
      (total-transfers (get-transfer-count warranty-id))
    )
    (ok {
      warranty-id: warranty-id,
      total-transfers: total-transfers,
      first-transfer: (map-get? warranty-transfer-history { warranty-id: warranty-id, transfer-index: u1 }),
      latest-transfer: (map-get? warranty-transfer-history { warranty-id: warranty-id, transfer-index: total-transfers })
    })
  )
)