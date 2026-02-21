;; title: heritage_building_renovation_registry
;; version: 1.0.0
;; summary: Smart contract for Heritage Building Renovation Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-STATUS u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-map buildings { id: uint } {
  name: (string-ascii 100),
  address: (string-ascii 150),
  heritage-year: uint,
  owner: principal,
  created-at: uint
})

(define-map renovations { building-id: uint, renovation-id: uint } {
  status: (string-ascii 20),
  budget: uint,
  completion-percentage: uint,
  contractor: principal,
  start-block: uint,
  updated-at: uint
})

(define-data-var next-building-id uint u1)
(define-data-var next-renovation-id uint u1)
(define-data-var total-registered-buildings uint u0)

(define-public (register-building (name (string-ascii 100)) (address (string-ascii 150)) (heritage-year uint))
  (let (
    (building-id (var-get next-building-id))
  )
    (map-set buildings { id: building-id } {
      name: name,
      address: address,
      heritage-year: heritage-year,
      owner: tx-sender,
      created-at: burn-block-height
    })
    (var-set next-building-id (+ building-id u1))
    (var-set total-registered-buildings (+ (var-get total-registered-buildings) u1))
    (ok building-id)
  )
)

(define-public (start-renovation (building-id uint) (budget uint) (contractor principal))
  (let (
    (building (map-get? buildings { id: building-id }))
    (renovation-id (var-get next-renovation-id))
  )
    (match building
      building-data
        (if (is-eq (get owner building-data) tx-sender)
          (begin
            (map-set renovations { building-id: building-id, renovation-id: renovation-id } {
              status: "in-progress",
              budget: budget,
              completion-percentage: u0,
              contractor: contractor,
              start-block: burn-block-height,
              updated-at: burn-block-height
            })
            (var-set next-renovation-id (+ renovation-id u1))
            (ok renovation-id)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-renovation-progress (building-id uint) (renovation-id uint) (completion-percentage uint))
  (let (
    (renovation (map-get? renovations { building-id: building-id, renovation-id: renovation-id }))
  )
    (match renovation
      reno-data
        (if (and (>= completion-percentage u0) (<= completion-percentage u100))
          (begin
            (map-set renovations { building-id: building-id, renovation-id: renovation-id } {
              status: (get status reno-data),
              budget: (get budget reno-data),
              completion-percentage: completion-percentage,
              contractor: (get contractor reno-data),
              start-block: (get start-block reno-data),
              updated-at: burn-block-height
            })
            (ok true)
          )
          (err ERR-INVALID-STATUS)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (complete-renovation (building-id uint) (renovation-id uint))
  (let (
    (renovation (map-get? renovations { building-id: building-id, renovation-id: renovation-id }))
  )
    (match renovation
      reno-data
        (begin
          (map-set renovations { building-id: building-id, renovation-id: renovation-id } {
            status: "completed",
            budget: (get budget reno-data),
            completion-percentage: u100,
            contractor: (get contractor reno-data),
            start-block: (get start-block reno-data),
            updated-at: burn-block-height
          })
          (ok true)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-building (building-id uint))
  (map-get? buildings { id: building-id })
)

(define-read-only (get-renovation (building-id uint) (renovation-id uint))
  (map-get? renovations { building-id: building-id, renovation-id: renovation-id })
)

(define-read-only (get-total-buildings)
  (ok (var-get total-registered-buildings))
)
