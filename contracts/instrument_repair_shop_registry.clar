;; title: instrument_repair_shop_registry
;; version: 1.0.0
;; summary: Smart contract for Instrument Repair Shop Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var total-shops uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map shops
  { shop-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    specialties: (string-ascii 200),
    phone: (string-ascii 20),
    address: (string-ascii 150),
    rating: uint,
    review-count: uint,
    created-at: uint,
    active: bool
  }
)

(define-map shop-owners
  { owner: principal }
  { shop-id: uint }
)

(define-map repairs
  { repair-id: uint }
  {
    shop-id: uint,
    instrument-type: (string-ascii 50),
    status: (string-ascii 20),
    cost: uint,
    created-at: uint
  }
)

(define-data-var total-repairs uint u0)

(define-public (register-shop (name (string-ascii 100)) (specialties (string-ascii 200)) (phone (string-ascii 20)) (address (string-ascii 150)))
  (let ((shop-id (+ (var-get total-shops) u1)))
    (match (map-get? shop-owners { owner: tx-sender })
      owner-data
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set shops
          { shop-id: shop-id }
          {
            owner: tx-sender,
            name: name,
            specialties: specialties,
            phone: phone,
            address: address,
            rating: u0,
            review-count: u0,
            created-at: burn-block-height,
            active: true
          }
        )
        (map-set shop-owners { owner: tx-sender } { shop-id: shop-id })
        (var-set total-shops shop-id)
        (ok shop-id)
      )
    )
  )
)

(define-public (update-shop-rating (shop-id uint) (new-rating uint))
  (let ((shop (map-get? shops { shop-id: shop-id })))
    (match shop
      shop-data
      (if (is-eq (get owner shop-data) tx-sender)
        (begin
          (map-set shops
            { shop-id: shop-id }
            (merge shop-data { rating: new-rating, review-count: (+ (get review-count shop-data) u1) })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (create-repair-ticket (shop-id uint) (instrument-type (string-ascii 50)) (cost uint))
  (let ((shop (map-get? shops { shop-id: shop-id })) (repair-id (+ (var-get total-repairs) u1)))
    (match shop
      shop-data
      (begin
        (map-set repairs
          { repair-id: repair-id }
          {
            shop-id: shop-id,
            instrument-type: instrument-type,
            status: "pending",
            cost: cost,
            created-at: burn-block-height
          }
        )
        (var-set total-repairs repair-id)
        (ok repair-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-repair-status (repair-id uint) (new-status (string-ascii 20)))
  (let ((repair (map-get? repairs { repair-id: repair-id })))
    (match repair
      repair-data
      (let ((shop (map-get? shops { shop-id: (get shop-id repair-data) })))
        (match shop
          shop-data
          (if (is-eq (get owner shop-data) tx-sender)
            (begin
              (map-set repairs
                { repair-id: repair-id }
                (merge repair-data { status: new-status })
              )
              (ok true)
            )
            (err ERR-UNAUTHORIZED)
          )
          (err ERR-NOT-FOUND)
        )
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-shop (shop-id uint))
  (map-get? shops { shop-id: shop-id })
)

(define-read-only (get-shop-by-owner (owner principal))
  (match (map-get? shop-owners { owner: owner })
    owner-data
    (map-get? shops { shop-id: (get shop-id owner-data) })
    none
  )
)

(define-read-only (get-repair (repair-id uint))
  (map-get? repairs { repair-id: repair-id })
)
