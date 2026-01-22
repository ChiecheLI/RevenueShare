;; RevenueShare - Collaborative Earnings Distribution Platform
;; A decentralized protocol for transparent revenue sharing and partner compensation

;; Constants
(define-constant platform-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-channel-not-found (err u101))
(define-constant err-access-denied (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-channel-exists (err u104))
(define-constant err-percentage-mismatch (err u105))
(define-constant err-transfer-error (err u106))

;; Data Variables
(define-data-var platform-commission uint u250) ;; 2.5% platform commission (in basis points)

;; Data Maps
;; Store partner accounts
(define-map partner-accounts
    principal
    {
        total-earnings: uint,
        payout-count: uint,
        account-status: bool
    }
)

;; Store revenue channel configurations
(define-map revenue-channels
    principal ;; Channel identifier
    {
        partner-wallet: principal,
        earnings-percentage: uint, ;; in basis points (e.g., 1000 = 10%)
        channel-revenue: uint,
        channel-payouts: uint
    }
)

;; Store multi-partner distribution configurations
(define-map distribution-schemes
    {channel-key: principal, scheme-id: uint}
    {
        partner-wallets: (list 10 principal),
        earnings-percentages: (list 10 uint), ;; in basis points
        scheme-status: bool
    }
)

;; Counter for distribution schemes
(define-map scheme-counters principal uint)

;; Payout history ledger
(define-map payout-records
    {channel-key: principal, record-id: uint}
    {
        sender-wallet: principal,
        recipient-wallet: principal,
        total-revenue: uint,
        final-payout: uint,
        block-number: uint
    }
)

(define-map record-counters principal uint)

;; Read-only functions

(define-read-only (get-partner-account (partner principal))
    (map-get? partner-accounts partner)
)

(define-read-only (get-revenue-channel-info (channel-key principal))
    (map-get? revenue-channels channel-key)
)

(define-read-only (get-distribution-scheme-info (channel-key principal) (scheme-id uint))
    (map-get? distribution-schemes {channel-key: channel-key, scheme-id: scheme-id})
)

(define-read-only (get-platform-commission)
    (ok (var-get platform-commission))
)

(define-read-only (calculate-earnings (total-revenue uint) (earnings-percentage uint))
    (ok (/ (* total-revenue earnings-percentage) u10000))
)

(define-read-only (get-payout-record (channel-key principal) (record-id uint))
    (map-get? payout-records {channel-key: channel-key, record-id: record-id})
)

(define-read-only (get-record-count (channel-key principal))
    (ok (default-to u0 (map-get? record-counters channel-key)))
)

;; Public functions

;; Register as a partner
(define-public (register-partner)
    (let ((existing-account (map-get? partner-accounts tx-sender)))
        (if (is-some existing-account)
            err-channel-exists
            (begin
                (map-set partner-accounts tx-sender {
                    total-earnings: u0,
                    payout-count: u0,
                    account-status: true
                })
                (ok true)
            )
        )
    )
)

;; Setup revenue channel
(define-public (setup-revenue-channel (channel-key principal) (earnings-percentage uint))
    (begin
        (asserts! (> earnings-percentage u0) err-invalid-input)
        (asserts! (<= earnings-percentage u5000) err-invalid-input) ;; Max 50%
        
        (map-set revenue-channels channel-key {
            partner-wallet: tx-sender,
            earnings-percentage: earnings-percentage,
            channel-revenue: u0,
            channel-payouts: u0
        })
        (ok true)
    )
)

;; Update earnings percentage (only by channel partner)
(define-public (update-earnings-percentage (channel-key principal) (new-percentage uint))
    (let (
        (channel-info (unwrap! (map-get? revenue-channels channel-key) err-channel-not-found))
    )
        (asserts! (is-eq tx-sender (get partner-wallet channel-info)) err-access-denied)
        (asserts! (> new-percentage u0) err-invalid-input)
        (asserts! (<= new-percentage u5000) err-invalid-input)
        
        (map-set revenue-channels channel-key
            (merge channel-info { earnings-percentage: new-percentage })
        )
        (ok true)
    )
)

;; Create distribution scheme
(define-public (create-distribution-scheme (channel-key principal) (partner-wallets (list 10 principal)) (earnings-percentages (list 10 uint)))
    (let (
        (scheme-id (default-to u0 (map-get? scheme-counters channel-key)))
        (percentage-sum (fold + earnings-percentages u0))
    )
        (asserts! (is-eq percentage-sum u10000) err-percentage-mismatch) ;; Must total 100%
        (asserts! (is-eq (len partner-wallets) (len earnings-percentages)) err-percentage-mismatch)
        (asserts! (> (len partner-wallets) u0) err-percentage-mismatch)
        
        (map-set distribution-schemes 
            {channel-key: channel-key, scheme-id: scheme-id}
            {
                partner-wallets: partner-wallets,
                earnings-percentages: earnings-percentages,
                scheme-status: true
            }
        )
        (map-set scheme-counters channel-key (+ scheme-id u1))
        (ok scheme-id)
    )
)

;; Process revenue through channel
(define-public (process-channel-revenue (channel-key principal) (total-revenue uint) (recipient-wallet principal))
    (let (
        (channel-info (unwrap! (map-get? revenue-channels channel-key) err-channel-not-found))
        (partner-earnings (/ (* total-revenue (get earnings-percentage channel-info)) u10000))
        (platform-cut (/ (* total-revenue (var-get platform-commission)) u10000))
        (record-id (default-to u0 (map-get? record-counters channel-key)))
        (current-height stacks-block-height)
    )
        ;; Validate total revenue is greater than zero
        (asserts! (> total-revenue u0) err-invalid-input)
        
        ;; Transfer earnings to partner
        (try! (stx-transfer? partner-earnings tx-sender (get partner-wallet channel-info)))
        
        ;; Transfer platform commission
        (try! (stx-transfer? platform-cut tx-sender platform-owner))
        
        ;; Update revenue channel metrics
        (map-set revenue-channels channel-key
            (merge channel-info {
                channel-revenue: (+ (get channel-revenue channel-info) total-revenue),
                channel-payouts: (+ (get channel-payouts channel-info) partner-earnings)
            })
        )
        
        ;; Update partner account
        (match (map-get? partner-accounts (get partner-wallet channel-info))
            account-info (map-set partner-accounts (get partner-wallet channel-info)
                (merge account-info {
                    total-earnings: (+ (get total-earnings account-info) partner-earnings),
                    payout-count: (+ (get payout-count account-info) u1)
                })
            )
            false
        )
        
        ;; Record payout
        (map-set payout-records
            {channel-key: channel-key, record-id: record-id}
            {
                sender-wallet: tx-sender,
                recipient-wallet: recipient-wallet,
                total-revenue: total-revenue,
                final-payout: partner-earnings,
                block-number: current-height
            }
        )
        (map-set record-counters channel-key (+ record-id u1))
        
        (ok partner-earnings)
    )
)

;; Process revenue with distribution scheme
(define-public (process-scheme-revenue (channel-key principal) (scheme-id uint) (total-revenue uint) (recipient-wallet principal))
    (let (
        (scheme-info (unwrap! (map-get? distribution-schemes {channel-key: channel-key, scheme-id: scheme-id}) err-channel-not-found))
        (platform-cut (/ (* total-revenue (var-get platform-commission)) u10000))
        (record-id (default-to u0 (map-get? record-counters channel-key)))
        (current-height stacks-block-height)
        (partner-wallets (get partner-wallets scheme-info))
        (earnings-percentages (get earnings-percentages scheme-info))
    )
        ;; Validate scheme is active
        (asserts! (get scheme-status scheme-info) err-access-denied)
        (asserts! (> total-revenue u0) err-invalid-input)
        
        ;; Transfer platform commission
        (try! (stx-transfer? platform-cut tx-sender platform-owner))
        
        ;; Distribute to partners
        (try! (distribute-scheme-earnings tx-sender partner-wallets earnings-percentages total-revenue))
        
        ;; Record payout
        (map-set payout-records
            {channel-key: channel-key, record-id: record-id}
            {
                sender-wallet: tx-sender,
                recipient-wallet: recipient-wallet,
                total-revenue: total-revenue,
                final-payout: (- total-revenue platform-cut),
                block-number: current-height
            }
        )
        (map-set record-counters channel-key (+ record-id u1))
        
        (ok true)
    )
)

;; Helper function to distribute scheme earnings
(define-private (distribute-scheme-earnings (sender principal) (partner-wallets (list 10 principal)) (earnings-percentages (list 10 uint)) (total-amount uint))
    (let (
        (distribution-items (map build-distribution-item partner-wallets earnings-percentages))
    )
        (fold process-scheme-payout distribution-items (ok sender))
    )
)

;; Helper to build distribution item tuple
(define-private (build-distribution-item (partner principal) (earnings-percentage uint))
    { partner: partner, earnings-percentage: earnings-percentage }
)

;; Helper to process individual scheme payout
(define-private (process-scheme-payout (item { partner: principal, earnings-percentage: uint }) (sender-response (response principal uint)))
    (match sender-response
        sender (let (
            (payout-amount (/ (* u1000000 (get earnings-percentage item)) u10000))
        )
            (match (stx-transfer? payout-amount sender (get partner item))
                success (ok sender)
                error (err error)
            )
        )
        error (err error)
    )
)

;; Admin function to adjust platform commission
(define-public (adjust-platform-commission (new-commission uint))
    (begin
        (asserts! (is-eq tx-sender platform-owner) err-owner-only)
        (asserts! (<= new-commission u1000) err-invalid-input) ;; Max 10%
        (var-set platform-commission new-commission)
        (ok true)
    )
)

;; Deactivate distribution scheme
(define-public (deactivate-distribution-scheme (channel-key principal) (scheme-id uint))
    (let (
        (scheme-info (unwrap! (map-get? distribution-schemes {channel-key: channel-key, scheme-id: scheme-id}) err-channel-not-found))
    )
        (map-set distribution-schemes
            {channel-key: channel-key, scheme-id: scheme-id}
            (merge scheme-info { scheme-status: false })
        )
        (ok true)
    )
)

;; Initialize contract
(begin
    (map-set partner-accounts platform-owner {
        total-earnings: u0,
        payout-count: u0,
        account-status: true
    })
)