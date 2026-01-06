;; product-authentication-tracker
;; Decentralized product authentication and supply chain verification system with complete traceability

(define-data-var current-verification-counter uint u0)
(define-data-var current-transaction-counter uint u0)

(define-map product-registry
    { product-identifier: uint }
    {
        authenticity-status: bool,
        product-description: (string-ascii 256),
        unique-serial-number: (string-ascii 64),
        manufacturing-batch: (string-ascii 64),
        expiry-date: (string-ascii 10),
        current-owner: principal,
        registration-block: uint
    }
)

(define-map serial-number-lookup
    { unique-serial-number: (string-ascii 64) }
    { product-identifier: uint }
)

(define-map verification-records
    { verification-identifier: uint }
    {
        product-identifier: uint,
        verifying-consumer: principal,
        verification-timestamp: uint,
        verification-authority: principal
    }
)

(define-map verification-counter
    { product-identifier: uint }
    { total-verifications: uint }
)

(define-map transaction-records
    { transaction-identifier: uint }
    {
        product-identifier: uint,
        operation-type: (string-ascii 32),
        operation-timestamp: uint,
        transaction-executor: principal
    }
)

(define-map transaction-counter
    { product-identifier: uint }
    { total-transactions: uint }
)

(define-constant ERR-PRODUCT-ALREADY-EXISTS (err u100))
(define-constant ERR-PRODUCT-NOT-FOUND (err u101))
(define-constant ERR-INVALID-FIELD-VALUE (err u102))
(define-constant ERR-UPDATE-NOT-ALLOWED (err u103))
(define-constant ERR-INVALID-TRANSACTION-TYPE (err u104))
(define-constant ERR-SERIAL-NUMBER-EXISTS (err u105))
(define-constant ERR-UNAUTHORIZED-ACCESS (err u106))
(define-constant ERR-INVALID-EXPIRATION-DATE (err u107))
(define-constant ERR-INVALID-PRODUCT-ID (err u108))
(define-constant ERR-INVALID-TIMESTAMP (err u109))
(define-constant ERR-INVALID-PRINCIPAL-ADDRESS (err u110))

(define-private (validate-transaction-operation (operation-type (string-ascii 32)))
    (or 
        (is-eq operation-type "produced")
        (is-eq operation-type "shipped")
        (is-eq operation-type "received")
        (is-eq operation-type "inspected")
        (is-eq operation-type "transferred")
    )
)

(define-read-only (fetch-product-details (product-identifier uint))
    (ok (unwrap! (map-get? product-registry { product-identifier: product-identifier }) ERR-PRODUCT-NOT-FOUND))
)

(define-read-only (fetch-product-by-serial (unique-serial-number (string-ascii 64)))
    (let
        (
            (lookup-result (unwrap! (map-get? serial-number-lookup { unique-serial-number: unique-serial-number }) ERR-PRODUCT-NOT-FOUND))
            (product-identifier (get product-identifier lookup-result))
        )
        (ok (unwrap! (map-get? product-registry { product-identifier: product-identifier }) ERR-PRODUCT-NOT-FOUND))
    )
)

(define-read-only (fetch-verification-summary (product-identifier uint))
    (let
        (
            (counter-data (default-to { total-verifications: u0 } (map-get? verification-counter { product-identifier: product-identifier })))
            (verification-count (get total-verifications counter-data))
        )
        (ok { product-identifier: product-identifier, total-verifications: verification-count })
    )
)

(define-read-only (fetch-verification-record (verification-identifier uint))
    (ok (unwrap! (map-get? verification-records { verification-identifier: verification-identifier }) ERR-PRODUCT-NOT-FOUND))
)

(define-read-only (fetch-transaction-summary (product-identifier uint))
    (let
        (
            (counter-data (default-to { total-transactions: u0 } (map-get? transaction-counter { product-identifier: product-identifier })))
            (transaction-count (get total-transactions counter-data))
        )
        (ok { product-identifier: product-identifier, total-transactions: transaction-count })
    )
)

(define-read-only (fetch-transaction-record (transaction-identifier uint))
    (ok (unwrap! (map-get? transaction-records { transaction-identifier: transaction-identifier }) ERR-PRODUCT-NOT-FOUND))
)

(define-read-only (validate-supply-chain-movement (product-identifier uint))
    (let
        (
            (product-details (unwrap! (map-get? product-registry { product-identifier: product-identifier }) ERR-PRODUCT-NOT-FOUND))
            (counter-data (default-to { total-transactions: u0 } (map-get? transaction-counter { product-identifier: product-identifier })))
            (transaction-count (get total-transactions counter-data))
        )
        (ok (and (get authenticity-status product-details) (> transaction-count u0)))
    )
)

(define-public (register-new-product 
    (product-identifier uint)
    (unique-serial-number (string-ascii 64))
    (manufacturing-batch (string-ascii 64))
    (expiry-date (string-ascii 10))
    (product-description (string-ascii 256))
)
    (let
        (
            (existing-product-check (map-get? product-registry { product-identifier: product-identifier }))
            (existing-serial-check (map-get? serial-number-lookup { unique-serial-number: unique-serial-number }))
            (validated-identifier (asserts! (> product-identifier u0) ERR-INVALID-PRODUCT-ID))
            (validated-serial (asserts! (> (len unique-serial-number) u0) ERR-INVALID-FIELD-VALUE))
            (validated-batch (asserts! (> (len manufacturing-batch) u0) ERR-INVALID-FIELD-VALUE))
            (validated-expiry (asserts! (> (len expiry-date) u0) ERR-INVALID-EXPIRATION-DATE))
            (validated-description (asserts! (> (len product-description) u0) ERR-INVALID-FIELD-VALUE))
        )
        (asserts! (is-none existing-product-check) ERR-PRODUCT-ALREADY-EXISTS)
        (asserts! (is-none existing-serial-check) ERR-SERIAL-NUMBER-EXISTS)
        
        (map-set product-registry
            { product-identifier: product-identifier }
            {
                authenticity-status: true,
                product-description: product-description,
                unique-serial-number: unique-serial-number,
                manufacturing-batch: manufacturing-batch,
                expiry-date: expiry-date,
                current-owner: tx-sender,
                registration-block: stacks-block-height
            }
        )
        
        (map-set serial-number-lookup
            { unique-serial-number: unique-serial-number }
            { product-identifier: product-identifier }
        )
        
        (map-set verification-counter
            { product-identifier: product-identifier }
            { total-verifications: u0 }
        )
        
        (map-set transaction-counter
            { product-identifier: product-identifier }
            { total-transactions: u0 }
        )
        
        (ok true)
    )
)

(define-public (authenticate-product-by-id (product-identifier uint))
    (let
        (
            (product-details (unwrap! (map-get? product-registry { product-identifier: product-identifier }) ERR-PRODUCT-NOT-FOUND))
        )
        (asserts! (get authenticity-status product-details) ERR-PRODUCT-NOT-FOUND)
        (ok product-details)
    )
)

(define-public (authenticate-product-by-serial (unique-serial-number (string-ascii 64)))
    (let
        (
            (lookup-result (unwrap! (map-get? serial-number-lookup { unique-serial-number: unique-serial-number }) ERR-PRODUCT-NOT-FOUND))
            (product-identifier (get product-identifier lookup-result))
            (product-details (unwrap! (map-get? product-registry { product-identifier: product-identifier }) ERR-PRODUCT-NOT-FOUND))
        )
        (asserts! (get authenticity-status product-details) ERR-PRODUCT-NOT-FOUND)
        (ok product-details)
    )
)

(define-public (log-verification-event 
    (product-identifier uint)
    (verifying-consumer principal)
    (verification-timestamp uint)
)
    (let
        (
            (validated-identifier (asserts! (> product-identifier u0) ERR-INVALID-PRODUCT-ID))
            (validated-timestamp (asserts! (> verification-timestamp u0) ERR-INVALID-TIMESTAMP))
            (validated-consumer (asserts! (not (is-eq verifying-consumer tx-sender)) ERR-INVALID-PRINCIPAL-ADDRESS))
            (product-details (unwrap! (map-get? product-registry { product-identifier: product-identifier }) ERR-PRODUCT-NOT-FOUND))
            (new-verification-id (var-get current-verification-counter))
            (counter-data (default-to { total-verifications: u0 } (map-get? verification-counter { product-identifier: product-identifier })))
            (current-count (get total-verifications counter-data))
        )
        (asserts! (get authenticity-status product-details) ERR-PRODUCT-NOT-FOUND)
        
        (map-set verification-records
            { verification-identifier: new-verification-id }
            {
                product-identifier: product-identifier,
                verifying-consumer: verifying-consumer,
                verification-timestamp: verification-timestamp,
                verification-authority: tx-sender
            }
        )
        
        (map-set verification-counter
            { product-identifier: product-identifier }
            { total-verifications: (+ current-count u1) }
        )
        
        (var-set current-verification-counter (+ new-verification-id u1))
        (ok new-verification-id)
    )
)

(define-public (log-supply-chain-transaction 
    (product-identifier uint)
    (operation-type (string-ascii 32))
    (operation-timestamp uint)
)
    (let
        (
            (validated-identifier (asserts! (> product-identifier u0) ERR-INVALID-PRODUCT-ID))
            (validated-timestamp (asserts! (> operation-timestamp u0) ERR-INVALID-TIMESTAMP))
            (product-details (unwrap! (map-get? product-registry { product-identifier: product-identifier }) ERR-PRODUCT-NOT-FOUND))
            (new-transaction-id (var-get current-transaction-counter))
            (counter-data (default-to { total-transactions: u0 } (map-get? transaction-counter { product-identifier: product-identifier })))
            (current-count (get total-transactions counter-data))
        )
        (asserts! (validate-transaction-operation operation-type) ERR-INVALID-TRANSACTION-TYPE)
        
        (map-set transaction-records
            { transaction-identifier: new-transaction-id }
            {
                product-identifier: product-identifier,
                operation-type: operation-type,
                operation-timestamp: operation-timestamp,
                transaction-executor: tx-sender
            }
        )
        
        (map-set transaction-counter
            { product-identifier: product-identifier }
            { total-transactions: (+ current-count u1) }
        )
        
        (var-set current-transaction-counter (+ new-transaction-id u1))
        (ok new-transaction-id)
    )
)

(define-public (modify-serial-number (product-identifier uint) (updated-serial (string-ascii 64)))
    (let
        (
            (validated-identifier (asserts! (> product-identifier u0) ERR-INVALID-PRODUCT-ID))
            (product-details (unwrap! (map-get? product-registry { product-identifier: product-identifier }) ERR-PRODUCT-NOT-FOUND))
            (ownership-principal (get current-owner product-details))
        )
        (asserts! (is-eq tx-sender ownership-principal) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (> (len updated-serial) u0) ERR-INVALID-FIELD-VALUE)
        
        (map-set product-registry
            { product-identifier: product-identifier }
            (merge product-details { unique-serial-number: updated-serial })
        )
        (ok true)
    )
)

(define-public (modify-batch-number (product-identifier uint) (updated-batch (string-ascii 64)))
    (let
        (
            (validated-identifier (asserts! (> product-identifier u0) ERR-INVALID-PRODUCT-ID))
            (product-details (unwrap! (map-get? product-registry { product-identifier: product-identifier }) ERR-PRODUCT-NOT-FOUND))
            (ownership-principal (get current-owner product-details))
        )
        (asserts! (is-eq tx-sender ownership-principal) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (> (len updated-batch) u0) ERR-INVALID-FIELD-VALUE)
        
        (map-set product-registry
            { product-identifier: product-identifier }
            (merge product-details { manufacturing-batch: updated-batch })
        )
        (ok true)
    )
)

(define-public (modify-expiration-date (product-identifier uint) (updated-date (string-ascii 10)))
    (let
        (
            (validated-identifier (asserts! (> product-identifier u0) ERR-INVALID-PRODUCT-ID))
            (product-details (unwrap! (map-get? product-registry { product-identifier: product-identifier }) ERR-PRODUCT-NOT-FOUND))
            (ownership-principal (get current-owner product-details))
        )
        (asserts! (is-eq tx-sender ownership-principal) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (> (len updated-date) u0) ERR-INVALID-EXPIRATION-DATE)
        
        (map-set product-registry
            { product-identifier: product-identifier }
            (merge product-details { expiry-date: updated-date })
        )
        (ok true)
    )
)

(define-public (modify-product-description (product-identifier uint) (updated-description (string-ascii 256)))
    (let
        (
            (validated-identifier (asserts! (> product-identifier u0) ERR-INVALID-PRODUCT-ID))
            (product-details (unwrap! (map-get? product-registry { product-identifier: product-identifier }) ERR-PRODUCT-NOT-FOUND))
            (ownership-principal (get current-owner product-details))
        )
        (asserts! (is-eq tx-sender ownership-principal) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (> (len updated-description) u0) ERR-INVALID-FIELD-VALUE)
        
        (map-set product-registry
            { product-identifier: product-identifier }
            (merge product-details { product-description: updated-description })
        )
        (ok true)
    )
)