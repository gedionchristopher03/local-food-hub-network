;; Local Food Hub Network - Producer Network Contract
;; Connect local food producers with transparent supply chain tracking

(define-data-var producer-counter uint u0)
(define-data-var product-counter uint u0)
(define-data-var admin principal tx-sender)

(define-constant ERR-UNAUTHORIZED (err u1600))
(define-constant ERR-PRODUCER-NOT-FOUND (err u1601))
(define-constant ERR-PRODUCT-NOT-FOUND (err u1602))
(define-constant ERR-INSUFFICIENT-STOCK (err u1603))
(define-constant ERR-INVALID-STATUS (err u1604))

(define-constant PRODUCER-STATUS-PENDING u1)
(define-constant PRODUCER-STATUS-VERIFIED u2)
(define-constant PRODUCER-STATUS-SUSPENDED u3)

(define-constant PRODUCT-STATUS-AVAILABLE u1)
(define-constant PRODUCT-STATUS-SOLD-OUT u2)
(define-constant PRODUCT-STATUS-SEASONAL u3)

(define-map producers principal {
    producer-id: uint,
    name: (string-ascii 100),
    farm-location: (string-ascii 200),
    farm-size: uint,
    production-methods: (string-ascii 300),
    certifications: (string-ascii 200),
    registration-date: uint,
    status: uint,
    total-products: uint,
    community-rating: uint,
    sales-volume: uint,
    sustainability-score: uint,
    verified: bool
})

(define-map products uint {
    product-id: uint,
    producer: principal,
    product-name: (string-ascii 100),
    category: (string-ascii 50),
    description: (string-ascii 300),
    quantity-available: uint,
    unit-price: uint,
    unit-type: (string-ascii 20),
    harvest-date: uint,
    expiry-date: uint,
    quality-grade: (string-ascii 20),
    organic-certified: bool,
    status: uint,
    total-sold: uint
})

(define-map supply-chain-tracking uint {
    product-id: uint,
    farm-location: (string-ascii 200),
    planting-date: uint,
    harvest-date: uint,
    processing-method: (string-ascii 200),
    storage-conditions: (string-ascii 150),
    transportation-method: (string-ascii 100),
    carbon-footprint: uint,
    water-usage: uint,
    soil-health-score: uint
})

(define-map producer-certifications { producer: principal, certification-type: (string-ascii 50) } {
    certification-name: (string-ascii 100),
    issuing-authority: (string-ascii 100),
    issue-date: uint,
    expiry-date: uint,
    verification-status: bool
})

(define-map cooperative-memberships principal {
    cooperative-name: (string-ascii 100),
    join-date: uint,
    membership-status: uint,
    benefits-accessed: uint,
    shared-resources-used: uint,
    group-purchase-participation: uint
})

(define-map quality-reviews { product-id: uint, reviewer: principal } {
    rating: uint,
    review-text: (string-ascii 300),
    freshness-score: uint,
    taste-score: uint,
    packaging-score: uint,
    value-score: uint,
    review-date: uint,
    verified-purchase: bool
})

(define-public (register-producer (name (string-ascii 100)) (farm-location (string-ascii 200)) (farm-size uint) 
                                (production-methods (string-ascii 300)) (certifications (string-ascii 200)) 
                                (sustainability-score uint))
    (let (
        (producer-id (+ (var-get producer-counter) u1))
    )
        (map-set producers tx-sender {
            producer-id: producer-id,
            name: name,
            farm-location: farm-location,
            farm-size: farm-size,
            production-methods: production-methods,
            certifications: certifications,
            registration-date: stacks-block-height,
            status: PRODUCER-STATUS-PENDING,
            total-products: u0,
            community-rating: u0,
            sales-volume: u0,
            sustainability-score: sustainability-score,
            verified: false
        })
        (var-set producer-counter producer-id)
        (ok producer-id)
    )
)

(define-public (list-product (product-name (string-ascii 100)) (category (string-ascii 50)) (description (string-ascii 300)) 
                           (quantity-available uint) (unit-price uint) (unit-type (string-ascii 20)) 
                           (harvest-date uint) (expiry-date uint) (quality-grade (string-ascii 20)) 
                           (organic-certified bool))
    (let (
        (product-id (+ (var-get product-counter) u1))
        (producer (unwrap! (map-get? producers tx-sender) ERR-PRODUCER-NOT-FOUND))
    )
        (map-set products product-id {
            product-id: product-id,
            producer: tx-sender,
            product-name: product-name,
            category: category,
            description: description,
            quantity-available: quantity-available,
            unit-price: unit-price,
            unit-type: unit-type,
            harvest-date: harvest-date,
            expiry-date: expiry-date,
            quality-grade: quality-grade,
            organic-certified: organic-certified,
            status: PRODUCT-STATUS-AVAILABLE,
            total-sold: u0
        })
        (map-set producers tx-sender (merge producer {
            total-products: (+ (get total-products producer) u1)
        }))
        (var-set product-counter product-id)
        (ok product-id)
    )
)

(define-public (track-supply-chain (product-id uint) (farm-location (string-ascii 200)) (planting-date uint) 
                                 (processing-method (string-ascii 200)) (storage-conditions (string-ascii 150)) 
                                 (transportation-method (string-ascii 100)) (carbon-footprint uint) 
                                 (water-usage uint) (soil-health-score uint))
    (let (
        (product (unwrap! (map-get? products product-id) ERR-PRODUCT-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get producer product)) ERR-UNAUTHORIZED)
        (map-set supply-chain-tracking product-id {
            product-id: product-id,
            farm-location: farm-location,
            planting-date: planting-date,
            harvest-date: (get harvest-date product),
            processing-method: processing-method,
            storage-conditions: storage-conditions,
            transportation-method: transportation-method,
            carbon-footprint: carbon-footprint,
            water-usage: water-usage,
            soil-health-score: soil-health-score
        })
        (ok true)
    )
)

(define-public (add-certification (certification-type (string-ascii 50)) (certification-name (string-ascii 100)) 
                                (issuing-authority (string-ascii 100)) (issue-date uint) (expiry-date uint))
    (begin
        (asserts! (is-some (map-get? producers tx-sender)) ERR-PRODUCER-NOT-FOUND)
        (map-set producer-certifications {producer: tx-sender, certification-type: certification-type} {
            certification-name: certification-name,
            issuing-authority: issuing-authority,
            issue-date: issue-date,
            expiry-date: expiry-date,
            verification-status: false
        })
        (ok true)
    )
)

(define-public (join-cooperative (cooperative-name (string-ascii 100)))
    (begin
        (asserts! (is-some (map-get? producers tx-sender)) ERR-PRODUCER-NOT-FOUND)
        (map-set cooperative-memberships tx-sender {
            cooperative-name: cooperative-name,
            join-date: stacks-block-height,
            membership-status: u1,
            benefits-accessed: u0,
            shared-resources-used: u0,
            group-purchase-participation: u0
        })
        (ok true)
    )
)

(define-public (purchase-product (product-id uint) (quantity uint))
    (let (
        (product (unwrap! (map-get? products product-id) ERR-PRODUCT-NOT-FOUND))
        (producer (unwrap! (map-get? producers (get producer product)) ERR-PRODUCER-NOT-FOUND))
    )
        (asserts! (>= (get quantity-available product) quantity) ERR-INSUFFICIENT-STOCK)
        (map-set products product-id (merge product {
            quantity-available: (- (get quantity-available product) quantity),
            total-sold: (+ (get total-sold product) quantity)
        }))
        (map-set producers (get producer product) (merge producer {
            sales-volume: (+ (get sales-volume producer) quantity)
        }))
        (ok (* quantity (get unit-price product)))
    )
)

(define-public (rate-product (product-id uint) (rating uint) (review-text (string-ascii 300)) 
                           (freshness-score uint) (taste-score uint) (packaging-score uint) (value-score uint))
    (let (
        (product (unwrap! (map-get? products product-id) ERR-PRODUCT-NOT-FOUND))
    )
        (asserts! (and (>= rating u1) (<= rating u5)) ERR-UNAUTHORIZED)
        (map-set quality-reviews {product-id: product-id, reviewer: tx-sender} {
            rating: rating,
            review-text: review-text,
            freshness-score: freshness-score,
            taste-score: taste-score,
            packaging-score: packaging-score,
            value-score: value-score,
            review-date: stacks-block-height,
            verified-purchase: false
        })
        (ok true)
    )
)

(define-public (verify-producer (producer principal))
    (let (
        (producer-data (unwrap! (map-get? producers producer) ERR-PRODUCER-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (var-get admin)) ERR-UNAUTHORIZED)
        (map-set producers producer (merge producer-data {
            status: PRODUCER-STATUS-VERIFIED,
            verified: true
        }))
        (ok true)
    )
)

(define-read-only (get-producer (producer principal))
    (map-get? producers producer)
)

(define-read-only (get-product (product-id uint))
    (map-get? products product-id)
)

(define-read-only (get-supply-chain-info (product-id uint))
    (map-get? supply-chain-tracking product-id)
)

(define-read-only (get-certification (producer principal) (certification-type (string-ascii 50)))
    (map-get? producer-certifications {producer: producer, certification-type: certification-type})
)

(define-read-only (get-cooperative-membership (producer principal))
    (map-get? cooperative-memberships producer)
)

(define-read-only (get-product-review (product-id uint) (reviewer principal))
    (map-get? quality-reviews {product-id: product-id, reviewer: reviewer})
)

(define-read-only (get-producer-count)
    (var-get producer-counter)
)

(define-read-only (get-product-count)
    (var-get product-counter)
)
