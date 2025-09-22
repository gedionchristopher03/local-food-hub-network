;; Local Food Hub Network - Distribution Logistics Contract
;; Coordinate food distribution routes, inventory, and delivery management

(define-data-var route-counter uint u0)
(define-data-var shipment-counter uint u0)
(define-data-var hub-counter uint u0)

(define-constant ERR-UNAUTHORIZED (err u1700))
(define-constant ERR-ROUTE-NOT-FOUND (err u1701))
(define-constant ERR-SHIPMENT-NOT-FOUND (err u1702))
(define-constant ERR-HUB-NOT-FOUND (err u1703))
(define-constant ERR-CAPACITY-EXCEEDED (err u1704))
(define-constant ERR-TEMPERATURE-VIOLATION (err u1705))

(define-constant SHIPMENT-STATUS-PENDING u1)
(define-constant SHIPMENT-STATUS-IN-TRANSIT u2)
(define-constant SHIPMENT-STATUS-DELIVERED u3)
(define-constant SHIPMENT-STATUS-DELAYED u4)

(define-map distribution-routes uint {
    route-id: uint,
    route-name: (string-ascii 100),
    coordinator: principal,
    start-location: (string-ascii 200),
    end-location: (string-ascii 200),
    intermediate-stops: uint,
    total-distance: uint,
    estimated-time: uint,
    vehicle-capacity: uint,
    temperature-controlled: bool,
    operating-days: (string-ascii 50),
    cost-per-km: uint,
    carbon-emissions: uint,
    active: bool
})

(define-map shipments uint {
    shipment-id: uint,
    route-id: uint,
    producer: principal,
    products: (string-ascii 300),
    total-weight: uint,
    total-volume: uint,
    pickup-date: uint,
    delivery-date: uint,
    status: uint,
    current-temperature: uint,
    required-temperature: uint,
    handling-instructions: (string-ascii 200),
    delivery-notes: (string-ascii 200)
})

(define-map distribution-hubs uint {
    hub-id: uint,
    name: (string-ascii 100),
    manager: principal,
    location: (string-ascii 200),
    storage-capacity: uint,
    current-inventory: uint,
    cold-storage-capacity: uint,
    cold-storage-used: uint,
    processing-facilities: bool,
    certification-level: (string-ascii 50),
    operating-hours: (string-ascii 100),
    connected-routes: uint
})

(define-map inventory-tracking { hub-id: uint, product-id: uint } {
    quantity: uint,
    arrival-date: uint,
    expiry-date: uint,
    storage-temperature: uint,
    quality-status: (string-ascii 50),
    last-updated: uint
})

(define-map delivery-schedules { route-id: uint, delivery-date: uint } {
    scheduled-pickups: uint,
    scheduled-deliveries: uint,
    total-capacity-used: uint,
    estimated-fuel-cost: uint,
    driver-assigned: principal,
    vehicle-id: (string-ascii 50)
})

(define-map cold-chain-monitoring uint {
    shipment-id: uint,
    temperature-readings: (string-ascii 500),
    humidity-readings: (string-ascii 300),
    breach-incidents: uint,
    quality-maintained: bool,
    monitoring-device-id: (string-ascii 50),
    last-reading-time: uint
})

(define-public (create-distribution-route (route-name (string-ascii 100)) (start-location (string-ascii 200)) 
                                        (end-location (string-ascii 200)) (intermediate-stops uint) 
                                        (total-distance uint) (estimated-time uint) (vehicle-capacity uint) 
                                        (temperature-controlled bool) (operating-days (string-ascii 50)) 
                                        (cost-per-km uint))
    (let (
        (route-id (+ (var-get route-counter) u1))
    )
        (map-set distribution-routes route-id {
            route-id: route-id,
            route-name: route-name,
            coordinator: tx-sender,
            start-location: start-location,
            end-location: end-location,
            intermediate-stops: intermediate-stops,
            total-distance: total-distance,
            estimated-time: estimated-time,
            vehicle-capacity: vehicle-capacity,
            temperature-controlled: temperature-controlled,
            operating-days: operating-days,
            cost-per-km: cost-per-km,
            carbon-emissions: (* total-distance u250),
            active: true
        })
        (var-set route-counter route-id)
        (ok route-id)
    )
)

(define-public (create-shipment (route-id uint) (producer principal) (products (string-ascii 300)) 
                              (total-weight uint) (total-volume uint) (pickup-date uint) 
                              (delivery-date uint) (required-temperature uint) 
                              (handling-instructions (string-ascii 200)))
    (let (
        (shipment-id (+ (var-get shipment-counter) u1))
        (route (unwrap! (map-get? distribution-routes route-id) ERR-ROUTE-NOT-FOUND))
    )
        (asserts! (<= total-volume (get vehicle-capacity route)) ERR-CAPACITY-EXCEEDED)
        (map-set shipments shipment-id {
            shipment-id: shipment-id,
            route-id: route-id,
            producer: producer,
            products: products,
            total-weight: total-weight,
            total-volume: total-volume,
            pickup-date: pickup-date,
            delivery-date: delivery-date,
            status: SHIPMENT-STATUS-PENDING,
            current-temperature: required-temperature,
            required-temperature: required-temperature,
            handling-instructions: handling-instructions,
            delivery-notes: ""
        })
        (var-set shipment-counter shipment-id)
        (ok shipment-id)
    )
)

(define-public (register-distribution-hub (name (string-ascii 100)) (location (string-ascii 200)) 
                                        (storage-capacity uint) (cold-storage-capacity uint) 
                                        (processing-facilities bool) (certification-level (string-ascii 50)) 
                                        (operating-hours (string-ascii 100)))
    (let (
        (hub-id (+ (var-get hub-counter) u1))
    )
        (map-set distribution-hubs hub-id {
            hub-id: hub-id,
            name: name,
            manager: tx-sender,
            location: location,
            storage-capacity: storage-capacity,
            current-inventory: u0,
            cold-storage-capacity: cold-storage-capacity,
            cold-storage-used: u0,
            processing-facilities: processing-facilities,
            certification-level: certification-level,
            operating-hours: operating-hours,
            connected-routes: u0
        })
        (var-set hub-counter hub-id)
        (ok hub-id)
    )
)

(define-public (update-inventory (hub-id uint) (product-id uint) (quantity uint) 
                               (arrival-date uint) (expiry-date uint) (storage-temperature uint) 
                               (quality-status (string-ascii 50)))
    (let (
        (hub (unwrap! (map-get? distribution-hubs hub-id) ERR-HUB-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get manager hub)) ERR-UNAUTHORIZED)
        (map-set inventory-tracking {hub-id: hub-id, product-id: product-id} {
            quantity: quantity,
            arrival-date: arrival-date,
            expiry-date: expiry-date,
            storage-temperature: storage-temperature,
            quality-status: quality-status,
            last-updated: stacks-block-height
        })
        (ok true)
    )
)

(define-public (schedule-delivery (route-id uint) (delivery-date uint) (scheduled-pickups uint) 
                                (scheduled-deliveries uint) (driver-assigned principal) 
                                (vehicle-id (string-ascii 50)))
    (let (
        (route (unwrap! (map-get? distribution-routes route-id) ERR-ROUTE-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get coordinator route)) ERR-UNAUTHORIZED)
        (map-set delivery-schedules {route-id: route-id, delivery-date: delivery-date} {
            scheduled-pickups: scheduled-pickups,
            scheduled-deliveries: scheduled-deliveries,
            total-capacity-used: u0,
            estimated-fuel-cost: (* (get total-distance route) (get cost-per-km route)),
            driver-assigned: driver-assigned,
            vehicle-id: vehicle-id
        })
        (ok true)
    )
)

(define-public (monitor-cold-chain (shipment-id uint) (temperature-readings (string-ascii 500)) 
                                 (humidity-readings (string-ascii 300)) (monitoring-device-id (string-ascii 50)))
    (let (
        (shipment (unwrap! (map-get? shipments shipment-id) ERR-SHIPMENT-NOT-FOUND))
    )
        (map-set cold-chain-monitoring shipment-id {
            shipment-id: shipment-id,
            temperature-readings: temperature-readings,
            humidity-readings: humidity-readings,
            breach-incidents: u0,
            quality-maintained: true,
            monitoring-device-id: monitoring-device-id,
            last-reading-time: stacks-block-height
        })
        (ok true)
    )
)

(define-public (update-shipment-status (shipment-id uint) (new-status uint) (delivery-notes (string-ascii 200)))
    (let (
        (shipment (unwrap! (map-get? shipments shipment-id) ERR-SHIPMENT-NOT-FOUND))
        (route (unwrap! (map-get? distribution-routes (get route-id shipment)) ERR-ROUTE-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get coordinator route)) ERR-UNAUTHORIZED)
        (map-set shipments shipment-id (merge shipment {
            status: new-status,
            delivery-notes: delivery-notes
        }))
        (ok true)
    )
)

(define-read-only (get-distribution-route (route-id uint))
    (map-get? distribution-routes route-id)
)

(define-read-only (get-shipment (shipment-id uint))
    (map-get? shipments shipment-id)
)

(define-read-only (get-distribution-hub (hub-id uint))
    (map-get? distribution-hubs hub-id)
)

(define-read-only (get-inventory (hub-id uint) (product-id uint))
    (map-get? inventory-tracking {hub-id: hub-id, product-id: product-id})
)

(define-read-only (get-delivery-schedule (route-id uint) (delivery-date uint))
    (map-get? delivery-schedules {route-id: route-id, delivery-date: delivery-date})
)

(define-read-only (get-cold-chain-data (shipment-id uint))
    (map-get? cold-chain-monitoring shipment-id)
)

(define-read-only (get-route-count)
    (var-get route-counter)
)

(define-read-only (get-shipment-count)
    (var-get shipment-counter)
)

(define-read-only (get-hub-count)
    (var-get hub-counter)
)
