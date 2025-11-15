
(define-constant err-not-found (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-already-processed (err u102))

(define-data-var claim-count uint u0)
(define-data-var audit-count uint u0)
(define-data-var negotiation-count uint u0)
(define-data-var refund-count uint u0)

(define-map overcharge-claims
  { id: uint }
  {
    invoice-ref: (string-ascii 64),
    carrier: (string-ascii 64),
    overcharge-amount: uint,
    discovery-date: uint,
    status: (string-ascii 32)
  }
)

(define-map audit-documentation
  { id: uint }
  {
    claim-id: uint,
    audit-findings: (string-ascii 256),
    documented-by: principal,
    doc-date: uint
  }
)

(define-map carrier-negotiations
  { id: uint }
  {
    claim-id: uint,
    carrier-response: (string-ascii 256),
    settlement-offer: uint,
    negotiation-status: (string-ascii 32)
  }
)

(define-map refund-records
  { id: uint }
  {
    claim-id: uint,
    refund-amount: uint,
    recipient: principal,
    refund-date: uint
  }
)

(define-public (file-overcharge-claim (invoice-ref (string-ascii 64)) (carrier (string-ascii 64)) (amount uint))
  (let ((id (var-get claim-count)))
    (map-set overcharge-claims { id: id } { invoice-ref: invoice-ref, carrier: carrier, overcharge-amount: amount, discovery-date: u0, status: "filed" })
    (var-set claim-count (+ id u1))
    (ok id)
  )
)

(define-public (document-audit-findings (claim-id uint) (findings (string-ascii 256)))
  (let ((id (var-get audit-count)))
    (if (is-some (map-get? overcharge-claims { id: claim-id }))
      (begin
        (map-set audit-documentation { id: id } { claim-id: claim-id, audit-findings: findings, documented-by: tx-sender, doc-date: u0 })
        (var-set audit-count (+ id u1))
        (ok id)
      )
      err-not-found
    )
  )
)

(define-public (initiate-carrier-negotiation (claim-id uint) (response (string-ascii 256)) (offer uint))
  (let ((id (var-get negotiation-count)))
    (if (is-some (map-get? overcharge-claims { id: claim-id }))
      (begin
        (map-set carrier-negotiations { id: id } { claim-id: claim-id, carrier-response: response, settlement-offer: offer, negotiation-status: "pending" })
        (var-set negotiation-count (+ id u1))
        (ok id)
      )
      err-not-found
    )
  )
)

(define-public (process-refund (claim-id uint) (refund-amount uint) (recipient principal))
  (let ((id (var-get refund-count)))
    (if (is-some (map-get? overcharge-claims { id: claim-id }))
      (begin
        (map-set refund-records { id: id } { claim-id: claim-id, refund-amount: refund-amount, recipient: recipient, refund-date: u0 })
        (var-set refund-count (+ id u1))
        (ok id)
      )
      err-not-found
    )
  )
)

(define-public (update-claim-status (claim-id uint) (new-status (string-ascii 32)))
  (let ((claim (map-get? overcharge-claims { id: claim-id })))
    (if (is-some claim)
      (begin
        (map-set overcharge-claims { id: claim-id } (merge (unwrap-panic claim) { status: new-status }))
        (ok true)
      )
      err-not-found
    )
  )
)

(define-read-only (get-claim (id uint))
  (map-get? overcharge-claims { id: id })
)

(define-read-only (get-audit (id uint))
  (map-get? audit-documentation { id: id })
)

(define-read-only (get-negotiation (id uint))
  (map-get? carrier-negotiations { id: id })
)

(define-read-only (get-refund (id uint))
  (map-get? refund-records { id: id })
)

