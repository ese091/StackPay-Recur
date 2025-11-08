;; StackPay Recur - Recurring Payment Protocol on Stacks
;; A decentralized subscription management system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-subscription-inactive (err u105))
(define-constant err-payment-not-due (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-invalid-interval (err u108))

;; Data Variables
(define-data-var subscription-nonce uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% (basis points)

;; Data Maps
(define-map subscriptions
  uint
  {
    merchant: principal,
    subscriber: principal,
    amount: uint,
    interval: uint, ;; in blocks
    next-payment: uint, ;; block height
    is-active: bool,
    total-paid: uint,
    payment-count: uint,
    created-at: uint
  }
)

(define-map merchant-subscriptions
  { merchant: principal, subscriber: principal }
  (list 50 uint)
)

(define-map subscriber-subscriptions
  principal
  (list 50 uint)
)

(define-map subscription-metadata
  uint
  {
    service-name: (string-ascii 50),
    description: (string-ascii 200)
  }
)

;; Platform revenue tracking
(define-data-var total-platform-fees uint u0)

;; Read-only functions
(define-read-only (get-subscription (subscription-id uint))
  (map-get? subscriptions subscription-id)
)

(define-read-only (get-subscription-metadata (subscription-id uint))
  (map-get? subscription-metadata subscription-id)
)

(define-read-only (get-merchant-subscriptions (merchant principal) (subscriber principal))
  (default-to (list) (map-get? merchant-subscriptions { merchant: merchant, subscriber: subscriber }))
)

(define-read-only (get-subscriber-subscriptions (subscriber principal))
  (default-to (list) (map-get? subscriber-subscriptions subscriber))
)

(define-read-only (get-platform-fee-percentage)
  (ok (var-get platform-fee-percentage))
)

(define-read-only (get-total-platform-fees)
  (ok (var-get total-platform-fees))
)

(define-read-only (is-payment-due (subscription-id uint))
  (match (map-get? subscriptions subscription-id)
    subscription
      (ok (and 
        (get is-active subscription)
        (>= block-height (get next-payment subscription))
      ))
    (err err-not-found)
  )
)

;; Public functions

;; Create a new subscription
(define-public (create-subscription 
  (merchant principal)
  (amount uint)
  (interval uint)
  (service-name (string-ascii 50))
  (description (string-ascii 200))
)
  (let
    (
      (subscription-id (+ (var-get subscription-nonce) u1))
      (subscriber tx-sender)
    )
    ;; Validation
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> interval u0) err-invalid-interval)
    
    ;; Create subscription
    (map-set subscriptions subscription-id {
      merchant: merchant,
      subscriber: subscriber,
      amount: amount,
      interval: interval,
      next-payment: (+ block-height interval),
      is-active: true,
      total-paid: u0,
      payment-count: u0,
      created-at: block-height
    })
    
    ;; Set metadata
    (map-set subscription-metadata subscription-id {
      service-name: service-name,
      description: description
    })
    
    ;; Update mappings
    (map-set merchant-subscriptions 
      { merchant: merchant, subscriber: subscriber }
      (unwrap-panic (as-max-len? 
        (append (get-merchant-subscriptions merchant subscriber) subscription-id) 
        u50
      ))
    )
    
    (map-set subscriber-subscriptions 
      subscriber
      (unwrap-panic (as-max-len? 
        (append (get-subscriber-subscriptions subscriber) subscription-id) 
        u50
      ))
    )
    
    ;; Increment nonce
    (var-set subscription-nonce subscription-id)
    
    (ok subscription-id)
  )
)

;; Process a payment
(define-public (process-payment (subscription-id uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions subscription-id) err-not-found))
      (merchant (get merchant subscription))
      (subscriber (get subscriber subscription))
      (amount (get amount subscription))
      (platform-fee (/ (* amount (var-get platform-fee-percentage)) u10000))
      (merchant-amount (- amount platform-fee))
    )
    ;; Validations
    (asserts! (get is-active subscription) err-subscription-inactive)
    (asserts! (>= block-height (get next-payment subscription)) err-payment-not-due)
    
    ;; Transfer payment to merchant
    (try! (stx-transfer? merchant-amount subscriber merchant))
    
    ;; Transfer platform fee to contract
    (try! (stx-transfer? platform-fee subscriber contract-owner))
    
    ;; Update platform fees
    (var-set total-platform-fees (+ (var-get total-platform-fees) platform-fee))
    
    ;; Update subscription
    (map-set subscriptions subscription-id 
      (merge subscription {
        next-payment: (+ block-height (get interval subscription)),
        total-paid: (+ (get total-paid subscription) amount),
        payment-count: (+ (get payment-count subscription) u1)
      })
    )
    
    (ok true)
  )
)

;; Cancel subscription (subscriber only)
(define-public (cancel-subscription (subscription-id uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions subscription-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get subscriber subscription)) err-unauthorized)
    (asserts! (get is-active subscription) err-subscription-inactive)
    
    (map-set subscriptions subscription-id 
      (merge subscription { is-active: false })
    )
    
    (ok true)
  )
)

;; Reactivate subscription (subscriber only)
(define-public (reactivate-subscription (subscription-id uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions subscription-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get subscriber subscription)) err-unauthorized)
    (asserts! (not (get is-active subscription)) err-already-exists)
    
    (map-set subscriptions subscription-id 
      (merge subscription { 
        is-active: true,
        next-payment: (+ block-height (get interval subscription))
      })
    )
    
    (ok true)
  )
)

;; Update subscription amount (requires both parties)
(define-public (update-subscription-amount (subscription-id uint) (new-amount uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions subscription-id) err-not-found))
    )
    (asserts! (> new-amount u0) err-invalid-amount)
    (asserts! (or 
      (is-eq tx-sender (get merchant subscription))
      (is-eq tx-sender (get subscriber subscription))
    ) err-unauthorized)
    
    (map-set subscriptions subscription-id 
      (merge subscription { amount: new-amount })
    )
    
    (ok true)
  )
)

;; Admin function to update platform fee
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)