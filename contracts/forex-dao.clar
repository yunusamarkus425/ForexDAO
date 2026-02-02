;; ForexDAO - Decentralized Foreign Exchange Platform
;; A peer-to-peer foreign exchange smart contract enabling trustless currency swaps

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-UNAUTHORIZED (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-SWAP-NOT-ACTIVE (err u104))
(define-constant ERR-ALREADY-ACCEPTED (err u105))
(define-constant ERR-INSUFFICIENT-FUNDS (err u106))
(define-constant ERR-SWAP-EXPIRED (err u107))
(define-constant ERR-ALREADY-VOTED (err u108))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u109))
(define-constant ERR-INVALID-CURRENCY (err u110))

;; Platform fee (0.1% = 1000 basis points out of 1,000,000)
(define-data-var platform-fee uint u1000)
(define-data-var fee-recipient principal CONTRACT-OWNER)

;; Swap offer counter
(define-data-var swap-counter uint u0)

;; Governance proposal counter
(define-data-var proposal-counter uint u0)

;; Data Maps

;; Swap offers storage
(define-map swap-offers
  uint
  {
    creator: principal,
    from-amount: uint,
    to-amount: uint,
    from-currency: (string-ascii 10),
    to-currency: (string-ascii 10),
    status: (string-ascii 20),
    acceptor: (optional principal),
    created-at: uint,
    expires-at: uint,
    min-reputation: uint
  }
)

;; Active swap executions
(define-map swap-executions
  uint
  {
    offer-id: uint,
    creator: principal,
    acceptor: principal,
    from-amount-escrowed: uint,
    to-amount-escrowed: uint,
    status: (string-ascii 20),
    created-at: uint
  }
)

;; User balances for different currencies
(define-map user-balances
  { user: principal, currency: (string-ascii 10) }
  uint
)

;; User reputation scores
(define-map user-reputation
  principal
  {
    score: uint,
    completed-swaps: uint,
    total-volume: uint,
    last-updated: uint
  }
)

;; Governance proposals
(define-map governance-proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposal-type: (string-ascii 50),
    new-value: uint,
    votes-for: uint,
    votes-against: uint,
    status: (string-ascii 20),
    created-at: uint,
    voting-ends-at: uint
  }
)

;; User votes on proposals
(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voting-power: uint }
)

;; Platform statistics
(define-map platform-stats
  (string-ascii 20)
  uint
)

;; Private Helper Functions

;; Get current block height
(define-private (get-block-height)
  stacks-block-height
)

;; Calculate platform fee
(define-private (calculate-fee (amount uint))
  (/ (* amount (var-get platform-fee)) u1000000)
)

;; Check if swap offer is expired
(define-private (is-swap-expired (expires-at uint))
  (> (get-block-height) expires-at)
)

;; Update user reputation after successful swap
(define-private (update-reputation (user principal) (volume uint))
  (let (
    (current-rep (default-to 
      { score: u100, completed-swaps: u0, total-volume: u0, last-updated: u0 }
      (map-get? user-reputation user)
    ))
  )
    (map-set user-reputation user
      {
        score: (+ (get score current-rep) u10),
        completed-swaps: (+ (get completed-swaps current-rep) u1),
        total-volume: (+ (get total-volume current-rep) volume),
        last-updated: (get-block-height)
      }
    )
  )
)

;; Validate currency code
(define-private (is-valid-currency (currency (string-ascii 10)))
  (or 
    (is-eq currency "USD")
    (or (is-eq currency "EUR")
    (or (is-eq currency "GBP")
    (or (is-eq currency "JPY")
    (or (is-eq currency "CHF")
    (or (is-eq currency "CAD")
    (or (is-eq currency "AUD")
    (or (is-eq currency "CNY")
    (or (is-eq currency "BTC")
        (is-eq currency "STX"))
    ))))))))
)

;; Public Functions

;; Create a new swap offer
(define-public (create-swap-offer 
  (from-amount uint) 
  (to-amount uint) 
  (from-currency (string-ascii 10)) 
  (to-currency (string-ascii 10))
  (expires-in-blocks uint)
)
  (let (
    (offer-id (+ (var-get swap-counter) u1))
    (expires-at (+ (get-block-height) expires-in-blocks))
  )
    (asserts! (> from-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (> to-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-currency from-currency) ERR-INVALID-CURRENCY)
    (asserts! (is-valid-currency to-currency) ERR-INVALID-CURRENCY)
    (asserts! (not (is-eq from-currency to-currency)) ERR-INVALID-CURRENCY)
    (asserts! (> expires-in-blocks u0) ERR-INVALID-AMOUNT)
    
    ;; Store the swap offer
    (map-set swap-offers offer-id
      {
        creator: tx-sender,
        from-amount: from-amount,
        to-amount: to-amount,
        from-currency: from-currency,
        to-currency: to-currency,
        status: "active",
        acceptor: none,
        created-at: (get-block-height),
        expires-at: expires-at,
        min-reputation: u50
      }
    )
    
    ;; Update counter
    (var-set swap-counter offer-id)
    
    ;; Update platform stats
    (map-set platform-stats "total-offers" 
      (+ (default-to u0 (map-get? platform-stats "total-offers")) u1)
    )
    
    (ok offer-id)
  )
)

;; Accept a swap offer
(define-public (accept-swap-offer (offer-id uint))
  (let (
    (offer (unwrap! (map-get? swap-offers offer-id) ERR-NOT-FOUND))
    (acceptor-rep (default-to 
      { score: u100, completed-swaps: u0, total-volume: u0, last-updated: u0 }
      (map-get? user-reputation tx-sender)
    ))
  )
    (asserts! (is-eq (get status offer) "active") ERR-SWAP-NOT-ACTIVE)
    (asserts! (not (is-swap-expired (get expires-at offer))) ERR-SWAP-EXPIRED)
    (asserts! (not (is-eq tx-sender (get creator offer))) ERR-UNAUTHORIZED)
    (asserts! (>= (get score acceptor-rep) (get min-reputation offer)) ERR-UNAUTHORIZED)
    
    ;; Update offer with acceptor
    (map-set swap-offers offer-id
      (merge offer { 
        status: "accepted", 
        acceptor: (some tx-sender) 
      })
    )
    
    (ok true)
  )
)

;; Execute a swap (with escrow)
(define-public (execute-swap (offer-id uint))
  (let (
    (offer (unwrap! (map-get? swap-offers offer-id) ERR-NOT-FOUND))
    (execution-id offer-id) ;; Using offer-id as execution-id for simplicity
    (platform-fee-amount (calculate-fee (get from-amount offer)))
  )
    (asserts! (is-eq (get status offer) "accepted") ERR-SWAP-NOT-ACTIVE)
    (asserts! (not (is-none (get acceptor offer))) ERR-UNAUTHORIZED)
    
    (let (
      (acceptor (unwrap! (get acceptor offer) ERR-UNAUTHORIZED))
      (creator (get creator offer))
    )
      ;; Verify caller is either creator or acceptor
      (asserts! (or (is-eq tx-sender creator) (is-eq tx-sender acceptor)) ERR-UNAUTHORIZED)
      
      ;; Create swap execution record
      (map-set swap-executions execution-id
        {
          offer-id: offer-id,
          creator: creator,
          acceptor: acceptor,
          from-amount-escrowed: (get from-amount offer),
          to-amount-escrowed: (get to-amount offer),
          status: "executing",
          created-at: (get-block-height)
        }
      )
      
      ;; Update offer status
      (map-set swap-offers offer-id
        (merge offer { status: "executing" })
      )
      
      ;; Update user reputations
      (update-reputation creator (get from-amount offer))
      (update-reputation acceptor (get to-amount offer))
      
      ;; Update platform stats
      (map-set platform-stats "total-volume" 
        (+ (default-to u0 (map-get? platform-stats "total-volume")) (get from-amount offer))
      )
      
      (map-set platform-stats "completed-swaps" 
        (+ (default-to u0 (map-get? platform-stats "completed-swaps")) u1)
      )
      
      (ok execution-id)
    )
  )
)

;; Complete a swap execution
(define-public (complete-swap (execution-id uint))
  (let (
    (execution (unwrap! (map-get? swap-executions execution-id) ERR-NOT-FOUND))
  )
    (asserts! (is-eq (get status execution) "executing") ERR-SWAP-NOT-ACTIVE)
    (asserts! (or 
      (is-eq tx-sender (get creator execution)) 
      (is-eq tx-sender (get acceptor execution))
    ) ERR-UNAUTHORIZED)
    
    ;; Update execution status
    (map-set swap-executions execution-id
      (merge execution { status: "completed" })
    )
    
    ;; Update offer status
    (match (map-get? swap-offers (get offer-id execution))
      offer (map-set swap-offers (get offer-id execution)
        (merge offer { status: "completed" })
      )
      false
    )
    
    (ok true)
  )
)

;; Cancel a swap offer (only creator can cancel)
(define-public (cancel-swap-offer (offer-id uint))
  (let (
    (offer (unwrap! (map-get? swap-offers offer-id) ERR-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get creator offer)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status offer) "active") ERR-SWAP-NOT-ACTIVE)
    
    ;; Update offer status
    (map-set swap-offers offer-id
      (merge offer { status: "cancelled" })
    )
    
    (ok true)
  )
)

;; Deposit currency (for demo purposes - in real implementation would integrate with token contracts)
(define-public (deposit-currency (currency (string-ascii 10)) (amount uint))
  (begin
    (asserts! (is-valid-currency currency) ERR-INVALID-CURRENCY)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    (let (
      (current-balance (default-to u0 
        (map-get? user-balances { user: tx-sender, currency: currency })
      ))
    )
      (map-set user-balances { user: tx-sender, currency: currency }
        (+ current-balance amount)
      )
      
      (ok true)
    )
  )
)

;; Create governance proposal
(define-public (create-governance-proposal 
  (title (string-ascii 100)) 
  (description (string-ascii 500))
  (proposal-type (string-ascii 50))
  (new-value uint)
)
  (let (
    (proposal-id (+ (var-get proposal-counter) u1))
    (voting-period u1440) ;; ~10 days in blocks
  )
    (map-set governance-proposals proposal-id
      {
        proposer: tx-sender,
        title: title,
        description: description,
        proposal-type: proposal-type,
        new-value: new-value,
        votes-for: u0,
        votes-against: u0,
        status: "active",
        created-at: (get-block-height),
        voting-ends-at: (+ (get-block-height) voting-period)
      }
    )
    
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

;; Vote on governance proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let (
    (proposal (unwrap! (map-get? governance-proposals proposal-id) ERR-NOT-FOUND))
    (user-rep (default-to 
      { score: u100, completed-swaps: u0, total-volume: u0, last-updated: u0 }
      (map-get? user-reputation tx-sender)
    ))
    (voting-power (get score user-rep))
  )
    (asserts! (is-eq (get status proposal) "active") ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (<= (get-block-height) (get voting-ends-at proposal)) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (is-none (map-get? proposal-votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)
    
    ;; Record vote
    (map-set proposal-votes { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-for, voting-power: voting-power }
    )
    
    ;; Update proposal vote counts
    (if vote-for
      (map-set governance-proposals proposal-id
        (merge proposal { votes-for: (+ (get votes-for proposal) voting-power) })
      )
      (map-set governance-proposals proposal-id
        (merge proposal { votes-against: (+ (get votes-against proposal) voting-power) })
      )
    )
    
    (ok true)
  )
)

;; Read-only functions for data access

;; Get swap offer details
(define-read-only (get-swap-offer (offer-id uint))
  (map-get? swap-offers offer-id)
)

;; Get swap execution details
(define-read-only (get-swap-execution (execution-id uint))
  (map-get? swap-executions execution-id)
)

;; Get user balance for a currency
(define-read-only (get-user-balance (user principal) (currency (string-ascii 10)))
  (default-to u0 (map-get? user-balances { user: user, currency: currency }))
)

;; Get user reputation
(define-read-only (get-user-reputation (user principal))
  (default-to 
    { score: u100, completed-swaps: u0, total-volume: u0, last-updated: u0 }
    (map-get? user-reputation user)
  )
)

;; Get governance proposal
(define-read-only (get-governance-proposal (proposal-id uint))
  (map-get? governance-proposals proposal-id)
)

;; Get platform statistics
(define-read-only (get-platform-stats (stat-key (string-ascii 20)))
  (default-to u0 (map-get? platform-stats stat-key))
)

;; Get current platform fee
(define-read-only (get-platform-fee)
  (var-get platform-fee)
)

;; Get total number of swap offers
(define-read-only (get-swap-counter)
  (var-get swap-counter)
)

;; Get total number of proposals
(define-read-only (get-proposal-counter)
  (var-get proposal-counter)
)

;; Admin functions (only contract owner)

;; Update platform fee (through governance or admin)
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (asserts! (<= new-fee u50000) ERR-INVALID-AMOUNT) ;; Max 5% fee
    (var-set platform-fee new-fee)
    (ok true)
  )
)

;; Emergency pause function
(define-public (emergency-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    ;; Implementation would add pause functionality
    (ok true)
  )
)

;; Get contract version
(define-read-only (get-contract-version)
  "1.0.0"
)

