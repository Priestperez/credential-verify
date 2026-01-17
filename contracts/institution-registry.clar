;; This contract manages the registration and verification of educational institutions
;; Only verified institutions can issue academic credentials

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-ALREADY-VERIFIED (err u103))
(define-constant ERR-NOT-VERIFIED (err u104))

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Data structures
(define-map institutions 
  principal 
  {
    name: (string-ascii 100),
    country: (string-ascii 50),
    institution-type: (string-ascii 50),
    verified: bool,
    registration-date: uint,
    website: (string-ascii 200)
  }
)

(define-map institution-stats
  principal
  {
    credentials-issued: uint,
    last-activity: uint
  }
)

;; Read-only functions
(define-read-only (get-contract-owner)
  (ok (var-get contract-owner))
)

(define-read-only (get-institution (institution principal))
  (ok (map-get? institutions institution))
)

(define-read-only (get-institution-stats (institution principal))
  (ok (map-get? institution-stats institution))
)

(define-read-only (is-institution-verified (institution principal))
  (match (map-get? institutions institution)
    institution-data (ok (get verified institution-data))
    (ok false)
  )
)

;; Public functions
(define-public (register-institution 
  (name (string-ascii 100))
  (country (string-ascii 50))
  (institution-type (string-ascii 50))
  (website (string-ascii 200))
)
  (let 
    (
      (caller tx-sender)
    )
    ;; Check if already registered
    (asserts! (is-none (map-get? institutions caller)) ERR-ALREADY-REGISTERED)
    
    ;; Register the institution
    (map-set institutions caller {
      name: name,
      country: country,
      institution-type: institution-type,
      verified: false,
      registration-date: stacks-block-height,
      website: website
    })
    
    ;; Initialize stats
    (map-set institution-stats caller {
      credentials-issued: u0,
      last-activity: stacks-block-height
    })
    
    (ok true)
  )
)

(define-public (verify-institution (institution principal))
  (let
    (
      (institution-data (unwrap! (map-get? institutions institution) ERR-NOT-FOUND))
    )
    ;; Only contract owner can verify
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    ;; Check if already verified
    (asserts! (not (get verified institution-data)) ERR-ALREADY-VERIFIED)
    
    ;; Update verification status
    (map-set institutions institution (merge institution-data { verified: true }))
    
    (ok true)
  )
)

(define-public (revoke-verification (institution principal))
  (let
    (
      (institution-data (unwrap! (map-get? institutions institution) ERR-NOT-FOUND))
    )
    ;; Only contract owner can revoke
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    ;; Check if verified
    (asserts! (get verified institution-data) ERR-NOT-VERIFIED)
    
    ;; Update verification status
    (map-set institutions institution (merge institution-data { verified: false }))
    
    (ok true)
  )
)

(define-public (update-institution-info
  (name (string-ascii 100))
  (country (string-ascii 50))
  (institution-type (string-ascii 50))
  (website (string-ascii 200))
)
  (let
    (
      (caller tx-sender)
      (institution-data (unwrap! (map-get? institutions caller) ERR-NOT-FOUND))
    )
    ;; Update institution information (keeps verification status)
    (map-set institutions caller (merge institution-data {
      name: name,
      country: country,
      institution-type: institution-type,
      website: website
    }))
    
    (ok true)
  )
)

(define-public (increment-credentials-issued (institution principal))
  (let
    (
      (stats (default-to 
        { credentials-issued: u0, last-activity: stacks-block-height }
        (map-get? institution-stats institution)
      ))
    )
    ;; This function should only be called by the credential-nft contract 
    ;; For now, we'll allow any verified institution to call it
    (asserts! (unwrap! (is-institution-verified institution) ERR-NOT-FOUND) ERR-NOT-VERIFIED)
    
    (map-set institution-stats institution {
      credentials-issued: (+ (get credentials-issued stats) u1),
      last-activity: stacks-block-height
    })
    
    (ok true)
  )
)

(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (var-set contract-owner new-owner)
    (ok true)
  )
)

