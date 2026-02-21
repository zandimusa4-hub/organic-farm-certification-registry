;; title: organic_farm_certification_registry
;; version: 1.0.0
;; summary: Smart contract for Organic Farm Certification Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-CERTIFIED u409)
(define-constant ERR-EXPIRED u410)

(define-constant CONTRACT-OWNER tx-sender)

(define-data-var total-farms uint u0)
(define-data-var certification-fee uint u1000000)

(define-map farms { farm-id: uint } { 
  owner: principal, 
  name: (string-ascii 100),
  location: (string-ascii 200),
  created-at: uint,
  certified: bool,
  certification-expiry: uint
})

(define-map farm-inspections { farm-id: uint } {
  inspector: principal,
  inspection-date: uint,
  passed: bool,
  notes: (string-ascii 500)
})

(define-map farmer-registry { farmer: principal } {
  farm-ids: (list 50 uint),
  total-certified: uint
})

(define-read-only (get-farm (farm-id uint))
  (map-get? farms { farm-id: farm-id })
)

(define-read-only (get-inspection (farm-id uint))
  (map-get? farm-inspections { farm-id: farm-id })
)

(define-read-only (get-farmer-stats (farmer principal))
  (map-get? farmer-registry { farmer: farmer })
)

(define-public (register-farm (name (string-ascii 100)) (location (string-ascii 200)))
  (let ((farm-id (+ (var-get total-farms) u1)))
    (if (> (len name) u0)
      (begin
        (map-set farms { farm-id: farm-id } {
          owner: tx-sender,
          name: name,
          location: location,
          created-at: burn-block-height,
          certified: false,
          certification-expiry: u0
        })
        (var-set total-farms farm-id)
        (ok farm-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (submit-for-certification (farm-id uint))
  (let ((farm (map-get? farms { farm-id: farm-id })))
    (if (is-some farm)
      (if (is-eq (get owner (unwrap! farm (err ERR-NOT-FOUND))) tx-sender)
        (ok true)
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (conduct-inspection (farm-id uint) (passed bool) (notes (string-ascii 500)))
  (let ((farm (map-get? farms { farm-id: farm-id })))
    (if (is-some farm)
      (begin
        (map-set farm-inspections { farm-id: farm-id } {
          inspector: tx-sender,
          inspection-date: burn-block-height,
          passed: passed,
          notes: notes
        })
        (if passed
          (map-set farms { farm-id: farm-id } (merge (unwrap! farm (err ERR-NOT-FOUND)) {
            certified: true,
            certification-expiry: (+ burn-block-height u52560000)
          }))
          (map-set farms { farm-id: farm-id } (merge (unwrap! farm (err ERR-NOT-FOUND)) {
            certified: false
          }))
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (renew-certification (farm-id uint))
  (let ((farm (map-get? farms { farm-id: farm-id })))
    (if (is-some farm)
      (if (is-eq (get owner (unwrap! farm (err ERR-NOT-FOUND))) tx-sender)
        (if (get certified (unwrap! farm (err ERR-NOT-FOUND)))
          (begin
            (map-set farms { farm-id: farm-id } (merge (unwrap! farm (err ERR-NOT-FOUND)) {
              certification-expiry: (+ burn-block-height u52560000)
            }))
            (ok true)
          )
          (err ERR-INVALID-INPUT)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (revoke-certification (farm-id uint))
  (let ((farm (map-get? farms { farm-id: farm-id })))
    (if (is-some farm)
      (begin
        (map-set farms { farm-id: farm-id } (merge (unwrap! farm (err ERR-NOT-FOUND)) {
          certified: false,
          certification-expiry: u0
        }))
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)
