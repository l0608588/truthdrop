;; Journalism Fund Contract - NFT-based funding mechanism for verified reporters
;; This contract manages NFT minting, fund distribution, and campaign tracking

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_REPORTER_NOT_FOUND (err u201))
(define-constant ERR_CAMPAIGN_NOT_FOUND (err u202))
(define-constant ERR_CAMPAIGN_ALREADY_EXISTS (err u203))
(define-constant ERR_CAMPAIGN_INACTIVE (err u204))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u205))
(define-constant ERR_INVALID_AMOUNT (err u206))
(define-constant ERR_CAMPAIGN_ENDED (err u207))
(define-constant ERR_WITHDRAWAL_FAILED (err u208))
(define-constant ERR_NFT_MINT_FAILED (err u209))
(define-constant ERR_INVALID_CAMPAIGN_DATA (err u210))
(define-constant ERR_CAMPAIGN_GOAL_REACHED (err u211))

;; NFT and funding constants
(define-constant MIN_NFT_PRICE u100000) ;; 0.1 STX minimum
(define-constant MAX_NFT_PRICE u10000000) ;; 10 STX maximum
(define-constant PLATFORM_FEE_RATE u5) ;; 5% platform fee
(define-constant MIN_CAMPAIGN_DURATION u144) ;; ~1 day in blocks
(define-constant MAX_CAMPAIGN_DURATION u14400) ;; ~100 days in blocks
(define-constant MAX_CAMPAIGN_TITLE_LENGTH u100)
(define-constant MAX_CAMPAIGN_DESCRIPTION_LENGTH u1000)

;; NFT Token Definition
(define-non-fungible-token journalism-support-nft uint)

;; Data structures
(define-map funding-campaigns
    uint ;; campaign-id
    {
        reporter: principal,
        title: (string-ascii 100),
        description: (string-ascii 1000),
        funding-goal: uint,
        current-funding: uint,
        nft-price: uint,
        start-block: uint,
        end-block: uint,
        active: bool,
        nfts-minted: uint,
        max-nfts: uint
    }
)

(define-map nft-metadata
    uint ;; nft-id
    {
        campaign-id: uint,
        supporter: principal,
        support-amount: uint,
        mint-block: uint,
        message: (string-ascii 200)
    }
)

(define-map reporter-campaigns
    principal ;; reporter
    (list 50 uint) ;; campaign-ids
)

(define-map supporter-nfts
    principal ;; supporter
    (list 100 uint) ;; nft-ids
)

(define-map campaign-supporters
    uint ;; campaign-id
    (list 1000 principal) ;; supporters list
)

;; Data variables
(define-data-var next-campaign-id uint u1)
(define-data-var next-nft-id uint u1)
(define-data-var total-campaigns uint u0)
(define-data-var total-funding-raised uint u0)
(define-data-var platform-balance uint u0)

;; Authorization and validation functions
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (validate-campaign-data (title (string-ascii 100)) (description (string-ascii 1000)) (goal uint) (nft-price uint) (duration uint))
    (and
        (> (len title) u0)
        (<= (len title) MAX_CAMPAIGN_TITLE_LENGTH)
        (> (len description) u0)
        (<= (len description) MAX_CAMPAIGN_DESCRIPTION_LENGTH)
        (>= goal MIN_NFT_PRICE)
        (>= nft-price MIN_NFT_PRICE)
        (<= nft-price MAX_NFT_PRICE)
        (>= duration MIN_CAMPAIGN_DURATION)
        (<= duration MAX_CAMPAIGN_DURATION)
    )
)

(define-private (is-campaign-active (campaign-id uint))
    (match (map-get? funding-campaigns campaign-id)
        campaign
        (and 
            (get active campaign)
            (<= stacks-block-height (get end-block campaign))
            (< (get current-funding campaign) (get funding-goal campaign))
        )
        false
    )
)

(define-private (calculate-platform-fee (amount uint))
    (/ (* amount PLATFORM_FEE_RATE) u100)
)

(define-private (calculate-reporter-amount (amount uint))
    (- amount (calculate-platform-fee amount))
)

;; NFT URI function
(define-read-only (get-token-uri (nft-id uint))
    (ok (some (concat "https://truthdrop.io/nft/" (int-to-ascii nft-id))))
)

;; Public functions for campaign management
(define-public (create-campaign
    (title (string-ascii 100))
    (description (string-ascii 1000))
    (funding-goal uint)
    (nft-price uint)
    (duration uint)
)
    (let
        (
            (campaign-id (var-get next-campaign-id))
            (reporter tx-sender)
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height duration))
            (max-nfts (/ funding-goal nft-price))
        )
        (asserts! (validate-campaign-data title description funding-goal nft-price duration) ERR_INVALID_CAMPAIGN_DATA)
        
        ;; Store campaign data
        (map-set funding-campaigns campaign-id
            {
                reporter: reporter,
                title: title,
                description: description,
                funding-goal: funding-goal,
                current-funding: u0,
                nft-price: nft-price,
                start-block: start-block,
                end-block: end-block,
                active: true,
                nfts-minted: u0,
                max-nfts: max-nfts
            }
        )
        
        ;; Update reporter's campaign list
        (map-set reporter-campaigns reporter
            (unwrap-panic (as-max-len? (append (default-to (list) (map-get? reporter-campaigns reporter)) campaign-id) u50))
        )
        
        ;; Update counters
        (var-set next-campaign-id (+ campaign-id u1))
        (var-set total-campaigns (+ (var-get total-campaigns) u1))
        
        (ok campaign-id)
    )
)

(define-public (support-campaign-with-nft
    (campaign-id uint)
    (message (string-ascii 200))
)
    (let
        (
            (campaign (unwrap! (map-get? funding-campaigns campaign-id) ERR_CAMPAIGN_NOT_FOUND))
            (nft-price (get nft-price campaign))
            (supporter tx-sender)
            (nft-id (var-get next-nft-id))
            (current-funding (get current-funding campaign))
            (new-funding (+ current-funding nft-price))
            (platform-fee (calculate-platform-fee nft-price))
            (reporter-amount (calculate-reporter-amount nft-price))
        )
        (asserts! (is-campaign-active campaign-id) ERR_CAMPAIGN_INACTIVE)
        (asserts! (< (get nfts-minted campaign) (get max-nfts campaign)) ERR_CAMPAIGN_GOAL_REACHED)
        
        ;; Transfer payment
        (try! (stx-transfer? nft-price supporter (as-contract tx-sender)))
        
        ;; Mint NFT to supporter
        (try! (nft-mint? journalism-support-nft nft-id supporter))
        
        ;; Store NFT metadata
        (map-set nft-metadata nft-id
            {
                campaign-id: campaign-id,
                supporter: supporter,
                support-amount: nft-price,
                mint-block: stacks-block-height,
                message: message
            }
        )
        
        ;; Update campaign data
        (map-set funding-campaigns campaign-id
            (merge campaign {
                current-funding: new-funding,
                nfts-minted: (+ (get nfts-minted campaign) u1)
            })
        )
        
        ;; Update supporter's NFT list
        (map-set supporter-nfts supporter
            (unwrap-panic (as-max-len? (append (default-to (list) (map-get? supporter-nfts supporter)) nft-id) u100))
        )
        
        ;; Update campaign supporters list
        (map-set campaign-supporters campaign-id
            (unwrap-panic (as-max-len? (append (default-to (list) (map-get? campaign-supporters campaign-id)) supporter) u1000))
        )
        
        ;; Transfer funds to reporter (minus platform fee)
        (try! (as-contract (stx-transfer? reporter-amount tx-sender (get reporter campaign))))
        
        ;; Update platform balance and total funding
        (var-set platform-balance (+ (var-get platform-balance) platform-fee))
        (var-set total-funding-raised (+ (var-get total-funding-raised) nft-price))
        (var-set next-nft-id (+ nft-id u1))
        
        (ok nft-id)
    )
)

(define-public (end-campaign (campaign-id uint))
    (let
        (
            (campaign (unwrap! (map-get? funding-campaigns campaign-id) ERR_CAMPAIGN_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (get reporter campaign)) ERR_UNAUTHORIZED)
        (asserts! (get active campaign) ERR_CAMPAIGN_INACTIVE)
        
        ;; Mark campaign as inactive
        (map-set funding-campaigns campaign-id
            (merge campaign { active: false })
        )
        
        (ok true)
    )
)

(define-public (update-campaign
    (campaign-id uint)
    (title (string-ascii 100))
    (description (string-ascii 1000))
)
    (let
        (
            (campaign (unwrap! (map-get? funding-campaigns campaign-id) ERR_CAMPAIGN_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (get reporter campaign)) ERR_UNAUTHORIZED)
        (asserts! (get active campaign) ERR_CAMPAIGN_INACTIVE)
        (asserts! (and (> (len title) u0) (> (len description) u0)) ERR_INVALID_CAMPAIGN_DATA)
        
        ;; Update campaign data
        (map-set funding-campaigns campaign-id
            (merge campaign {
                title: title,
                description: description
            })
        )
        
        (ok true)
    )
)

;; Administrative functions
(define-public (withdraw-platform-fees (amount uint))
    (begin
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        (asserts! (<= amount (var-get platform-balance)) ERR_INSUFFICIENT_PAYMENT)
        
        (try! (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER)))
        (var-set platform-balance (- (var-get platform-balance) amount))
        
        (ok amount)
    )
)

(define-public (emergency-pause-campaign (campaign-id uint))
    (let
        (
            (campaign (unwrap! (map-get? funding-campaigns campaign-id) ERR_CAMPAIGN_NOT_FOUND))
        )
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        
        (map-set funding-campaigns campaign-id
            (merge campaign { active: false })
        )
        
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-campaign (campaign-id uint))
    (map-get? funding-campaigns campaign-id)
)

(define-read-only (get-campaign-stats (campaign-id uint))
    (match (map-get? funding-campaigns campaign-id)
        campaign
        (ok {
            funding-progress: (/ (* (get current-funding campaign) u100) (get funding-goal campaign)),
            nfts-available: (- (get max-nfts campaign) (get nfts-minted campaign)),
            days-remaining: (if (> (get end-block campaign) stacks-block-height) 
                             (/ (- (get end-block campaign) stacks-block-height) u144)
                             u0),
            is-active: (is-campaign-active campaign-id),
            supporter-count: (len (default-to (list) (map-get? campaign-supporters campaign-id)))
        })
        ERR_CAMPAIGN_NOT_FOUND
    )
)

(define-read-only (get-nft-info (nft-id uint))
    (map-get? nft-metadata nft-id)
)

(define-read-only (get-reporter-campaigns (reporter principal))
    (default-to (list) (map-get? reporter-campaigns reporter))
)

(define-read-only (get-supporter-nfts (supporter principal))
    (default-to (list) (map-get? supporter-nfts supporter))
)

(define-read-only (get-campaign-supporters (campaign-id uint))
    (default-to (list) (map-get? campaign-supporters campaign-id))
)

(define-read-only (get-platform-stats)
    (ok {
        total-campaigns: (var-get total-campaigns),
        total-funding-raised: (var-get total-funding-raised),
        platform-balance: (var-get platform-balance),
        next-campaign-id: (var-get next-campaign-id),
        next-nft-id: (var-get next-nft-id),
        platform-fee-rate: PLATFORM_FEE_RATE
    })
)

(define-read-only (get-nft-owner (nft-id uint))
    (nft-get-owner? journalism-support-nft nft-id)
)

(define-read-only (get-contract-owner)
    CONTRACT_OWNER
)
