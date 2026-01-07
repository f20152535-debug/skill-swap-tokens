;; Skill Swap Tokens - Peer-to-Peer Time-Based Skill Exchange
;; A decentralized platform for swapping skills with verified time-based accounting

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-member-not-found (err u101))
(define-constant err-member-exists (err u102))
(define-constant err-skill-not-found (err u103))
(define-constant err-skill-exists (err u104))
(define-constant err-exchange-not-found (err u105))
(define-constant err-exchange-exists (err u106))
(define-constant err-insufficient-credits (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-invalid-status (err u109))
(define-constant err-skill-unavailable (err u110))
(define-constant err-already-verified (err u111))
(define-constant err-not-participant (err u112))
(define-constant err-invalid-duration (err u113))

;; Data Variables
(define-data-var total-members uint u0)
(define-data-var total-exchanges uint u0)
(define-data-var total-credits-circulated uint u0)

;; Data Maps

;; Member registry with profile and stats
(define-map members
  principal
  {
    username: (string-ascii 50),
    bio: (string-utf8 500),
    credit-balance: uint,
    total-hours-provided: uint,
    total-hours-received: uint,
    verification-count: uint,
    member-since: uint,
    active: bool
  }
)

;; Skills offered by members
(define-map member-skills
  { member: principal, skill-id: uint }
  {
    skill-name: (string-utf8 100),
    description: (string-utf8 500),
    hourly-rate: uint,
    available: bool,
    total-hours: uint,
    created-at: uint
  }
)

;; Track skill count per member
(define-map member-skill-count principal uint)

;; Skill exchange records
(define-map exchanges
  uint
  {
    requester: principal,
    provider: principal,
    skill-id: uint,
    duration-hours: uint,
    total-credits: uint,
    description: (string-utf8 500),
    status: (string-ascii 20),
    requester-verified: bool,
    provider-verified: bool,
    created-at: uint,
    completed-at: (optional uint)
  }
)

;; Public Functions

;; Register as a new member
(define-public (register-member (username (string-ascii 50)) (bio (string-utf8 500)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? members caller)) err-member-exists)
    (map-set members caller {
      username: username,
      bio: bio,
      credit-balance: u100,
      total-hours-provided: u0,
      total-hours-received: u0,
      verification-count: u0,
      member-since: stacks-block-height,
      active: true
    })
    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

;; Update member profile
(define-public (update-profile (username (string-ascii 50)) (bio (string-utf8 500)))
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) err-member-not-found))
    )
    (map-set members caller (merge member-data {
      username: username,
      bio: bio
    }))
    (ok true)
  )
)

;; Add a new skill offering
(define-public (add-skill 
    (skill-name (string-utf8 100)) 
    (description (string-utf8 500)) 
    (hourly-rate uint))
  (let
    (
      (caller tx-sender)
      (current-count (default-to u0 (map-get? member-skill-count caller)))
      (new-skill-id (+ current-count u1))
    )
    (asserts! (is-some (map-get? members caller)) err-member-not-found)
    (asserts! (> hourly-rate u0) err-invalid-amount)
    (asserts! (is-none (map-get? member-skills { member: caller, skill-id: new-skill-id })) err-skill-exists)
    
    (map-set member-skills { member: caller, skill-id: new-skill-id } {
      skill-name: skill-name,
      description: description,
      hourly-rate: hourly-rate,
      available: true,
      total-hours: u0,
      created-at: stacks-block-height
    })
    (map-set member-skill-count caller new-skill-id)
    (ok new-skill-id)
  )
)

;; Update skill hourly rate
(define-public (update-skill-rate (skill-id uint) (new-rate uint))
  (let
    (
      (caller tx-sender)
      (skill-data (unwrap! (map-get? member-skills { member: caller, skill-id: skill-id }) err-skill-not-found))
    )
    (asserts! (> new-rate u0) err-invalid-amount)
    (map-set member-skills { member: caller, skill-id: skill-id } (merge skill-data {
      hourly-rate: new-rate
    }))
    (ok true)
  )
)

;; Toggle skill availability
(define-public (toggle-skill-availability (skill-id uint))
  (let
    (
      (caller tx-sender)
      (skill-data (unwrap! (map-get? member-skills { member: caller, skill-id: skill-id }) err-skill-not-found))
    )
    (map-set member-skills { member: caller, skill-id: skill-id } (merge skill-data {
      available: (not (get available skill-data))
    }))
    (ok true)
  )
)

;; Create a skill exchange request
(define-public (create-exchange-request 
    (provider principal) 
    (skill-id uint) 
    (duration-hours uint) 
    (description (string-utf8 500)))
  (let
    (
      (caller tx-sender)
      (exchange-id (+ (var-get total-exchanges) u1))
      (skill-data (unwrap! (map-get? member-skills { member: provider, skill-id: skill-id }) err-skill-not-found))
      (requester-data (unwrap! (map-get? members caller) err-member-not-found))
      (total-cost (* duration-hours (get hourly-rate skill-data)))
    )
    (asserts! (is-some (map-get? members provider)) err-member-not-found)
    (asserts! (get available skill-data) err-skill-unavailable)
    (asserts! (> duration-hours u0) err-invalid-duration)
    (asserts! (>= (get credit-balance requester-data) total-cost) err-insufficient-credits)
    
    (map-set exchanges exchange-id {
      requester: caller,
      provider: provider,
      skill-id: skill-id,
      duration-hours: duration-hours,
      total-credits: total-cost,
      description: description,
      status: "pending",
      requester-verified: false,
      provider-verified: false,
      created-at: stacks-block-height,
      completed-at: none
    })
    (var-set total-exchanges exchange-id)
    (ok exchange-id)
  )
)

;; Accept an exchange request
(define-public (accept-exchange (exchange-id uint))
  (let
    (
      (caller tx-sender)
      (exchange-data (unwrap! (map-get? exchanges exchange-id) err-exchange-not-found))
    )
    (asserts! (is-eq caller (get provider exchange-data)) err-not-authorized)
    (asserts! (is-eq (get status exchange-data) "pending") err-invalid-status)
    
    (map-set exchanges exchange-id (merge exchange-data {
      status: "active"
    }))
    (ok true)
  )
)

;; Complete an exchange
(define-public (complete-exchange (exchange-id uint))
  (let
    (
      (caller tx-sender)
      (exchange-data (unwrap! (map-get? exchanges exchange-id) err-exchange-not-found))
    )
    (asserts! (is-eq caller (get provider exchange-data)) err-not-authorized)
    (asserts! (is-eq (get status exchange-data) "active") err-invalid-status)
    
    (map-set exchanges exchange-id (merge exchange-data {
      status: "completed",
      completed-at: (some stacks-block-height)
    }))
    (ok true)
  )
)

;; Verify an exchange (both parties must verify)
(define-public (verify-exchange (exchange-id uint))
  (let
    (
      (caller tx-sender)
      (exchange-data (unwrap! (map-get? exchanges exchange-id) err-exchange-not-found))
      (requester (get requester exchange-data))
      (provider (get provider exchange-data))
      (is-requester (is-eq caller requester))
      (is-provider (is-eq caller provider))
    )
    (asserts! (or is-requester is-provider) err-not-participant)
    (asserts! (is-eq (get status exchange-data) "completed") err-invalid-status)
    
    (if is-requester
      (begin
        (asserts! (not (get requester-verified exchange-data)) err-already-verified)
        (map-set exchanges exchange-id (merge exchange-data {
          requester-verified: true
        }))
      )
      (begin
        (asserts! (not (get provider-verified exchange-data)) err-already-verified)
        (map-set exchanges exchange-id (merge exchange-data {
          provider-verified: true
        }))
      )
    )
    
    ;; Check if both verified and process credits
    (let
      (
        (updated-exchange (unwrap! (map-get? exchanges exchange-id) err-exchange-not-found))
      )
      (if (and (get requester-verified updated-exchange) (get provider-verified updated-exchange))
        (try! (process-verified-exchange exchange-id))
        true
      )
    )
    (ok true)
  )
)

;; Cancel an exchange (only if pending)
(define-public (cancel-exchange (exchange-id uint))
  (let
    (
      (caller tx-sender)
      (exchange-data (unwrap! (map-get? exchanges exchange-id) err-exchange-not-found))
    )
    (asserts! (or 
      (is-eq caller (get requester exchange-data)) 
      (is-eq caller (get provider exchange-data))
    ) err-not-authorized)
    (asserts! (is-eq (get status exchange-data) "pending") err-invalid-status)
    
    (map-set exchanges exchange-id (merge exchange-data {
      status: "cancelled"
    }))
    (ok true)
  )
)

;; Private Functions

;; Process credits transfer after both parties verify
(define-private (process-verified-exchange (exchange-id uint))
  (let
    (
      (exchange-data (unwrap! (map-get? exchanges exchange-id) err-exchange-not-found))
      (requester (get requester exchange-data))
      (provider (get provider exchange-data))
      (credits (get total-credits exchange-data))
      (hours (get duration-hours exchange-data))
      (requester-data (unwrap! (map-get? members requester) err-member-not-found))
      (provider-data (unwrap! (map-get? members provider) err-member-not-found))
    )
    ;; Transfer credits
    (map-set members requester (merge requester-data {
      credit-balance: (- (get credit-balance requester-data) credits),
      total-hours-received: (+ (get total-hours-received requester-data) hours)
    }))
    (map-set members provider (merge provider-data {
      credit-balance: (+ (get credit-balance provider-data) credits),
      total-hours-provided: (+ (get total-hours-provided provider-data) hours),
      verification-count: (+ (get verification-count provider-data) u1)
    }))
    
    ;; Update skill hours
    (let
      (
        (skill-data (unwrap! (map-get? member-skills { 
          member: provider, 
          skill-id: (get skill-id exchange-data) 
        }) err-skill-not-found))
      )
      (map-set member-skills { member: provider, skill-id: (get skill-id exchange-data) } 
        (merge skill-data {
          total-hours: (+ (get total-hours skill-data) hours)
        })
      )
    )
    
    ;; Update global stats
    (var-set total-credits-circulated (+ (var-get total-credits-circulated) credits))
    (map-set exchanges exchange-id (merge exchange-data {
      status: "verified"
    }))
    (ok true)
  )
)

;; Read-Only Functions

;; Get member information
(define-read-only (get-member-info (member principal))
  (ok (map-get? members member))
)

;; Get member's credit balance
(define-read-only (get-member-balance (member principal))
  (ok (get credit-balance (unwrap! (map-get? members member) err-member-not-found)))
)

;; Get member stats
(define-read-only (get-member-stats (member principal))
  (let
    (
      (member-data (unwrap! (map-get? members member) err-member-not-found))
    )
    (ok {
      hours-provided: (get total-hours-provided member-data),
      hours-received: (get total-hours-received member-data),
      verifications: (get verification-count member-data),
      balance: (get credit-balance member-data)
    })
  )
)

;; Get skill details
(define-read-only (get-skill-details (member principal) (skill-id uint))
  (ok (map-get? member-skills { member: member, skill-id: skill-id }))
)

;; Get member's skill count
(define-read-only (get-member-skill-count (member principal))
  (ok (default-to u0 (map-get? member-skill-count member)))
)

;; Get exchange details
(define-read-only (get-exchange-details (exchange-id uint))
  (ok (map-get? exchanges exchange-id))
)

;; Calculate credit cost for duration
(define-read-only (calculate-credit-cost (member principal) (skill-id uint) (hours uint))
  (let
    (
      (skill-data (unwrap! (map-get? member-skills { member: member, skill-id: skill-id }) err-skill-not-found))
    )
    (ok (* hours (get hourly-rate skill-data)))
  )
)

;; Get total members
(define-read-only (get-total-members)
  (ok (var-get total-members))
)

;; Get total exchanges
(define-read-only (get-total-exchanges)
  (ok (var-get total-exchanges))
)

;; Get total credits circulated
(define-read-only (get-total-credits-circulated)
  (ok (var-get total-credits-circulated))
)

;; title: skill-swap-core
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

