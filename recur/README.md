# StackPay Recur 

A decentralized recurring payment protocol built on Stacks blockchain, enabling businesses to accept subscription payments in STX with Bitcoin security.

##  Features

- **Decentralized Subscriptions**: No intermediaries, direct merchant-subscriber relationships
- **Flexible Payment Intervals**: Support for custom billing cycles (daily, weekly, monthly, etc.)
- **Transparent Fee Structure**: 2.5% platform fee (adjustable by governance)
- **Self-Custody**: Subscribers maintain full control of their funds
- **On-Chain History**: Complete payment history stored immutably
- **Cancel Anytime**: Subscribers can pause or cancel subscriptions instantly

##  Architecture

### Smart Contract Components

The protocol consists of a single Clarity smart contract with the following key features:

- **Subscription Management**: Create, cancel, and reactivate subscriptions
- **Payment Processing**: Automated recurring payments with fee distribution
- **Metadata Storage**: Service names and descriptions for better UX
- **Multi-Index Lookups**: Efficient querying by merchant or subscriber

### Key Functions

#### For Subscribers
- `create-subscription`: Initialize a new subscription to a merchant
- `process-payment`: Execute the next recurring payment
- `cancel-subscription`: Deactivate an active subscription
- `reactivate-subscription`: Resume a cancelled subscription

#### For Merchants
- `get-merchant-subscriptions`: View all subscriptions for your service
- `update-subscription-amount`: Adjust pricing (requires subscriber consent)

#### Read-Only Queries
- `get-subscription`: Retrieve full subscription details
- `is-payment-due`: Check if next payment is ready to process
- `get-subscriber-subscriptions`: List all user subscriptions

##  Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0+
- [Node.js](https://nodejs.org/) v16+
- Stacks wallet (Hiro Wallet, Xverse, etc.)

### Installation

```bash
# Clone the repository
git clone https://github.com/ese091/StackPay-Recur.git
cd stackpay-recur

# Install Clarinet (if not already installed)
brew install clarinet

# Check installation
clarinet --version
```

### Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet (requires configuration)
clarinet deploy --mainnet
```

##  Usage Examples

### Creating a Subscription

```clarity
;; Subscribe to a service for 100 STX every 1000 blocks (~7 days)
(contract-call? .stackpay-recur create-subscription
  'ST1MERCHANT123...  ;; merchant address
  u100000000          ;; 100 STX (in microSTX)
  u1000               ;; payment interval in blocks
  "Premium Plan"      ;; service name
  "Monthly access to premium features" ;; description
)
```

### Processing a Payment

```clarity
;; Process payment for subscription #1
(contract-call? .stackpay-recur process-payment u1)
```

### Cancelling a Subscription

```clarity
;; Cancel subscription #1
(contract-call? .stackpay-recur cancel-subscription u1)
```

##  Security Considerations

- **No Automatic Withdrawals**: Subscribers must explicitly call `process-payment`
- **Self-Custody**: Users always control their funds until payment execution
- **Transparent Fees**: All fees visible on-chain
- **Immutable Payment History**: Complete audit trail
- **Principal-Based Auth**: Only subscription parties can modify subscriptions

##  Use Cases

- **SaaS Applications**: Monthly/annual software subscriptions
- **Content Creators**: Patreon-style recurring support
- **Service Providers**: Recurring service fees (hosting, consulting)
- **Membership Sites**: Exclusive community access
- **Educational Platforms**: Course subscriptions

##  Roadmap

- [ ] Multi-token support (sBTC, other SIP-010 tokens)
- [ ] Grace periods for failed payments
- [ ] Automated payment scheduling via Stacks blockchain triggers
- [ ] Merchant dashboard web app
- [ ] Subscriber management portal
- [ ] Payment reminders and notifications
- [ ] Bulk subscription management
- [ ] Discount/coupon system
- [ ] Trial periods