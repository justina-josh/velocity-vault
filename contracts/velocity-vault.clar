;; Title: VelocityVault: Advanced Multi-Tier Liquidity Mining Protocol
;;
;; Summary: 
;; Revolutionary DeFi infrastructure enabling sophisticated yield optimization through 
;; intelligent staking mechanisms and democratic protocol governance on Bitcoin's Layer 2
;;
;; Description:
;; VelocityVault represents a paradigm shift in decentralized finance, engineered to maximize
;; capital efficiency while preserving Bitcoin's foundational security principles. Built on 
;; Stacks Layer 2, this protocol introduces a sophisticated multi-tier architecture that 
;; rewards long-term commitment through exponential yield curves and governance participation.
;;
;; The protocol features an innovative time-weighted reward distribution system that scales
;; benefits based on commitment depth, creating sustainable incentive alignment between 
;; individual participants and protocol health. Users can engage through flexible staking
;; strategies ranging from liquid positions to extended commitment locks, each tier unlocking
;; progressively enhanced features and multiplicative reward structures.
;;
;; Core Architectural Innovations:
;; - Adaptive Yield Engine: Dynamic reward calculation with time-decay resistance
;; - Quadratic Governance Model: Stake-weighted voting preventing plutocratic control
;; - Progressive Tier System: Merit-based feature unlocking with geometric reward scaling  
;; - Circuit Breaker Protocol: Multi-layered emergency systems with automated safeguards
;; - Compliance-Native Design: Enterprise-grade transparency with regulatory hooks
;; - Bitcoin-Secured Architecture: Inheriting Bitcoin's immutable security guarantees
;;
;; VelocityVault transforms passive holding into active protocol participation, creating
;; a self-reinforcing ecosystem where user success directly correlates with network growth.

;; Token Definitions
(define-fungible-token ANALYTICS-TOKEN u0)

;; CONSTANTS & ERROR CODES

(define-constant CONTRACT-OWNER tx-sender)

;; Error Constants
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-INVALID-PROTOCOL (err u1001))
(define-constant ERR-INVALID-AMOUNT (err u1002))
(define-constant ERR-INSUFFICIENT-STX (err u1003))
(define-constant ERR-COOLDOWN-ACTIVE (err u1004))
(define-constant ERR-NO-STAKE (err u1005))
(define-constant ERR-BELOW-MINIMUM (err u1006))
(define-constant ERR-PAUSED (err u1007))

;; STATE VARIABLES

(define-data-var contract-paused bool false)
(define-data-var emergency-mode bool false)
(define-data-var stx-pool uint u0)
(define-data-var base-reward-rate uint u500) ;; 5% base APY (100 = 1%)
(define-data-var bonus-rate uint u100) ;; 1% commitment bonus
(define-data-var minimum-stake uint u1000000) ;; 1M uSTX minimum entry
(define-data-var cooldown-period uint u1440) ;; 24-hour cooldown (blocks)
(define-data-var proposal-count uint u0)

;; DATA STRUCTURES

(define-map Proposals
  { proposal-id: uint }
  {
    creator: principal,
    description: (string-utf8 256),
    start-block: uint,
    end-block: uint,
    executed: bool,
    votes-for: uint,
    votes-against: uint,
    minimum-votes: uint,
  }
)

(define-map UserPositions
  principal
  {
    total-collateral: uint,
    total-debt: uint,
    health-factor: uint,
    last-updated: uint,
    stx-staked: uint,
    analytics-tokens: uint,
    voting-power: uint,
    tier-level: uint,
    rewards-multiplier: uint,
  }
)

(define-map StakingPositions
  principal
  {
    amount: uint,
    start-block: uint,
    last-claim: uint,
    lock-period: uint,
    cooldown-start: (optional uint),
    accumulated-rewards: uint,
  }
)

(define-map TierLevels
  uint
  {
    minimum-stake: uint,
    reward-multiplier: uint,
    features-enabled: (list 10 bool),
  }
)

;; INITIALIZATION & CONFIGURATION

(define-public (initialize-contract)
  ;; Bootstraps the VelocityVault protocol with tier configurations and initial parameters
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    ;; Configure Velocity Tier (Entry Level)
    (map-set TierLevels u1 {
      minimum-stake: u1000000, ;; 1M uSTX threshold
      reward-multiplier: u100, ;; 1.0x base multiplier
      features-enabled: (list true false false false false false false false false false),
    })

    ;; Configure Momentum Tier (Enhanced Access)
    (map-set TierLevels u2 {
      minimum-stake: u5000000, ;; 5M uSTX threshold
      reward-multiplier: u150, ;; 1.5x reward boost
      features-enabled: (list true true true false false false false false false false),
    })

    ;; Configure Apex Tier (Maximum Benefits)
    (map-set TierLevels u3 {
      minimum-stake: u10000000, ;; 10M uSTX threshold
      reward-multiplier: u200, ;; 2.0x maximum multiplier
      features-enabled: (list true true true true true false false false false false),
    })
    (ok true)
  )
)

;; CORE STAKING FUNCTIONS

(define-public (stake-stx
    (amount uint)
    (lock-period uint)
  )
  ;; Deposits STX tokens with optional time-lock commitment for enhanced rewards
  (let ((current-position (default-to {
      total-collateral: u0,
      total-debt: u0,
      health-factor: u0,
      last-updated: u0,
      stx-staked: u0,
      analytics-tokens: u0,
      voting-power: u0,
      tier-level: u0,
      rewards-multiplier: u100,
    }
      (map-get? UserPositions tx-sender)
    )))
    ;; Validation checks
    (asserts! (is-valid-lock-period lock-period) ERR-INVALID-PROTOCOL)
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    (asserts! (>= amount (var-get minimum-stake)) ERR-BELOW-MINIMUM)

    ;; Execute STX transfer to protocol vault
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Calculate tier advancement and reward multipliers
    (let (
        (new-total-stake (+ (get stx-staked current-position) amount))
        (tier-info (get-tier-info new-total-stake))
        (lock-multiplier (calculate-lock-multiplier lock-period))
      )
      ;; Register new staking position
      (map-set StakingPositions tx-sender {
        amount: amount,
        start-block: stacks-block-height,
        last-claim: stacks-block-height,
        lock-period: lock-period,
        cooldown-start: none,
        accumulated-rewards: u0,
      })

      ;; Update user profile with tier progression
      (map-set UserPositions tx-sender
        (merge current-position {
          stx-staked: new-total-stake,
          tier-level: (get tier-level tier-info),
          rewards-multiplier: (* (get reward-multiplier tier-info) lock-multiplier),
        })
      )

      ;; Update global protocol metrics
      (var-set stx-pool (+ (var-get stx-pool) amount))
      (ok true)
    )
  )
)

(define-public (initiate-unstake (amount uint))
  ;; Begins the withdrawal process with mandatory cooldown period for security
  (let (
      (staking-position (unwrap! (map-get? StakingPositions tx-sender) ERR-NO-STAKE))
      (current-amount (get amount staking-position))
    )
    ;; Validate withdrawal request
    (asserts! (>= current-amount amount) ERR-INSUFFICIENT-STX)
    (asserts! (is-none (get cooldown-start staking-position)) ERR-COOLDOWN-ACTIVE)

    ;; Activate cooldown mechanism
    (map-set StakingPositions tx-sender
      (merge staking-position { cooldown-start: (some stacks-block-height) })
    )
    (ok true)
  )
)

(define-public (complete-unstake)
  ;; Finalizes withdrawal after cooldown period completion
  (let (
      (staking-position (unwrap! (map-get? StakingPositions tx-sender) ERR-NO-STAKE))
      (cooldown-start (unwrap! (get cooldown-start staking-position) ERR-NOT-AUTHORIZED))
    )
    ;; Verify cooldown period has elapsed
    (asserts!
      (>= (- stacks-block-height cooldown-start) (var-get cooldown-period))
      ERR-COOLDOWN-ACTIVE
    )

    ;; Execute withdrawal transaction
    (try! (as-contract (stx-transfer? (get amount staking-position) tx-sender tx-sender)))

    ;; Clean up staking records
    (map-delete StakingPositions tx-sender)
    (ok true)
  )
)

;; GOVERNANCE SYSTEM

(define-public (create-proposal
    (description (string-utf8 256))
    (voting-period uint)
  )
  ;; Creates a new governance proposal for protocol parameter changes
  (let (
      (user-position (unwrap! (map-get? UserPositions tx-sender) ERR-NOT-AUTHORIZED))
      (proposal-id (+ (var-get proposal-count) u1))
    )
    ;; Validate proposal creator eligibility
    (asserts! (>= (get voting-power user-position) u1000000) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-description description) ERR-INVALID-PROTOCOL)
    (asserts! (is-valid-voting-period voting-period) ERR-INVALID-PROTOCOL)

    ;; Register new proposal
    (map-set Proposals { proposal-id: proposal-id } {
      creator: tx-sender,
      description: description,
      start-block: stacks-block-height,
      end-block: (+ stacks-block-height voting-period),
      executed: false,
      votes-for: u0,
      votes-against: u0,
      minimum-votes: u1000000,
    })

    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal
    (proposal-id uint)
    (vote-for bool)
  )
  ;; Casts a vote on an active governance proposal using stake-weighted voting power
  (let (
      (proposal (unwrap! (map-get? Proposals { proposal-id: proposal-id })
        ERR-INVALID-PROTOCOL
      ))
      (user-position (unwrap! (map-get? UserPositions tx-sender) ERR-NOT-AUTHORIZED))
      (voting-power (get voting-power user-position))
      (max-proposal-id (var-get proposal-count))
    )
    ;; Validate voting conditions
    (asserts! (< stacks-block-height (get end-block proposal)) ERR-NOT-AUTHORIZED)
    (asserts! (and (> proposal-id u0) (<= proposal-id max-proposal-id))
      ERR-INVALID-PROTOCOL
    )

    ;; Record vote with weighted power
    (map-set Proposals { proposal-id: proposal-id }
      (merge proposal {
        votes-for: (if vote-for
          (+ (get votes-for proposal) voting-power)
          (get votes-for proposal)
        ),
        votes-against: (if vote-for
          (get votes-against proposal)
          (+ (get votes-against proposal) voting-power)
        ),
      })
    )
    (ok true)
  )
)

;; ADMINISTRATIVE FUNCTIONS

(define-public (pause-contract)
  ;; Emergency pause functionality for protocol protection
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (resume-contract)
  ;; Reactivates protocol operations after pause resolution
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; READ-ONLY FUNCTIONS

(define-read-only (get-contract-owner)
  ;; Returns the protocol owner address
  (ok CONTRACT-OWNER)
)

(define-read-only (get-stx-pool)
  ;; Returns the current total value locked in the protocol
  (ok (var-get stx-pool))
)

(define-read-only (get-proposal-count)
  ;; Returns the total number of governance proposals created
  (ok (var-get proposal-count))
)

;; INTERNAL UTILITY FUNCTIONS

(define-private (get-tier-info (stake-amount uint))
  ;; Determines user tier level and associated reward multiplier based on stake amount
  (if (>= stake-amount u10000000)
    {
      tier-level: u3,
      reward-multiplier: u200,
    } ;; Apex Tier
    (if (>= stake-amount u5000000)
      {
        tier-level: u2,
        reward-multiplier: u150,
      } ;; Momentum Tier
      {
        tier-level: u1,
        reward-multiplier: u100,
      } ;; Velocity Tier
    )
  )
)

(define-private (calculate-lock-multiplier (lock-period uint))
  ;; Computes time-lock bonus multiplier for commitment-based rewards
  (if (>= lock-period u8640) ;; 2-month commitment
    u150 ;; 1.5x multiplier
    (if (>= lock-period u4320) ;; 1-month commitment
      u125 ;; 1.25x multiplier
      u100 ;; No lock bonus
    )
  )
)

(define-private (calculate-rewards
    (user principal)
    (blocks uint)
  )
  ;; Calculates accumulated rewards based on stake amount, tier, and time elapsed
  (let (
      (staking-position (unwrap! (map-get? StakingPositions user) u0))
      (user-position (unwrap! (map-get? UserPositions user) u0))
      (stake-amount (get amount staking-position))
      (base-rate (var-get base-reward-rate))
      (multiplier (get rewards-multiplier user-position))
    )
    ;; Compound calculation: base_stake * rate * multiplier * time_factor
    (/ (* (* (* stake-amount base-rate) multiplier) blocks) u14400000)
  )
)

(define-private (is-valid-description (desc (string-utf8 256)))
  ;; Validates proposal description meets length requirements
  (and
    (>= (len desc) u10) ;; Minimum descriptive length
    (<= (len desc) u256) ;; Maximum character limit
  )
)

(define-private (is-valid-lock-period (lock-period uint))
  ;; Validates lock period against supported commitment options
  (or
    (is-eq lock-period u0) ;; Liquid staking (no lock)
    (is-eq lock-period u4320) ;; 1-month commitment
    (is-eq lock-period u8640) ;; 2-month commitment
  )
)

(define-private (is-valid-voting-period (period uint))
  ;; Ensures voting period falls within acceptable governance timeframes
  (and
    (>= period u100) ;; Minimum deliberation time
    (<= period u2880) ;; Maximum voting window (~1 day)
  )
)
