;; treasury-auction
;; Auction engine handling bids and settlements for treasury

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-AUCTION-NOT-FOUND (err u201))
(define-constant ERR-AUCTION-ENDED (err u202))
(define-constant ERR-AUCTION-NOT-ENDED (err u203))
(define-constant ERR-INVALID-BID (err u204))
(define-constant ERR-AUCTION-ACTIVE (err u205))
(define-constant ERR-ALREADY-SETTLED (err u206))
(define-constant ERR-NO-BIDS (err u207))
(define-constant ERR-INVALID-PARAMS (err u208))
(define-constant ERR-BID-TOO-LOW (err u209))

;; Data Variables
(define-data-var auction-nonce uint u0)
(define-data-var total-auctions uint u0)
(define-data-var minimum-bid-increment uint u100) ;; 1% increment

;; Data Maps
(define-map auctions
    uint
    {
        creator: principal,
        asset-description: (string-ascii 100),
        reserve-price: uint,
        start-block: uint,
        end-block: uint,
        highest-bid: uint,
        highest-bidder: (optional principal),
        total-bids: uint,
        is-settled: bool,
        is-cancelled: bool
    }
)

(define-map bids
    {auction-id: uint, bidder: principal}
    {
        amount: uint,
        timestamp: uint,
        is-refunded: bool
    }
)

(define-map user-auctions
    principal
    (list 50 uint)
)

(define-map auction-bid-history
    uint
    (list 100 {bidder: principal, amount: uint, timestamp: uint})
)

;; Read-only functions
(define-read-only (get-auction (auction-id uint))
    (map-get? auctions auction-id)
)

(define-read-only (get-bid (auction-id uint) (bidder principal))
    (map-get? bids {auction-id: auction-id, bidder: bidder})
)

(define-read-only (get-user-auctions (user principal))
    (default-to (list) (map-get? user-auctions user))
)

(define-read-only (get-total-auctions)
    (var-get total-auctions)
)

(define-read-only (get-minimum-bid-increment)
    (var-get minimum-bid-increment)
)

(define-read-only (is-auction-active (auction-id uint))
    (match (map-get? auctions auction-id)
        auction-data
            (and
                (>= stacks-block-height (get start-block auction-data))
                (< stacks-block-height (get end-block auction-data))
                (not (get is-settled auction-data))
                (not (get is-cancelled auction-data))
            )
        false
    )
)

(define-read-only (is-auction-ended (auction-id uint))
    (match (map-get? auctions auction-id)
        auction-data
            (>= stacks-block-height (get end-block auction-data))
        false
    )
)

(define-read-only (get-minimum-next-bid (auction-id uint))
    (match (map-get? auctions auction-id)
        auction-data
            (let
                (
                    (current-highest (get highest-bid auction-data))
                    (increment-amount (/ (* current-highest (var-get minimum-bid-increment)) u10000))
                )
                (if (is-eq current-highest u0)
                    (get reserve-price auction-data)
                    (+ current-highest increment-amount)
                )
            )
        u0
    )
)

(define-read-only (get-bid-history (auction-id uint))
    (default-to (list) (map-get? auction-bid-history auction-id))
)

;; Private functions
(define-private (add-to-user-auctions (user principal) (auction-id uint))
    (let
        (
            (current-list (default-to (list) (map-get? user-auctions user)))
        )
        (map-set user-auctions user (unwrap-panic (as-max-len? (append current-list auction-id) u50)))
    )
)

(define-private (add-to-bid-history (auction-id uint) (bidder principal) (amount uint))
    (let
        (
            (current-history (default-to (list) (map-get? auction-bid-history auction-id)))
            (new-entry {bidder: bidder, amount: amount, timestamp: stacks-block-height})
        )
        (map-set auction-bid-history auction-id
            (unwrap-panic (as-max-len? (append current-history new-entry) u100))
        )
    )
)

;; Public functions
(define-public (create-auction
    (asset-description (string-ascii 100))
    (reserve-price uint)
    (duration uint)
)
    (let
        (
            (auction-id (var-get auction-nonce))
            (creator tx-sender)
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height duration))
        )
        ;; Validate inputs
        (asserts! (> reserve-price u0) ERR-INVALID-PARAMS)
        (asserts! (> duration u0) ERR-INVALID-PARAMS)
        (asserts! (< duration u52560) ERR-INVALID-PARAMS) ;; Max ~1 year
        
        ;; Create auction
        (map-set auctions auction-id {
            creator: creator,
            asset-description: asset-description,
            reserve-price: reserve-price,
            start-block: start-block,
            end-block: end-block,
            highest-bid: u0,
            highest-bidder: none,
            total-bids: u0,
            is-settled: false,
            is-cancelled: false
        })
        
        ;; Update tracking
        (add-to-user-auctions creator auction-id)
        (var-set auction-nonce (+ auction-id u1))
        (var-set total-auctions (+ (var-get total-auctions) u1))
        
        (ok auction-id)
    )
)

(define-public (place-bid (auction-id uint) (bid-amount uint))
    (let
        (
            (bidder tx-sender)
            (auction-data (unwrap! (map-get? auctions auction-id) ERR-AUCTION-NOT-FOUND))
            (min-bid (get-minimum-next-bid auction-id))
        )
        ;; Validate auction state
        (asserts! (is-auction-active auction-id) ERR-AUCTION-ENDED)
        (asserts! (>= bid-amount min-bid) ERR-BID-TOO-LOW)
        (asserts! (>= bid-amount (get reserve-price auction-data)) ERR-BID-TOO-LOW)
        
        ;; Record bid
        (map-set bids
            {auction-id: auction-id, bidder: bidder}
            {
                amount: bid-amount,
                timestamp: stacks-block-height,
                is-refunded: false
            }
        )
        
        ;; Update auction with new highest bid
        (map-set auctions auction-id
            (merge auction-data {
                highest-bid: bid-amount,
                highest-bidder: (some bidder),
                total-bids: (+ (get total-bids auction-data) u1)
            })
        )
        
        ;; Add to bid history
        (add-to-bid-history auction-id bidder bid-amount)
        
        (ok true)
    )
)

(define-public (settle-auction (auction-id uint))
    (let
        (
            (auction-data (unwrap! (map-get? auctions auction-id) ERR-AUCTION-NOT-FOUND))
            (settler tx-sender)
        )
        ;; Validate settlement conditions
        (asserts! (is-auction-ended auction-id) ERR-AUCTION-NOT-ENDED)
        (asserts! (not (get is-settled auction-data)) ERR-ALREADY-SETTLED)
        (asserts! (not (get is-cancelled auction-data)) ERR-INVALID-PARAMS)
        
        ;; Mark as settled
        (map-set auctions auction-id
            (merge auction-data {is-settled: true})
        )
        
        (ok {
            winner: (get highest-bidder auction-data),
            winning-bid: (get highest-bid auction-data)
        })
    )
)

(define-public (cancel-auction (auction-id uint))
    (let
        (
            (auction-data (unwrap! (map-get? auctions auction-id) ERR-AUCTION-NOT-FOUND))
        )
        ;; Only creator can cancel
        (asserts! (is-eq tx-sender (get creator auction-data)) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-auction-ended auction-id)) ERR-AUCTION-ENDED)
        (asserts! (not (get is-settled auction-data)) ERR-ALREADY-SETTLED)
        
        ;; Mark as cancelled
        (map-set auctions auction-id
            (merge auction-data {is-cancelled: true})
        )
        
        (ok true)
    )
)

(define-public (extend-auction (auction-id uint) (additional-blocks uint))
    (let
        (
            (auction-data (unwrap! (map-get? auctions auction-id) ERR-AUCTION-NOT-FOUND))
        )
        ;; Only creator can extend
        (asserts! (is-eq tx-sender (get creator auction-data)) ERR-NOT-AUTHORIZED)
        (asserts! (is-auction-active auction-id) ERR-AUCTION-ENDED)
        (asserts! (> additional-blocks u0) ERR-INVALID-PARAMS)
        
        ;; Update end block
        (map-set auctions auction-id
            (merge auction-data {
                end-block: (+ (get end-block auction-data) additional-blocks)
            })
        )
        
        (ok true)
    )
)

(define-public (update-minimum-increment (new-increment uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-increment u5000) ERR-INVALID-PARAMS) ;; Max 50%
        (var-set minimum-bid-increment new-increment)
        (ok true)
    )
)

