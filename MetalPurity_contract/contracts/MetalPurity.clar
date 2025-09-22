
;; title: MetalPurity
;; version: 1.0.0
;; summary: Supply chain tracking smart contract for precious metal purity and origin certification
;; description: This contract enables tracking of precious metals through the supply chain,
;;              including purity certification, origin verification, and ownership transfers.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PURITY (err u103))
(define-constant ERR_INVALID_WEIGHT (err u104))
(define-constant ERR_INVALID_CERTIFIER (err u105))

;; data vars
(define-data-var next-metal-id uint u1)
(define-data-var contract-enabled bool true)

;; data maps
;; Main metal registry - tracks each piece of metal
(define-map metals
    uint ;; metal-id
    {
        metal-type: (string-ascii 20),     ;; e.g., "gold", "silver", "platinum"
        weight: uint,                       ;; weight in grams (multiplied by 1000 for precision)
        purity: uint,                       ;; purity percentage (multiplied by 100, e.g., 9999 = 99.99%)
        origin: (string-ascii 50),          ;; country/region of origin
        mine-location: (string-ascii 100),  ;; specific mine or location
        owner: principal,                   ;; current owner
        created-at: uint,                   ;; block height when registered
        last-updated: uint                  ;; block height of last update
    }
)

;; Purity certifications - multiple certifications can exist per metal
(define-map certifications
    {metal-id: uint, cert-id: uint}
    {
        certifier: principal,               ;; certified by whom
        purity-certified: uint,             ;; certified purity percentage
        certification-date: uint,           ;; block height of certification
        certificate-hash: (buff 32),       ;; hash of external certificate document
        is-valid: bool                      ;; whether certification is still valid
    }
)

;; Authorized certifiers - who can issue purity certifications
(define-map authorized-certifiers
    principal
    {
        name: (string-ascii 50),
        authorized-at: uint,
        authorized-by: principal,
        is-active: bool
    }
)

;; Ownership history - tracks all ownership transfers
(define-map ownership-history
    {metal-id: uint, transfer-id: uint}
    {
        from: principal,
        to: principal,
        transfer-date: uint,
        transfer-price: (optional uint),    ;; optional price in microSTX
        notes: (string-ascii 200)
    }
)

;; Transfer counters for each metal
(define-map transfer-counters uint uint)

;; Certificate counters for each metal
(define-map cert-counters uint uint)

;; public functions

;; Register a new piece of metal in the supply chain
(define-public (register-metal
    (metal-type (string-ascii 20))
    (weight uint)
    (purity uint)
    (origin (string-ascii 50))
    (mine-location (string-ascii 100)))
    (let ((metal-id (var-get next-metal-id)))
        (asserts! (var-get contract-enabled) ERR_UNAUTHORIZED)
        (asserts! (> weight u0) ERR_INVALID_WEIGHT)
        (asserts! (and (> purity u0) (<= purity u10000)) ERR_INVALID_PURITY)

        ;; Store the metal information
        (map-set metals metal-id {
            metal-type: metal-type,
            weight: weight,
            purity: purity,
            origin: origin,
            mine-location: mine-location,
            owner: tx-sender,
            created-at: block-height,
            last-updated: block-height
        })

        ;; Initialize counters
        (map-set transfer-counters metal-id u0)
        (map-set cert-counters metal-id u0)

        ;; Increment the next metal ID
        (var-set next-metal-id (+ metal-id u1))

        (ok metal-id)))

;; Add an authorized certifier (only contract owner can do this)
(define-public (add-certifier (certifier principal) (name (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? authorized-certifiers certifier)) ERR_ALREADY_EXISTS)

        (map-set authorized-certifiers certifier {
            name: name,
            authorized-at: block-height,
            authorized-by: tx-sender,
            is-active: true
        })

        (ok true)))

;; Issue a purity certification (only authorized certifiers can do this)
(define-public (certify-purity
    (metal-id uint)
    (purity-certified uint)
    (certificate-hash (buff 32)))
    (let ((metal-info (unwrap! (map-get? metals metal-id) ERR_NOT_FOUND))
          (certifier-info (unwrap! (map-get? authorized-certifiers tx-sender) ERR_INVALID_CERTIFIER))
          (cert-count (default-to u0 (map-get? cert-counters metal-id)))
          (cert-id (+ cert-count u1)))

        (asserts! (get is-active certifier-info) ERR_INVALID_CERTIFIER)
        (asserts! (and (> purity-certified u0) (<= purity-certified u10000)) ERR_INVALID_PURITY)

        ;; Add the certification
        (map-set certifications {metal-id: metal-id, cert-id: cert-id} {
            certifier: tx-sender,
            purity-certified: purity-certified,
            certification-date: block-height,
            certificate-hash: certificate-hash,
            is-valid: true
        })

        ;; Update certification counter
        (map-set cert-counters metal-id cert-id)

        ;; Update metal's last-updated timestamp
        (map-set metals metal-id (merge metal-info {last-updated: block-height}))

        (ok cert-id)))

;; Transfer ownership of a metal piece
(define-public (transfer-ownership
    (metal-id uint)
    (new-owner principal)
    (transfer-price (optional uint))
    (notes (string-ascii 200)))
    (let ((metal-info (unwrap! (map-get? metals metal-id) ERR_NOT_FOUND))
          (transfer-count (default-to u0 (map-get? transfer-counters metal-id)))
          (transfer-id (+ transfer-count u1)))

        (asserts! (is-eq (get owner metal-info) tx-sender) ERR_UNAUTHORIZED)
        (asserts! (not (is-eq tx-sender new-owner)) ERR_UNAUTHORIZED)

        ;; Record the transfer
        (map-set ownership-history {metal-id: metal-id, transfer-id: transfer-id} {
            from: tx-sender,
            to: new-owner,
            transfer-date: block-height,
            transfer-price: transfer-price,
            notes: notes
        })

        ;; Update ownership and timestamp
        (map-set metals metal-id (merge metal-info {
            owner: new-owner,
            last-updated: block-height
        }))

        ;; Update transfer counter
        (map-set transfer-counters metal-id transfer-id)

        (ok transfer-id)))

;; Update metal information (only owner can do this)
(define-public (update-metal-info
    (metal-id uint)
    (new-weight (optional uint))
    (new-purity (optional uint)))
    (let ((metal-info (unwrap! (map-get? metals metal-id) ERR_NOT_FOUND)))

        (asserts! (is-eq (get owner metal-info) tx-sender) ERR_UNAUTHORIZED)

        ;; Validate new values if provided
        (match new-weight
            weight (asserts! (> weight u0) ERR_INVALID_WEIGHT)
            true)

        (match new-purity
            purity (asserts! (and (> purity u0) (<= purity u10000)) ERR_INVALID_PURITY)
            true)

        ;; Update the metal information
        (map-set metals metal-id (merge metal-info {
            weight: (default-to (get weight metal-info) new-weight),
            purity: (default-to (get purity metal-info) new-purity),
            last-updated: block-height
        }))

        (ok true)))

;; Revoke a certification (only the certifier or contract owner can do this)
(define-public (revoke-certification (metal-id uint) (cert-id uint))
    (let ((cert-key {metal-id: metal-id, cert-id: cert-id})
          (cert-info (unwrap! (map-get? certifications cert-key) ERR_NOT_FOUND)))

        (asserts! (or (is-eq tx-sender (get certifier cert-info))
                     (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)

        ;; Mark certification as invalid
        (map-set certifications cert-key (merge cert-info {is-valid: false}))

        (ok true)))

;; read only functions

;; Get metal information by ID
(define-read-only (get-metal (metal-id uint))
    (map-get? metals metal-id))

;; Get certification information
(define-read-only (get-certification (metal-id uint) (cert-id uint))
    (map-get? certifications {metal-id: metal-id, cert-id: cert-id}))

;; Get certifier information
(define-read-only (get-certifier (certifier principal))
    (map-get? authorized-certifiers certifier))

;; Get ownership transfer information
(define-read-only (get-transfer (metal-id uint) (transfer-id uint))
    (map-get? ownership-history {metal-id: metal-id, transfer-id: transfer-id}))

;; Get the number of certifications for a metal
(define-read-only (get-certification-count (metal-id uint))
    (default-to u0 (map-get? cert-counters metal-id)))

;; Get the number of ownership transfers for a metal
(define-read-only (get-transfer-count (metal-id uint))
    (default-to u0 (map-get? transfer-counters metal-id)))

;; Check if a certifier is authorized
(define-read-only (is-authorized-certifier (certifier principal))
    (match (map-get? authorized-certifiers certifier)
        cert-info (get is-active cert-info)
        false))

;; Get the next metal ID that will be assigned
(define-read-only (get-next-metal-id)
    (var-get next-metal-id))

;; Check if contract is enabled
(define-read-only (is-contract-enabled)
    (var-get contract-enabled))

;; Get total number of registered metals
(define-read-only (get-total-metals)
    (- (var-get next-metal-id) u1))

;; Check if a metal exists
(define-read-only (metal-exists (metal-id uint))
    (is-some (map-get? metals metal-id)))

;; private functions

;; Note: Removed get-metals-by-owner function to avoid interdependent function errors.
;; In a production environment, you would implement an indexing system or
;; use events to track ownership efficiently.

;; Emergency stop function (only contract owner)
(define-public (toggle-contract (enabled bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set contract-enabled enabled)
        (ok enabled)))
