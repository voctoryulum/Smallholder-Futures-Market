# 🌾 Smallholder Futures Market

A simple collateralized forward contracts system for crops to hedge price risk on the Stacks blockchain.

## 🎯 Overview

This smart contract enables smallholder farmers to create forward contracts for their crops, allowing buyers to lock in future prices while providing collateral-based risk management.

## ✨ Features

- 📝 **Create Contracts**: Farmers can create forward contracts for crop sales
- 🤝 **Accept Contracts**: Buyers can accept contracts by depositing collateral  
- ⚖️ **Settle Contracts**: Price-based settlement at maturity
- ❌ **Cancel Contracts**: Farmers can cancel unaccepted contracts
- 🔍 **Query Functions**: View contract details and status

## 🚀 Usage

### Creating a Contract

```clarity
(contract-call? .Smallholder-Futures-Market create-contract 
    "corn"        ;; crop type
    u1000         ;; quantity (bushels)
    u500          ;; price per unit (microSTX)
    u144          ;; blocks to maturity (~1 day)
    u20           ;; collateral percentage (20%)
)
```

### Accepting a Contract

```clarity
(contract-call? .Smallholder-Futures-Market accept-contract u1)
```

### Settling a Contract

```clarity
(contract-call? .Smallholder-Futures-Market settle-contract 
    u1            ;; contract ID
    u450          ;; final settlement price
)
```

### Query Contract Details

```clarity
(contract-call? .Smallholder-Futures-Market get-contract u1)
```

## 📊 Contract Structure

Each contract contains:
- 👨‍🌾 **Farmer**: Contract creator
- 🌽 **Crop Type**: Type of crop being sold
- 📦 **Quantity**: Amount of crop
- 💰 **Price**: Agreed price per unit
- ⏰ **Maturity**: Block height when contract expires
- 🛡️ **Collateral**: Required collateral amount
- 👤 **Buyer**: Accepting party (optional)
- ✅ **Settlement Status**: Whether contract is settled

## 🔧 Functions

### Public Functions

- `create-contract` - Create new forward contract
- `accept-contract` - Accept existing contract with collateral
- `settle-contract` - Settle mature contract with final price
- `cancel-contract` - Cancel unaccepted contract

### Read-Only Functions  

- `get-contract` - View contract details
- `is-contract-mature` - Check if contract is ready for settlement
- `get-contract-value` - Calculate total contract value
- `get-current-block` - Get current block height

## 💡 How It Works

1. **Contract Creation** 🆕: Farmer creates a forward contract specifying crop details, quantity, price, and maturity
2. **Contract Acceptance** ✋: Buyer accepts by depositing required collateral (percentage of contract value)
3. **Settlement** 🏁: At maturity, contract is settled based on final market price vs agreed price
4. **Payouts** 💸: Collateral is distributed based on price difference - farmers benefit when prices rise, buyers when prices fall

## 🛡️ Risk Management

- Collateral requirement ensures skin in the game
- Price-based settlement protects both parties
- Contract expiry prevents indefinite commitments
- Authorization checks protect user funds

## 🏗️ Development

Built with:
- **Clarity** smart contract language
- **Clarinet** development environment
- **Stacks** blockchain

## 📝 License

MIT License
