;; title: carbon-subscription
;; version: 1.0.0
;; summary: A smart contract for managing recurring carbon offset subscriptions
;; description: This contract allows individuals and businesses to subscribe to
;; recurring carbon offset programs, track their contributions, and manage their
;; subscription plans.

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-SUBSCRIPTION-NOT-FOUND (err u101))
(define-constant ERR-SUBSCRIPTION-ALREADY-EXISTS (err u102))
(define-constant ERR-SUBSCRIPTION-EXPIRED (err u103))
(define-constant ERR-INVALID-PLAN (err u104))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u105))
(define-constant ERR-PLAN-NOT-FOUND (err u106))
(define-constant ERR-ALREADY-CANCELLED (err u107))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Subscription durations (in blocks, approximately 30 days = 4320 blocks)
(define-constant MONTHLY-BLOCKS u4320)

;; data vars
;;

;; Counter for subscription IDs
(define-data-var subscription-id-nonce uint u0)

;; Counter for plan IDs
(define-data-var plan-id-nonce uint u0)

;; Total carbon offset credits issued
(define-data-var total-carbon-credits uint u0)

;; data maps
;;

;; Subscription plans: plan-id -> plan details
(define-map subscription-plans
    uint
    {
        name: (string-ascii 50),
        price-per-month: uint,
        carbon-credits-per-month: uint,
        active: bool
    }
)

;; User subscriptions: subscription-id -> subscription details
(define-map subscriptions
    uint
    {
        subscriber: principal,
        plan-id: uint,
        start-block: uint,
        last-payment-block: uint,
        next-payment-block: uint,
        total-payments: uint,
        total-carbon-credits: uint,
        active: bool,
        cancelled: bool
    }
)

;; User's active subscription mapping: subscriber -> subscription-id
(define-map user-active-subscription
    principal
    uint
)

;; Subscription history: subscriber -> list of subscription IDs
(define-map subscription-history
    principal
    (list 100 uint)
)

;; public functions
;;

;; Initialize default subscription plans
(define-public (initialize-default-plans)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (try! (create-plan "Basic" u1000000 u10))
        (try! (create-plan "Standard" u5000000 u60))
        (try! (create-plan "Premium" u10000000 u150))
        (try! (create-plan "Enterprise" u50000000 u1000))
        (ok true)
    )
)

;; Create a new subscription plan (admin only)
(define-public (create-plan (name (string-ascii 50)) (price uint) (carbon-credits uint))
    (let
        (
            (new-plan-id (+ (var-get plan-id-nonce) u1))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set subscription-plans new-plan-id
            {
                name: name,
                price-per-month: price,
                carbon-credits-per-month: carbon-credits,
                active: true
            }
        )
        (var-set plan-id-nonce new-plan-id)
        (ok new-plan-id)
    )
)

;; Update a subscription plan (admin only)
(define-public (update-plan (plan-id uint) (price uint) (carbon-credits uint) (active bool))
    (let
        (
            (plan (unwrap! (map-get? subscription-plans plan-id) ERR-PLAN-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set subscription-plans plan-id
            (merge plan {
                price-per-month: price,
                carbon-credits-per-month: carbon-credits,
                active: active
            })
        )
        (ok true)
    )
)

;; Subscribe to a plan
(define-public (subscribe (plan-id uint))
    (let
        (
            (plan (unwrap! (map-get? subscription-plans plan-id) ERR-PLAN-NOT-FOUND))
            (new-subscription-id (+ (var-get subscription-id-nonce) u1))
            (existing-sub (map-get? user-active-subscription tx-sender))
            (current-block stacks-block-height)
        )
        ;; Check if plan is active
        (asserts! (get active plan) ERR-INVALID-PLAN)

        ;; Check if user doesn't already have an active subscription
        (asserts! (is-none existing-sub) ERR-SUBSCRIPTION-ALREADY-EXISTS)

        ;; Process payment (in microSTX)
        (try! (stx-transfer? (get price-per-month plan) tx-sender CONTRACT-OWNER))

        ;; Create subscription
        (map-set subscriptions new-subscription-id
            {
                subscriber: tx-sender,
                plan-id: plan-id,
                start-block: current-block,
                last-payment-block: current-block,
                next-payment-block: (+ current-block MONTHLY-BLOCKS),
                total-payments: u1,
                total-carbon-credits: (get carbon-credits-per-month plan),
                active: true,
                cancelled: false
            }
        )

        ;; Update user's active subscription
        (map-set user-active-subscription tx-sender new-subscription-id)

        ;; Update subscription history
        (update-subscription-history tx-sender new-subscription-id)

        ;; Update total carbon credits
        (var-set total-carbon-credits
            (+ (var-get total-carbon-credits) (get carbon-credits-per-month plan))
        )

        ;; Increment subscription ID nonce
        (var-set subscription-id-nonce new-subscription-id)

        (ok new-subscription-id)
    )
)

;; Renew subscription (process monthly payment)
(define-public (renew-subscription (subscription-id uint))
    (let
        (
            (subscription (unwrap! (map-get? subscriptions subscription-id) ERR-SUBSCRIPTION-NOT-FOUND))
            (plan (unwrap! (map-get? subscription-plans (get plan-id subscription)) ERR-PLAN-NOT-FOUND))
            (current-block stacks-block-height)
        )
        ;; Verify caller is the subscriber
        (asserts! (is-eq tx-sender (get subscriber subscription)) ERR-NOT-AUTHORIZED)

        ;; Verify subscription is active and not cancelled
        (asserts! (get active subscription) ERR-SUBSCRIPTION-EXPIRED)
        (asserts! (not (get cancelled subscription)) ERR-ALREADY-CANCELLED)

        ;; Process payment
        (try! (stx-transfer? (get price-per-month plan) tx-sender CONTRACT-OWNER))

        ;; Update subscription
        (map-set subscriptions subscription-id
            (merge subscription {
                last-payment-block: current-block,
                next-payment-block: (+ current-block MONTHLY-BLOCKS),
                total-payments: (+ (get total-payments subscription) u1),
                total-carbon-credits: (+ (get total-carbon-credits subscription)
                                        (get carbon-credits-per-month plan))
            })
        )

        ;; Update total carbon credits
        (var-set total-carbon-credits
            (+ (var-get total-carbon-credits) (get carbon-credits-per-month plan))
        )

        (ok true)
    )
)

;; Cancel subscription
(define-public (cancel-subscription (subscription-id uint))
    (let
        (
            (subscription (unwrap! (map-get? subscriptions subscription-id) ERR-SUBSCRIPTION-NOT-FOUND))
        )
        ;; Verify caller is the subscriber
        (asserts! (is-eq tx-sender (get subscriber subscription)) ERR-NOT-AUTHORIZED)

        ;; Verify subscription is active
        (asserts! (get active subscription) ERR-SUBSCRIPTION-EXPIRED)
        (asserts! (not (get cancelled subscription)) ERR-ALREADY-CANCELLED)

        ;; Update subscription status
        (map-set subscriptions subscription-id
            (merge subscription {
                active: false,
                cancelled: true
            })
        )

        ;; Remove from user's active subscription
        (map-delete user-active-subscription tx-sender)

        (ok true)
    )
)

;; Change subscription plan
(define-public (change-plan (subscription-id uint) (new-plan-id uint))
    (let
        (
            (subscription (unwrap! (map-get? subscriptions subscription-id) ERR-SUBSCRIPTION-NOT-FOUND))
            (new-plan (unwrap! (map-get? subscription-plans new-plan-id) ERR-PLAN-NOT-FOUND))
            (old-plan (unwrap! (map-get? subscription-plans (get plan-id subscription)) ERR-PLAN-NOT-FOUND))
            (price-diff (if (> (get price-per-month new-plan) (get price-per-month old-plan))
                           (- (get price-per-month new-plan) (get price-per-month old-plan))
                           u0))
        )
        ;; Verify caller is the subscriber
        (asserts! (is-eq tx-sender (get subscriber subscription)) ERR-NOT-AUTHORIZED)

        ;; Verify subscription is active
        (asserts! (get active subscription) ERR-SUBSCRIPTION-EXPIRED)
        (asserts! (not (get cancelled subscription)) ERR-ALREADY-CANCELLED)

        ;; Verify new plan is active
        (asserts! (get active new-plan) ERR-INVALID-PLAN)

        ;; If upgrading, charge the difference
        (if (> price-diff u0)
            (try! (stx-transfer? price-diff tx-sender CONTRACT-OWNER))
            true
        )

        ;; Update subscription plan
        (map-set subscriptions subscription-id
            (merge subscription {
                plan-id: new-plan-id
            })
        )

        (ok true)
    )
)

;; read only functions
;;

;; Get subscription plan details
(define-read-only (get-plan (plan-id uint))
    (ok (map-get? subscription-plans plan-id))
)

;; Get subscription details
(define-read-only (get-subscription (subscription-id uint))
    (ok (map-get? subscriptions subscription-id))
)

;; Get user's active subscription
(define-read-only (get-user-active-subscription (user principal))
    (ok (map-get? user-active-subscription user))
)

;; Get user's subscription history
(define-read-only (get-user-subscription-history (user principal))
    (ok (map-get? subscription-history user))
)

;; Get total carbon credits issued
(define-read-only (get-total-carbon-credits)
    (ok (var-get total-carbon-credits))
)

;; Get current plan ID nonce
(define-read-only (get-plan-id-nonce)
    (ok (var-get plan-id-nonce))
)

;; Get current subscription ID nonce
(define-read-only (get-subscription-id-nonce)
    (ok (var-get subscription-id-nonce))
)

;; Check if subscription is due for renewal
(define-read-only (is-subscription-due (subscription-id uint))
    (let
        (
            (subscription (unwrap! (map-get? subscriptions subscription-id) ERR-SUBSCRIPTION-NOT-FOUND))
        )
        (ok (>= stacks-block-height (get next-payment-block subscription)))
    )
)

;; Get subscription status
(define-read-only (get-subscription-status (subscription-id uint))
    (let
        (
            (subscription (unwrap! (map-get? subscriptions subscription-id) ERR-SUBSCRIPTION-NOT-FOUND))
        )
        (ok {
            active: (get active subscription),
            cancelled: (get cancelled subscription),
            due-for-renewal: (>= stacks-block-height (get next-payment-block subscription))
        })
    )
)

;; private functions
;;

;; Update subscription history for a user
(define-private (update-subscription-history (user principal) (subscription-id uint))
    (let
        (
            (current-history (default-to (list) (map-get? subscription-history user)))
        )
        (map-set subscription-history user
            (unwrap-panic (as-max-len? (append current-history subscription-id) u100))
        )
    )
)
