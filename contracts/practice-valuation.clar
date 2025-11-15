(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PRACTICE_NOT_FOUND (err u101))

(define-data-var admin principal tx-sender)
(define-data-var next-practice-id uint u1)

(define-map practices
  uint
  {
    owner: principal,
    name: (string-ascii 64),
    location: (string-ascii 64),
    specialty: (string-ascii 32)
  })

(define-map valuation-records
  uint
  {
    practice-id: uint,
    analyst: principal,
    revenue: uint,
    ebitda-multiple: uint,
    goodwill: uint,
    market-multiple: uint,
    indicated-value: uint,
    created-at-block: uint
  })

(define-data-var next-valuation-id uint u1)

(define-read-only (get-admin)
  (ok (var-get admin)))

(define-private (only-admin)
  (if (is-eq tx-sender (var-get admin))
      (ok true)
      ERR_UNAUTHORIZED))

(define-public (set-admin (new-admin principal))
  (begin
    (try! (only-admin))
    (var-set admin new-admin)
    (ok true)))

(define-public (register-practice
    (owner principal)
    (name (string-ascii 64))
    (location (string-ascii 64))
    (specialty (string-ascii 32)))
  (begin
    (try! (only-admin))
    (let ((id (var-get next-practice-id)))
      (begin
        (map-set practices
          id
          {
            owner: owner,
            name: name,
            location: location,
            specialty: specialty
          })
        (var-set next-practice-id (+ id u1))
        (ok id)))))

(define-read-only (get-practice (id uint))
  (map-get? practices id))

(define-read-only (get-valuation (id uint))
  (map-get? valuation-records id))

(define-public (record-valuation
    (practice-id uint)
    (revenue uint)
    (ebitda-multiple uint)
    (goodwill uint)
    (market-multiple uint))
  (begin
    (try! (only-admin))
    (match (map-get? practices practice-id)
      practice
        (let
          (
            (id (var-get next-valuation-id))
            (indicated (* revenue ebitda-multiple))
          )
          (begin
            (map-set valuation-records
              id
              {
                practice-id: practice-id,
                analyst: tx-sender,
                revenue: revenue,
                ebitda-multiple: ebitda-multiple,
                goodwill: goodwill,
                market-multiple: market-multiple,
                indicated-value: (+ indicated goodwill),
                created-at-block: id
              })
            (var-set next-valuation-id (+ id u1))
            (ok id)))
      ERR_PRACTICE_NOT_FOUND)))

(define-read-only (estimate-transaction-support
    (valuation-id uint)
    (target-multiple uint))
  (match (map-get? valuation-records valuation-id)
    valuation
      (let
        ((base (* (get revenue valuation) target-multiple)))
        (ok (+ base (get goodwill valuation))))
    ERR_PRACTICE_NOT_FOUND))

