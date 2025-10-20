

# Real Estate Property Exchange

**Tokenized Property Trading Platform on Stacks Blockchain**

## Overview

The **Real Estate Property Exchange** is a decentralized property trading platform built on the **Stacks blockchain**. It enables users to **tokenize, list, and trade real estate properties** securely using smart contracts. The platform ensures **trustless escrow transactions**, **property ownership verification**, and **fee management**, allowing for transparent and efficient property trading between verified parties.

---

## Key Features

* **Property Tokenization:** Supports integration with any SIP-compliant property token contract.
* **Secure Listings:** Property owners can list their tokenized assets with validated price and ownership verification.
* **Escrow-Based Purchases:** Buyer offers and purchases are processed through smart contract escrow to ensure fair transactions.
* **Offer System:** Buyers can submit purchase offers with custom validity periods; sellers can accept offers directly on-chain.
* **Transaction Fees:** Automatically applies a configurable marketplace fee on every sale.
* **Ownership History:** Tracks property owners’ historical sales, proceeds, and active listings.
* **Exchange Metrics:** Maintains a running total of marketplace trading volume for analytics and reporting.

---

## Contract Constants

| Constant                | Description                                               |
| ----------------------- | --------------------------------------------------------- |
| `PROPERTY_REGISTRY`     | Address of the property registry or marketplace operator. |
| `transaction-fee`       | Default transaction fee (2.5%) charged on each sale.      |
| `next-property-id`      | Auto-incrementing property identifier for new listings.   |
| `exchange-total-volume` | Tracks total traded volume on the marketplace.            |

---

## Error Codes

| Code                             | Description                                        |
| -------------------------------- | -------------------------------------------------- |
| `ERR_ACCESS_DENIED (u2001)`      | Caller is not authorized to perform the operation. |
| `ERR_PROPERTY_MISSING (u2002)`   | Property record not found.                         |
| `ERR_DUPLICATE_PROPERTY (u2003)` | Property already listed.                           |
| `ERR_INSUFFICIENT_FUNDS (u2004)` | Buyer has insufficient STX balance.                |
| `ERR_INVALID_AMOUNT (u2005)`     | Invalid or zero transaction amount.                |
| `ERR_OWNER_CANNOT_BUY (u2006)`   | Property owner cannot purchase their own listing.  |
| `ERR_OWNER_MISMATCH (u2007)`     | Provided owner does not match the property record. |
| `ERR_INVALID_PARAMS (u2008)`     | One or more input parameters are invalid.          |
| `ERR_OFFER_EXPIRED (u2009)`      | Offer validity period has expired.                 |
| `ERR_OFFER_INACTIVE (u2010)`     | Offer is inactive or already fulfilled.            |

---

## Core Functions

### **Public Functions**

| Function                                                            | Description                                                                        |
| ------------------------------------------------------------------- | ---------------------------------------------------------------------------------- |
| `list-property(property-token, token-id, listing-price)`            | Lists a tokenized property for sale after ownership and input validation.          |
| `purchase-property(property-id)`                                    | Executes a direct purchase of a listed property, transferring funds and ownership. |
| `submit-purchase-offer(property-id, offer-amount, validity-period)` | Allows a buyer to make an offer for a property, with escrow and expiration.        |
| `accept-purchase-offer(property-id, buyer)`                         | Lets the property owner accept a buyer’s offer and finalize the sale.              |
| `delist-property(property-id)`                                      | Enables owners to remove their property from the exchange.                         |
| `reclaim-expired-purchase-offer(property-id)`                       | Allows buyers to reclaim escrowed funds after an offer expires.                    |
| `update-transaction-fee(new-fee)`                                   | Permits the registry authority to modify the marketplace transaction fee.          |

---

### **Read-Only Functions**

| Function                                 | Description                                                  |
| ---------------------------------------- | ------------------------------------------------------------ |
| `get-property-listing(property-id)`      | Retrieves property listing details.                          |
| `get-purchase-offer(property-id, buyer)` | Returns details of a specific buyer’s offer.                 |
| `get-owner-history(owner)`               | Returns a user’s total sales, proceeds, and active listings. |
| `get-transaction-fee()`                  | Retrieves the current transaction fee.                       |
| `get-exchange-volume()`                  | Returns total exchange trading volume.                       |
| `calculate-transaction-fee(price)`       | Computes fee and net proceeds for a given sale amount.       |

---

## Data Structures

* **Property Listings:**
  Tracks property token, owner, price, and listing timestamp.

* **Buyer Offers:**
  Contains offer amount, expiration time, and offer status for each buyer.

* **Owner History:**
  Records each owner’s sales activity, total proceeds, and number of active listings.

---

## Security and Validation

* Strict parameter validation for all property and offer operations.
* Ownership verification via `get-owner` call on property token contract.
* Fee and amount bounds enforced to prevent overflows and misuse.
* Time-based offer expirations with reclaim capability for buyers.
* Marketplace operator–restricted updates for critical parameters (e.g., fees).

---

## Trait Implementation

The contract defines a **Property Token Trait** to ensure interoperability with any SIP-compliant property token:

```clarity
(define-trait property-token-trait
    (
        (get-owner (uint) (response (optional principal) uint))
        (transfer (uint principal principal) (response bool uint))
    ))
```

This trait guarantees that only verified property tokens can interact with the exchange.

---

## Summary

The **Real Estate Property Exchange** provides a fully on-chain mechanism for **secure, transparent, and decentralized real estate trading**.
By combining **escrow, tokenization, and verified ownership**, it bridges the gap between traditional property markets and blockchain-based asset trading.

