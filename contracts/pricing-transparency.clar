;; Local Food Hub Network - Pricing Transparency Contract
;; Fair price discovery and transparent cost breakdown for local food systems

(define-data-var price-history-counter uint u0)
(define-data-var subscription-counter uint u0)
(define-data-var admin principal tx-sender)

(define-constant ERR-UNAUTHORIZED (err u1800))
(define-constant ERR-INVALID-PRICE (err u1801))
(define-constant ERR-SUBSCRIPTION-NOT-FOUND (err u1802))
(define-constant ERR-INSUFFICIENT-BALANCE (err u1803))
(define-constant ERR-INVALID-SEASON (err u1804))

(define-constant SUBSCRIPTION-STATUS-ACTIVE u1)
(define-constant SUBSCRIPTION-STATUS-PAUSED u2)
(define-constant SUBSCRIPTION-STATUS-EXPIRED u3)

(define-map price-breakdown uint {
    product-id: uint,
    producer: principal,
    base-production-cost: uint,
    labor-cost: uint,
    material-cost: uint,
    transportation-cost: uint,
    processing-cost: uint,
    packaging-cost: uint,
    distribution-margin: uint,
    platform-fee: uint,
    total-cost: uint,
    suggested-retail-price: uint,
    profit-margin: uint,
    last-updated: uint
})

(define-map seasonal-pricing { product-category: (string-ascii 50), season: uint } {
    average-price: uint,
    price-range-low: uint,
    price-range-high: uint,
    demand-level: uint,
    supply-level: uint,
    seasonal-factor: uint,
    historical-data-points: uint,
    last-calculated: uint
})

(define-map bulk-purchase-tiers uint {
    tier-id: uint,
    product-category: (string-ascii 50),
    minimum-quantity: uint,
    discount-percentage: uint,
    coordinator: principal,
    participants: uint,
    total-committed: uint,
    target-quantity: uint,
    deadline: uint,
    status: uint
})

(define-map community-supported-agriculture uint {
    csa-id: uint,
    producer: principal,
    share-type: (string-ascii 50),
    weekly-value: uint,
    season-length: uint,
    total-cost: uint,
    subscribers: uint,
    max-subscribers: uint,
    pickup-location: (string-ascii 200),
    start-date: uint,
    commitment-level: (string-ascii 50)
})

(define-map price-history uint {
    record-id: uint,
    product-id: uint,
    price: uint,
    date: uint,
    volume-sold: uint,
    market-conditions: (string-ascii 100),
    quality-grade: (string-ascii 20),
    season: uint,
    source: (string-ascii 50)
})

(define-map subscription-models uint {
    subscription-id: uint,
    subscriber: principal,
    producer: principal,
    subscription-type: (string-ascii 50),
    weekly-budget: uint,
    preferences: (string-ascii 300),
    delivery-frequency: uint,
    start-date: uint,
    duration-weeks: uint,
    status: uint,
    total-spent: uint,
    satisfaction-score: uint
})

(define-map group-purchases uint {
    group-id: uint,
    coordinator: principal,
    product-category: (string-ascii 50),
    target-quantity: uint,
    current-participants: uint,
    price-per-unit: uint,
    minimum-participants: uint,
    deadline: uint,
    savings-percentage: uint,
    delivery-arrangement: (string-ascii 200)
})

(define-public (set-price-breakdown (product-id uint) (base-production-cost uint) (labor-cost uint) 
                                  (material-cost uint) (transportation-cost uint) (processing-cost uint) 
                                  (packaging-cost uint) (distribution-margin uint) (platform-fee uint))
    (let (
        (total-cost (+ base-production-cost labor-cost material-cost transportation-cost 
                      processing-cost packaging-cost distribution-margin platform-fee))
        (suggested-retail-price (* total-cost u120))
        (profit-margin (- suggested-retail-price total-cost))
    )
        (map-set price-breakdown product-id {
            product-id: product-id,
            producer: tx-sender,
            base-production-cost: base-production-cost,
            labor-cost: labor-cost,
            material-cost: material-cost,
            transportation-cost: transportation-cost,
            processing-cost: processing-cost,
            packaging-cost: packaging-cost,
            distribution-margin: distribution-margin,
            platform-fee: platform-fee,
            total-cost: total-cost,
            suggested-retail-price: (/ suggested-retail-price u100),
            profit-margin: (/ profit-margin u100),
            last-updated: stacks-block-height
        })
        (ok total-cost)
    )
)

(define-public (update-seasonal-pricing (product-category (string-ascii 50)) (season uint) 
                                       (average-price uint) (price-range-low uint) (price-range-high uint) 
                                       (demand-level uint) (supply-level uint) (seasonal-factor uint))
    (begin
        (asserts! (is-eq tx-sender (var-get admin)) ERR-UNAUTHORIZED)
        (asserts! (<= season u4) ERR-INVALID-SEASON)
        (map-set seasonal-pricing {product-category: product-category, season: season} {
            average-price: average-price,
            price-range-low: price-range-low,
            price-range-high: price-range-high,
            demand-level: demand-level,
            supply-level: supply-level,
            seasonal-factor: seasonal-factor,
            historical-data-points: u0,
            last-calculated: stacks-block-height
        })
        (ok true)
    )
)

(define-public (create-bulk-purchase (product-category (string-ascii 50)) (minimum-quantity uint) 
                                   (discount-percentage uint) (target-quantity uint) (deadline uint))
    (let (
        (tier-id (+ (var-get subscription-counter) u1))
    )
        (map-set bulk-purchase-tiers tier-id {
            tier-id: tier-id,
            product-category: product-category,
            minimum-quantity: minimum-quantity,
            discount-percentage: discount-percentage,
            coordinator: tx-sender,
            participants: u0,
            total-committed: u0,
            target-quantity: target-quantity,
            deadline: deadline,
            status: u1
        })
        (ok tier-id)
    )
)

(define-public (create-csa-program (share-type (string-ascii 50)) (weekly-value uint) (season-length uint) 
                                 (max-subscribers uint) (pickup-location (string-ascii 200)) 
                                 (start-date uint) (commitment-level (string-ascii 50)))
    (let (
        (csa-id (+ (var-get subscription-counter) u1))
        (total-cost (* weekly-value season-length))
    )
        (map-set community-supported-agriculture csa-id {
            csa-id: csa-id,
            producer: tx-sender,
            share-type: share-type,
            weekly-value: weekly-value,
            season-length: season-length,
            total-cost: total-cost,
            subscribers: u0,
            max-subscribers: max-subscribers,
            pickup-location: pickup-location,
            start-date: start-date,
            commitment-level: commitment-level
        })
        (var-set subscription-counter csa-id)
        (ok csa-id)
    )
)

(define-public (record-price-history (product-id uint) (price uint) (volume-sold uint) 
                                   (market-conditions (string-ascii 100)) (quality-grade (string-ascii 20)) 
                                   (season uint) (source (string-ascii 50)))
    (let (
        (record-id (+ (var-get price-history-counter) u1))
    )
        (map-set price-history record-id {
            record-id: record-id,
            product-id: product-id,
            price: price,
            date: stacks-block-height,
            volume-sold: volume-sold,
            market-conditions: market-conditions,
            quality-grade: quality-grade,
            season: season,
            source: source
        })
        (var-set price-history-counter record-id)
        (ok record-id)
    )
)

(define-public (subscribe-to-producer (producer principal) (subscription-type (string-ascii 50)) 
                                    (weekly-budget uint) (preferences (string-ascii 300)) 
                                    (delivery-frequency uint) (duration-weeks uint))
    (let (
        (subscription-id (+ (var-get subscription-counter) u1))
    )
        (map-set subscription-models subscription-id {
            subscription-id: subscription-id,
            subscriber: tx-sender,
            producer: producer,
            subscription-type: subscription-type,
            weekly-budget: weekly-budget,
            preferences: preferences,
            delivery-frequency: delivery-frequency,
            start-date: stacks-block-height,
            duration-weeks: duration-weeks,
            status: SUBSCRIPTION-STATUS-ACTIVE,
            total-spent: u0,
            satisfaction-score: u0
        })
        (var-set subscription-counter subscription-id)
        (ok subscription-id)
    )
)

(define-public (organize-group-purchase (product-category (string-ascii 50)) (target-quantity uint) 
                                      (price-per-unit uint) (minimum-participants uint) (deadline uint) 
                                      (savings-percentage uint) (delivery-arrangement (string-ascii 200)))
    (let (
        (group-id (+ (var-get subscription-counter) u1))
    )
        (map-set group-purchases group-id {
            group-id: group-id,
            coordinator: tx-sender,
            product-category: product-category,
            target-quantity: target-quantity,
            current-participants: u1,
            price-per-unit: price-per-unit,
            minimum-participants: minimum-participants,
            deadline: deadline,
            savings-percentage: savings-percentage,
            delivery-arrangement: delivery-arrangement
        })
        (ok group-id)
    )
)

(define-public (join-group-purchase (group-id uint))
    (let (
        (group (unwrap! (map-get? group-purchases group-id) ERR-SUBSCRIPTION-NOT-FOUND))
    )
        (map-set group-purchases group-id (merge group {
            current-participants: (+ (get current-participants group) u1)
        }))
        (ok true)
    )
)

(define-read-only (get-price-breakdown (product-id uint))
    (map-get? price-breakdown product-id)
)

(define-read-only (get-seasonal-pricing (product-category (string-ascii 50)) (season uint))
    (map-get? seasonal-pricing {product-category: product-category, season: season})
)

(define-read-only (get-bulk-purchase-tier (tier-id uint))
    (map-get? bulk-purchase-tiers tier-id)
)

(define-read-only (get-csa-program (csa-id uint))
    (map-get? community-supported-agriculture csa-id)
)

(define-read-only (get-price-history-record (record-id uint))
    (map-get? price-history record-id)
)

(define-read-only (get-subscription (subscription-id uint))
    (map-get? subscription-models subscription-id)
)

(define-read-only (get-group-purchase (group-id uint))
    (map-get? group-purchases group-id)
)

(define-read-only (get-price-history-count)
    (var-get price-history-counter)
)

(define-read-only (get-subscription-count)
    (var-get subscription-counter)
)
