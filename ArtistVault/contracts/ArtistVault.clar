;; ArtistVault - NFT Royalty Management & Payment Distribution System
;; A decentralized protocol for managing creator earnings and collaborative revenue splits

;; Constants
(define-constant protocol-admin tx-sender)
(define-constant err-admin-only (err u100))
(define-constant err-resource-not-found (err u101))
(define-constant err-access-denied (err u102))
(define-constant err-invalid-rate (err u103))
(define-constant err-duplicate-entry (err u104))
(define-constant err-invalid-distribution (err u105))
(define-constant err-balance-insufficient (err u106))

;; Data Variables
(define-data-var protocol-fee uint u250) ;; 2.5% protocol fee (in basis points)

;; Data Maps
;; Store creator accounts
(define-map creator-accounts
    principal
    {
        lifetime-earnings: uint,
        transaction-count: uint,
        account-active: bool
    }
)

;; Store earnings configurations per NFT collection
(define-map collection-earnings
    principal ;; NFT contract address
    {
        creator: principal,
        earnings-rate: uint, ;; in basis points (e.g., 1000 = 10%)
        total-sales-volume: uint,
        total-earnings-paid: uint
    }
)

;; Store distribution configurations for team projects
(define-map earnings-distributions
    {nft-contract: principal, distribution-id: uint}
    {
        beneficiaries: (list 10 principal),
        allocations: (list 10 uint), ;; in basis points
        distribution-active: bool
    }
)

;; Counter for distribution configurations
(define-map distribution-counters principal uint)

;; Payment history ledger
(define-map payment-ledger
    {nft-contract: principal, payment-id: uint}
    {
        from-address: principal,
        to-address: principal,
        payment-amount: uint,
        earnings-amount: uint,
        block-number: uint
    }
)

(define-map payment-counters principal uint)

;; Read-only functions

(define-read-only (get-creator-account (creator principal))
    (map-get? creator-accounts creator)
)

(define-read-only (get-collection-earnings-config (nft-contract principal))
    (map-get? collection-earnings nft-contract)
)

(define-read-only (get-distribution-config (nft-contract principal) (distribution-id uint))
    (map-get? earnings-distributions {nft-contract: nft-contract, distribution-id: distribution-id})
)

(define-read-only (get-protocol-fee)
    (ok (var-get protocol-fee))
)

(define-read-only (calculate-earnings (payment-amount uint) (earnings-rate uint))
    (ok (/ (* payment-amount earnings-rate) u10000))
)

(define-read-only (get-payment-record (nft-contract principal) (payment-id uint))
    (map-get? payment-ledger {nft-contract: nft-contract, payment-id: payment-id})
)

(define-read-only (get-payment-count (nft-contract principal))
    (ok (default-to u0 (map-get? payment-counters nft-contract)))
)

;; Public functions

;; Register as a creator
(define-public (create-creator-account)
    (let ((existing-account (map-get? creator-accounts tx-sender)))
        (if (is-some existing-account)
            err-duplicate-entry
            (begin
                (map-set creator-accounts tx-sender {
                    lifetime-earnings: u0,
                    transaction-count: u0,
                    account-active: true
                })
                (ok true)
            )
        )
    )
)

;; Setup earnings configuration for an NFT collection
(define-public (setup-collection-earnings (nft-contract principal) (earnings-rate uint))
    (begin
        (asserts! (> earnings-rate u0) err-invalid-rate)
        (asserts! (<= earnings-rate u5000) err-invalid-rate) ;; Max 50%
        
        (map-set collection-earnings nft-contract {
            creator: tx-sender,
            earnings-rate: earnings-rate,
            total-sales-volume: u0,
            total-earnings-paid: u0
        })
        (ok true)
    )
)

;; Modify earnings rate (only by collection creator)
(define-public (modify-earnings-rate (nft-contract principal) (updated-rate uint))
    (let (
        (config (unwrap! (map-get? collection-earnings nft-contract) err-resource-not-found))
    )
        (asserts! (is-eq tx-sender (get creator config)) err-access-denied)
        (asserts! (> updated-rate u0) err-invalid-rate)
        (asserts! (<= updated-rate u5000) err-invalid-rate)
        
        (map-set collection-earnings nft-contract
            (merge config { earnings-rate: updated-rate })
        )
        (ok true)
    )
)

;; Setup earnings distribution for team projects
(define-public (setup-earnings-distribution (nft-contract principal) (beneficiaries (list 10 principal)) (allocations (list 10 uint)))
    (let (
        (distribution-id (default-to u0 (map-get? distribution-counters nft-contract)))
        (total-allocations (fold + allocations u0))
    )
        (asserts! (is-eq total-allocations u10000) err-invalid-distribution) ;; Must total 100%
        (asserts! (is-eq (len beneficiaries) (len allocations)) err-invalid-distribution)
        (asserts! (> (len beneficiaries) u0) err-invalid-distribution)
        
        (map-set earnings-distributions 
            {nft-contract: nft-contract, distribution-id: distribution-id}
            {
                beneficiaries: beneficiaries,
                allocations: allocations,
                distribution-active: true
            }
        )
        (map-set distribution-counters nft-contract (+ distribution-id u1))
        (ok distribution-id)
    )
)

;; Execute payment and distribute earnings
(define-public (execute-payment (nft-contract principal) (payment-amount uint) (to-address principal))
    (let (
        (earnings-config (unwrap! (map-get? collection-earnings nft-contract) err-resource-not-found))
        (creator-earnings (/ (* payment-amount (get earnings-rate earnings-config)) u10000))
        (protocol-cut (/ (* payment-amount (var-get protocol-fee)) u10000))
        (payment-id (default-to u0 (map-get? payment-counters nft-contract)))
        (current-block stacks-block-height)
    )
        ;; Validate payment amount is greater than zero
        (asserts! (> payment-amount u0) err-invalid-rate)
        
        ;; Transfer earnings to creator
        (try! (stx-transfer? creator-earnings tx-sender (get creator earnings-config)))
        
        ;; Transfer protocol fee
        (try! (stx-transfer? protocol-cut tx-sender protocol-admin))
        
        ;; Update collection earnings statistics
        (map-set collection-earnings nft-contract
            (merge earnings-config {
                total-sales-volume: (+ (get total-sales-volume earnings-config) payment-amount),
                total-earnings-paid: (+ (get total-earnings-paid earnings-config) creator-earnings)
            })
        )
        
        ;; Update creator account
        (match (map-get? creator-accounts (get creator earnings-config))
            account-data (map-set creator-accounts (get creator earnings-config)
                (merge account-data {
                    lifetime-earnings: (+ (get lifetime-earnings account-data) creator-earnings),
                    transaction-count: (+ (get transaction-count account-data) u1)
                })
            )
            false
        )
        
        ;; Record payment
        (map-set payment-ledger
            {nft-contract: nft-contract, payment-id: payment-id}
            {
                from-address: tx-sender,
                to-address: to-address,
                payment-amount: payment-amount,
                earnings-amount: creator-earnings,
                block-number: current-block
            }
        )
        (map-set payment-counters nft-contract (+ payment-id u1))
        
        (ok creator-earnings)
    )
)

;; Execute payment with team distribution
(define-public (execute-distributed-payment (nft-contract principal) (distribution-id uint) (payment-amount uint) (to-address principal))
    (let (
        (distribution-config (unwrap! (map-get? earnings-distributions {nft-contract: nft-contract, distribution-id: distribution-id}) err-resource-not-found))
        (protocol-cut (/ (* payment-amount (var-get protocol-fee)) u10000))
        (payment-id (default-to u0 (map-get? payment-counters nft-contract)))
        (current-block stacks-block-height)
        (beneficiaries (get beneficiaries distribution-config))
        (allocations (get allocations distribution-config))
    )
        ;; Validate distribution is active
        (asserts! (get distribution-active distribution-config) err-access-denied)
        (asserts! (> payment-amount u0) err-invalid-rate)
        
        ;; Transfer protocol fee
        (try! (stx-transfer? protocol-cut tx-sender protocol-admin))
        
        ;; Distribute to team beneficiaries
        (try! (process-distribution tx-sender beneficiaries allocations payment-amount))
        
        ;; Record payment
        (map-set payment-ledger
            {nft-contract: nft-contract, payment-id: payment-id}
            {
                from-address: tx-sender,
                to-address: to-address,
                payment-amount: payment-amount,
                earnings-amount: (- payment-amount protocol-cut),
                block-number: current-block
            }
        )
        (map-set payment-counters nft-contract (+ payment-id u1))
        
        (ok true)
    )
)

;; Helper function to process team distributions
(define-private (process-distribution (sender principal) (beneficiaries (list 10 principal)) (allocations (list 10 uint)) (total-amount uint))
    (let (
        (distribution-data (map build-distribution-item beneficiaries allocations))
    )
        (fold process-distribution-payment distribution-data (ok sender))
    )
)

;; Helper to build distribution item tuple
(define-private (build-distribution-item (beneficiary principal) (allocation uint))
    { beneficiary: beneficiary, allocation: allocation }
)

;; Helper to process individual distribution payment
(define-private (process-distribution-payment (item { beneficiary: principal, allocation: uint }) (sender-response (response principal uint)))
    (match sender-response
        sender (let (
            (distribution-amount (/ (* u1000000 (get allocation item)) u10000))
        )
            (match (stx-transfer? distribution-amount sender (get beneficiary item))
                success (ok sender)
                error (err error)
            )
        )
        error (err error)
    )
)

;; Admin function to modify protocol fee
(define-public (modify-protocol-fee (updated-fee uint))
    (begin
        (asserts! (is-eq tx-sender protocol-admin) err-admin-only)
        (asserts! (<= updated-fee u1000) err-invalid-rate) ;; Max 10%
        (var-set protocol-fee updated-fee)
        (ok true)
    )
)

;; Disable earnings distribution
(define-public (disable-distribution (nft-contract principal) (distribution-id uint))
    (let (
        (distribution-config (unwrap! (map-get? earnings-distributions {nft-contract: nft-contract, distribution-id: distribution-id}) err-resource-not-found))
    )
        (map-set earnings-distributions
            {nft-contract: nft-contract, distribution-id: distribution-id}
            (merge distribution-config { distribution-active: false })
        )
        (ok true)
    )
)

;; Initialize protocol
(begin
    (map-set creator-accounts protocol-admin {
        lifetime-earnings: u0,
        transaction-count: u0,
        account-active: true
    })
)