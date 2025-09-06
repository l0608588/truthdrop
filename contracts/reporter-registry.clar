;; Reporter Registry Contract - Manages verified reporters for journalism funding
;; This contract handles reporter verification, profiles, and funding goals

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_REPORTER_NOT_FOUND (err u101))
(define-constant ERR_REPORTER_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_REPORTER_DATA (err u103))
(define-constant ERR_VERIFICATION_FAILED (err u104))
(define-constant ERR_INSUFFICIENT_FUNDS (err u105))
(define-constant ERR_FUNDING_GOAL_NOT_MET (err u106))
(define-constant ERR_INVALID_AMOUNT (err u107))
(define-constant MAX_STRING_LENGTH u200)
(define-constant MIN_FUNDING_GOAL u1000000) ;; 1 STX in microSTX
(define-constant VERIFICATION_DEPOSIT u500000) ;; 0.5 STX deposit required

;; Data structures
(define-map reporters
    principal
    {
        name: (string-ascii 100),
        bio: (string-ascii 500),
        contact-info: (string-ascii 200),
        credentials: (string-ascii 300),
        verification-status: bool,
        registration-block: uint,
        funding-goal: uint,
        total-funded: uint,
        active: bool,
        reputation-score: uint
    }
)

(define-map reporter-verifiers
    principal
    bool
)

(define-map funding-records
    { reporter: principal, funder: principal }
    { amount: uint, block-height: uint }
)

;; Data variables
(define-data-var total-reporters uint u0)
(define-data-var total-verified-reporters uint u0)
(define-data-var contract-balance uint u0)

;; Authorization functions
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (is-authorized-verifier (verifier principal))
    (default-to false (map-get? reporter-verifiers verifier))
)

;; Validation functions
(define-private (validate-string (str (string-ascii 500)) (max-len uint))
    (and 
        (> (len str) u0)
        (<= (len str) max-len)
    )
)

(define-private (validate-funding-goal (goal uint))
    (>= goal MIN_FUNDING_GOAL)
)

(define-private (validate-reporter-data (name (string-ascii 100)) (bio (string-ascii 500)) (contact (string-ascii 200)) (credentials (string-ascii 300)) (goal uint))
    (and
        (validate-string name u100)
        (validate-string bio u500)
        (validate-string contact u200)
        (validate-string credentials u300)
        (validate-funding-goal goal)
    )
)

;; Public functions for reporter management
(define-public (register-reporter 
    (name (string-ascii 100))
    (bio (string-ascii 500))
    (contact-info (string-ascii 200))
    (credentials (string-ascii 300))
    (funding-goal uint)
)
    (let
        (
            (reporter tx-sender)
            (current-block stacks-block-height)
        )
        (asserts! (validate-reporter-data name bio contact-info credentials funding-goal) ERR_INVALID_REPORTER_DATA)
        (asserts! (is-none (map-get? reporters reporter)) ERR_REPORTER_ALREADY_EXISTS)
        
        ;; Transfer verification deposit
        (try! (stx-transfer? VERIFICATION_DEPOSIT tx-sender (as-contract tx-sender)))
        
        ;; Store reporter data
        (map-set reporters reporter
            {
                name: name,
                bio: bio,
                contact-info: contact-info,
                credentials: credentials,
                verification-status: false,
                registration-block: current-block,
                funding-goal: funding-goal,
                total-funded: u0,
                active: true,
                reputation-score: u50
            }
        )
        
        ;; Update counters
        (var-set total-reporters (+ (var-get total-reporters) u1))
        (var-set contract-balance (+ (var-get contract-balance) VERIFICATION_DEPOSIT))
        
        (ok true)
    )
)

(define-public (verify-reporter (reporter principal) (approved bool))
    (let
        (
            (reporter-data (unwrap! (map-get? reporters reporter) ERR_REPORTER_NOT_FOUND))
            (current-verified-count (var-get total-verified-reporters))
        )
        (asserts! (or (is-contract-owner) (is-authorized-verifier tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (get active reporter-data) ERR_REPORTER_NOT_FOUND)
        
        ;; Update verification status
        (map-set reporters reporter
            (merge reporter-data { 
                verification-status: approved,
                reputation-score: (if approved u75 u25)
            })
        )
        
        ;; Update verified reporter count
        (if approved
            (var-set total-verified-reporters (+ current-verified-count u1))
            (var-set total-verified-reporters (if (> current-verified-count u0) (- current-verified-count u1) u0))
        )
        
        ;; Return deposit if approved
        (if approved
            (try! (as-contract (stx-transfer? VERIFICATION_DEPOSIT tx-sender reporter)))
            true
        )
        
        (ok approved)
    )
)

(define-public (update-reporter-profile
    (name (string-ascii 100))
    (bio (string-ascii 500))
    (contact-info (string-ascii 200))
    (funding-goal uint)
)
    (let
        (
            (reporter tx-sender)
            (reporter-data (unwrap! (map-get? reporters reporter) ERR_REPORTER_NOT_FOUND))
        )
        (asserts! (get active reporter-data) ERR_REPORTER_NOT_FOUND)
        (asserts! (validate-reporter-data name bio contact-info (get credentials reporter-data) funding-goal) ERR_INVALID_REPORTER_DATA)
        
        (map-set reporters reporter
            (merge reporter-data {
                name: name,
                bio: bio,
                contact-info: contact-info,
                funding-goal: funding-goal
            })
        )
        
        (ok true)
    )
)

(define-public (deactivate-reporter)
    (let
        (
            (reporter tx-sender)
            (reporter-data (unwrap! (map-get? reporters reporter) ERR_REPORTER_NOT_FOUND))
        )
        (asserts! (get active reporter-data) ERR_REPORTER_NOT_FOUND)
        
        (map-set reporters reporter
            (merge reporter-data { active: false })
        )
        
        (ok true)
    )
)

(define-public (record-funding (reporter principal) (amount uint))
    (let
        (
            (funder tx-sender)
            (reporter-data (unwrap! (map-get? reporters reporter) ERR_REPORTER_NOT_FOUND))
            (current-funded (get total-funded reporter-data))
            (new-total (+ current-funded amount))
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (get active reporter-data) ERR_REPORTER_NOT_FOUND)
        (asserts! (get verification-status reporter-data) ERR_VERIFICATION_FAILED)
        
        ;; Record the funding transaction
        (map-set funding-records
            { reporter: reporter, funder: funder }
            { amount: amount, block-height: stacks-block-height }
        )
        
        ;; Update reporter's total funded amount
        (map-set reporters reporter
            (merge reporter-data {
                total-funded: new-total,
                reputation-score: (if (> (+ (get reputation-score reporter-data) u5) u100) u100 (+ (get reputation-score reporter-data) u5))
            })
        )
        
        (ok new-total)
    )
)

;; Administrative functions
(define-public (add-verifier (verifier principal))
    (begin
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        (map-set reporter-verifiers verifier true)
        (ok true)
    )
)

(define-public (remove-verifier (verifier principal))
    (begin
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        (map-delete reporter-verifiers verifier)
        (ok true)
    )
)

(define-public (withdraw-contract-balance (amount uint))
    (begin
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        (asserts! (<= amount (var-get contract-balance)) ERR_INSUFFICIENT_FUNDS)
        
        (try! (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER)))
        (var-set contract-balance (- (var-get contract-balance) amount))
        
        (ok amount)
    )
)

;; Read-only functions
(define-read-only (get-reporter (reporter principal))
    (map-get? reporters reporter)
)

(define-read-only (get-reporter-stats (reporter principal))
    (match (map-get? reporters reporter)
        reporter-data
        (ok {
            verified: (get verification-status reporter-data),
            active: (get active reporter-data),
            funding-goal: (get funding-goal reporter-data),
            total-funded: (get total-funded reporter-data),
            funding-percentage: (/ (* (get total-funded reporter-data) u100) (get funding-goal reporter-data)),
            reputation-score: (get reputation-score reporter-data)
        })
        ERR_REPORTER_NOT_FOUND
    )
)

(define-read-only (is-reporter-verified (reporter principal))
    (match (map-get? reporters reporter)
        reporter-data (get verification-status reporter-data)
        false
    )
)

(define-read-only (get-funding-record (reporter principal) (funder principal))
    (map-get? funding-records { reporter: reporter, funder: funder })
)

(define-read-only (get-contract-stats)
    (ok {
        total-reporters: (var-get total-reporters),
        total-verified-reporters: (var-get total-verified-reporters),
        contract-balance: (var-get contract-balance),
        verification-deposit: VERIFICATION_DEPOSIT,
        min-funding-goal: MIN_FUNDING_GOAL
    })
)

(define-read-only (is-verifier (verifier principal))
    (default-to false (map-get? reporter-verifiers verifier))
)

(define-read-only (get-contract-owner)
    CONTRACT_OWNER
)
