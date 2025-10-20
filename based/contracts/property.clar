;; Real Estate Property Exchange - Tokenized Property Trading Platform
;; Enables secure property token trading with escrow and verification

(define-constant PROPERTY_REGISTRY tx-sender)
(define-constant ERR_ACCESS_DENIED (err u2001))
(define-constant ERR_PROPERTY_MISSING (err u2002))
(define-constant ERR_DUPLICATE_PROPERTY (err u2003))
(define-constant ERR_INSUFFICIENT_FUNDS (err u2004))
(define-constant ERR_INVALID_AMOUNT (err u2005))
(define-constant ERR_OWNER_CANNOT_BUY (err u2006))
(define-constant ERR_OWNER_MISMATCH (err u2007))
(define-constant ERR_INVALID_PARAMS (err u2008))
(define-constant ERR_OFFER_EXPIRED (err u2009))
(define-constant ERR_OFFER_INACTIVE (err u2010))

;; Property listings on exchange
(define-map property-listings uint {
    property-token: principal,
    token-id: uint,
    owner-address: principal,
    listing-price: uint,
    is-listed: bool,
    listing-timestamp: uint
})

;; Purchase offers from buyers
(define-map buyer-offers { property-id: uint, buyer: principal } {
    offer-amount: uint,
    expiration-timestamp: uint,
    offer-status: bool
})

;; Owner transaction history
(define-map owner-history principal {
    properties-sold: uint,
    total-proceeds: uint,
    active-listings: uint
})

;; Exchange parameters
(define-data-var transaction-fee uint u250) ;; 2.5% in basis points
(define-data-var next-property-id uint u1)
(define-data-var exchange-total-volume uint u0)

;; Enhanced security with comprehensive validation
(define-public (list-property (property-token <property-token-trait>) (token-id uint) (listing-price uint))
    (let ((property-id (var-get next-property-id))
          (owner tx-sender)
          (token-principal (contract-of property-token)))
        
        ;; Strict parameter validation
        (asserts! (> listing-price u0) ERR_INVALID_AMOUNT)
        (asserts! (<= listing-price u10000000000) ERR_INVALID_AMOUNT)
        (asserts! (<= token-id u4294967295) ERR_INVALID_PARAMS)
        (asserts! (not (is-some (map-get? property-listings property-id))) ERR_DUPLICATE_PROPERTY)
        
        ;; Verify owner holds property token
        (asserts! (is-some (unwrap-panic (contract-call? property-token get-owner token-id))) ERR_OWNER_MISMATCH)
        
        ;; Create listing record
        (map-set property-listings property-id {
            property-token: token-principal,
            token-id: token-id,
            owner-address: owner,
            listing-price: listing-price,
            is-listed: true,
            listing-timestamp: stacks-block-height
        })
        
        ;; Update owner history
        (let ((owner-record (default-to { properties-sold: u0, total-proceeds: u0, active-listings: u0 }
                                         (map-get? owner-history owner))))
            (map-set owner-history owner
                (merge owner-record { active-listings: (+ (get active-listings owner-record) u1) }))
        )
        
        (var-set next-property-id (+ property-id u1))
        (ok property-id)
    ))

(define-public (purchase-property (property-id uint))
    (let ((property (unwrap! (map-get? property-listings property-id) ERR_PROPERTY_MISSING))
          (buyer tx-sender)
          (price (get listing-price property))
          (owner (get owner-address property))
          (fee (/ (* price (var-get transaction-fee)) u10000))
          (owner-proceeds (- price fee)))
        
        (asserts! (get is-listed property) ERR_PROPERTY_MISSING)
        (asserts! (not (is-eq buyer owner)) ERR_OWNER_CANNOT_BUY)
        
        ;; Execute property transfer with fee split
        (try! (stx-transfer? owner-proceeds buyer owner))
        (try! (stx-transfer? fee buyer PROPERTY_REGISTRY))
        
        ;; Update property status
        (map-set property-listings property-id (merge property { is-listed: false }))
        
        ;; Update owner records
        (let ((owner-record (default-to { properties-sold: u0, total-proceeds: u0, active-listings: u0 }
                                         (map-get? owner-history owner)))
              (buyer-record (default-to { properties-sold: u0, total-proceeds: u0, active-listings: u0 }
                                        (map-get? owner-history buyer))))
            (map-set owner-history owner
                (merge owner-record {
                    properties-sold: (+ (get properties-sold owner-record) u1),
                    total-proceeds: (+ (get total-proceeds owner-record) price),
                    active-listings: (- (get active-listings owner-record) u1)
                }))
            (map-set owner-history buyer
                (merge buyer-record {
                    total-proceeds: (+ (get total-proceeds buyer-record) price)
                }))
        )
        
        (var-set exchange-total-volume (+ (var-get exchange-total-volume) price))
        (ok true)
    ))

(define-public (submit-purchase-offer (property-id uint) (offer-amount uint) (validity-period uint))
    (let ((property (unwrap! (map-get? property-listings property-id) ERR_PROPERTY_MISSING))
          (buyer tx-sender))
        
        (asserts! (> offer-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (<= offer-amount u10000000000) ERR_INVALID_AMOUNT)
        (asserts! (> validity-period u0) ERR_INVALID_PARAMS)
        (asserts! (<= validity-period u288000) ERR_INVALID_PARAMS)
        
        (let ((expiration (+ stacks-block-height validity-period)))
            (asserts! (get is-listed property) ERR_PROPERTY_MISSING)
            (asserts! (not (is-eq buyer (get owner-address property))) ERR_OWNER_CANNOT_BUY)
            
            ;; Lock offer funds in escrow
            (try! (stx-transfer? offer-amount buyer (as-contract tx-sender)))
            
            ;; Record offer
            (map-set buyer-offers { property-id: property-id, buyer: buyer } {
                offer-amount: offer-amount,
                expiration-timestamp: expiration,
                offer-status: true
            })
            
            (ok true)
        )
    ))

(define-public (accept-purchase-offer (property-id uint) (buyer principal))
    (let ((property (unwrap! (map-get? property-listings property-id) ERR_PROPERTY_MISSING))
          (owner tx-sender)
          (offer-key { property-id: property-id, buyer: buyer }))
        
        (asserts! (> property-id u0) ERR_INVALID_PARAMS)
        (asserts! (<= property-id (var-get next-property-id)) ERR_INVALID_PARAMS)
        
        (let ((offer (unwrap! (map-get? buyer-offers offer-key) ERR_PROPERTY_MISSING))
              (amount (get offer-amount offer))
              (fee (/ (* amount (var-get transaction-fee)) u10000))
              (owner-proceeds (- amount fee)))
            
            (asserts! (is-eq owner (get owner-address property)) ERR_ACCESS_DENIED)
            (asserts! (get is-listed property) ERR_PROPERTY_MISSING)
            (asserts! (get offer-status offer) ERR_OFFER_INACTIVE)
            (asserts! (<= stacks-block-height (get expiration-timestamp offer)) ERR_OFFER_EXPIRED)
            
            ;; Release from escrow
            (try! (as-contract (stx-transfer? owner-proceeds tx-sender owner)))
            (try! (as-contract (stx-transfer? fee tx-sender PROPERTY_REGISTRY)))
            
            ;; Update records
            (map-set property-listings property-id (merge property { is-listed: false }))
            (map-set buyer-offers offer-key (merge offer { offer-status: false }))
            
            (var-set exchange-total-volume (+ (var-get exchange-total-volume) amount))
            (ok true)
        )
    ))

(define-public (delist-property (property-id uint))
    (let ((property (unwrap! (map-get? property-listings property-id) ERR_PROPERTY_MISSING)))
        (asserts! (is-eq tx-sender (get owner-address property)) ERR_ACCESS_DENIED)
        (asserts! (get is-listed property) ERR_PROPERTY_MISSING)
        
        (map-set property-listings property-id (merge property { is-listed: false }))
        (ok true)
    ))

(define-public (reclaim-expired-purchase-offer (property-id uint))
    (let ((offer-key { property-id: property-id, buyer: tx-sender }))
        (asserts! (> property-id u0) ERR_INVALID_PARAMS)
        (asserts! (<= property-id (var-get next-property-id)) ERR_INVALID_PARAMS)
        
        (let ((offer (unwrap! (map-get? buyer-offers offer-key) ERR_PROPERTY_MISSING)))
            (asserts! (get offer-status offer) ERR_OFFER_INACTIVE)
            (asserts! (> stacks-block-height (get expiration-timestamp offer)) ERR_ACCESS_DENIED)
            
            (try! (as-contract (stx-transfer? (get offer-amount offer) tx-sender tx-sender)))
            (map-set buyer-offers offer-key (merge offer { offer-status: false }))
            (ok (get offer-amount offer))
        )
    ))

(define-public (update-transaction-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender PROPERTY_REGISTRY) ERR_ACCESS_DENIED)
        (asserts! (<= new-fee u1000) ERR_INVALID_AMOUNT)
        (var-set transaction-fee new-fee)
        (ok new-fee)
    ))

;; Read-only functions
(define-read-only (get-property-listing (property-id uint))
    (map-get? property-listings property-id))

(define-read-only (get-purchase-offer (property-id uint) (buyer principal))
    (map-get? buyer-offers { property-id: property-id, buyer: buyer }))

(define-read-only (get-owner-history (owner principal))
    (map-get? owner-history owner))

(define-read-only (get-transaction-fee)
    (var-get transaction-fee))

(define-read-only (get-exchange-volume)
    (var-get exchange-total-volume))

(define-read-only (calculate-transaction-fee (price uint))
    (let ((fee (/ (* price (var-get transaction-fee)) u10000)))
        {
            fee-amount: fee,
            owner-proceeds: (- price fee)
        }
    ))

;; Property token trait
(define-trait property-token-trait
    (
        (get-owner (uint) (response (optional principal) uint))
        (transfer (uint principal principal) (response bool uint))
    ))
