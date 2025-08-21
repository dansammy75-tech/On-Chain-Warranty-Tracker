# 📜 On-Chain Warranty Tracker

> 🔒 **Secure, transferable warranty tracking on the blockchain**

A Clarity smart contract that enables manufacturers, retailers, and consumers to track product warranties on-chain. Warranties are fully transferable, making resale of products seamless while maintaining warranty coverage.

## ✨ Features

- 📦 **Product Registration**: Register products with detailed warranty information
- 🔄 **Transferable Warranties**: Transfer warranties when products are resold  
- 🕒 **Expiration Tracking**: Automatic warranty expiration based on block height
- 🔍 **Serial Number Lookup**: Find warranties by product serial numbers
- 📊 **Warranty Claims**: Submit warranty claims with descriptions
- 👥 **Multi-party Support**: Manufacturers, retailers, and consumers can interact
- 🚫 **Warranty Voiding**: Manufacturers can void warranties if needed

## 🚀 Quick Start

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks blockchain development environment

### Installation

```bash
git clone <repository-url>
cd On-Chain-Warranty-Tracker
clarinet check
```

## 📖 Usage Guide

### 🏭 For Manufacturers

#### Register a New Warranty
```clarity
(contract-call? .On-Chain-Warranty-Tracker register-warranty 
    "iPhone 15 Pro"           ;; product-name
    "Apple"                   ;; brand  
    "A3102"                   ;; model
    "ABC123456789"            ;; serial-number
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM ;; owner
    u8760                     ;; warranty-period-blocks (~1 year)
    u999                      ;; purchase-price (in microSTX)
    "Best Buy"                ;; retailer
)
```

#### Void a Warranty
```clarity
(contract-call? .On-Chain-Warranty-Tracker void-warranty u1)
```

### 🛒 For Consumers

#### Check Warranty Status
```clarity
(contract-call? .On-Chain-Warranty-Tracker check-warranty-status u1)
```

#### Transfer Warranty (when selling)
```clarity
(contract-call? .On-Chain-Warranty-Tracker transfer-warranty 
    u1                                                    ;; warranty-id
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG    ;; new-owner
)
```

#### Submit Warranty Claim
```clarity
(contract-call? .On-Chain-Warranty-Tracker claim-warranty 
    u1                                    ;; warranty-id
    "Screen cracked after normal use"     ;; claim-description
)
```

#### Find Warranty by Serial Number
```clarity
(contract-call? .On-Chain-Warranty-Tracker get-warranty-by-serial "ABC123456789")
```

## 🔧 Contract Functions

### Public Functions

| Function | Description | Access |
|----------|-------------|---------|
| `register-warranty` | Register a new product warranty | Manufacturers |
| `transfer-warranty` | Transfer warranty to new owner | Current owner/Manufacturer |
| `claim-warranty` | Submit a warranty claim | Warranty owner |
| `void-warranty` | Void an active warranty | Manufacturer |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-warranty` | Get warranty details by ID |
| `get-warranty-by-serial` | Find warranty by serial number |
| `check-warranty-status` | Check if warranty is valid/expired |
| `is-warranty-owner` | Verify warranty ownership |
| `get-warranty-count` | Get total number of warranties |
| `has-user-warranty` | Check if user has specific warranty |

## 📊 Data Structure

```clarity
{
  product-name: string,
  brand: string,
  model: string,
  serial-number: string,
  owner: principal,
  manufacturer: principal,
  purchase-date: uint,
  warranty-period-blocks: uint,
  warranty-end-block: uint,
  purchase-price: uint,
  retailer: string,
  is-active: bool,
  transfer-count: uint
}
```

## ⚠️ Error Codes

| Code | Description |
|------|-------------|
| `u100` | Unauthorized access |
| `u101` | Warranty not found |
| `u102` | Warranty expired |
| `u103` | Serial number already exists |
| `u104` | Invalid warranty period |
| `u105` | Invalid owner |

## 🧪 Testing

```bash
clarinet test
```

Run individual test files:
```bash
clarinet test tests/warranty-tracker_test.ts
```

## 📝 Example Workflow

1. **🏭 Manufacturer registers warranty** for new product
2. **🛒 Consumer purchases** product with active warranty
3. **📱 Consumer can check status** anytime using serial number
4. **💸 Consumer sells product** and transfers warranty to buyer  
5. **🆕 New owner** now has full warranty coverage
6. **🔧 Claims can be made** by current warranty holder

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## 📜 License

MIT License - see LICENSE file for details

## 🌟 Support

- 🐛 **Issues**: [GitHub Issues](../../issues)
- 💬 **Discussions**: [GitHub Discussions](../../discussions)
- 📧 **Contact**: Create an issue for support

---

*Built with ❤️ for the Stacks ecosystem*
