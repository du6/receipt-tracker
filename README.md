name: ReceiptTracker
description: A receipt tracking PWA that extracts line items and categorizes spending.
stack:
  framework: nextjs
  database: sqlite
  ai: true
features:
  - Batch upload receipts (image/pdf)
  - Camera capture for new receipts
  - AI extraction of line items (date, merchant, total, individual items)
  - Auto-categorization of items
  - Dashboard for spending analysis
