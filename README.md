# Carbon Subscription

A Clarity smart contract for managing recurring carbon offset subscriptions on the Stacks blockchain. This contract enables individuals and businesses to subscribe to carbon offset programs, make recurring payments, and track their environmental contributions.

## Overview

The Carbon Subscription contract provides a complete subscription management system for carbon offset programs. Users can subscribe to various plans, renew their subscriptions monthly, upgrade or downgrade plans, and track their total carbon credits accumulated over time. The contract handles automatic payment processing in STX tokens and maintains comprehensive subscription history.

## Features

- **Multiple Subscription Plans**: Support for various subscription tiers with different pricing and carbon credit allocations
- **Flexible Plan Management**: Admin functionality to create, update, and manage subscription plans
- **Subscription Lifecycle Management**: Complete subscription flow including creation, renewal, cancellation, and plan changes
- **Carbon Credit Tracking**: Automatic tracking of carbon credits issued to subscribers
- **Subscription History**: Comprehensive history tracking for each user's subscriptions
- **Payment Processing**: Automated STX token transfers for subscription payments
- **Upgrade/Downgrade Support**: Users can change plans with prorated pricing
- **Renewal Tracking**: Built-in mechanism to track when subscriptions are due for renewal

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Details
- **Contract Name**: carbon-subscription
- **Version**: 1.0.0
- **Payment Token**: STX (microSTX denomination)

### Key Constants
- **Monthly Billing Cycle**: 4,320 blocks (approximately 30 days)
- **Subscription History Limit**: 100 subscriptions per user

### Error Codes
- `ERR-NOT-AUTHORIZED (u100)`: Caller lacks authorization for the operation
- `ERR-SUBSCRIPTION-NOT-FOUND (u101)`: Subscription ID does not exist
- `ERR-SUBSCRIPTION-ALREADY-EXISTS (u102)`: User already has an active subscription
- `ERR-SUBSCRIPTION-EXPIRED (u103)`: Subscription is no longer active
- `ERR-INVALID-PLAN (u104)`: Plan is inactive or invalid
- `ERR-INSUFFICIENT-PAYMENT (u105)`: Payment amount is insufficient
- `ERR-PLAN-NOT-FOUND (u106)`: Plan ID does not exist
- `ERR-ALREADY-CANCELLED (u107)`: Subscription has already been cancelled

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd carbon-subscription
```

2. Install Clarinet (if not already installed):
```bash
# macOS/Linux
curl -L https://github.com/hirosystems/clarinet/releases/latest/download/clarinet-linux-x64.tar.gz | tar xz
chmod +x clarinet
sudo mv clarinet /usr/local/bin/

# Or using Homebrew on macOS
brew install clarinet
```

3. Verify installation:
```bash
clarinet --version
```

4. Run the contract in Clarinet console:
```bash
cd carbon-subscription_contract
clarinet console
```

## Usage Examples

### Initialize Default Plans (Admin Only)

The contract owner can initialize four default subscription plans:

```clarity
(contract-call? .carbon-subscription initialize-default-plans)
```

Default plans include:
- **Basic**: 1 STX/month, 10 carbon credits/month
- **Standard**: 5 STX/month, 60 carbon credits/month
- **Premium**: 10 STX/month, 150 carbon credits/month
- **Enterprise**: 50 STX/month, 1,000 carbon credits/month

### Create a Custom Plan (Admin Only)

```clarity
(contract-call? .carbon-subscription create-plan "Custom Plan" u2000000 u25)
;; Returns: (ok u5) - the new plan ID
```

### Subscribe to a Plan

```clarity
;; Subscribe to plan ID 1 (Basic)
(contract-call? .carbon-subscription subscribe u1)
;; Returns: (ok u1) - the new subscription ID
```

### Renew a Subscription

```clarity
;; Renew subscription ID 1
(contract-call? .carbon-subscription renew-subscription u1)
;; Returns: (ok true)
```

### Change Subscription Plan

```clarity
;; Change subscription 1 from plan 1 to plan 2
(contract-call? .carbon-subscription change-plan u1 u2)
;; Returns: (ok true)
```

### Cancel a Subscription

```clarity
;; Cancel subscription ID 1
(contract-call? .carbon-subscription cancel-subscription u1)
;; Returns: (ok true)
```

### Query Functions

```clarity
;; Get plan details
(contract-call? .carbon-subscription get-plan u1)

;; Get subscription details
(contract-call? .carbon-subscription get-subscription u1)

;; Get user's active subscription
(contract-call? .carbon-subscription get-user-active-subscription 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get user's subscription history
(contract-call? .carbon-subscription get-user-subscription-history 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total carbon credits issued
(contract-call? .carbon-subscription get-total-carbon-credits)

;; Check if subscription is due for renewal
(contract-call? .carbon-subscription is-subscription-due u1)

;; Get subscription status
(contract-call? .carbon-subscription get-subscription-status u1)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**`initialize-default-plans`**
- **Access**: Contract owner only
- **Parameters**: None
- **Returns**: `(ok true)` on success
- **Description**: Creates four default subscription plans with predefined pricing and carbon credit allocations

**`create-plan`**
- **Access**: Contract owner only
- **Parameters**:
  - `name`: (string-ascii 50) - Plan name
  - `price`: uint - Price per month in microSTX
  - `carbon-credits`: uint - Carbon credits awarded per month
- **Returns**: `(ok plan-id)` on success
- **Description**: Creates a new subscription plan

**`update-plan`**
- **Access**: Contract owner only
- **Parameters**:
  - `plan-id`: uint - ID of the plan to update
  - `price`: uint - New price per month in microSTX
  - `carbon-credits`: uint - New carbon credits per month
  - `active`: bool - Plan activation status
- **Returns**: `(ok true)` on success
- **Description**: Updates an existing subscription plan

#### User Functions

**`subscribe`**
- **Access**: Any user
- **Parameters**:
  - `plan-id`: uint - ID of the plan to subscribe to
- **Returns**: `(ok subscription-id)` on success
- **Description**: Creates a new subscription for the caller. Requires payment of the first month's fee and ensures the user doesn't have an existing active subscription

**`renew-subscription`**
- **Access**: Subscription owner only
- **Parameters**:
  - `subscription-id`: uint - ID of the subscription to renew
- **Returns**: `(ok true)` on success
- **Description**: Processes monthly payment and extends subscription for another billing cycle

**`cancel-subscription`**
- **Access**: Subscription owner only
- **Parameters**:
  - `subscription-id`: uint - ID of the subscription to cancel
- **Returns**: `(ok true)` on success
- **Description**: Cancels an active subscription and removes it from the user's active subscriptions

**`change-plan`**
- **Access**: Subscription owner only
- **Parameters**:
  - `subscription-id`: uint - ID of the subscription to modify
  - `new-plan-id`: uint - ID of the new plan
- **Returns**: `(ok true)` on success
- **Description**: Changes the subscription plan. If upgrading, charges the price difference immediately

### Read-Only Functions

**`get-plan`**
- **Parameters**: `plan-id`: uint
- **Returns**: `(ok (optional plan-details))`
- **Description**: Retrieves subscription plan details

**`get-subscription`**
- **Parameters**: `subscription-id`: uint
- **Returns**: `(ok (optional subscription-details))`
- **Description**: Retrieves subscription details

**`get-user-active-subscription`**
- **Parameters**: `user`: principal
- **Returns**: `(ok (optional subscription-id))`
- **Description**: Gets the active subscription ID for a user

**`get-user-subscription-history`**
- **Parameters**: `user`: principal
- **Returns**: `(ok (optional (list 100 uint)))`
- **Description**: Retrieves the list of all subscription IDs for a user

**`get-total-carbon-credits`**
- **Parameters**: None
- **Returns**: `(ok uint)`
- **Description**: Returns the total carbon credits issued by the contract

**`get-plan-id-nonce`**
- **Parameters**: None
- **Returns**: `(ok uint)`
- **Description**: Returns the current plan ID counter

**`get-subscription-id-nonce`**
- **Parameters**: None
- **Returns**: `(ok uint)`
- **Description**: Returns the current subscription ID counter

**`is-subscription-due`**
- **Parameters**: `subscription-id`: uint
- **Returns**: `(ok bool)`
- **Description**: Checks if a subscription is due for renewal based on block height

**`get-subscription-status`**
- **Parameters**: `subscription-id`: uint
- **Returns**: `(ok status-object)`
- **Description**: Returns comprehensive status including active state, cancellation state, and renewal due status

## Deployment Guide

### Deploy to Devnet (Local Testing)

1. Start Clarinet console:
```bash
cd carbon-subscription_contract
clarinet console
```

2. Deploy and initialize:
```clarity
;; Initialize default plans
(contract-call? .carbon-subscription initialize-default-plans)
```

### Deploy to Testnet

1. Configure your Testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Initialize the contract:
```bash
# Use Stacks CLI or web interface to call initialize-default-plans
```

### Deploy to Mainnet

1. Review and update `settings/Mainnet.toml` with production configuration

2. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

3. Important: Verify the contract owner address and initialize default plans

## Data Structures

### Subscription Plan
```clarity
{
    name: (string-ascii 50),
    price-per-month: uint,
    carbon-credits-per-month: uint,
    active: bool
}
```

### Subscription
```clarity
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
```

## Security Considerations

### Access Control
- Administrative functions (plan creation/updates) are restricted to the contract owner
- Users can only manage their own subscriptions
- Contract owner is set at deployment and cannot be changed

### Payment Safety
- All payments are processed atomically with subscription creation/renewal
- Failed payments result in transaction reversion
- No funds are held by the contract - payments go directly to the contract owner

### Subscription Integrity
- Users cannot have multiple active subscriptions simultaneously
- Cancelled subscriptions cannot be reactivated
- Subscription history is immutable and tracked permanently

### Best Practices
1. **Always verify plan status** before subscribing - inactive plans will reject subscriptions
2. **Monitor renewal dates** using `is-subscription-due` to avoid service interruption
3. **Test plan changes** on testnet before upgrading/downgrading on mainnet
4. **Verify sufficient balance** before attempting renewals or plan changes
5. **Use read-only functions** to check subscription status before performing operations

### Known Limitations
- Maximum of 100 subscriptions tracked per user in history
- Block-based billing (approximately 30 days, actual time may vary with network conditions)
- No automatic renewal mechanism - users must manually call `renew-subscription`
- No refund mechanism for early cancellations
- Plan changes charge immediate upgrade fees but don't issue refunds for downgrades

## Testing

Run contract tests using Clarinet:

```bash
cd carbon-subscription_contract
clarinet test
```

## License

This project is provided as-is for educational and commercial use.

## Contributing

Contributions are welcome. Please ensure all tests pass before submitting pull requests.

## Support

For issues, questions, or contributions, please open an issue in the repository.
