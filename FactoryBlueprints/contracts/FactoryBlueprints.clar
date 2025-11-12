;; Factory Blueprints - ERC-721 equivalent NFT contract for Stacks blockchain
;; An industrial manufacturing system with production, assembly, and supply chain capabilities

;; Define the NFT
(define-non-fungible-token production-blueprint uint)

;; Constants
(define-constant factory-director tx-sender)
(define-constant err-director-only (err u100))
(define-constant err-not-blueprint-owner (err u101))
(define-constant err-blueprint-not-manufactured (err u102))
(define-constant err-warehouse-locked (err u103))
(define-constant err-inventory-exceeded (err u104))
(define-constant err-batch-limit-exceeded (err u105))
(define-constant err-production-halted (err u106))
(define-constant err-invalid-royalty-rate (err u107))
(define-constant err-blueprint-manufactured (err u108))
(define-constant err-insufficient-materials (err u109))
(define-constant err-shipment-blocked (err u110))

;; Data variables
(define-data-var last-blueprint-id uint u0)
(define-data-var factory-base-uri (string-ascii 256) "https://api.industrialforge.io/blueprints/")
(define-data-var warehouse-locked bool false)
(define-data-var inventory-capacity uint u10000)
(define-data-var production-active bool true)
(define-data-var royalty-rate uint u500) ;; 5% = 500 basis points
(define-data-var revenue-account principal tx-sender)
(define-data-var material-cost uint u0) ;; Price in microSTX

;; Data maps
(define-map blueprint-specifications uint {
    serial-number: (string-ascii 64),
    manufacturing-process: (string-ascii 256),
    production-line: (string-ascii 256),
    components: (string-ascii 512)
})

(define-map shipping-authorizations {owner: principal, shipper: principal} bool)
(define-map blueprint-operators uint principal)
(define-map owner-blueprint-inventory principal uint)
(define-map certified-engineers principal bool)
(define-map blueprint-market-price uint uint)
(define-map blueprint-lock uint bool)

;; Private functions
(define-private (is-blueprint-owner (blueprint-id uint) (user principal))
    (is-eq user (unwrap! (nft-get-owner? production-blueprint blueprint-id) false)))

(define-private (is-authorized-shipper (owner principal) (shipper principal))
    (default-to false (map-get? shipping-authorizations {owner: owner, shipper: shipper})))

(define-private (is-blueprint-operator (blueprint-id uint) (user principal))
    (match (map-get? blueprint-operators blueprint-id)
        operator (is-eq operator user)
        false))

(define-private (is-certified-engineer (user principal))
    (default-to false (map-get? certified-engineers user)))

(define-private (update-owner-blueprint-inventory (owner principal) (delta int))
    (let ((current-inventory (default-to u0 (map-get? owner-blueprint-inventory owner))))
        (if (> delta 0)
            (map-set owner-blueprint-inventory owner (+ current-inventory (to-uint delta)))
            (map-set owner-blueprint-inventory owner (if (>= current-inventory (to-uint (- delta))) 
                                                (- current-inventory (to-uint (- delta))) 
                                                u0)))))

(define-private (calculate-royalty-fee (market-price uint))
    (/ (* market-price (var-get royalty-rate)) u10000))

(define-private (add-certified-engineer-helper (user principal))
    (map-set certified-engineers user true))

;; Read-only functions
(define-read-only (get-last-blueprint-id)
    (ok (var-get last-blueprint-id)))

(define-read-only (get-blueprint-uri (blueprint-id uint))
    (ok (concat (var-get factory-base-uri) "blueprint")))

(define-read-only (get-blueprint-owner (blueprint-id uint))
    (ok (nft-get-owner? production-blueprint blueprint-id)))

(define-read-only (get-blueprint-specifications (blueprint-id uint))
    (map-get? blueprint-specifications blueprint-id))

(define-read-only (get-inventory-capacity)
    (ok (var-get inventory-capacity)))

(define-read-only (get-factory-base-uri)
    (ok (var-get factory-base-uri)))

(define-read-only (get-production-status)
    (ok (var-get production-active)))

(define-read-only (get-royalty-info)
    (ok {rate: (var-get royalty-rate), account: (var-get revenue-account)}))

(define-read-only (get-material-cost)
    (ok (var-get material-cost)))

(define-read-only (blueprint-balance-of (owner principal))
    (ok (default-to u0 (map-get? owner-blueprint-inventory owner))))

(define-read-only (get-blueprint-operator (blueprint-id uint))
    (map-get? blueprint-operators blueprint-id))

(define-read-only (is-authorized-for-all-blueprints (owner principal) (shipper principal))
    (is-authorized-shipper owner shipper))

(define-read-only (total-blueprints-manufactured)
    (ok (var-get last-blueprint-id)))

(define-read-only (get-blueprint-market-price (blueprint-id uint))
    (map-get? blueprint-market-price blueprint-id))

(define-read-only (is-blueprint-lock-active (blueprint-id uint))
    (default-to false (map-get? blueprint-lock blueprint-id)))

;; Public functions

;; Manufacture a new blueprint NFT (director only)
(define-public (manufacture-blueprint (recipient principal) (serial-number (string-ascii 64)) (manufacturing-process (string-ascii 256)) (production-line (string-ascii 256)) (components (string-ascii 512)))
    (let 
        (
            (blueprint-id (+ (var-get last-blueprint-id) u1))
            (manufacturing-cost (var-get material-cost))
        )
        (asserts! (is-eq tx-sender factory-director) err-director-only)
        (asserts! (var-get production-active) err-production-halted)
        (asserts! (<= blueprint-id (var-get inventory-capacity)) err-inventory-exceeded)
        (if (> manufacturing-cost u0)
            (try! (stx-transfer? manufacturing-cost tx-sender (var-get revenue-account)))
            true)
        (try! (nft-mint? production-blueprint blueprint-id recipient))
        (map-set blueprint-specifications blueprint-id {
            serial-number: serial-number,
            manufacturing-process: manufacturing-process, 
            production-line: production-line,
            components: components
        })
        (update-owner-blueprint-inventory recipient 1)
        (var-set last-blueprint-id blueprint-id)
        (ok blueprint-id)))

;; Public blueprint manufacturing (for certified engineers or open factory)
(define-public (public-manufacture-blueprint (serial-number (string-ascii 64)) (manufacturing-process (string-ascii 256)) (production-line (string-ascii 256)) (components (string-ascii 512)))
    (let 
        (
            (blueprint-id (+ (var-get last-blueprint-id) u1))
            (manufacturing-cost (var-get material-cost))
        )
        (asserts! (var-get production-active) err-production-halted)
        (asserts! (or (is-certified-engineer tx-sender) (is-eq (var-get material-cost) u0)) err-director-only)
        (asserts! (<= blueprint-id (var-get inventory-capacity)) err-inventory-exceeded)
        (if (> manufacturing-cost u0)
            (try! (stx-transfer? manufacturing-cost tx-sender (var-get revenue-account)))
            true)
        (try! (nft-mint? production-blueprint blueprint-id tx-sender))
        (map-set blueprint-specifications blueprint-id {
            serial-number: serial-number,
            manufacturing-process: manufacturing-process, 
            production-line: production-line,
            components: components
        })
        (update-owner-blueprint-inventory tx-sender 1)
        (var-set last-blueprint-id blueprint-id)
        (ok blueprint-id)))

;; Ship blueprint NFT (enhanced with lock check)
(define-public (ship-blueprint (blueprint-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (var-get production-active) err-production-halted)
        (asserts! (not (is-blueprint-lock-active blueprint-id)) err-shipment-blocked)
        (asserts! (or (is-blueprint-owner blueprint-id tx-sender) 
                     (is-authorized-shipper sender tx-sender)
                     (is-blueprint-operator blueprint-id tx-sender))
                 err-not-blueprint-owner)
        (update-owner-blueprint-inventory sender -1)
        (update-owner-blueprint-inventory recipient 1)
        (map-delete blueprint-operators blueprint-id)
        (nft-transfer? production-blueprint blueprint-id sender recipient)))

;; Safe ship with tracking manifest
(define-public (safe-ship-blueprint (blueprint-id uint) (sender principal) (recipient principal) (tracking-manifest (buff 34)))
    (begin
        (try! (ship-blueprint blueprint-id sender recipient))
        (print tracking-manifest)
        (ok true)))

;; Authorize specific blueprint
(define-public (authorize-blueprint-operator (blueprint-id uint) (delegate principal))
    (let ((owner (unwrap! (nft-get-owner? production-blueprint blueprint-id) err-blueprint-not-manufactured)))
        (asserts! (is-eq tx-sender owner) err-not-blueprint-owner)
        (ok (map-set blueprint-operators blueprint-id delegate))))

;; Set authorization for shipper
(define-public (set-shipper-authorization (shipper principal) (authorized bool))
    (ok (map-set shipping-authorizations {owner: tx-sender, shipper: shipper} authorized)))

;; Decommission blueprint
(define-public (decommission-blueprint (blueprint-id uint))
    (let ((owner (unwrap! (nft-get-owner? production-blueprint blueprint-id) err-blueprint-not-manufactured)))
        (asserts! (is-eq tx-sender owner) err-not-blueprint-owner)
        (asserts! (not (is-blueprint-lock-active blueprint-id)) err-shipment-blocked)
        (update-owner-blueprint-inventory owner -1)
        (map-delete blueprint-specifications blueprint-id)
        (map-delete blueprint-operators blueprint-id)
        (map-delete blueprint-market-price blueprint-id)
        (map-delete blueprint-lock blueprint-id)
        (nft-burn? production-blueprint blueprint-id owner)))

;; Industrial marketplace functions
(define-public (list-blueprint-for-sale (blueprint-id uint) (price uint))
    (let ((owner (unwrap! (nft-get-owner? production-blueprint blueprint-id) err-blueprint-not-manufactured)))
        (asserts! (is-eq tx-sender owner) err-not-blueprint-owner)
        (asserts! (> price u0) err-invalid-royalty-rate)
        (ok (map-set blueprint-market-price blueprint-id price))))

(define-public (delist-blueprint-from-sale (blueprint-id uint))
    (let ((owner (unwrap! (nft-get-owner? production-blueprint blueprint-id) err-blueprint-not-manufactured)))
        (asserts! (is-eq tx-sender owner) err-not-blueprint-owner)
        (ok (map-delete blueprint-market-price blueprint-id))))

(define-public (acquire-blueprint (blueprint-id uint))
    (let 
        (
            (owner (unwrap! (nft-get-owner? production-blueprint blueprint-id) err-blueprint-not-manufactured))
            (sale-price (unwrap! (map-get? blueprint-market-price blueprint-id) err-blueprint-not-manufactured))
            (royalty-fee (calculate-royalty-fee sale-price))
            (owner-payment (- sale-price royalty-fee))
        )
        (asserts! (not (is-eq tx-sender owner)) err-not-blueprint-owner)
        (try! (stx-transfer? royalty-fee tx-sender (var-get revenue-account)))
        (try! (stx-transfer? owner-payment tx-sender owner))
        (try! (ship-blueprint blueprint-id owner tx-sender))
        (map-delete blueprint-market-price blueprint-id)
        (ok true)))

;; Admin administration functions

;; Activate/deactivate production
(define-public (halt-production)
    (begin
        (asserts! (is-eq tx-sender factory-director) err-director-only)
        (ok (var-set production-active false))))

(define-public (resume-production)
    (begin
        (asserts! (is-eq tx-sender factory-director) err-director-only)
        (ok (var-set production-active true))))

;; Set material cost
(define-public (set-material-cost (new-cost uint))
    (begin
        (asserts! (is-eq tx-sender factory-director) err-director-only)
        (ok (var-set material-cost new-cost))))

;; Certified engineer management
(define-public (add-certified-engineer (user principal))
    (begin
        (asserts! (is-eq tx-sender factory-director) err-director-only)
        (ok (map-set certified-engineers user true))))

(define-public (remove-certified-engineer (user principal))
    (begin
        (asserts! (is-eq tx-sender factory-director) err-director-only)
        (ok (map-delete certified-engineers user))))

(define-public (batch-add-certified-engineers (users (list 50 principal)))
    (begin
        (asserts! (is-eq tx-sender factory-director) err-director-only)
        (ok (map add-certified-engineer-helper users))))

;; Activate/deactivate lock
(define-public (activate-lock (blueprint-id uint))
    (let ((owner (unwrap! (nft-get-owner? production-blueprint blueprint-id) err-blueprint-not-manufactured)))
        (asserts! (is-eq tx-sender owner) err-not-blueprint-owner)
        (ok (map-set blueprint-lock blueprint-id true))))

(define-public (deactivate-lock (blueprint-id uint))
    (let ((owner (unwrap! (nft-get-owner? production-blueprint blueprint-id) err-blueprint-not-manufactured)))
        (asserts! (is-eq tx-sender owner) err-not-blueprint-owner)
        (ok (map-delete blueprint-lock blueprint-id))))

;; Royalty rate management
(define-public (set-royalty-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender factory-director) err-director-only)
        (asserts! (<= new-rate u2000) err-invalid-royalty-rate) ;; Max 20%
        (ok (var-set royalty-rate new-rate))))

(define-public (set-revenue-account (new-account principal))
    (begin
        (asserts! (is-eq tx-sender factory-director) err-director-only)
        (ok (var-set revenue-account new-account))))

;; Emergency revenue withdrawal
(define-public (emergency-revenue-withdrawal)
    (begin
        (asserts! (is-eq tx-sender factory-director) err-director-only)
        (let ((account-balance (stx-get-balance (as-contract tx-sender))))
            (if (> account-balance u0)
                (match (stx-transfer? account-balance (as-contract tx-sender) factory-director)
                    success (ok account-balance)
                    error (err error))
                (ok u0)))))

;; Set factory base URI (only director, only if warehouse not locked)
(define-public (set-factory-base-uri (new-factory-uri (string-ascii 256)))
    (begin
        (asserts! (is-eq tx-sender factory-director) err-director-only)
        (asserts! (not (var-get warehouse-locked)) err-warehouse-locked)
        (ok (var-set factory-base-uri new-factory-uri))))

;; Lock warehouse metadata (irreversible)
(define-public (lock-warehouse)
    (begin
        (asserts! (is-eq tx-sender factory-director) err-director-only)
        (ok (var-set warehouse-locked true))))

;; Update inventory capacity (only director)
(define-public (set-inventory-capacity (new-capacity uint))
    (begin
        (asserts! (is-eq tx-sender factory-director) err-director-only)
        (ok (var-set inventory-capacity new-capacity))))

;; Simplified batch production - manufacture multiple blueprints to the same owner
(define-public (manufacture-batch (recipient principal) (count uint) (base-serial (string-ascii 50)) (manufacturing-process (string-ascii 256)) (production-line (string-ascii 256)))
    (begin
        (asserts! (is-eq tx-sender factory-director) err-director-only)
        (asserts! (<= count u10) err-batch-limit-exceeded)
        (asserts! (<= (+ (var-get last-blueprint-id) count) (var-get inventory-capacity)) err-inventory-exceeded)
        (fold batch-manufacture-fold (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) {
            recipient: recipient,
            base-serial: base-serial,
            manufacturing-process: manufacturing-process,
            production-line: production-line,
            count: count,
            current: u0,
            success: true
        })
        (ok count)))

(define-private (batch-manufacture-fold (n uint) (data {recipient: principal, base-serial: (string-ascii 50), manufacturing-process: (string-ascii 256), production-line: (string-ascii 256), count: uint, current: uint, success: bool}))
    (if (and (get success data) (<= (+ (get current data) u1) (get count data)))
        (let ((blueprint-serial (default-to "Blueprint" (as-max-len? (concat (get base-serial data) " ") u64))))
            (match (manufacture-blueprint (get recipient data) blueprint-serial (get manufacturing-process data) (get production-line data) "")
                success (merge data {current: (+ (get current data) u1)})
                error (merge data {success: false})))
        data))

;; Initialize contract
(begin
    (print "Factory Blueprints NFT contract manufactured successfully")
    (print {factory-director: factory-director, inventory-capacity: (var-get inventory-capacity)}))