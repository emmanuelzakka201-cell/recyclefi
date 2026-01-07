;; RecycleFi - Blockchain Recycling Rewards System
;; A decentralized platform that incentivizes recycling through token rewards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-recycling-center (err u101))
(define-constant err-center-not-active (err u102))
(define-constant err-invalid-material-type (err u103))
(define-constant err-invalid-weight (err u104))
(define-constant err-submission-not-found (err u105))
(define-constant err-already-verified (err u106))
(define-constant err-not-pending (err u107))
(define-constant err-center-already-exists (err u108))
(define-constant err-center-not-found (err u109))
(define-constant err-invalid-reward-rate (err u110))
(define-constant err-calculation-overflow (err u111))

;; Material type constants
(define-constant material-plastic u1)
(define-constant material-paper u2)
(define-constant material-glass u3)
(define-constant material-metal u4)
(define-constant material-electronics u5)
(define-constant material-organic u6)

;; Submission status constants
(define-constant status-pending u0)
(define-constant status-verified u1)
(define-constant status-rejected u2)

;; Data Variables
(define-data-var submission-counter uint u0)
(define-data-var total-recycled-weight uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var total-verified-submissions uint u0)

;; Data Maps

;; Recycling centers registry
(define-map recycling-centers
  principal
  {
    name: (string-ascii 100),
    is-active: bool,
    verifications-count: uint,
    registered-at: uint
  }
)

;; Material reward rates (tokens per kg)
(define-map material-rewards
  uint ;; material-type
  uint ;; tokens per kg
)

;; Recycling submissions
(define-map recycling-submissions
  uint ;; submission-id
  {
    user: principal,
    material-type: uint,
    weight: uint, ;; in kilograms
    status: uint,
    submitted-at: uint,
    verified-at: (optional uint),
    verified-by: (optional principal),
    rejection-reason: (optional (string-ascii 200)),
    reward-amount: uint
  }
)

;; User token balances
(define-map user-balances
  principal
  uint
)

;; User statistics
(define-map user-stats
  principal
  {
    total-weight: uint,
    total-rewards: uint,
    verified-submissions: uint,
    rejected-submissions: uint
  }
)

;; Material statistics (total weight recycled per material)
(define-map material-stats
  uint ;; material-type
  uint ;; total weight
)

;; Initialize default reward rates
(map-set material-rewards material-plastic u10)      ;; 10 tokens per kg
(map-set material-rewards material-paper u8)         ;; 8 tokens per kg
(map-set material-rewards material-glass u12)        ;; 12 tokens per kg
(map-set material-rewards material-metal u15)        ;; 15 tokens per kg
(map-set material-rewards material-electronics u25)  ;; 25 tokens per kg
(map-set material-rewards material-organic u5)       ;; 5 tokens per kg

;; Private Functions

(define-private (is-valid-material-type (material-type uint))
  (and 
    (>= material-type u1)
    (<= material-type u6)
  )
)

(define-private (calculate-reward (material-type uint) (weight uint))
  (let
    (
      (rate (default-to u0 (map-get? material-rewards material-type)))
    )
    (* rate weight)
  )
)

(define-private (increment-user-balance (user principal) (amount uint))
  (let
    (
      (current-balance (default-to u0 (map-get? user-balances user)))
    )
    (map-set user-balances user (+ current-balance amount))
  )
)

(define-private (update-user-stats-on-verify (user principal) (weight uint) (reward uint))
  (let
    (
      (current-stats (default-to 
        {total-weight: u0, total-rewards: u0, verified-submissions: u0, rejected-submissions: u0}
        (map-get? user-stats user)
      ))
    )
    (map-set user-stats user {
      total-weight: (+ (get total-weight current-stats) weight),
      total-rewards: (+ (get total-rewards current-stats) reward),
      verified-submissions: (+ (get verified-submissions current-stats) u1),
      rejected-submissions: (get rejected-submissions current-stats)
    })
  )
)

(define-private (update-user-stats-on-reject (user principal))
  (let
    (
      (current-stats (default-to 
        {total-weight: u0, total-rewards: u0, verified-submissions: u0, rejected-submissions: u0}
        (map-get? user-stats user)
      ))
    )
    (map-set user-stats user {
      total-weight: (get total-weight current-stats),
      total-rewards: (get total-rewards current-stats),
      verified-submissions: (get verified-submissions current-stats),
      rejected-submissions: (+ (get rejected-submissions current-stats) u1)
    })
  )
)

(define-private (update-material-stats (material-type uint) (weight uint))
  (let
    (
      (current-weight (default-to u0 (map-get? material-stats material-type)))
    )
    (map-set material-stats material-type (+ current-weight weight))
  )
)

;; Public Functions

;; Admin: Register a new recycling center
(define-public (register-recycling-center (center principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? recycling-centers center)) err-center-already-exists)
    (ok (map-set recycling-centers center {
      name: name,
      is-active: true,
      verifications-count: u0,
      registered-at: stacks-block-height
    }))
  )
)

;; Admin: Deactivate a recycling center
(define-public (deactivate-recycling-center (center principal))
  (let
    (
      (center-data (unwrap! (map-get? recycling-centers center) err-center-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set recycling-centers center (merge center-data {is-active: false})))
  )
)

;; Admin: Reactivate a recycling center
(define-public (reactivate-recycling-center (center principal))
  (let
    (
      (center-data (unwrap! (map-get? recycling-centers center) err-center-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set recycling-centers center (merge center-data {is-active: true})))
  )
)

;; Admin: Update reward rate for a material type
(define-public (update-material-reward (material-type uint) (tokens-per-kg uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-valid-material-type material-type) err-invalid-material-type)
    (asserts! (> tokens-per-kg u0) err-invalid-reward-rate)
    (ok (map-set material-rewards material-type tokens-per-kg))
  )
)

;; User: Submit a recycling activity
(define-public (submit-recycling (material-type uint) (weight uint))
  (let
    (
      (submission-id (+ (var-get submission-counter) u1))
      (reward (calculate-reward material-type weight))
    )
    (asserts! (is-valid-material-type material-type) err-invalid-material-type)
    (asserts! (> weight u0) err-invalid-weight)
    (asserts! (> reward u0) err-calculation-overflow)
    
    (map-set recycling-submissions submission-id {
      user: tx-sender,
      material-type: material-type,
      weight: weight,
      status: status-pending,
      submitted-at: stacks-block-height,
      verified-at: none,
      verified-by: none,
      rejection-reason: none,
      reward-amount: reward
    })
    
    (var-set submission-counter submission-id)
    (ok submission-id)
  )
)

;; Recycling Center: Verify a recycling submission
(define-public (verify-recycling (submission-id uint))
  (let
    (
      (submission (unwrap! (map-get? recycling-submissions submission-id) err-submission-not-found))
      (center-data (unwrap! (map-get? recycling-centers tx-sender) err-not-recycling-center))
    )
    (asserts! (get is-active center-data) err-center-not-active)
    (asserts! (is-eq (get status submission) status-pending) err-not-pending)
    
    ;; Update submission
    (map-set recycling-submissions submission-id (merge submission {
      status: status-verified,
      verified-at: (some stacks-block-height),
      verified-by: (some tx-sender)
    }))
    
    ;; Update user balance
    (increment-user-balance (get user submission) (get reward-amount submission))
    
    ;; Update user stats
    (update-user-stats-on-verify (get user submission) (get weight submission) (get reward-amount submission))
    
    ;; Update material stats
    (update-material-stats (get material-type submission) (get weight submission))
    
    ;; Update center stats
    (map-set recycling-centers tx-sender (merge center-data {
      verifications-count: (+ (get verifications-count center-data) u1)
    }))
    
    ;; Update global stats
    (var-set total-recycled-weight (+ (var-get total-recycled-weight) (get weight submission)))
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) (get reward-amount submission)))
    (var-set total-verified-submissions (+ (var-get total-verified-submissions) u1))
    
    (ok true)
  )
)

;; Recycling Center: Reject a recycling submission
(define-public (reject-recycling (submission-id uint) (reason (string-ascii 200)))
  (let
    (
      (submission (unwrap! (map-get? recycling-submissions submission-id) err-submission-not-found))
      (center-data (unwrap! (map-get? recycling-centers tx-sender) err-not-recycling-center))
    )
    (asserts! (get is-active center-data) err-center-not-active)
    (asserts! (is-eq (get status submission) status-pending) err-not-pending)
    
    ;; Update submission
    (map-set recycling-submissions submission-id (merge submission {
      status: status-rejected,
      verified-at: (some stacks-block-height),
      verified-by: (some tx-sender),
      rejection-reason: (some reason)
    }))
    
    ;; Update user stats
    (update-user-stats-on-reject (get user submission))
    
    (ok true)
  )
)

;; Read-only Functions

;; Get recycling center info
(define-read-only (get-recycling-center (center principal))
  (map-get? recycling-centers center)
)

;; Check if address is an active recycling center
(define-read-only (is-active-recycling-center (center principal))
  (match (map-get? recycling-centers center)
    center-data (get is-active center-data)
    false
  )
)

;; Get material reward rate
(define-read-only (get-material-reward-rate (material-type uint))
  (map-get? material-rewards material-type)
)

;; Get submission details
(define-read-only (get-submission (submission-id uint))
  (map-get? recycling-submissions submission-id)
)

;; Get user balance
(define-read-only (get-user-balance (user principal))
  (default-to u0 (map-get? user-balances user))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (default-to 
    {total-weight: u0, total-rewards: u0, verified-submissions: u0, rejected-submissions: u0}
    (map-get? user-stats user)
  )
)

;; Get material statistics
(define-read-only (get-material-stats (material-type uint))
  (default-to u0 (map-get? material-stats material-type))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-recycled-weight: (var-get total-recycled-weight),
    total-rewards-distributed: (var-get total-rewards-distributed),
    total-verified-submissions: (var-get total-verified-submissions),
    total-submissions: (var-get submission-counter)
  })
)

;; Get current submission counter
(define-read-only (get-submission-counter)
  (var-get submission-counter)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  contract-owner
)

;; title: recyclefi
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

