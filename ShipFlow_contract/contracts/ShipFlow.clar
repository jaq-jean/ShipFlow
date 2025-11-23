;; title: ShipFlow
;; version: 1.0.0
;; summary: Real-time, on-chain tracking and transparency for shipping logistics
;; description: Tokenizes consignment data to provide immutable tracking and status updates for shipments

;; traits
;;

;; token definitions
;; Each consignment is represented as a unique NFT
(define-non-fungible-token consignment uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-delivered (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-already-exists (err u105))

;; Status codes
(define-constant STATUS-CREATED u0)
(define-constant STATUS-PICKED-UP u1)
(define-constant STATUS-IN-TRANSIT u2)
(define-constant STATUS-OUT-FOR-DELIVERY u3)
(define-constant STATUS-DELIVERED u4)
(define-constant STATUS-CANCELLED u5)

;; data vars
(define-data-var consignment-counter uint u0)

;; data maps
;; Main consignment data storage
(define-map consignments
    uint
    {
        sender: principal,
        recipient: principal,
        carrier: principal,
        origin: (string-ascii 100),
        destination: (string-ascii 100),
        description: (string-ascii 200),
        weight: uint,
        created-at: uint,
        status: uint,
        last-updated: uint
    }
)

;; Track status history for each consignment
(define-map status-history
    { consignment-id: uint, update-index: uint }
    {
        status: uint,
        location: (string-ascii 100),
        timestamp: uint,
        updated-by: principal,
        notes: (string-ascii 200)
    }
)

;; Track number of status updates per consignment
(define-map status-update-count uint uint)

;; Authorized carriers mapping
(define-map authorized-carriers principal bool)

;; public functions

;; Create a new consignment
(define-public (create-consignment
    (recipient principal)
    (carrier principal)
    (origin (string-ascii 100))
    (destination (string-ascii 100))
    (description (string-ascii 200))
    (weight uint))
    (let
        (
            (consignment-id (+ (var-get consignment-counter) u1))
        )
        ;; Mint NFT for the consignment
        (try! (nft-mint? consignment consignment-id tx-sender))

        ;; Store consignment data
        (map-set consignments consignment-id
            {
                sender: tx-sender,
                recipient: recipient,
                carrier: carrier,
                origin: origin,
                destination: destination,
                description: description,
                weight: weight,
                created-at: stacks-block-height,
                status: STATUS-CREATED,
                last-updated: stacks-block-height
            }
        )

        ;; Initialize status history
        (map-set status-history
            { consignment-id: consignment-id, update-index: u0 }
            {
                status: STATUS-CREATED,
                location: origin,
                timestamp: stacks-block-height,
                updated-by: tx-sender,
                notes: "Consignment created"
            }
        )

        ;; Initialize update count
        (map-set status-update-count consignment-id u1)

        ;; Update counter
        (var-set consignment-counter consignment-id)

        (ok consignment-id)
    )
)

;; Update consignment status (only carrier or contract owner)
(define-public (update-status
    (consignment-id uint)
    (new-status uint)
    (location (string-ascii 100))
    (notes (string-ascii 200)))
    (let
        (
            (consignment-data (unwrap! (map-get? consignments consignment-id) err-not-found))
            (current-status (get status consignment-data))
            (update-count (default-to u0 (map-get? status-update-count consignment-id)))
        )
        ;; Check authorization - must be carrier or contract owner
        (asserts! (or
            (is-eq tx-sender (get carrier consignment-data))
            (is-eq tx-sender contract-owner))
            err-unauthorized)

        ;; Check if already delivered
        (asserts! (not (is-eq current-status STATUS-DELIVERED)) err-already-delivered)

        ;; Validate status code
        (asserts! (<= new-status STATUS-CANCELLED) err-invalid-status)

        ;; Update consignment status
        (map-set consignments consignment-id
            (merge consignment-data {
                status: new-status,
                last-updated: stacks-block-height
            })
        )

        ;; Add to status history
        (map-set status-history
            { consignment-id: consignment-id, update-index: update-count }
            {
                status: new-status,
                location: location,
                timestamp: stacks-block-height,
                updated-by: tx-sender,
                notes: notes
            }
        )

        ;; Increment update count
        (map-set status-update-count consignment-id (+ update-count u1))

        (ok true)
    )
)

;; Transfer consignment ownership (sender can transfer to new recipient)
(define-public (transfer-consignment (consignment-id uint) (new-recipient principal))
    (let
        (
            (consignment-data (unwrap! (map-get? consignments consignment-id) err-not-found))
        )
        ;; Only current owner (sender) can transfer
        (asserts! (is-eq tx-sender (get sender consignment-data)) err-unauthorized)

        ;; Transfer NFT
        (try! (nft-transfer? consignment consignment-id tx-sender new-recipient))

        ;; Update consignment data
        (map-set consignments consignment-id
            (merge consignment-data {
                sender: new-recipient,
                last-updated: stacks-block-height
            })
        )

        (ok true)
    )
)

;; Authorize a carrier (contract owner only)
(define-public (authorize-carrier (carrier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-carriers carrier true)
        (ok true)
    )
)

;; Revoke carrier authorization (contract owner only)
(define-public (revoke-carrier (carrier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-carriers carrier false)
        (ok true)
    )
)

;; read only functions

;; Get consignment details
(define-read-only (get-consignment (consignment-id uint))
    (map-get? consignments consignment-id)
)

;; Get current status of a consignment
(define-read-only (get-status (consignment-id uint))
    (match (map-get? consignments consignment-id)
        consignment-data (ok (get status consignment-data))
        err-not-found
    )
)

;; Get status history entry
(define-read-only (get-status-history-entry (consignment-id uint) (update-index uint))
    (map-get? status-history { consignment-id: consignment-id, update-index: update-index })
)

;; Get total number of status updates for a consignment
(define-read-only (get-status-update-count (consignment-id uint))
    (default-to u0 (map-get? status-update-count consignment-id))
)

;; Check if a carrier is authorized
(define-read-only (is-carrier-authorized (carrier principal))
    (default-to false (map-get? authorized-carriers carrier))
)

;; Get total number of consignments created
(define-read-only (get-total-consignments)
    (var-get consignment-counter)
)

;; Get consignment owner
(define-read-only (get-consignment-owner (consignment-id uint))
    (nft-get-owner? consignment consignment-id)
)

;; Get status name from code
(define-read-only (get-status-name (status-code uint))
    (if (is-eq status-code STATUS-CREATED)
        (ok "Created")
        (if (is-eq status-code STATUS-PICKED-UP)
            (ok "Picked Up")
            (if (is-eq status-code STATUS-IN-TRANSIT)
                (ok "In Transit")
                (if (is-eq status-code STATUS-OUT-FOR-DELIVERY)
                    (ok "Out for Delivery")
                    (if (is-eq status-code STATUS-DELIVERED)
                        (ok "Delivered")
                        (if (is-eq status-code STATUS-CANCELLED)
                            (ok "Cancelled")
                            err-invalid-status
                        )
                    )
                )
            )
        )
    )
)

;; private functions
;;
